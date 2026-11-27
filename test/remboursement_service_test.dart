import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/remboursementService.dart';
import 'package:space_learn_flutter/core/space_learn/data/model/remboursement_model.dart';

/// Le service des remboursements, sans réseau.
///
/// Ce qui compte ici n'est pas l'affichage : c'est ce que l'application
/// ENVOIE. Un client qui transmettrait un statut ou un prix donnerait à croire
/// que le serveur les écoute — ils ne doivent tout simplement pas partir.
void main() {
  Map<String, dynamic> demande({String statut = 'demande'}) => {
    'id': 'r1',
    'paiement_id': 'p1',
    'livre_id': 'l1',
    'statut': statut,
    'montant_initial': 2000,
    'montant_demande': 2000,
    'montant_approuve': 0,
    'montant_rembourse': 0,
    'devise': 'XOF',
    'motif': 'Le fichier ne s’ouvre pas.',
    'demande_le': '2026-09-21T10:00:00Z',
    'titre_livre': 'Le Chant des Lagunes',
  };

  http.Response json(int code, Object corps) => http.Response(
    jsonEncode(corps),
    code,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  test('la demande n’envoie ni statut, ni prix payé, ni auteur', () async {
    late Map<String, dynamic> envoye;
    late String autorisation;
    final service = RemboursementService(
      client: MockClient((req) async {
        envoye = jsonDecode(req.body) as Map<String, dynamic>;
        autorisation = req.headers['Authorization'] ?? '';
        return json(201, {'success': true, 'data': demande()});
      }),
    );

    final r = await service.demander(
      token: 'jeton',
      livreId: 'l1',
      motif: 'Le fichier ne s’ouvre pas.',
    );

    expect(
      envoye.keys.toSet(),
      {'livre_id', 'motif'},
      reason: 'sans montant, le serveur demande tout ce qui est remboursable',
    );
    expect(autorisation, 'Bearer jeton');
    expect(r.dejaOuverte, isFalse);
    expect(r.remboursement.statut, StatutRemboursement.demande);
  });

  test('un montant partiel part seul, sans rien d’autre', () async {
    late Map<String, dynamic> envoye;
    final service = RemboursementService(
      client: MockClient((req) async {
        envoye = jsonDecode(req.body) as Map<String, dynamic>;
        return json(201, {'data': demande()});
      }),
    );

    await service.demander(
      token: 't',
      livreId: 'l1',
      motif: 'Remboursement partiel demandé.',
      montant: 500,
    );
    expect(envoye.keys.toSet(), {'livre_id', 'motif', 'montant'});
    expect(envoye['montant'], 500);
  });

  test('une double demande rend la demande existante, sans erreur', () async {
    final service = RemboursementService(
      client: MockClient(
        (req) async => json(409, {
          'success': false,
          'error':
              'une demande de remboursement est déjà en cours pour cet achat',
          'data': demande(statut: 'en_verification'),
        }),
      ),
    );

    final r = await service.demander(
      token: 't',
      livreId: 'l1',
      motif: 'Double appui sur le bouton.',
    );
    expect(r.dejaOuverte, isTrue);
    expect(r.remboursement.id, 'r1');
    expect(r.remboursement.statut, StatutRemboursement.enVerification);
  });

  test('un refus du serveur remonte avec sa phrase et son code', () async {
    // Le corps tel que le module l'écrit : utils.ErrorResponse range la
    // phrase sous « message ».
    final service = RemboursementService(
      client: MockClient(
        (req) async => json(422, {
          'success': false,
          'message':
              'le montant doit être positif et ne pas dépasser ce qui reste remboursable',
        }),
      ),
    );

    await expectLater(
      service.demander(
        token: 't',
        livreId: 'l1',
        motif: 'Motif valable ici.',
        montant: 99999,
      ),
      throwsA(
        isA<RemboursementException>()
            .having((e) => e.statusCode, 'code', 422)
            .having(
              (e) => e.message.toLowerCase(),
              'message',
              contains('montant'),
            ),
      ),
    );
  });

  group('404 : l’achat qui manque, ou la route qui manque', () {
    test('le module répond en JSON : aucun achat trouvé', () async {
      final service = RemboursementService(
        client: MockClient(
          (req) async => json(404, {
            'success': false,
            'message': "aucun achat correspondant n'a été trouvé",
          }),
        ),
      );
      await expectLater(
        service.eligibilite('t', 'l1'),
        throwsA(
          isA<RemboursementException>()
              .having((e) => e.achatIntrouvable, 'achatIntrouvable', isTrue)
              .having((e) => e.routeAbsente, 'routeAbsente', isFalse),
        ),
      );
    });

    test('Gin répond en texte brut : la route manque, pas l’achat', () async {
      final service = RemboursementService(
        client: MockClient(
          (req) async => http.Response('404 page not found', 404),
        ),
      );
      await expectLater(
        service.eligibilite('t', 'l1'),
        throwsA(
          isA<RemboursementException>()
              .having((e) => e.achatIntrouvable, 'achatIntrouvable', isFalse)
              .having((e) => e.routeAbsente, 'routeAbsente', isTrue)
              .having(
                (e) => e.message,
                'message',
                RemboursementService.messageRouteAbsente,
              ),
        ),
      );
    });
  });

  test('la liste se lit, avec l’indication d’une suite', () async {
    late Uri appelee;
    final service = RemboursementService(
      client: MockClient((req) async {
        appelee = req.url;
        return json(200, {
          'data': {
            'remboursements': [demande(), demande(statut: 'effectue')],
            'a_une_suite': true,
          },
        });
      }),
    );

    final page = await service.mesRemboursements('t', offset: 20);
    expect(page.remboursements, hasLength(2));
    expect(page.aUneSuite, isTrue);
    expect(
      appelee.queryParameters['offset'],
      '20',
      reason: 'la liste se pagine : on ne charge jamais tout',
    );
  });

  test(
    'l’éligibilité dit ce qui est remboursable, calculé par le serveur',
    () async {
      final service = RemboursementService(
        client: MockClient(
          (req) async => json(200, {
            'data': {
              'paiement_id': 'p1',
              'livre_id': 'l1',
              'titre_livre': 'Le Chant des Lagunes',
              'montant_initial': 2000,
              'deja_rembourse': 500,
              'remboursable': 1500,
              'possible': true,
            },
          }),
        ),
      );

      final e = await service.eligibilite('t', 'l1');
      expect(e.remboursable, 1500);
      expect(e.dejaRembourse, 500);
      expect(e.possible, isTrue);
      expect(e.demandeEnCours, isNull);
    },
  );

  test('l’annulation vise la bonne route', () async {
    late http.Request req;
    final service = RemboursementService(
      client: MockClient((r) async {
        req = r;
        return json(200, {'data': demande(statut: 'annule')});
      }),
    );

    final r = await service.annuler('t', 'r1');
    expect(req.method, 'POST');
    expect(req.url.path, endsWith('/api/remboursements/r1/annuler'));
    expect(r.statut, StatutRemboursement.annule);
  });

  group('Modèle', () {
    test('aucun statut connu ne s’affiche brut', () {
      for (final s in [
        'demande',
        'en_verification',
        'approuve',
        'en_traitement',
        'effectue',
        'refuse',
        'echec',
        'annule',
      ]) {
        expect(StatutRemboursement.libelle(s), isNot(s), reason: s);
        expect(StatutRemboursement.explication(s), isNotEmpty, reason: s);
      }
    });

    test('seule une demande non examinée se retire', () {
      expect(RemboursementModel.fromJson(demande()).annulable, isTrue);
      for (final s in [
        'en_verification',
        'approuve',
        'en_traitement',
        'echec',
      ]) {
        expect(
          RemboursementModel.fromJson(demande(statut: s)).annulable,
          isFalse,
          reason: s,
        );
      }
    });

    test('une action qui ne renvoie pas le titre ne l’efface pas', () {
      final avant = RemboursementModel.fromJson(demande());
      final reponse = RemboursementModel.fromJson(
        {...demande(statut: 'annule')}..remove('titre_livre'),
      );
      expect(avant.remplacePar(reponse).titreLivre, 'Le Chant des Lagunes');
      expect(avant.remplacePar(reponse).statut, 'annule');
    });
  });
}
