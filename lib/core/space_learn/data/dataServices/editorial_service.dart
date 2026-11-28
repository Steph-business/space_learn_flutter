import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../services/api_client.dart';
import '../../../utils/api_routes.dart';
import '../../../utils/message_erreur.dart';

/// LE PARCOURS ÉDITORIAL ET LA VÉRIFICATION, VUS PAR L'AUTEUR.
///
/// Deux questions auxquelles l'application ne savait pas répondre : « où en est
/// mon ouvrage ? » et « suis-je vérifié ? ». Jusqu'ici l'auteur publiait seul,
/// en une requête, sans qu'une personne ait lu son manuscrit.
///
/// RIEN N'EST DEVINÉ ICI. L'état, la phrase à afficher et les gestes possibles
/// viennent tous du serveur, lus dans la même table qui refuse les transitions.
/// Un écran qui proposerait « Soumettre » sur un ouvrage déjà soumis se
/// tromperait sur le compte de son auteur.
///
/// AUCUNE PIÈCE D'IDENTITÉ NE PASSE PAR CE SERVICE. Il n'y a aucun envoi de
/// fichier, et il n'y en aura pas : la plateforme ne conserve aucune pièce, et
/// un virement déjà reçu suffit le plus souvent — c'est l'opérateur Mobile
/// Money qui a vérifié le titulaire du compte.

/// L'état éditorial d'un ouvrage, tel que son auteur le voit.
class DossierEditorial {
  const DossierEditorial({
    required this.livreId,
    required this.etat,
    required this.motifCourant,
    required this.soumissions,
    required this.phrase,
  });

  final String livreId;
  final String etat;

  /// La raison d'un refus ou des corrections demandées. Vide sinon — et c'est
  /// voulu : un auteur qui a corrigé et re-soumis ne doit plus relire un
  /// reproche qu'il a traité.
  final String motifCourant;

  /// Combien de fois il l'a soumis. Une cinquième soumission raconte quelque
  /// chose qu'aucun état ne dit.
  final int soumissions;

  /// La phrase écrite pour l'auteur, rendue par le serveur. Un état technique
  /// — « corrections_demandees » — ne dit rien à quelqu'un qui attend une
  /// réponse sur son manuscrit.
  final String phrase;

  /// L'ouvrage attend-il quelque chose de SA part ?
  ///
  /// La distinction est celle qui compte sur son écran : « en attente de
  /// relecture » ne lui demande rien, et le lui dire est une information.
  bool get attendUnGeste =>
      etat == 'corrections_demandees' || etat == 'refuse';

  /// Est-il déjà dans la file, donc sans rien à faire ?
  bool get dejaEnRelecture => etat == 'soumis' || etat == 'en_verification';

  static const Map<String, String> libelles = {
    'brouillon': 'Brouillon',
    'soumis': 'En attente de relecture',
    'en_verification': 'En cours de relecture',
    'corrections_demandees': 'Corrections demandées',
    'approuve': 'Approuvé',
    'publie': 'En vente',
    'refuse': 'Refusé',
    'retire': 'Retiré du catalogue',
  };

  String get libelle => libelles[etat] ?? etat;

  factory DossierEditorial.fromJson(
    Map<String, dynamic> json, {
    Map<String, String> phrases = const {},
  }) {
    final etat = '${json['etat'] ?? ''}'.trim();
    return DossierEditorial(
      livreId: '${json['livre_id'] ?? ''}',
      etat: etat,
      motifCourant: '${json['motif_courant'] ?? ''}'.trim(),
      soumissions: json['soumissions'] is num
          ? (json['soumissions'] as num).toInt()
          : 0,
      phrase: phrases[etat] ?? '',
    );
  }
}

/// La vérification d'identité, vue par l'auteur.
class MaVerification {
  const MaVerification({
    required this.etat,
    required this.libelle,
    required this.phrase,
    required this.motif,
    required this.verifiee,
    required this.demandes,
    required this.peutDemander,
  });

  final String etat;
  final String libelle;
  final String phrase;

  /// La raison d'un refus ou d'un retrait. VIDE sur une vérification
  /// acceptée : le constat de l'examinateur porte des fragments de numéro de
  /// pièce, et l'auteur n'a aucun besoin de relire le numéro de sa propre
  /// carte dans une réponse qui passera par son téléphone et ses journaux.
  final String motif;

  final bool verifiee;
  final int demandes;
  final bool peutDemander;

  /// Rien de demandé, rien à dire : l'état d'un auteur qui n'a jamais lancé de
  /// demande. Ce n'est pas une anomalie — c'est le cas de presque tous.
  static const MaVerification aucune = MaVerification(
    etat: '',
    libelle: '',
    phrase: '',
    motif: '',
    verifiee: false,
    demandes: 0,
    peutDemander: true,
  );

  factory MaVerification.fromJson(Map<String, dynamic> json) {
    final gestes = (json['gestes'] as List?)?.map((e) => '$e').toList() ?? [];
    return MaVerification(
      etat: '${json['etat'] ?? ''}'.trim(),
      libelle: '${json['libelle'] ?? ''}'.trim(),
      phrase: '${json['phrase'] ?? ''}'.trim(),
      motif: '${json['motif'] ?? ''}'.trim(),
      verifiee: json['verifiee'] == true,
      demandes: json['demandes'] is num
          ? (json['demandes'] as num).toInt()
          : 0,
      peutDemander: json['peut_demander'] == true || gestes.contains('demandee'),
    );
  }
}

class EditorialService {
  EditorialService({http.Client? client})
    : client = client ?? ApiClient.instance;

  final http.Client client;

  /// LA RELECTURE EST-ELLE OBLIGATOIRE ?
  ///
  /// Lue sur la route publique des règles, et NON déduite de la présence d'un
  /// dossier : tous les ouvrages en ont un désormais, y compris quand la
  /// publication directe reste permise. La déduction aurait montré
  /// « Soumettre » à des auteurs qui peuvent encore publier eux-mêmes.
  ///
  /// FAUX EN CAS D'ÉCHEC, et c'est le repli sûr : l'application garde alors le
  /// comportement d'avant — « Mettre en vente » — et le serveur refusera en
  /// expliquant si la règle est active. L'inverse aurait privé tous les auteurs
  /// de la mise en vente dès qu'une requête échoue.
  Future<bool> relectureObligatoire() async {
    try {
      final reponse = await client.get(Uri.parse(ApiRoutes.reglesPublication));
      if (reponse.statusCode != 200) return false;
      final corps = jsonDecode(reponse.body);
      final data = corps is Map<String, dynamic> ? corps['data'] : null;
      if (data is Map<String, dynamic>) {
        return data['relecture_obligatoire'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Où en sont TOUS mes ouvrages, par identifiant d'ouvrage.
  Future<Map<String, DossierEditorial>> mesDossiers(String authToken) async {
    final reponse = await client.get(
      Uri.parse(ApiRoutes.mesOuvrages),
      headers: {'Authorization': 'Bearer $authToken'},
    );
    if (reponse.statusCode != 200) {
      throw Exception(messageDeLaReponse(
        reponse,
        repli: "L'état de vos ouvrages n'a pas pu être lu.",
      ));
    }

    final corps = jsonDecode(reponse.body);
    final data = corps is Map<String, dynamic> ? corps['data'] : null;
    if (data is! Map<String, dynamic>) return {};

    final phrases = <String, String>{};
    final brutes = data['phrases'];
    if (brutes is Map) {
      brutes.forEach((cle, valeur) => phrases['$cle'] = '$valeur');
    }

    final par = <String, DossierEditorial>{};
    final liste = data['dossiers'];
    if (liste is List) {
      for (final element in liste) {
        if (element is Map<String, dynamic>) {
          final d = DossierEditorial.fromJson(element, phrases: phrases);
          if (d.livreId.isNotEmpty) par[d.livreId] = d;
        }
      }
    }
    return par;
  }

  /// Soumet un ouvrage à relecture — le seul geste éditorial de l'auteur.
  ///
  /// Rend la PHRASE du serveur, qui dit où il en est et ce qu'il a à faire.
  /// « C'est enregistré » ne dirait pas qu'il n'a plus rien à faire, et c'est
  /// précisément ce qu'il veut savoir.
  Future<String> soumettre(String livreId, String authToken) async {
    final reponse = await client.post(
      Uri.parse(ApiRoutes.soumettreALaRelecture(livreId)),
      headers: {'Authorization': 'Bearer $authToken'},
    );

    if (reponse.statusCode != 200 && reponse.statusCode != 201) {
      throw Exception(messageDeLaReponse(
        reponse,
        repli: "Votre ouvrage n'a pas pu être soumis.",
      ));
    }

    final corps = jsonDecode(reponse.body);
    if (corps is Map && corps['message'] is String) {
      return corps['message'] as String;
    }
    return 'Votre ouvrage est soumis à relecture.';
  }

  /// Où en est ma vérification d'identité.
  Future<MaVerification> maVerification(String authToken) async {
    final reponse = await client.get(
      Uri.parse(ApiRoutes.maVerification),
      headers: {'Authorization': 'Bearer $authToken'},
    );
    if (reponse.statusCode != 200) {
      throw Exception(messageDeLaReponse(
        reponse,
        repli: "Votre vérification n'a pas pu être lue.",
      ));
    }

    final corps = jsonDecode(reponse.body);
    final data = corps is Map<String, dynamic> ? corps['data'] : null;
    if (data is! Map<String, dynamic>) return MaVerification.aucune;

    // Aucune demande : le serveur rend `demande: null`. Ce n'est pas une
    // anomalie, c'est le cas de presque tous les auteurs.
    if (data['demande'] == null && data['etat'] == null) {
      return MaVerification.aucune;
    }
    return MaVerification.fromJson(data);
  }

  /// Demande la vérification. AUCUNE PIÈCE N'EST ENVOYÉE : le corps est vide.
  Future<MaVerification> demanderLaVerification(String authToken) async {
    final reponse = await client.post(
      Uri.parse(ApiRoutes.maVerification),
      headers: {'Authorization': 'Bearer $authToken'},
    );

    if (reponse.statusCode != 200 && reponse.statusCode != 201) {
      throw Exception(messageDeLaReponse(
        reponse,
        repli: "Votre demande n'a pas pu être enregistrée.",
      ));
    }

    final corps = jsonDecode(reponse.body);
    final data = corps is Map<String, dynamic> ? corps['data'] : null;
    if (data is Map<String, dynamic>) return MaVerification.fromJson(data);
    return MaVerification.aucune;
  }
}
