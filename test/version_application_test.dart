import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/version_service.dart';

/// LE PILOTAGE DES VERSIONS, VU DE L'APPLICATION.
///
/// ─────────────────────────────────────────────────────────────────────────────
/// LA RÈGLE QUE CE FICHIER PROTÈGE : TOUT ÉCHEC REND « À JOUR ».
///
/// Serveur injoignable, réponse illisible, route pas encore déployée, pas de
/// réseau : l'application continue comme avant. Bloquer sur un échec rendrait
/// l'application inutilisable HORS CONNEXION — et elle sert précisément à lire
/// hors connexion. Quelqu'un dans un car, sans réseau, avec un ouvrage
/// téléchargé, ne doit pas se retrouver devant « mettez à jour ».
///
/// C'est le pendant mobile des garde-fous du serveur : le pire qui puisse
/// arriver d'une panne est que le dispositif ne serve à rien.
/// ─────────────────────────────────────────────────────────────────────────────
void main() {
  // LA VERSION EST INJECTÉE, et il le faut : `APP_VERSION` n'est pas passé à
  // un `flutter test` nu, donc la constante du service y est vide — et l'appel
  // se court-circuite avant d'atteindre le serveur. Sans cette couture, deux
  // des tests ci-dessous passaient « à jour » sans jamais l'interroger.
  ({VersionService service, List<http.BaseRequest> appels}) serveur(
    Future<http.Response> Function(http.Request requete) repondre, {
    String version = '1.0.0',
  }) {
    final appels = <http.BaseRequest>[];
    final client = MockClient((requete) async {
      appels.add(requete);
      return repondre(requete);
    });
    return (
      service: VersionService(client: client, version: version),
      appels: appels,
    );
  }

  http.Response ok(Map<String, dynamic> data) => http.Response(
    jsonEncode({'message': '', 'data': data}),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  group('Tout échec rend « à jour »', () {
    test('un serveur en panne ne bloque pas', () async {
      final s = serveur((_) async => http.Response('erreur', 500));
      final etat = await s.service.etat();

      expect(etat.tropAncienne, isFalse);
      expect(etat.verdict, VerdictVersion.aJour);
    });

    test('un réseau coupé ne bloque pas', () async {
      final s = serveur((_) async => throw Exception('réseau coupé'));
      expect((await s.service.etat()).tropAncienne, isFalse);
    });

    test('une route absente ne bloque pas', () async {
      // L'état exact de la production tant que le serveur n'est pas redéployé.
      final s = serveur((_) async => http.Response('not found', 404));
      expect((await s.service.etat()).tropAncienne, isFalse);
    });

    test('une réponse illisible ne bloque pas', () async {
      final s = serveur((_) async => http.Response('pas du json', 200));
      expect((await s.service.etat()).tropAncienne, isFalse);
    });

    test('une réponse sans data ne bloque pas', () async {
      final s = serveur(
        (_) async => http.Response(
          jsonEncode({'message': 'rien'}),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      expect((await s.service.etat()).tropAncienne, isFalse);
    });

    test('un verdict inconnu ne bloque pas', () async {
      // Un serveur plus récent pourrait en inventer un quatrième. Le seul
      // verdict qui bloque est nommé explicitement : tout le reste passe.
      final s = serveur((_) async => ok({'verdict': 'verdict_futur'}));
      expect((await s.service.etat()).tropAncienne, isFalse);
    });
  });

  group('Le verdict du serveur est suivi', () {
    test('« trop ancienne » bloque, avec sa phrase et sa boutique', () async {
      final s = serveur(
        (_) async => ok({
          'verdict': 'trop_ancienne',
          'message': "Cette version n'est plus prise en charge.",
          'boutique': 'https://play.google.com/store/apps/details?id=x',
          'version_minimale': '1.4.3',
        }),
      );

      final etat = await s.service.etat();
      expect(etat.tropAncienne, isTrue);
      // LA PHRASE VIENT DU SERVEUR : un correctif de formulation ne doit pas
      // exiger une nouvelle publication sur la boutique.
      expect(etat.message, contains('plus prise en charge'));
      // SANS LA BOUTIQUE, l'écran laisse la personne chercher elle-même.
      expect(etat.boutique, isNotEmpty);
      expect(etat.versionMinimale, '1.4.3');
    });

    test('« conseillée » n\'est pas un blocage', () async {
      final s = serveur(
        (_) async => ok({
          'verdict': 'conseillee',
          'message': 'Une nouvelle version est disponible.',
        }),
      );

      final etat = await s.service.etat();
      expect(etat.miseAJourConseillee, isTrue);
      expect(etat.tropAncienne, isFalse);
    });

    test('« à jour » ne dit rien', () async {
      final s = serveur((_) async => ok({'verdict': 'a_jour'}));
      final etat = await s.service.etat();
      expect(etat.tropAncienne, isFalse);
      expect(etat.miseAJourConseillee, isFalse);
    });
  });

  group("L'appel", () {
    test('ne part pas quand la version est inconnue', () async {
      // Le cas d'un build fait sans le script : la constante est vide. Il n'y
      // a rien à demander — le serveur rendrait « à jour » de toute façon, et
      // l'appel serait du trafic pour rien. Et SURTOUT : une version inconnue
      // ne doit jamais aboutir à un blocage.
      final s = serveur(
        (_) async => ok({'verdict': 'trop_ancienne'}),
        version: '',
      );

      final etat = await s.service.etat();

      expect(
        s.appels,
        isEmpty,
        reason: 'un appel part alors que la version installée est inconnue',
      );
      expect(
        etat.tropAncienne,
        isFalse,
        reason: 'une version inconnue ne doit jamais aboutir à un blocage',
      );
    });

    test('porte la plateforme, et jamais de jeton', () async {
      // La route est PUBLIQUE par nécessité : l'application l'interroge au
      // démarrage, avant toute connexion. Une version périmée peut ne plus
      // savoir obtenir un jeton — si la route d'authentification a changé de
      // forme, ce qui est l'une des raisons de relever un minimum.
      final s = serveur((_) async => ok({'verdict': 'a_jour'}));
      await s.service.etat();

      final appel = s.appels.single;
      expect(appel.url.queryParameters['plateforme'], isNotEmpty);
      expect(appel.url.queryParameters['version'], '1.0.0');
      expect(
        appel.headers.containsKey('Authorization'),
        isFalse,
        reason: "la route est publique : une version périmée peut ne plus "
            "savoir obtenir un jeton",
      );

      expect(VersionService.plateforme, isNotEmpty);
      expect(
        ['android', 'ios', 'web'],
        contains(VersionService.plateforme),
        reason: 'la plateforme envoyée doit être une de celles que le serveur '
            'sait lire',
      );
    });
  });

  group("L'état par défaut", () {
    test('ne bloque rien et ne dit rien', () {
      const etat = EtatDeLApplication.aJour;
      expect(etat.tropAncienne, isFalse);
      expect(etat.miseAJourConseillee, isFalse);
      expect(etat.message, isEmpty);
      expect(etat.boutique, isEmpty);
    });

    test('les trois verdicts ont des valeurs distinctes', () {
      final valeurs = {
        VerdictVersion.aJour,
        VerdictVersion.conseillee,
        VerdictVersion.tropAncienne,
      };
      expect(valeurs.length, 3);
      // Les noms doivent correspondre EXACTEMENT à ceux du serveur
      // (modules/version/regles.go) : une faute ici rendrait le blocage
      // invisible.
      expect(VerdictVersion.aJour, 'a_jour');
      expect(VerdictVersion.conseillee, 'conseillee');
      expect(VerdictVersion.tropAncienne, 'trop_ancienne');
    });
  });
}
