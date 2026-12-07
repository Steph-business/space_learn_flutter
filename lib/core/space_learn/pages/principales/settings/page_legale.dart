import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/textes_legaux_service.dart';
import 'package:space_learn_flutter/core/themes/app_colors.dart';
import 'package:space_learn_flutter/core/themes/app_dimensions.dart';

/// Le gabarit des textes légaux de l'application : conditions,
/// confidentialité, remboursements, mentions légales.
///
/// LE MÊME DÉCOUPAGE QUE LE SITE (Stepace_learn_web,
/// src/components/global/PageLegale.tsx) : un titre, une date, des sections
/// numérotées — et les deux mêmes marques, que le lecteur voit et qu'un
/// relecteur ne peut pas manquer :
///
/// [ACompleter] — une information d'entreprise que personne n'a encore
/// fournie (raison sociale, immatriculation, hébergeur). Jamais inventée,
/// jamais déguisée en valeur définitive.
///
/// [DecisionAValider] — une règle que l'équipe n'a pas arrêtée. Le texte dit
/// ce que fait la plateforme aujourd'hui, et qu'il reste à le confirmer.
///
/// LE TEXTE EST CELUI DU SITE, adapté seulement là où le téléphone diffère
/// (le chemin dans les menus, le stockage sur l'appareil). Les deux doivent
/// rester d'accord : on ne corrige pas l'un sans l'autre.
class PageLegale extends StatelessWidget {
  final String titreBarre;
  final String titre;
  final String miseAJour;
  final List<Widget> sections;

  const PageLegale({
    super.key,
    required this.titreBarre,
    required this.titre,
    required this.miseAJour,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark
          ? AppColors.scaffoldBackground
          : const Color.fromARGB(255, 250, 249, 246),
      appBar: AppBar(
        backgroundColor: AppColors.scaffoldBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.accentInk),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          titreBarre,
          style: GoogleFonts.poppins(
            color: isDark ? Colors.white : AppColors.accentInk,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            titre,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Dernière mise à jour : $miseAJour — plateforme et "
            "applications Space Learn.",
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 28),
          ...sections,
        ],
      ),
    );
  }
}

TextStyle _styleCorps() => GoogleFonts.poppins(
  fontSize: 13.5,
  height: 1.6,
  color: AppColors.textSecondary,
);

/// Un titre de section et son contenu.
///
/// [corps] se découpe en paragraphes sur les lignes vides ; [enPlus] reçoit ce
/// qui n'est pas du texte courant — liste, encart, lien.
class SectionLegale extends StatelessWidget {
  final String titre;
  final String? corps;
  final List<Widget> enPlus;

  const SectionLegale({
    super.key,
    required this.titre,
    this.corps,
    this.enPlus = const [],
  });

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titre,
            style: GoogleFonts.poppins(
              fontSize: 15.5,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (corps != null) Text(corps!, style: _styleCorps()),
          for (final w in enPlus)
            Padding(padding: const EdgeInsets.only(top: 10), child: w),
        ],
      ),
    );
  }
}

/// Un paragraphe placé parmi d'autres éléments d'une section — là où le texte
/// suit un encart ou une liste au lieu de les précéder.
class ParagrapheLegal extends StatelessWidget {
  final String texte;
  const ParagrapheLegal(this.texte, {super.key});

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    return Text(texte, style: _styleCorps());
  }
}

/// Une ligne de liste à puce.
class PuceLegale extends StatelessWidget {
  final String texte;
  const PuceLegale(this.texte, {super.key});

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    final style = _styleCorps();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('•  ', style: style),
        Expanded(child: Text(texte, style: style)),
      ],
    );
  }
}

/// « Raison sociale : [À compléter : nom de la société] » — ou la valeur
/// elle-même, quand le serveur la connaît.
///
/// Une information que l'équipe doit fournir. Tant qu'elle manque, le marqueur
/// est visible et repérable : il ne doit ni passer pour un contenu réel, ni
/// être oublié à la mise en ligne.
///
/// [valeur] vient de la route publique des mentions légales
/// ([TextesLegauxService]). Absente ou blanche, le marqueur reste : c'est aussi
/// le repli quand le serveur ne répond pas.
class ACompleter extends StatelessWidget {
  final String libelle;
  final String quoi;
  final String? valeur;
  const ACompleter({
    super.key,
    required this.libelle,
    required this.quoi,
    this.valeur,
  });

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    final connue = valeur?.trim() ?? '';

    if (connue.isNotEmpty) {
      return Text('$libelle : $connue', style: _styleCorps());
    }

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$libelle : '),
          TextSpan(
            text: '[À compléter : $quoi]',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.accentInk,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            ),
          ),
        ],
      ),
      style: _styleCorps(),
    );
  }
}

/// Charge les textes légaux du serveur et reconstruit [construire] avec eux.
///
/// Pendant le chargement, [construire] reçoit une carte VIDE : la page s'affiche
/// aussitôt avec ses marqueurs, puis se complète. Elle n'attend pas le réseau,
/// et un texte légal ne reste jamais derrière un indicateur de chargement.
class TextesLegauxChargeur extends StatefulWidget {
  /// Injectable pour les tests ; le défaut interroge le serveur.
  final Future<Map<String, String>> Function()? lire;
  final Widget Function(BuildContext, Map<String, String>) construire;

  const TextesLegauxChargeur({super.key, this.lire, required this.construire});

  @override
  State<TextesLegauxChargeur> createState() => _TextesLegauxChargeurState();
}

class _TextesLegauxChargeurState extends State<TextesLegauxChargeur> {
  Map<String, String> _textes = const {};

  @override
  void initState() {
    super.initState();
    final lecture = widget.lire ?? TextesLegauxService().lire;
    // Une lecture qui lève ne doit pas casser la page : le marqueur reste.
    lecture().then<void>((textes) {
      if (mounted) setState(() => _textes = textes);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => widget.construire(context, _textes);
}

/// Une règle que l'équipe n'a pas encore arrêtée. Le texte décrit ce que la
/// plateforme fait AUJOURD'HUI ; l'encart dit qu'il reste à le valider.
class DecisionAValider extends StatelessWidget {
  final String texte;
  const DecisionAValider(this.texte, {super.key});

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: "Décision à valider par l'équipe Space Learn — ",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.accentInk,
              ),
            ),
            TextSpan(text: texte),
          ],
        ),
        style: GoogleFonts.poppins(
          fontSize: 13,
          height: 1.55,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Un renvoi vers un autre écran : un autre texte légal, ou l'écran où
/// le geste décrit se fait.
class LienLegal extends StatelessWidget {
  final String libelle;
  final WidgetBuilder vers;
  const LienLegal({super.key, required this.libelle, required this.vers});

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: vers)),
      borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Flexible(
              child: Text(
                libelle,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.accentInk,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.accentInk,
                ),
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: AppColors.accentInk),
          ],
        ),
      ),
    );
  }
}
