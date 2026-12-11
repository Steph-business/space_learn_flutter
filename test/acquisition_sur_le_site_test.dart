// L'APPLICATION NE VEND RIEN, ET NE RENVOIE VERS AUCUN PAIEMENT.
//
// Google Play refuse qu'une application vende du contenu numérique hors de
// sa facturation, ou y conduise — par un bouton, un lien, ou même une phrase
// qui donne l'adresse du site où payer. L'achat se fait sur le site ; sur le
// téléphone, on lit l'extrait, et l'ouvrage acheté apparaît de lui-même dans
// la bibliothèque (même compte).
//
// Ce test tient la fiche d'un livre payant : pas de prix, pas de bouton
// d'achat, pas d'adresse du site, pas d'écran de paiement — l'extrait reste.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:space_learn_flutter/core/space_learn/data/model/book_model.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/cinetpay_webview_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/widgets/details/book_detail_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/widgets/lecteur/boutique/livre_card.dart';
import 'package:space_learn_flutter/core/themes/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  BookModel livre({required int prix}) => BookModel.fromJson({
    'id': 'b1',
    'titre': 'Le Chant des Lagunes',
    'prix': prix,
  });

  Future<void> rendre(WidgetTester tester, BookDetailPage page) async {
    tester.view.physicalSize = const Size(390, 8000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.clair, home: page));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('un livre payant : ni prix, ni bouton d\'achat, ni adresse', (
    tester,
  ) async {
    await rendre(tester, BookDetailPage(book: livre(prix: 2500)));

    for (final interdit in ['Obtenir', 'Acheter', 'PRIX EBOOK']) {
      expect(find.textContaining(interdit), findsNothing, reason: interdit);
    }
    expect(find.textContaining('FCFA'), findsNothing);
    expect(find.textContaining('spacelearn.store'), findsNothing);
    expect(find.byType(CinetpayWebViewPage), findsNothing);
  });

  testWidgets('un livre gratuit s\'ouvre, sans bouton d\'achat', (
    tester,
  ) async {
    await rendre(tester, BookDetailPage(book: livre(prix: 0)));

    expect(find.text('Obtenir'), findsNothing);
    expect(find.textContaining('FCFA'), findsNothing);
  });

  test('le catalogue ne montre pas de prix', () {
    expect(LivreCard.formatPrix(0), 'Gratuit');
    expect(LivreCard.formatPrix(2500), 'Extrait gratuit');
  });

  test('le nom sous l\'icône est « Space Learn »', () {
    final manifeste = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifeste, contains('android:label="Space Learn"'));

    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, isNot(contains('space_learn_flutter')));
    expect(plist, isNot(contains('Space Learn Flutter')));
  });
}
