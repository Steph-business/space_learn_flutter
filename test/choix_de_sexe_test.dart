import 'package:flutter_test/flutter_test.dart';
import 'package:space_learn_flutter/core/utils/sexe.dart';

/// CHAQUE CHOIX DE GENRE DOIT TENIR DANS CE QUE LE SERVEUR ACCEPTE.
///
/// Le défaut : « Ne pas spécifier » fait 16 caractères, le serveur en accepte 15
/// (`max=15` et `varchar(15)`, space_learn_auth, models/user.go). Choisir ce
/// quatrième choix rendait l'enregistrement du profil impossible, avec pour
/// seul message « Un champ obligatoire ne doit pas dépasser 15 caractères ».
///
/// La valeur affichée dans la liste est la valeur ENVOYÉE : il suffit donc de
/// mesurer les libellés. Un test qui ne mesurerait que le premier choix, ou
/// ceux d'aujourd'hui, ne protégerait pas le jour où l'on en ajoute un.
void main() {
  test('chaque choix tient dans la limite du serveur', () {
    for (final choix in choixDeSexe) {
      expect(
        choix.runes.length,
        lessThanOrEqualTo(longueurMaximaleDuSexe),
        reason:
            '« $choix » fait ${choix.runes.length} caractères : le serveur en '
            'refuse plus de $longueurMaximaleDuSexe, et la personne ne pourrait '
            'plus enregistrer son profil',
      );
    }
  });

  test('aucun choix n\'est vide, et aucun n\'est en double', () {
    for (final choix in choixDeSexe) {
      expect(choix.trim(), isNotEmpty);
    }
    expect(choixDeSexe.toSet().length, choixDeSexe.length);
  });

  test('l\'ancien libellé trop long n\'est plus proposé', () {
    expect(choixDeSexe, isNot(contains('Ne pas spécifier')));
  });

  test('la limite recopiée est celle du serveur', () {
    // models/user.go : `binding:"omitempty,max=15"` et `type:varchar(15)`.
    expect(longueurMaximaleDuSexe, 15);
  });
}
