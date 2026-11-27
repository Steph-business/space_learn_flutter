// Le lien « Un problème avec cet achat ? » de la fiche d'un livre.
//
// Il ne doit apparaître que là où une demande a un sens : un livre PAYANT,
// possédé, et regardé par un lecteur — jamais sur un livre gratuit, jamais
// sur la fiche que l'auteur ouvre depuis ses publications. Celle-ci arrive
// avec `isOwned: true` ; seul `peutAcheter: false` la distingue tout de suite,
// avant qu'aucun appel au serveur n'ait dit qui regarde.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:space_learn_flutter/core/space_learn/data/model/book_model.dart';
import 'package:space_learn_flutter/core/space_learn/pages/widgets/details/book_detail_page.dart';
import 'package:space_learn_flutter/core/themes/app_theme.dart';

void main() {
  setUp(() {
    // Sans session : la fiche ne fait aucun appel authentifié, et la
    // possession reste celle qu'on lui passe.
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  BookModel livre({required int prix}) => BookModel.fromJson({
    'id': 'b1',
    'titre': 'Le Chant des Lagunes',
    'prix': prix,
  });

  Future<void> rendre(WidgetTester tester, BookDetailPage page) async {
    // Assez haut pour que toute la fiche soit construite d'un coup.
    tester.view.physicalSize = const Size(390, 8000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.clair, home: page));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  final lien = find.textContaining('Un problème avec cet achat');

  testWidgets('livre payé, ouvert depuis la bibliothèque : le lien est là', (
    tester,
  ) async {
    await rendre(
      tester,
      BookDetailPage(book: livre(prix: 2500), isOwned: true),
    );
    expect(lien, findsOneWidget);
  });

  testWidgets('le même livre, ouvert par son auteur : aucun lien', (
    tester,
  ) async {
    await rendre(
      tester,
      BookDetailPage(
        book: livre(prix: 2500),
        isOwned: true,
        peutAcheter: false,
      ),
    );
    expect(lien, findsNothing);
  });

  testWidgets('livre gratuit : aucun lien', (tester) async {
    await rendre(tester, BookDetailPage(book: livre(prix: 0), isOwned: true));
    expect(lien, findsNothing);
  });

  testWidgets('livre non possédé : aucun lien', (tester) async {
    await rendre(tester, BookDetailPage(book: livre(prix: 2500)));
    expect(lien, findsNothing);
  });
}
