// Garde-fou des messages montrés aux utilisateurs.
//
// « Ajout à la bibliothèque impossible (404). » — c'est ce qu'on lisait sur
// un téléphone. Les trois chiffres n'apprennent rien à la personne qui les
// lit : ils ne disent ni ce qui s'est passé, ni ce qu'il reste à faire. Ils
// ont leur place dans le journal, jamais dans une phrase affichée.
//
// Ce test relit les sources et échoue en nommant le fichier fautif.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _racine = 'lib';

/// Un code HTTP interpolé DANS une chaîne : `"… (${reponse.statusCode})"`.
final _codeDansUnePhrase = RegExp(r'\$\{[^}]*statusCode[^}]*\}');

void main() {
  test('aucun message affiché ne porte de code HTTP', () {
    final fautifs = <String>[];

    for (final entite in Directory(_racine).listSync(recursive: true)) {
      if (entite is! File || !entite.path.endsWith('.dart')) continue;
      final lignes = entite.readAsLinesSync();

      for (var i = 0; i < lignes.length; i++) {
        final ligne = lignes[i];
        final nue = ligne.trimLeft();
        // Les commentaires expliquent, ils n'affichent rien.
        if (nue.startsWith('//') || nue.startsWith('///')) continue;
        // Les journaux ne s'affichent pas : le code y est à sa place, et
        // c'est même là qu'on veut le lire quand on cherche une panne.
        const journaux = ['debugPrint', 'developer.log', 'log(', 'print('];
        final contexte = lignes.sublist((i - 3).clamp(0, i), i + 1).join(' ');
        if (journaux.any(contexte.contains)) continue;
        if (!_codeDansUnePhrase.hasMatch(ligne)) continue;

        fautifs.add('${entite.path}:${i + 1} — ${nue.trim()}');
      }
    }

    expect(
      fautifs,
      isEmpty,
      reason:
          'Un code HTTP se glisse dans une phrase affichée :\n'
          '${fautifs.join('\n')}\n'
          "Dites ce qui s'est passé et ce qu'il reste à faire ; laissez le "
          'code au journal.',
    );
  });

  test('les refus de la bibliothèque sont dits en français courant', () {
    final source = File(
      'lib/core/space_learn/data/dataServices/libraryService.dart',
    ).readAsStringSync();

    // Le livre retiré et le livre payant : les deux refus qu'un lecteur
    // rencontre vraiment, et qui doivent se comprendre sans explication.
    expect(source, contains("Ce livre n'est plus disponible."));
    expect(source, contains("Ce livre n'est pas gratuit"));
    expect(
      source,
      isNot(contains('Ajout à la bibliothèque impossible')),
      reason: 'ancienne phrase, avec son code HTTP',
    );
  });
}
