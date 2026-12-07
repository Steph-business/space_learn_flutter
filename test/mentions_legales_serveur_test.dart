import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/textes_legaux_service.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/mentions_legales_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/terms_of_use_page.dart';

/// LES MENTIONS LÉGALES DE L'APPLICATION VIENNENT DU SERVEUR, COMME CELLES DU SITE.
///
/// ═════════════════════════════════════════════════════════════════════════════
/// LE DÉFAUT QUE CE TEST GARDE. La page « Mentions légales » de l'application
/// portait ses six informations d'éditeur écrites en dur, en champs « À
/// compléter ». Le site, lui, les lit sur le serveur, où l'administration les
/// saisit. On aurait donc rempli la raison sociale une fois — et le site l'aurait
/// affichée, tandis que l'application serait restée sur « [À compléter] » jusqu'à
/// une nouvelle publication en boutique.
///
/// Trois choses à tenir :
///   1. une valeur saisie sur le serveur s'affiche, à la place du marqueur ;
///   2. une valeur ABSENTE, ou un serveur muet, laisse le marqueur visible —
///      jamais « Raison sociale : » suivi de rien, qui se lit comme terminé ;
///   3. la page ne casse jamais, quoi que fasse le réseau.
/// ═════════════════════════════════════════════════════════════════════════════
void main() {
  String reponse(Map<String, dynamic> textes) => jsonEncode({
    'success': true,
    'data': {'textes': textes},
  });

  TextesLegauxService service(http.Response Function(http.Request) f) =>
      TextesLegauxService(client: MockClient((r) async => f(r)));

  group('Lecture des textes légaux', () {
    test('rend les valeurs du serveur, accents compris', () async {
      final s = service(
        (_) => http.Response.bytes(
          utf8.encode(
            reponse({
              'legal_raison_sociale': 'SYNERGY NETWORK TECH LLC',
              'legal_siege_social': 'Sheridan, Wyoming — États-Unis',
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );

      final textes = await s.lire();
      expect(textes['legal_raison_sociale'], 'SYNERGY NETWORK TECH LLC');
      expect(textes['legal_siege_social'], 'Sheridan, Wyoming — États-Unis');
    });

    test(
      'écarte une valeur vide ou blanche : le marqueur doit rester',
      () async {
        final s = service(
          (_) => http.Response(
            reponse({'legal_hebergeur': '   ', 'legal_forme_juridique': ''}),
            200,
          ),
        );
        expect(await s.lire(), isEmpty);
      },
    );

    test('un échec rend une carte vide, jamais une erreur', () async {
      expect(await service((_) => http.Response('', 500)).lire(), isEmpty);
      expect(
        await service((_) => http.Response('pas du json', 200)).lire(),
        isEmpty,
      );
      expect(
        await service(
          (_) => http.Response('{"data":{"textes":[1,2]}}', 200),
        ).lire(),
        isEmpty,
      );

      final muet = TextesLegauxService(
        client: MockClient((_) async => throw Exception('réseau coupé')),
      );
      expect(await muet.lire(), isEmpty);
    });
  });

  group('Page « Mentions légales »', () {
    Future<void> afficher(
      WidgetTester tester,
      Future<Map<String, String>> Function() lire,
    ) async {
      // Haute, pour que la liste construise toutes ses sections.
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(home: MentionsLegalesPage(lire: lire)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('affiche les valeurs du serveur à la place des marqueurs', (
      tester,
    ) async {
      await afficher(
        tester,
        () async => {
          'legal_raison_sociale': 'SYNERGY NETWORK TECH LLC',
          'legal_forme_juridique': 'Limited Liability Company (LLC)',
          'legal_immatriculation': 'Wyoming — n° 2026-001959858',
          'legal_siege_social': '30 N Gould St, Ste R, Sheridan, WY 82801',
          'legal_directeur_publication': 'Joseph Sonan, organisateur',
          'legal_hebergeur': 'Un hébergeur — une adresse',
        },
      );

      expect(
        find.textContaining('Raison sociale : SYNERGY NETWORK TECH LLC'),
        findsOneWidget,
      );
      expect(find.textContaining('Limited Liability Company'), findsOneWidget);
      expect(find.textContaining('2026-001959858'), findsOneWidget);
      expect(find.textContaining('Sheridan'), findsOneWidget);
      expect(find.textContaining('Joseph Sonan'), findsOneWidget);
      expect(find.textContaining('Un hébergeur'), findsOneWidget);

      // Tout est renseigné : aucun marqueur ne doit rester.
      expect(find.textContaining('À compléter'), findsNothing);
    });

    testWidgets(
      'une valeur absente prend celle de l\'éditeur, sans marqueur',
      (tester) async {
        await afficher(
          tester,
          () async => {'legal_hebergeur': 'Un autre hébergeur'},
        );

        // Saisie sur le serveur : elle remplace la valeur par défaut.
        expect(find.textContaining('Un autre hébergeur'), findsOneWidget);
        expect(find.textContaining('Contabo'), findsNothing);
        // Absentes du serveur : les valeurs de l'éditeur.
        expect(
          find.textContaining('Raison sociale : SYNERGY NETWORK TECH LLC'),
          findsOneWidget,
        );
        expect(find.textContaining("N'dah Stéphane"), findsOneWidget);
        expect(find.textContaining('À compléter'), findsNothing);
      },
    );

    testWidgets('un serveur muet affiche les valeurs de l\'éditeur, sans casser', (
      tester,
    ) async {
      await afficher(tester, () async => throw Exception('réseau coupé'));

      expect(tester.takeException(), isNull);
      expect(find.textContaining('À compléter'), findsNothing);
      expect(find.textContaining('SYNERGY NETWORK TECH LLC'), findsOneWidget);
      expect(find.textContaining('Contabo GmbH'), findsOneWidget);
      expect(find.textContaining('Mentions légales'), findsWidgets);
    });

    testWidgets(
      'nomme l\'équipe de Synergy Network, quoi que dise le serveur',
      (tester) async {
        await afficher(tester, () async => <String, String>{});

        expect(
          find.textContaining("développée par l'équipe de Synergy Network"),
          findsOneWidget,
        );
      },
    );
  });

  group('Conditions d\'utilisation, article 12', () {
    Future<void> afficher(
      WidgetTester tester,
      Future<Map<String, String>> Function() lire,
    ) async {
      tester.view.physicalSize = const Size(800, 12000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MaterialApp(home: TermsOfUsePage(lire: lire)));
      await tester.pumpAndSettle();
    }

    testWidgets('affiche la juridiction saisie sur le serveur', (tester) async {
      await afficher(
        tester,
        () async => {
          'legal_droit_applicable':
              'la juridiction compétente du lieu de résidence de l’utilisateur',
        },
      );

      expect(
        find.textContaining('juridiction compétente du lieu de résidence'),
        findsOneWidget,
      );
      expect(find.textContaining('[À compléter'), findsNothing);
    });

    testWidgets('sans valeur, la clause de l\'éditeur s\'affiche', (
      tester,
    ) async {
      await afficher(tester, () async => <String, String>{});

      expect(
        find.textContaining('lieu où la société est établie'),
        findsOneWidget,
      );
      expect(find.textContaining('À compléter'), findsNothing);
    });

    testWidgets('aucun encart « Décision à valider » dans les conditions', (
      tester,
    ) async {
      await afficher(tester, () async => <String, String>{});

      expect(
        find.textContaining('Décision à valider', findRichText: true),
        findsNothing,
      );
    });
  });
}
