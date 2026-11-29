import 'package:syncfusion_flutter_pdf/pdf.dart';

/// La table « titre du signet → numéro de page » d'un PDF.
///
/// ═══════════════════════════════════════════════════════════════════════════
/// CE QUE CELA REMPLACE : UN `indexOf` PAR SIGNET.
///
/// La boucle d'origine vivait dans `onDocumentLoaded` (reading_page.dart) et
/// appelait `document.pages.indexOf(...)` pour chaque signet. Sur un document
/// chargé depuis un fichier, `indexOf` n'est pas une lecture d'index : c'est
/// un parcours linéaire de la collection
/// (`syncfusion_flutter_pdf/.../pages/pdf_page_collection.dart`). Il y en
/// avait un par signet.
///
/// Ici, on parcourt les pages UNE fois en notant le rang de chacune, puis
/// chaque signet se résout par une lecture directe.
///
/// ───────────────────────────────────────────────────────────────────────────
/// CE QUE CELA VAUT, MESURÉ — ET CE QUE J'AVAIS CRU À TORT.
///
/// J'ai d'abord écrit ici que le coût était **signets × pages** et que cela
/// expliquait un gel de l'application. La mesure dit autre chose
/// (test/signets_pdf_test.dart affiche ces lignes à chaque exécution, un
/// signet par page) :
///
///     pages   origine   identité   gain
///        10    14,1 ms    4,3 ms   3,3×     ← trois exécutions, et
///        10     5,9 ms    5,8 ms   1,0×       le même document
///        20    22,5 ms   11,9 ms   1,9×
///        20    16,8 ms   10,5 ms   1,6×
///        40    51,1 ms   15,6 ms   3,3×
///        40    38,9 ms   18,2 ms   2,1×
///        60    62,2 ms   23,4 ms   2,7×
///
/// DEUX CHOSES À LIRE LÀ-DEDANS.
///
/// La croissance est LINÉAIRE, pas quadratique : six fois plus de pages ne
/// coûte que 4,4 fois plus de temps. Syncfusion conserve les pages déjà
/// déréférencées, de sorte qu'après le premier parcours `indexOf` redevient
/// une boucle de comparaisons de références — et non le parcours d'arbre que
/// j'avais lu dans son code sans voir le cache.
///
/// Et le gain est BRUYANT : de 1,0× à 3,3× sur le même document d'une
/// exécution à l'autre. Il se dégage avec la taille — négligeable à dix
/// pages, environ deux fois à quarante — mais aucune valeur ne peut en être
/// affirmée. C'est pourquoi le test les AFFICHE sans rien exiger : la
/// première version de ce fichier exigeait « plus de cinq fois », et elle
/// avait tort deux fois — sur le chiffre, et sur l'idée qu'un tel chiffre
/// puisse être un critère.
///
/// CE QUE CELA DONNE EN VRAI : sur un manuscrit de trois cents pages avec un
/// signet par chapitre, quelques dizaines de millisecondes gagnées à
/// l'ouverture de chaque PDF. Un à-coup, pas un gel.
///
/// **CE FICHIER NE FERME DONC PAS l'anomalie d'extraction PDF signalée dans
/// l'audit.** Celle-là est ailleurs : le suspect restant est
/// `PdfDocument(inputBytes: …)` dans `lecture_audio_livre.dart`, qui analyse
/// le fichier entier sur le fil principal avant la première page lue — et qui
/// reste à mesurer sur un vrai manuscrit, non sur un document fabriqué de
/// quarante pages vides.
/// ───────────────────────────────────────────────────────────────────────────
///
/// ET UN DÉFAUT D'ARITHMÉTIQUE, LUI RÉEL ET INDÉPENDANT DE LA VITESSE.
///
/// L'ancienne boucle écrivait `indexOf(...) + 1`. Or `indexOf` rend **-1**
/// quand la page est introuvable — un signet dont la destination ne pointe
/// pas dans ce document, ce qu'un PDF mal formé produit. La table recevait
/// donc la page **0**, qui n'existe pas : le sommaire portait une entrée dont
/// le clic ne menait nulle part. Ici, un tel signet est simplement absent de
/// la table — un chapitre manquant au sommaire vaut mieux qu'un chapitre qui
/// n'aboutit pas.
///
/// ═══════════════════════════════════════════════════════════════════════════
/// POURQUOI UNE MAP D'IDENTITÉ.
///
/// La clé est un objet `PdfPage`, et ce sont LES MÊMES objets des deux côtés —
/// ceux que la collection rend. Une Map ordinaire passerait par `==` et
/// `hashCode`, que `PdfPage` ne redéfinit pas : le comportement serait le même
/// aujourd'hui, et dépendrait d'un détail du paquet demain. L'identité dit ce
/// qu'on veut.
///
/// ON NE PARCOURT RIEN QUAND IL N'Y A PAS DE SIGNET, et c'est le cas le plus
/// fréquent : la boucle d'origine ne coûtait alors rien du tout, et une
/// correction qui se mettrait à lire trois cents pages pour en faire une table
/// vide aurait aggravé l'ordinaire pour réparer l'exception.
///
/// ═══════════════════════════════════════════════════════════════════════════
/// POURQUOI CE N'EST PAS DANS LE WIDGET, ET POURQUOI CE N'EST PAS UN ISOLAT.
///
/// Pas dans le widget : c'est du calcul pur, sans état ni contexte, et un
/// fichier de 3 600 lignes ne se teste pas. Ici, un test l'exerce directement.
///
/// Pas dans un isolat : `compute()` demande que l'entrée et la sortie
/// traversent la frontière, et un `PdfDocument` ne se sérialise pas — il
/// faudrait renvoyer les octets du fichier dans l'isolat et l'analyser une
/// seconde fois. Payer un second chargement complet pour quelques dizaines de
/// millisecondes serait un mauvais marché.
/// ═══════════════════════════════════════════════════════════════════════════
///
/// [signetsRecueillis], s'il est fourni, reçoit les signets dans l'ordre du
/// document — l'écran s'en sert pour son sommaire, et les parcourir deux fois
/// serait deux fois le même travail. Il les reçoit **tous**, y compris ceux
/// dont la page est introuvable : c'est ce que faisait l'ancienne boucle, et
/// le titre d'un chapitre reste utile même sans destination.
Map<String, int> tableDesSignets(
  PdfDocument document, [
  List<PdfBookmark>? signetsRecueillis,
]) {
  final int nombreDeSignets = document.bookmarks.count;
  if (nombreDeSignets == 0) return <String, int>{};

  final rangDeLaPage = Map<PdfPage, int>.identity();
  final int total = document.pages.count;
  for (int i = 0; i < total; i++) {
    rangDeLaPage[document.pages[i]] = i + 1;
  }

  final table = <String, int>{};
  for (int i = 0; i < nombreDeSignets; i++) {
    final signet = document.bookmarks[i];
    signetsRecueillis?.add(signet);

    final page = signet.destination?.page;
    if (page == null) continue;

    final rang = rangDeLaPage[page];
    if (rang != null) table[signet.title] = rang;
  }
  return table;
}
