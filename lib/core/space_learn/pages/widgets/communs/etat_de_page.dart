import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:space_learn_flutter/core/services/session_service.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/auth/login.dart';
import 'package:space_learn_flutter/core/themes/app_colors.dart';
import 'package:space_learn_flutter/core/themes/app_dimensions.dart';
import 'package:space_learn_flutter/core/utils/message_erreur.dart';

/// Un montant en francs CFA, écrit comme on le lit : « 2 000 FCFA ».
String fcfa(double valeur) =>
    '${NumberFormat.decimalPattern('fr_FR').format(valeur.round())} FCFA';

/// L'état d'une page qui n'a rien à montrer — encore, ou pas du tout.
///
/// UNE SEULE FAÇON DE DIRE « VIDE », « ERREUR » OU « HORS LIGNE ». Chaque écran
/// l'écrivait à sa manière, quand il l'écrivait : une page restait parfois
/// blanche sans explication. Ce composant donne à toutes la même forme — une
/// icône, un titre, une phrase, et une action quand il y en a une.
class EtatDePage extends StatelessWidget {
  final IconData icone;
  final String titre;
  final String texte;
  final String? libelleAction;
  final VoidCallback? onAction;

  /// Session morte : le bouton mène à la connexion, comme sur les autres
  /// écrans de l'application. « Réessayer » relancerait un jeton refusé.
  final bool reconnexion;

  const EtatDePage({
    super.key,
    required this.icone,
    required this.titre,
    required this.texte,
    this.libelleAction,
    this.onAction,
    this.reconnexion = false,
  });

  /// L'échec d'un chargement, dit selon sa cause.
  ///
  /// Une coupure, une session expirée et une panne n'appellent pas le même
  /// geste : on ne propose pas « Réessayer » à une session morte, et l'on ne
  /// parle pas de panne à qui n'a simplement plus de réseau. Le texte vient de
  /// [messageLisible], qui ne laisse jamais passer de message technique.
  factory EtatDePage.erreur(
    Object erreur, {
    required VoidCallback onReessayer,
  }) {
    if (estHorsReseau(erreur)) {
      return EtatDePage(
        icone: Icons.wifi_off_rounded,
        titre: 'Vous êtes hors ligne',
        texte:
            'Vérifiez votre connexion. Les informations s’afficheront dès son retour.',
        libelleAction: 'Réessayer',
        onAction: onReessayer,
      );
    }
    if (estSessionExpiree(erreur)) {
      return const EtatDePage(
        icone: Icons.lock_clock_outlined,
        titre: 'Session expirée',
        texte: phraseSessionExpiree,
        reconnexion: true,
      );
    }
    return EtatDePage(
      icone: Icons.cloud_off_rounded,
      titre: 'Chargement impossible',
      texte: messageLisible(erreur),
      libelleAction: 'Réessayer',
      onAction: onReessayer,
    );
  }

  Future<void> _seReconnecter(BuildContext context) async {
    final navigateur = Navigator.of(context);
    await SessionService.terminer();
    navigateur.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    final action = reconnexion ? () => _seReconnecter(context) : onAction;
    final libelle = reconnexion ? 'Se reconnecter' : libelleAction;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 48, color: AppColors.textHint),
            const SizedBox(height: 16),
            Text(
              titre,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              texte,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            if (libelle != null && action != null) ...[
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: action,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accentInk,
                  side: BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusSmall,
                    ),
                  ),
                ),
                child: Text(libelle),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Des cartes grises à la place de celles qui arrivent.
///
/// Un sablier plein écran dit « attendez » sans dire quoi ; des cartes vides
/// disent la forme de ce qui vient, et la page ne saute pas quand les données
/// arrivent.
class SqueletteDeListe extends StatelessWidget {
  final int nombre;
  final double hauteur;

  const SqueletteDeListe({super.key, this.nombre = 3, this.hauteur = 110});

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    return Column(
      children: [
        for (var i = 0; i < nombre; i++)
          Container(
            height: hauteur,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
            ),
          ),
      ],
    );
  }
}
