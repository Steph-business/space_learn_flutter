// Les textes légaux de l'application.
//
// CE QUI EST TENU ICI :
// - chaque page s'ouvre sans débordement, sur un téléphone étroit ;
// - les informations d'entreprise manquantes RESTENT VISIBLES comme telles —
//   personne ne doit pouvoir publier une version où elles auraient l'air
//   définitives, ni les voir disparaître sans les avoir remplies ;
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

  testWidgets('les mentions légales montrent ce qui reste à compléter', (
    tester,
  ) async {
    await rendre(tester, const MentionsLegalesPage(), hauteur: 3000);
    // Raison sociale, forme juridique, immatriculation, siège, directeur de
    // la publication, hébergeur : six champs que personne n'a fournis.
    expect(
      find.textContaining('[À compléter :', findRichText: true),
      findsNWidgets(6),
    );
  });

  testWidgets('les règles non arrêtées sont signalées, pas inventées', (
    tester,
  ) async {
    // Un écran assez haut pour que la liste construise toute la page : elle
    // ne bâtit que ce qui est visible, et l'on compterait trop peu.
    await rendre(tester, const RefundPolicyPage(), hauteur: 9000);
    final encarts = find.textContaining(
      "Décision à valider par l'équipe Space Learn",
      findRichText: true,
    );
    // Conditions d'acceptation, sort du livre, part de l'auteur, délais,
    // droit de rétractation.
    expect(encarts, findsNWidgets(5));
  });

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
