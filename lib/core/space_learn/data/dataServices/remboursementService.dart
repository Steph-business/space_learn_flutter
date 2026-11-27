import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../services/api_client.dart';
import '../../../utils/api_routes.dart';
import '../../../utils/message_erreur.dart';
import '../model/remboursement_model.dart';

/// Un refus du serveur, avec son code.
///
/// Le code voyage avec la phrase parce que l'écran en a besoin : un 409 sur
/// une demande veut dire « une demande est déjà en cours » — ce n'est pas un
/// échec à signaler, c'est une demande existante à montrer.
class RemboursementException implements Exception {
  final String message;
  final int statusCode;

  /// Le 404 vient de Gin, pas du module : la ROUTE manque sur le serveur qui
  /// tourne — il n'a pas encore reçu les remboursements.
  final bool routeAbsente;

  const RemboursementException(
    this.message,
    this.statusCode, {
    this.routeAbsente = false,
  });

  /// Aucun achat de ce livre sur ce compte — dit par le module lui-même.
  bool get achatIntrouvable => statusCode == 404 && !routeAbsente;

  @override
  String toString() => message;
}

/// Le résultat d'une demande : la demande, et si elle existait déjà.
class ResultatDemande {
  final RemboursementModel remboursement;
  final bool dejaOuverte;
  const ResultatDemande(this.remboursement, {required this.dejaOuverte});
}

/// Les remboursements, côté acheteur.
///
/// LE SERVEUR SEUL DÉCIDE. Le prix payé, ce qui reste remboursable, ce qui a
/// déjà été rendu : relus en base à chaque demande. Le montant qu'on envoie est
/// FACULTATIF, et plafonné par le serveur — un client modifié ne peut pas
/// demander plus que ce qu'il a payé.
///
/// AUCUNE REQUÊTE D'ÉCRITURE N'EST REJOUÉE AUTOMATIQUEMENT. Une demande ou une
/// annulation qui échoue sur une coupure ne repart pas d'elle-même : le serveur
/// ne créerait pas de doublon, mais on ne le provoque pas.
class RemboursementService {
  final http.Client client;

  RemboursementService({http.Client? client})
    : client = client ?? ApiClient.instance;

  static final String _base = '${ApiRoutes.baseUrlsGin}/api/remboursements';

  Map<String, String> _headers(String token, {bool json = false}) => {
    if (json) 'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  /// Un 404 SANS corps JSON du serveur : c'est la route qui manque, pas
  /// l'achat. Le module écrit ses refus en JSON (`{"message": …}`) ; Gin,
  /// devant une route inconnue, répond « 404 page not found » en texte brut.
  /// Sans cette distinction, un serveur pas encore mis à jour ferait lire
  /// « Aucun achat trouvé pour ce livre » à quelqu'un qui l'a bel et bien
  /// acheté. Même règle que le site (Stepace_learn_web,
  /// src/lib/remboursements.ts).
  static bool _routeAbsente(http.Response reponse) {
    if (reponse.statusCode != 404) return false;
    try {
      final corps = jsonDecode(reponse.body);
      return !(corps is Map &&
          (corps['message'] != null || corps['error'] != null));
    } catch (_) {
      return true;
    }
  }

  static const messageRouteAbsente =
      'Les remboursements ne sont pas encore disponibles. '
      'Réessayez un peu plus tard.';

  Never _erreur(http.Response reponse, String defaut) {
    if (_routeAbsente(reponse)) {
      throw const RemboursementException(
        messageRouteAbsente,
        404,
        routeAbsente: true,
      );
    }
    throw RemboursementException(
      messageDeLaReponse(reponse, repli: defaut),
      reponse.statusCode,
    );
  }

  dynamic _donnees(http.Response reponse) {
    final corps = jsonDecode(reponse.body);
    return corps is Map<String, dynamic> ? corps['data'] : null;
  }

  /// Une page de mes demandes, la plus récente d'abord.
  Future<({List<RemboursementModel> remboursements, bool aUneSuite})>
  mesRemboursements(String token, {int offset = 0, int limit = 20}) async {
    final uri = Uri.parse(
      _base,
    ).replace(queryParameters: {'limit': '$limit', 'offset': '$offset'});
    final reponse = await client.get(uri, headers: _headers(token));
    if (reponse.statusCode != 200) {
      _erreur(reponse, "Vos remboursements n'ont pas pu être chargés.");
    }
    final data = _donnees(reponse);
    if (data is! Map<String, dynamic>) {
      return (remboursements: <RemboursementModel>[], aUneSuite: false);
    }
    final liste = (data['remboursements'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RemboursementModel.fromJson)
        .toList();
    return (remboursements: liste, aUneSuite: data['a_une_suite'] == true);
  }

  /// Une demande et son historique. Le serveur ne rend que les miennes.
  Future<(RemboursementModel, List<EvenementRemboursement>)> detail(
    String token,
    String id,
  ) async {
    final reponse = await client.get(
      Uri.parse('$_base/${Uri.encodeComponent(id)}'),
      headers: _headers(token),
    );
    if (reponse.statusCode != 200) {
      _erreur(reponse, "Cette demande n'a pas pu être chargée.");
    }
    final data = _donnees(reponse) as Map<String, dynamic>;
    final historique = (data['historique'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(EvenementRemboursement.fromJson)
        .toList();
    return (
      RemboursementModel.fromJson(
        data['remboursement'] as Map<String, dynamic>,
      ),
      historique,
    );
  }

  /// Ce qui est remboursable sur l'achat de ce livre.
  Future<EligibiliteRemboursement> eligibilite(
    String token,
    String livreId,
  ) async {
    final uri = Uri.parse(
      '$_base/eligibilite',
    ).replace(queryParameters: {'livre_id': livreId});
    final reponse = await client.get(uri, headers: _headers(token));
    if (reponse.statusCode != 200) {
      _erreur(reponse, 'Impossible de vérifier ce qui est remboursable.');
    }
    return EligibiliteRemboursement.fromJson(
      _donnees(reponse) as Map<String, dynamic>,
    );
  }

  /// Ouvre une demande. `montant` absent : tout ce qui reste remboursable.
  ///
  /// Une double demande n'est pas une erreur pour l'acheteur : le serveur
  /// répond 409 en joignant la demande déjà ouverte, qu'on rend telle quelle.
  Future<ResultatDemande> demander({
    required String token,
    required String livreId,
    required String motif,
    double? montant,
  }) async {
    final reponse = await client.post(
      Uri.parse(_base),
      headers: _headers(token, json: true),
      body: jsonEncode({
        'livre_id': livreId,
        'motif': motif,
        if (montant != null) 'montant': montant,
      }),
    );

    if (reponse.statusCode == 409) {
      final data = _donnees(reponse);
      if (data is Map<String, dynamic> && data['id'] != null) {
        return ResultatDemande(
          RemboursementModel.fromJson(data),
          dejaOuverte: true,
        );
      }
    }
    if (reponse.statusCode != 201 && reponse.statusCode != 200) {
      _erreur(reponse, "La demande n'a pas pu être envoyée.");
    }
    return ResultatDemande(
      RemboursementModel.fromJson(_donnees(reponse) as Map<String, dynamic>),
      dejaOuverte: false,
    );
  }

  /// Retire une demande que personne n'a encore examinée.
  Future<RemboursementModel> annuler(String token, String id) async {
    final reponse = await client.post(
      Uri.parse('$_base/${Uri.encodeComponent(id)}/annuler'),
      headers: _headers(token),
    );
    if (reponse.statusCode != 200) {
      _erreur(reponse, "La demande n'a pas pu être retirée.");
    }
    return RemboursementModel.fromJson(
      _donnees(reponse) as Map<String, dynamic>,
    );
  }
}
