import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/editorial_service.dart';

/// LE PARCOURS ÉDITORIAL ET LA VÉRIFICATION, VUS DU CLIENT.
///
/// Ce que ces tests tiennent :
///   - la règle « relecture obligatoire » est LUE sur la route des règles, et
///     son repli en cas d'échec est FAUX — le comportement d'avant ;
///   - la phrase affichée à l'auteur vient du SERVEUR, jamais du client ;
///   - aucune requête de ce service n'envoie de pièce d'identité ;
///   - le constat d'une vérification acceptée ne revient PAS à l'auteur.
void main() {
  ({EditorialService service, List<http.BaseRequest> appels}) serveur(
    Future<http.Response> Function(http.Request requete) repondre,
  ) {
    final appels = <http.BaseRequest>[];
    final client = MockClient((requete) async {
      appels.add(requete);
      return repondre(requete);
    });
    return (service: EditorialService(client: client), appels: appels);
  }

  http.Response ok(Map<String, dynamic> data, {String message = ''}) =>
      http.Response(
        jsonEncode({'message': message, 'data': data}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  group('La règle de relecture', () {
    test('est lue sur la route publique des règles', () async {
      final s = serveur((_) async => ok({'relecture_obligatoire': true}));

      expect(await s.service.relectureObligatoire(), isTrue);
      expect(s.appels.single.url.path, contains('/api/books/config/publication'));
    });

    test('vaut faux quand le serveur ne la connaît pas', () async {
      // Un serveur d'une version antérieure n'envoie pas ce champ. Le repli
      // doit être le comportement d'AVANT — publication directe permise — et
      // non l'inverse, qui priverait tous les auteurs de la mise en vente.
      final s = serveur((_) async => ok({'prix_minimum': 2000}));
      expect(await s.service.relectureObligatoire(), isFalse);
    });

    test('vaut faux quand la requête échoue', () async {
      final s = serveur((_) async => http.Response('nope', 500));
      expect(await s.service.relectureObligatoire(), isFalse);
    });

    test('vaut faux quand le réseau tombe', () async {
      final s = serveur((_) async => throw Exception('réseau coupé'));
      expect(await s.service.relectureObligatoire(), isFalse);
    });
  });

  group('Mes ouvrages', () {
    test('rend les dossiers par identifiant, avec la phrase du serveur', () async {
      final s = serveur(
        (_) async => ok({
          'dossiers': [
            {
              'livre_id': 'livre-1',
              'etat': 'corrections_demandees',
              'motif_courant': 'Le titre ne correspond pas au contenu.',
              'soumissions': 2,
            },
            {'livre_id': 'livre-2', 'etat': 'soumis', 'soumissions': 1},
          ],
          'phrases': {
            'corrections_demandees':
                'Des corrections vous sont demandées avant publication.',
            'soumis': "Votre ouvrage est dans la file de relecture.",
          },
        }),
      );

      final par = await s.service.mesDossiers('jeton');

      expect(par.keys, containsAll(['livre-1', 'livre-2']));
      expect(par['livre-1']!.attendUnGeste, isTrue);
      expect(par['livre-1']!.soumissions, 2);
      expect(par['livre-1']!.motifCourant, contains('ne correspond pas'));
      expect(par['livre-2']!.dejaEnRelecture, isTrue);
      expect(par['livre-2']!.attendUnGeste, isFalse);

      // LA PHRASE VIENT DU SERVEUR. L'écrire ici produirait deux textes à
      // tenir en phase, et le mobile finirait par promettre autre chose que
      // le site.
      expect(
        par['livre-1']!.phrase,
        'Des corrections vous sont demandées avant publication.',
      );
    });

    test('porte le jeton, et rien de plus', () async {
      final s = serveur((_) async => ok({'dossiers': []}));
      await s.service.mesDossiers('jeton-abc');

      final appel = s.appels.single;
      expect(appel.headers['Authorization'], 'Bearer jeton-abc');
      expect(appel.method, 'GET');
    });

    test('une liste absente ne casse rien', () async {
      // Un serveur qui n'a pas encore le parcours rend une réponse sans
      // `dossiers`. L'écran doit alors se comporter comme avant, pas tomber.
      final s = serveur((_) async => ok({}));
      expect(await s.service.mesDossiers('jeton'), isEmpty);
    });
  });

  group('Soumettre à relecture', () {
    test('rend la phrase du serveur, qui dit ce qu’il reste à faire', () async {
      final s = serveur(
        (_) async => ok(
          {'dossier': {'etat': 'soumis'}},
          message: "Votre ouvrage est dans la file de relecture. "
              "Vous n'avez rien à faire.",
        ),
      );

      final phrase = await s.service.soumettre('livre-1', 'jeton');

      expect(phrase, contains("rien à faire"));
      expect(s.appels.single.method, 'POST');
      expect(s.appels.single.url.path, endsWith('/soumettre'));
    });

    test('remonte la phrase du serveur quand il refuse', () async {
      // Le serveur refuse avec une phrase utilisable — « cette opération n'est
      // pas possible dans l'état actuel de l'ouvrage ». La jeter pour un
      // message générique laisserait l'auteur devant un échec sans cause.
      final s = serveur(
        (_) async => http.Response(
          jsonEncode({
            'message':
                "cette opération n'est pas possible dans l'état actuel de l'ouvrage",
          }),
          409,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );

      await expectLater(
        s.service.soumettre('livre-1', 'jeton'),
        throwsA(
          predicate(
            (e) => '$e'.contains("pas possible dans l'état actuel"),
            'porte la phrase du serveur',
          ),
        ),
      );
    });
  });

  group('Ma vérification', () {
    test('aucune demande n’est pas une anomalie', () async {
      // C'est le cas de presque tous les auteurs. Le service doit rendre un
      // état vide et « peut demander », pas lever.
      final s = serveur(
        (_) async => ok({'demande': null, 'verifiee': false, 'peut_demander': true}),
      );

      final v = await s.service.maVerification('jeton');
      expect(v.verifiee, isFalse);
      expect(v.peutDemander, isTrue);
      expect(v.etat, isEmpty);
    });

    test('rend l’état, la phrase, et le motif d’un refus', () async {
      final s = serveur(
        (_) async => ok({
          'etat': 'refusee',
          'libelle': 'Vérification refusée',
          'phrase': "Votre demande n'a pas abouti.",
          'motif': 'Le nom du compte de retrait ne correspond pas.',
          'verifiee': false,
          'demandes': 1,
          'gestes': ['demandee'],
        }),
      );

      final v = await s.service.maVerification('jeton');
      expect(v.etat, 'refusee');
      expect(v.motif, contains('ne correspond pas'));
      expect(v.peutDemander, isTrue, reason: 'un refus n’est pas une exclusion');
    });

    test('AUCUNE PIÈCE N’EST ENVOYÉE : la demande part sans corps', () async {
      // C'est la décision centrale du dispositif. Un corps de requête
      // ouvrirait la porte à un champ de fichier, et la plateforme ne
      // conserve aucune pièce d'identité.
      final s = serveur(
        (_) async => ok({'etat': 'demandee', 'verifiee': false, 'demandes': 1}),
      );

      await s.service.demanderLaVerification('jeton');

      final appel = s.appels.single as http.Request;
      expect(appel.method, 'POST');
      expect(
        appel.body,
        isEmpty,
        reason: 'aucune pièce, aucun champ : le corps doit rester vide',
      );
      expect(appel.headers.containsKey('Content-Type'), isFalse);
    });

    test('le constat d’une vérification acceptée ne revient pas', () async {
      // Le serveur ne le rend pas — il porte des fragments de numéro de pièce.
      // Le client ne doit pas l'inventer à partir d'autre chose.
      final s = serveur(
        (_) async => ok({
          'etat': 'verifiee',
          'libelle': 'Identité vérifiée',
          'phrase': 'Votre identité est vérifiée.',
          'motif': '',
          'verifiee': true,
          'demandes': 1,
        }),
      );

      final v = await s.service.maVerification('jeton');
      expect(v.verifiee, isTrue);
      expect(v.motif, isEmpty);
    });
  });

  group('Les libellés', () {
    test('chaque état connu du serveur porte un libellé lisible', () async {
      // Les huit états du parcours. Un état sans libellé s'afficherait
      // « corrections_demandees » sur l'écran d'un auteur.
      const etats = [
        'brouillon',
        'soumis',
        'en_verification',
        'corrections_demandees',
        'approuve',
        'publie',
        'refuse',
        'retire',
      ];

      for (final etat in etats) {
        expect(
          DossierEditorial.libelles[etat],
          isNotNull,
          reason: 'l’état $etat n’a pas de libellé',
        );
        expect(DossierEditorial.libelles[etat], isNotEmpty);
      }
    });

    test('un état inconnu s’affiche tel quel plutôt que vide', () async {
      final d = DossierEditorial.fromJson({
        'livre_id': 'x',
        'etat': 'etat_futur',
      });
      expect(d.libelle, 'etat_futur');
    });
  });
}
