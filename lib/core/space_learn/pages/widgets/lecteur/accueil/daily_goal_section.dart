import 'package:space_learn_flutter/core/themes/app_colors.dart';
import 'package:space_learn_flutter/core/themes/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:space_learn_flutter/core/themes/app_dimensions.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../data/model/goalModel.dart';

class DailyGoalSection extends StatelessWidget {
  final GoalModel? goal;

  const DailyGoalSection({super.key, this.goal});

  String _getMotivationalMessage(double progress) {
    if (progress >= 1.0) return '🎉 Objectif atteint ! Bravo !';
    if (progress >= 0.75) return '💪 Presque là, continuez !';
    if (progress >= 0.5) return '🔥 Vous êtes à mi-chemin !';
    if (progress >= 0.25) return '📖 Bon début, continuez !';
    return '✨ Commencez votre défi !';
  }

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    if (goal == null) return const SizedBox.shrink();

    final progress = goal!.progress;
    final message = _getMotivationalMessage(progress);

    return Container(
      padding: EdgeInsets.all(20),
      margin: EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            // `center` : quand la description passe à la ligne, la pastille
            // reste à mi-hauteur du bloc de texte au lieu de coller en haut.
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // LE BLOC DE GAUCHE PREND CE QU'IL RESTE, et non sa largeur
              // naturelle.
              //
              // Il n'était pas dans un `Expanded` : sa colonne de texte
              // demandait la largeur de « Lire au moins 15 minutes
              // aujourd'hui » sur UNE ligne, et la pastille du pourcentage,
              // placée après, se retrouvait sans place — la bande jaune et
              // noire « OVERFLOWED BY 17 PIXELS » vue sur un téléphone réel.
              //
              // Le défaut ne se voit que sur un écran étroit ou avec un texte
              // agrandi, donc pas sur l'écran du développeur ; et chaque
              // objectif porte une description de longueur différente. Voir
              // test/objectif_quotidien_debordement_test.dart.
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primaryDark, AppColors.primary],
                        ),
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusInner,
                        ),
                      ),
                      child: Icon(
                        Icons.flag_rounded,
                        color: AppColors.onAccent,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: 12),
                    // `Expanded` ICI AUSSI : sans lui, la colonne reste à sa
                    // largeur naturelle à l'intérieur du bloc, et le texte ne
                    // sait pas qu'il doit passer à la ligne.
                    //
                    // LA DESCRIPTION PASSE À LA LIGNE, ELLE N'EST PAS TRONQUÉE.
                    // « Lire au moins 15 min… » ne dit plus la même chose, et
                    // « Encore 2 jour(s) pour atteindre… » perdrait le chiffre
                    // qui compte. La carte grandit d'une ligne plutôt que de
                    // mentir.
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goal!.titre,
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            goal!.description,
                            style: AppTextStyles.withColor(
                              AppTextStyles.body11,
                              AppColors.slateLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Un petit espace avant la pastille : sans lui, un texte qui
              // occupe toute la largeur disponible la toucherait.
              SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                // Cette pastille porte un pourcentage, pas un mot d'état : une
                // quantité, donc l'accent. Le vert de `success` reste à ce qui
                // confirme — « Terminé », un paiement accepté — sinon il ne
                // veut plus rien dire là où il compte.
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                ),
                child: Text(
                  '${(progress * 100).round()}%',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentInk,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Stack(
            children: [
              Container(
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(
                    AppDimensions.radiusSmall,
                  ),
                ),
              ),
              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 800),
                widthFactor: progress,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    // Le même dégradé ambre, atteint ou non : `success` est la
                    // couleur de la confirmation, pas un décor de progression.
                    gradient: LinearGradient(
                      colors: [AppColors.primaryDark, AppColors.primary],
                    ),
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusSmall,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            message,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
