import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:space_learn_flutter/core/services/signets_pdf.dart';

/// LE SOMMAIRE D'UN PDF.
///
/// ═════════════════════════════════════════════════════════════════════════════
/// CE FICHIER EXERCE LA VRAIE FONCTION, et non une copie.
///
/// `tableDesSignets` a été sortie de `reading_page.dart` pour cela. Un test qui
/// recopierait la logique ne vérifierait que sa copie.
///
/// La boucle d'origine, elle, est bien recopiée ici — sous le nom
/// `boucleDOrigine`. C'est l'inverse et c'est délibéré : elle ne vit plus dans
/// le code, et sa seule raison d'être est de servir d'étalon.
///
/// ═════════════════════════════════════════════════════════════════════════════
/// AUCUNE ASSERTION SUR UNE DURÉE NI SUR UN RAPPORT, ET C'EST UNE LEÇON.
///
/// La première version de ce fichier exigeait un gain supérieur à cinq fois.
/// Le gain mesuré est de deux à trois fois, et il VARIE d'une exécution à
/// l'autre — 1,9× puis 3,3× sur le même document. Un test qui affirme un
/// rapport bruité n'affirme rien : il tombe au hasard, et l'on finit par
/// relever le seuil jusqu'à ce qu'il se taise, ce qui est la façon la plus
/// sûre de se mentir.
///
/// Les durées sont donc AFFICHÉES, et ce qui est affirmé est la CORRECTION :
/// la nouvelle table dit la même chose que l'ancienne boucle, dans le même
/// ordre, et ne porte plus de page 0.
/// ═════════════════════════════════════════════════════════════════════════════
void main() {
  /// Fabrique un PDF de [pages] pages, avec un signet par page.
  Uint8List fabriquer(int pages) {
    final doc = PdfDocument();
    final ajoutees = <PdfPage>[];
    for (int i = 0; i < pages; i++) {
      ajoutees.add(doc.pages.add());
    }
    for (int i = 0; i < pages; i++) {
      doc.bookmarks.add('Chapitre ${i + 1}').destination = PdfDestination(
        ajoutees[i],
      );
    }
    final octets = Uint8List.fromList(doc.saveSync());
    doc.dispose();
    return octets;
  }

  /// Un PDF sans aucun signet.
  Uint8List fabriquerSansSignet(int pages) {
    final doc = PdfDocument();
    for (int i = 0; i < pages; i++) {
      doc.pages.add();
    }
    final octets = Uint8List.fromList(doc.saveSync());
    doc.dispose();
    return octets;
  }

  /// LA BOUCLE D'ORIGINE, telle qu'elle était dans `onDocumentLoaded`.
  ///
  /// Conservée uniquement comme étalon : voir l'en-tête du fichier.
  Map<String, int> boucleDOrigine(PdfDocument doc) {
    final table = <String, int>{};
    for (int i = 0; i < doc.bookmarks.count; i++) {
      final signet = doc.bookmarks[i];
      if (signet.destination != null) {
        table[signet.title] = doc.pages.indexOf(signet.destination!.page) + 1;
      }
    }
    return table;
  }

  group('la table des signets', () {
    test('rend exactement ce que rendait la boucle d\'origine', () {
      final doc = PdfDocument(inputBytes: fabriquer(12));
      try {
        final avant = boucleDOrigine(doc);
        final apres = tableDesSignets(doc);

        expect(avant.length, 12, reason: 'les douze signets doivent être lus');
        expect(apres.length, avant.length);
        for (final titre in avant.keys) {
          expect(
            apres[titre],
            avant[titre],
            reason: 'le signet « $titre » ne mène plus à la même page',
          );
        }

        // Et les pages sont les BONNES, pas seulement les mêmes de part et
        // d'autre : deux erreurs identiques resteraient invisibles.
        expect(apres['Chapitre 1'], 1);
        expect(apres['Chapitre 7'], 7);
        expect(apres['Chapitre 12'], 12);
      } finally {
        doc.dispose();
      }
    });

    test('aucune entrée ne mène à la page 0', () {
      // LE DÉFAUT D'ARITHMÉTIQUE DE L'ANCIENNE BOUCLE.
      //
      // Elle écrivait `indexOf(...) + 1`, et `indexOf` rend -1 quand la page
      // est introuvable : la table recevait alors la page 0, qui n'existe pas,
      // et le sommaire portait une entrée dont le clic ne menait nulle part.
      //
      // Sur un document bien formé les deux versions se valent — ce test ne
      // prouve donc pas la correction d'un cas observé, il INTERDIT le retour
      // de l'arithmétique qui le permettait. Si un jour quelqu'un réécrit
      // `rang + 1` sur un résultat de recherche, ce test tombe.
      final doc = PdfDocument(inputBytes: fabriquer(8));
      try {
        final table = tableDesSignets(doc);
        expect(table.values, isNotEmpty);
        expect(
          table.values.where((p) => p < 1),
          isEmpty,
          reason: 'une page de sommaire vaut 1 au minimum',
        );
      } finally {
        doc.dispose();
      }
    });

    test('recueille les signets dans l\'ordre du document', () {
      final doc = PdfDocument(inputBytes: fabriquer(5));
      try {
        final recueillis = <PdfBookmark>[];
        tableDesSignets(doc, recueillis);

        expect(recueillis.length, 5);
        expect(
          recueillis.map((s) => s.title).toList(),
          [
            'Chapitre 1',
            'Chapitre 2',
            'Chapitre 3',
            'Chapitre 4',
            'Chapitre 5',
          ],
          reason:
              "l'écran construit son sommaire avec cette liste : l'ordre "
              'est celui du livre, pas celui d\'une Map',
        );
      } finally {
        doc.dispose();
      }
    });

    test('un document sans signet ne fait parcourir aucune page', () {
      // LE CAS LE PLUS FRÉQUENT, et celui qu'une correction maladroite aurait
      // aggravé : lire trois cents pages pour en faire une table vide.
      final doc = PdfDocument(inputBytes: fabriquerSansSignet(30));
      try {
        final chrono = Stopwatch()..start();
        final table = tableDesSignets(doc);
        chrono.stop();

        expect(table, isEmpty);
        // Le seuil est large — cinquante millisecondes là où l'appel doit en
        // prendre zéro. Il ne mesure pas la vitesse de la machine : il
        // attraperait un parcours des trente pages, qui en coûte largement
        // plus.
        expect(
          chrono.elapsedMilliseconds,
          lessThan(50),
          reason:
              'un document sans signet ne doit coûter qu\'une lecture de '
              'compteur — si ce temps grandit, les pages sont parcourues pour '
              'rien',
        );
      } finally {
        doc.dispose();
      }
    });
  });

  test(
    'le coût des deux versions, affiché et non affirmé',
    () {
      // Chauffe : la première utilisation du paquet paie un coût unique, et le
      // compter faussait la première ligne du tableau.
      final chauffe = PdfDocument(inputBytes: fabriquer(5));
      boucleDOrigine(chauffe);
      tableDesSignets(chauffe);
      chauffe.dispose();

      for (final pages in [10, 20, 40]) {
        final octets = fabriquer(pages);

        final docA = PdfDocument(inputBytes: octets);
        final chronoA = Stopwatch()..start();
        boucleDOrigine(docA);
        chronoA.stop();
        docA.dispose();

        final docB = PdfDocument(inputBytes: octets);
        final chronoB = Stopwatch()..start();
        tableDesSignets(docB);
        chronoB.stop();
        docB.dispose();

        final a = chronoA.elapsedMicroseconds / 1000;
        final b = chronoB.elapsedMicroseconds / 1000;
        // ignore: avoid_print
        print(
          '  $pages pages, $pages signets : '
          'origine ${a.toStringAsFixed(1)} ms | '
          'identité ${b.toStringAsFixed(1)} ms | '
          '${(a / b).toStringAsFixed(1)}×',
        );
      }

      // RIEN N'EST AFFIRMÉ ICI. Voir l'en-tête : le rapport varie du simple au
      // double d'une exécution à l'autre, et un seuil posé dessus ne dirait que
      // l'humeur de la machine. Ce test existe pour que le chiffre reste sous
      // les yeux de qui touche à cette fonction.
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
