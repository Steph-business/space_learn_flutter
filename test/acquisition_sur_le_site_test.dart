// L'ACHAT A QUITTÉ L'APPLICATION : le paiement se fait sur le site.
//
// Ce que ce test tient, et qui a une conséquence commerciale autant que
// technique : la fiche d'un ouvrage qu'on ne possède pas ne doit plus ouvrir
// de parcours de paiement. Elle DIT où l'ouvrage s'obtient — l'adresse en
// toutes lettres, sans lien à toucher, parce qu'une application qui renvoie
// vers un paiement extérieur pour du contenu numérique se fait refuser par
// l'App Store (règle 3.1.1).
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:space_learn_flutter/core/space_learn/data/model/book_model.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/cinetpay_webview_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/widgets/details/book_detail_page.dart';
import 'package:space_learn_flutter/core/themes/app_theme.dart';
import 'package:space_learn_flutter/core/utils/acquisition.dart';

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

  testWidgets('un ouvrage payant renvoie au site, sans écran de paiement', (
    tester,
  ) async {
    await rendre(tester, BookDetailPage(book: livre(prix: 2500)));

    final bouton = find.text('Obtenir');
    expect(
      bouton,
      findsOneWidget,
      reason: 'le bouton « Acheter » a changé de sens',
    );

    await tester.tap(bouton);
    await tester.pumpAndSettle();

    // Ce que la fenêtre dit…
    expect(find.textContaining(adresseDuSite), findsOneWidget);
    expect(
      find.textContaining('bibliothèque'),
      findsWidgets,
      reason: 'elle doit dire la suite : le livre arrive ici tout seul',
    );

    // … et ce qu'elle ne fait pas.
    expect(
      find.byType(CinetpayWebViewPage),
      findsNothing,
      reason: 'aucun parcours de paiement ne doit s’ouvrir depuis le téléphone',
    );
  });

  testWidgets('un ouvrage gratuit ne passe pas par cette fenêtre', (
    tester,
  ) async {
    await rendre(tester, BookDetailPage(book: livre(prix: 0)));

    expect(
      find.text('Obtenir'),
      findsNothing,
      reason: 'un livre gratuit s’ouvre, il ne s’acquiert pas',
    );
    expect(find.textContaining(adresseDuSite), findsNothing);
  });
}
