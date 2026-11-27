import 'package:flutter_test/flutter_test.dart';
import 'package:space_learn_flutter/core/themes/app_colors.dart';
import 'package:space_learn_flutter/core/space_learn/pages/widgets/auteur/accueil/notification_recent.dart';

/// Les cinq notifications que produit le module de remboursement du serveur.
///
/// La règle de couleur procède par sous-chaînes, dans un ordre qui décide de
/// tout : c'est ainsi que « paiement_echoue » s'est un jour affiché en vert. Le
/// même piège attendait « auteur_vente_remboursee », qui contient « vente » —
/// un retrait d'argent peint de la couleur de « votre livre a été acheté ».
void main() {
  test('une vente remboursée n’est pas une bonne nouvelle pour l’auteur', () {
    expect(
      couleurDuTypeDeNotification('auteur_vente_remboursee'),
      isNot(AppColors.success),
    );
    expect(
      couleurDuTypeDeNotification('auteur_vente_remboursee'),
      AppColors.error,
    );
    expect(notificationEstUneAlerte('auteur_vente_remboursee'), isTrue);
  });

  test('un refus et un échec de remboursement s’affichent en alerte', () {
    for (final type in ['remboursement_refuse', 'remboursement_echec']) {
      expect(couleurDuTypeDeNotification(type), AppColors.error, reason: type);
    }
  });

  test('un remboursement effectué est une bonne nouvelle pour l’acheteur', () {
    expect(
      couleurDuTypeDeNotification('remboursement_effectue'),
      AppColors.success,
    );
  });

  test('une étape intermédiaire n’est ni une alerte ni un succès', () {
    // « Votre demande est en cours d'examen » : rien n'est encore acquis.
    final c = couleurDuTypeDeNotification('remboursement');
    expect(c, isNot(AppColors.error));
    expect(c, isNot(AppColors.success));
  });

  test('chaque type a un libellé lisible, accents compris', () {
    expect(
      libelleTypeNotification('remboursement_effectue'),
      'REMBOURSEMENT EFFECTUÉ',
    );
    expect(
      libelleTypeNotification('remboursement_refuse'),
      'REMBOURSEMENT REFUSÉ',
    );
    expect(
      libelleTypeNotification('remboursement_echec'),
      'VERSEMENT À RENOUVELER',
    );
    expect(
      libelleTypeNotification('auteur_vente_remboursee'),
      'VENTE REMBOURSÉE',
    );
    // Et jamais le préfixe technique « auteur » sous les yeux de qui lit.
    expect(
      libelleTypeNotification('auteur_vente_remboursee'),
      isNot(contains('AUTEUR')),
    );
  });
}
