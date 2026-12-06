import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:space_learn_flutter/core/space_learn/data/model/goalModel.dart';
import 'package:space_learn_flutter/core/space_learn/pages/widgets/lecteur/accueil/daily_goal_section.dart';

/// LA CARTE « LECTURE QUOTIDIENNE » NE DOIT JAMAIS DÉBORDER.
///
/// ═════════════════════════════════════════════════════════════════════════════
/// LE DÉFAUT, vu sur un téléphone réel : la bande jaune et noire de Flutter,
/// « OVERFLOWED BY 17 PIXELS », au bord droit de la carte, là où devait se
/// trouver la pastille du pourcentage.
///
/// La carte est une rangée de deux blocs : à gauche l'icône et deux lignes de
/// texte, à droite la pastille « 0% ». Le bloc de gauche n'était pas dans un
/// `Expanded` : sa colonne de texte prenait donc sa largeur NATURELLE — la
/// description « Lire au moins 15 minutes aujourd'hui » sur une seule ligne —
/// et ce qu'il restait pour la pastille n'était plus assez.
///
/// POURQUOI UN TEST ET NON UNE SIMPLE CORRECTION. Le défaut ne se voit que sur
/// un écran étroit ou avec un texte agrandi, c'est-à-dire pas sur l'écran du
/// développeur. Il est donc revenu — la description a changé de longueur à
/// plusieurs reprises, et chaque objectif en porte une différente. Le test les
/// essaie tous, à la largeur d'un petit téléphone et avec le texte agrandi.
///
/// Flutter signale un débordement par une exception de rendu : un test qui
/// termine sans exception en pompant la carte n'a donc rien à craindre.
/// ═════════════════════════════════════════════════════════════════════════════
void main() {
  /// Pompe la carte dans un cadre de [largeur] pixels logiques, avec le texte
  /// agrandi de [echelleDuTexte].
  Future<void> pomper(
    WidgetTester tester,
    GoalModel objectif, {
    required double largeur,
    double echelleDuTexte = 1.0,
  }) async {
    tester.view.physicalSize = Size(largeur, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(largeur, 800),
            textScaler: TextScaler.linear(echelleDuTexte),
          ),
          // `SingleChildScrollView`, COMME LA VRAIE PAGE.
          //
          // La carte vit dans le `SingleChildScrollView` de
          // accueil_lecteur_page.dart : une carte qui grandit d'une ligne
          // fait simplement défiler la page. La première version de ce test
          // la posait dans un `Scaffold` sans défilement, et le cas extrême —
          // un titre de soixante caractères dans 124 pixels de large, texte
          // agrandi — y débordait de 58 pixels EN BAS. Ce n'était pas un
          // défaut de la carte : c'était un harnais qui ne ressemblait pas à
          // l'usage, et il aurait fait croire à un défaut là où il n'y en a
          // pas.
          //
          // Ce que le test garde à l'œil est le débordement HORIZONTAL — celui
          // de la capture — que le défilement vertical ne masque pas : les 25
          // échecs constatés sur le code d'origine étaient tous « on the
          // right ».
          child: Scaffold(
            body: SingleChildScrollView(
              child: DailyGoalSection(goal: objectif),
            ),
          ),
        ),
      ),
    );
    // Laisse finir l'animation de la barre de progression : un débordement
    // peut n'apparaître qu'une fois la mise en page stabilisée.
    await tester.pump(const Duration(milliseconds: 900));
  }

  GoalModel objectif(String titre, String description, {int actuelle = 0}) {
    return GoalModel(
      id: 'essai',
      titre: titre,
      description: description,
      type: 'DAILY',
      valeurCible: 15,
      valeurActuelle: actuelle,
      estTermine: false,
    );
  }

  // Les descriptions réelles que produit `reading_time_storage.dart`, de la
  // plus courte à la plus longue. La dernière est celle qui a fait déborder
  // l'écran du lecteur.
  final cas = <String, GoalModel>{
    'la carte du lecteur, celle de la capture': objectif(
      'Lecture quotidienne',
      "Lire au moins 15 minutes aujourd'hui",
    ),
    'une série en cours': objectif(
      'Série de 5 jours',
      "Encore 2 jour(s) pour atteindre 7 jours d'affilée",
      actuelle: 5,
    ),
    'un objectif de livres': objectif(
      'Livres terminés',
      'Atteindre 25 livres — 12 déjà lu(s)',
      actuelle: 12,
    ),
    'un cas extrême, titre et description très longs': objectif(
      'Un titre d’objectif anormalement long pour une seule ligne',
      'Une description si longue qu’elle ne peut tenir sur une seule ligne, '
          'même sur un grand écran, et qui doit donc passer à la ligne',
      actuelle: 3,
    ),
  };

  for (final entree in cas.entries) {
    for (final largeur in [320.0, 360.0, 411.0]) {
      for (final echelle in [1.0, 1.3]) {
        testWidgets('${entree.key} — ${largeur.toInt()} px, texte ×$echelle', (
          tester,
        ) async {
          await pomper(
            tester,
            entree.value,
            largeur: largeur,
            echelleDuTexte: echelle,
          );

          // `takeException` rend l'exception de rendu s'il y en a une : un
          // débordement en est une. Il doit n'y en avoir aucune.
          expect(
            tester.takeException(),
            isNull,
            reason:
                'la carte déborde à ${largeur.toInt()} px, '
                'texte ×$echelle',
          );
        });
      }
    }
  }

  testWidgets('la pastille du pourcentage reste visible', (tester) async {
    // LE CONTRÔLE QUE LE TEST PRÉCÉDENT NE FAIT PAS. Une carte qui ne déborde
    // pas parce qu'elle a fait DISPARAÎTRE la pastille ne vaut rien : le
    // lecteur perdrait l'information qu'on voulait lui montrer.
    await pomper(
      tester,
      objectif(
        'Lecture quotidienne',
        "Lire au moins 15 minutes aujourd'hui",
        actuelle: 6,
      ),
      largeur: 320,
      echelleDuTexte: 1.3,
    );

    expect(
      find.text('40%'),
      findsOneWidget,
      reason: 'la pastille du pourcentage a disparu',
    );
    expect(find.text('Lecture quotidienne'), findsOneWidget);
    expect(
      find.text("Lire au moins 15 minutes aujourd'hui"),
      findsOneWidget,
      reason:
          'la description ne doit pas être tronquée : elle passe à la '
          'ligne, parce qu\'une consigne coupée en « Lire au moins 15 min… » '
          'ne dit plus la même chose',
    );
  });
}
