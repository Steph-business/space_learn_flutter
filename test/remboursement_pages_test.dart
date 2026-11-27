// Les deux écrans des remboursements, sans réseau.
//
// CE QUI EST TENU ICI :
// - une demande ne part qu'une fois, même sur un double appui ;
// - un montant partiel ne dépasse jamais ce que le serveur dit remboursable ;
// - chaque cas où l'on ne peut rien demander est DIT, avec sa raison — une
//   demande déjà ouverte, un livre jamais acheté, une coupure, une session
//   morte — au lieu d'une page vide ou d'un message technique ;
// - la liste montre le motif d'un refus, et ne propose de retirer qu'une
//   demande que personne n'a encore examinée.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:space_learn_flutter/core/space_learn/data/dataServices/remboursementService.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/remboursements/demander_remboursement_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/remboursements/mes_remboursements_page.dart';
import 'package:space_learn_flutter/core/themes/app_theme.dart';

Map<String, dynamic> _demande({
  String id = 'r1',
  String statut = 'demande',
  String? commentaireAdmin,
}) => {
  'id': id,
  'paiement_id': 'p1',
  'livre_id': 'l1',
  'statut': statut,
  'montant_initial': 2000,
  'montant_demande': 2000,
  'montant_approuve': 0,
  'montant_rembourse': 0,
  'devise': 'XOF',
  'motif': 'Le fichier ne s’ouvre pas.',
  if (commentaireAdmin != null) 'commentaire_admin': commentaireAdmin,
  'demande_le': '2026-09-21T10:00:00Z',
  'titre_livre': 'Le Chant des Lagunes',
};

Map<String, dynamic> _eligibilite({
  bool possible = true,
  String? raison,
  Map<String, dynamic>? enCours,
}) => {
  'paiement_id': 'p1',
  'livre_id': 'l1',
  'titre_livre': 'Le Chant des Lagunes',
  'montant_initial': 2000,
  'deja_rembourse': 0,
  'remboursable': 2000,
  'possible': possible,
  if (raison != null) 'raison': raison,
  if (enCours != null) 'demande_en_cours': enCours,
};

http.Response _json(int code, Object corps) => http.Response(
  jsonEncode(corps),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

bool _estLaListe(http.Request r) =>
    r.method == 'GET' && r.url.path.endsWith('/api/remboursements');

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR', null));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'jeton-de-test'});
  });

  Future<void> rendre(WidgetTester tester, Widget ecran) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.clair, home: ecran));
    await tester.pumpAndSettle();
  }

  FilledButton bouton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton));

  group('Demander un remboursement', () {
    testWidgets('un motif trop court laisse le bouton inactif', (tester) async {
      final service = RemboursementService(
        client: MockClient((req) async => _json(200, {'data': _eligibilite()})),
      );
      await rendre(
        tester,
        DemanderRemboursementPage(livreId: 'l1', service: service),
      );

      expect(find.text('Le Chant des Lagunes'), findsOneWidget);
      expect(bouton(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Illisible');
      await tester.pump();
      expect(bouton(tester).onPressed, isNull, reason: '9 caractères');

      await tester.enterText(find.byType(TextField), 'Illisible.');
      await tester.pump();
      expect(bouton(tester).onPressed, isNotNull, reason: '10 caractères');
    });

    testWidgets('un double appui n’envoie qu’une demande', (tester) async {
      final envois = <http.Request>[];
      final reponse = Completer<http.Response>();
      final service = RemboursementService(
        client: MockClient((req) async {
          if (req.url.path.endsWith('/eligibilite')) {
            return _json(200, {'data': _eligibilite()});
          }
          if (req.method == 'POST') {
            envois.add(req);
            return reponse.future;
          }
          if (_estLaListe(req)) {
            return _json(200, {
              'data': {
                'remboursements': [_demande()],
                'a_une_suite': false,
              },
            });
          }
          return http.Response('', 404);
        }),
      );
      await rendre(
        tester,
        DemanderRemboursementPage(livreId: 'l1', service: service),
      );

      await tester.enterText(
        find.byType(TextField),
        'Le fichier ne s’ouvre pas du tout.',
      );
      await tester.pump();

      // Deux appuis dans la même image : le second arrive avant que le bouton
      // ne soit redessiné inactif. C'est le verrou de l'état qui doit tenir.
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pump();
      expect(find.text('Envoi…'), findsOneWidget);

      reponse.complete(_json(201, {'data': _demande()}));
      await tester.pumpAndSettle();

      expect(envois, hasLength(1));
      final corps = jsonDecode(envois.single.body) as Map<String, dynamic>;
      expect(
        corps.keys.toSet(),
        {'livre_id', 'motif'},
        reason: 'sans montant choisi, on demande tout ce qui est remboursable',
      );
      // Et l'on arrive sur le suivi de la demande.
      expect(find.text('Mes remboursements'), findsOneWidget);
      expect(find.text('Demande envoyée'), findsOneWidget);
    });

    testWidgets('un montant partiel ne dépasse pas ce qui est remboursable', (
      tester,
    ) async {
      final envois = <Map<String, dynamic>>[];
      final service = RemboursementService(
        client: MockClient((req) async {
          if (req.url.path.endsWith('/eligibilite')) {
            return _json(200, {'data': _eligibilite()});
          }
          if (req.method == 'POST') {
            envois.add(jsonDecode(req.body) as Map<String, dynamic>);
            return _json(201, {'data': _demande()});
          }
          return _json(200, {
            'data': {'remboursements': <Object>[], 'a_une_suite': false},
          });
        }),
      );
      await rendre(
        tester,
        DemanderRemboursementPage(livreId: 'l1', service: service),
      );

      await tester.enterText(
        find.byType(TextField),
        'Deux chapitres manquent au fichier.',
      );
      await tester.tap(find.text('Une partie seulement'));
      await tester.pump();

      final montant = find.widgetWithText(TextField, 'Montant en FCFA');
      await tester.enterText(montant, '5000');
      await tester.pump();
      expect(find.text('Montant hors limites.'), findsOneWidget);
      expect(bouton(tester).onPressed, isNull);

      await tester.enterText(montant, '500');
      await tester.pump();
      expect(find.text('Montant hors limites.'), findsNothing);

      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(envois.single['montant'], 500);
    });

    testWidgets('une demande déjà ouverte se montre, sans formulaire', (
      tester,
    ) async {
      final service = RemboursementService(
        client: MockClient(
          (req) async => _json(200, {
            'data': _eligibilite(
              possible: false,
              raison: 'Une demande est déjà en cours pour cet achat.',
              enCours: _demande(statut: 'en_verification'),
            ),
          }),
        ),
      );
      await rendre(
        tester,
        DemanderRemboursementPage(livreId: 'l1', service: service),
      );

      expect(find.text('Une demande est déjà en cours'), findsOneWidget);
      expect(find.textContaining("En cours d'examen"), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Suivre cette demande'), findsOneWidget);
    });

    testWidgets('un achat non remboursable dit pourquoi', (tester) async {
      final service = RemboursementService(
        client: MockClient(
          (req) async => _json(200, {
            'data': _eligibilite(
              possible: false,
              raison: 'Cet achat a déjà été entièrement remboursé.',
            ),
          }),
        ),
      );
      await rendre(
        tester,
        DemanderRemboursementPage(livreId: 'l1', service: service),
      );

      expect(find.text('Demande impossible pour cet achat'), findsOneWidget);
      expect(
        find.text('Cet achat a déjà été entièrement remboursé.'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('un livre jamais acheté : une phrase claire', (tester) async {
      // Le corps tel que le module l'écrit (utils.ErrorResponse : la phrase
      // voyage sous « message »).
      final service = RemboursementService(
        client: MockClient(
          (req) async => _json(404, {
            'success': false,
            'message': "aucun achat correspondant n'a été trouvé",
          }),
        ),
      );
      await rendre(
        tester,
        DemanderRemboursementPage(livreId: 'l1', service: service),
      );

      expect(find.text('Aucun achat trouvé pour ce livre'), findsOneWidget);
      expect(find.textContaining('correspondant'), findsNothing);
    });

    testWidgets(
      'un serveur pas encore mis à jour ne fait pas croire à un achat absent',
      (tester) async {
        // Gin, devant une route qu'il ne connaît pas : du texte brut, pas de
        // JSON. Le lecteur a bien acheté le livre ; c'est le service qui
        // manque.
        final service = RemboursementService(
          client: MockClient(
            (req) async => http.Response(
              '404 page not found',
              404,
              headers: {'content-type': 'text/plain'},
            ),
          ),
        );
        await rendre(
          tester,
          DemanderRemboursementPage(livreId: 'l1', service: service),
        );

        expect(find.text('Aucun achat trouvé pour ce livre'), findsNothing);
        expect(find.textContaining('pas encore disponibles'), findsOneWidget);
        expect(find.textContaining('page not found'), findsNothing);
      },
    );

    testWidgets('hors ligne : l’écran le dit, et réessaie à la demande', (
      tester,
    ) async {
      var appels = 0;
      final service = RemboursementService(
        client: MockClient((req) async {
          appels++;
          if (appels == 1) {
            throw http.ClientException('Failed host lookup: api.example');
          }
          return _json(200, {'data': _eligibilite()});
        }),
      );
      await rendre(
        tester,
        DemanderRemboursementPage(livreId: 'l1', service: service),
      );

      expect(find.text('Vous êtes hors ligne'), findsOneWidget);
      expect(
        find.textContaining('host lookup'),
        findsNothing,
        reason: 'le texte technique ne s’affiche jamais',
      );

      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Le Chant des Lagunes'), findsOneWidget);
      expect(appels, 2);
    });

    testWidgets('session morte : « Se reconnecter », jamais « Réessayer »', (
      tester,
    ) async {
      final service = RemboursementService(
        client: MockClient(
          (req) async => _json(401, {'error': 'Invalid token'}),
        ),
      );
      await rendre(
        tester,
        DemanderRemboursementPage(livreId: 'l1', service: service),
      );

      expect(find.text('Session expirée'), findsOneWidget);
      expect(find.text('Se reconnecter'), findsOneWidget);
      expect(find.text('Réessayer'), findsNothing);
    });
  });

  group('Mes remboursements', () {
    testWidgets('sans demande : un état vide qui explique quoi faire', (
      tester,
    ) async {
      final service = RemboursementService(
        client: MockClient(
          (req) async => _json(200, {
            'data': {'remboursements': <Object>[], 'a_une_suite': false},
          }),
        ),
      );
      await rendre(tester, MesRemboursementsPage(service: service));

      expect(find.text('Aucune demande de remboursement'), findsOneWidget);
    });

    testWidgets('un refus montre son motif ; seul le non-examiné se retire', (
      tester,
    ) async {
      final service = RemboursementService(
        client: MockClient(
          (req) async => _json(200, {
            'data': {
              'remboursements': [
                _demande(id: 'r1'),
                _demande(
                  id: 'r2',
                  statut: 'refuse',
                  commentaireAdmin: 'Le livre a été lu en entier.',
                ),
                _demande(id: 'r3', statut: 'en_verification'),
              ],
              'a_une_suite': false,
            },
          }),
        ),
      );
      await rendre(tester, MesRemboursementsPage(service: service));

      expect(find.text('Demande envoyée'), findsOneWidget);
      expect(find.text('Refusé'), findsOneWidget);
      expect(find.text("En cours d'examen"), findsOneWidget);
      expect(
        find.text('Motif du refus : Le livre a été lu en entier.'),
        findsOneWidget,
      );
      expect(
        find.text('Retirer ma demande'),
        findsOneWidget,
        reason: 'seule la demande encore non examinée peut être retirée',
      );
    });

    testWidgets('retirer une demande passe par une confirmation', (
      tester,
    ) async {
      final appels = <String>[];
      final service = RemboursementService(
        client: MockClient((req) async {
          appels.add('${req.method} ${req.url.path}');
          if (req.method == 'POST') {
            return _json(200, {'data': _demande(statut: 'annule')});
          }
          return _json(200, {
            'data': {
              'remboursements': [_demande()],
              'a_une_suite': false,
            },
          });
        }),
      );
      await rendre(tester, MesRemboursementsPage(service: service));

      await tester.tap(find.text('Retirer ma demande'));
      await tester.pumpAndSettle();
      expect(find.text('Retirer cette demande ?'), findsOneWidget);

      // « Garder » : rien ne part.
      await tester.tap(find.text('Garder'));
      await tester.pumpAndSettle();
      expect(appels.where((a) => a.startsWith('POST')), isEmpty);

      await tester.tap(find.text('Retirer ma demande'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retirer'));
      await tester.pumpAndSettle();

      expect(
        appels.where((a) => a.startsWith('POST')).single,
        endsWith('/api/remboursements/r1/annuler'),
      );
      expect(find.text('Demande retirée'), findsOneWidget);
      expect(find.text('Retirer ma demande'), findsNothing);
    });
  });
}
