// Les textes légaux de l'application.
//
// CE QUI EST TENU ICI :
// - chaque page s'ouvre sans débordement, sur un téléphone étroit ;
// - aucune page n'affiche de marqueur « À compléter » : les informations de
//   l'éditeur s'affichent même sans réponse du serveur ;
// - les renvois entre pages mènent quelque part.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/mentions_legales_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/privacy_policy_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/refund_policy_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/terms_of_use_page.dart';
import 'package:space_learn_flutter/core/themes/app_theme.dart';

void main() {
  Future<void> rendre(
    WidgetTester tester,
    Widget page, {
    double hauteur = 780,
  }) async {
    tester.view.physicalSize = Size(360, hauteur);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.clair, home: page));
    await tester.pumpAndSettle();
  }

  /// Amène le texte à l'écran, en échouant s'il n'existe pas.
  ///
  /// `scrollUntilVisible` s'arrête dès que le widget est CONSTRUIT — la liste
  /// en bâtit un peu au-delà du bord, et l'appui tomberait hors de l'écran.
  /// `ensureVisible` le fait réellement entrer dans la vue.
  Future<void> allerA(WidgetTester tester, Finder cible) async {
    await tester.scrollUntilVisible(
      cible,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
  }

  final pages = <String, Widget>{
    'Conditions générales d\'utilisation': const TermsOfUsePage(),
    'Politique de confidentialité': const PrivacyPolicyPage(),
    'Politique de remboursement': const RefundPolicyPage(),
    'Mentions légales': const MentionsLegalesPage(),
  };

  for (final MapEntry(key: titre, value: page) in pages.entries) {
    testWidgets('« $titre » s’ouvre, datée du même jour que le site', (
      tester,
    ) async {
      await rendre(tester, page);
      expect(find.text(titre), findsWidgets);
      expect(
        find.textContaining('Dernière mise à jour : 21 septembre 2026'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('les mentions légales n\'affichent aucun « À compléter »', (
    tester,
  ) async {
    await rendre(tester, const MentionsLegalesPage(), hauteur: 3000);
    expect(
      find.textContaining('À compléter', findRichText: true),
      findsNothing,
    );
    expect(find.textContaining('SYNERGY NETWORK TECH LLC'), findsOneWidget);
  });

  // LES ENCARTS « DÉCISION À VALIDER » SONT RETIRÉS POUR LA PUBLICATION, à la
  // demande de l'équipe. Les règles ne sont pas arrêtées pour autant : le jour
  // où elles le seront, ou si l'on remet les encarts, ce test changera avec.
  for (final MapEntry(key: titre, value: page) in pages.entries) {
    testWidgets('« $titre » ne porte aucun encart « Décision à valider »', (
      tester,
    ) async {
      // Un écran assez haut pour que la liste construise toute la page : elle
      // ne bâtit que ce qui est visible.
      await rendre(tester, page, hauteur: 12000);
      expect(
        find.textContaining('Décision à valider', findRichText: true),
        findsNothing,
      );
    });
  }

  testWidgets('les conditions renvoient à la politique de remboursement', (
    tester,
  ) async {
    await rendre(tester, const TermsOfUsePage());
    final lien = find.text('Politique de remboursement');
    await allerA(tester, lien);
    await tester.tap(lien);
    await tester.pumpAndSettle();
    expect(find.byType(RefundPolicyPage), findsOneWidget);
  });
}
