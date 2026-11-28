import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:space_learn_flutter/core/themes/app_colors.dart';
import 'package:space_learn_flutter/core/themes/app_dimensions.dart';
import 'package:space_learn_flutter/core/themes/app_text_styles.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/version_service.dart';

/// LE GARDE DE VERSION.
///
/// ─────────────────────────────────────────────────────────────────────────────
/// IL ENVELOPPE L'APPLICATION ET NE FAIT RIEN, LE PLUS SOUVENT.
///
/// Trois états possibles :
///
///   • À JOUR — il rend son enfant, exactement comme s'il n'existait pas ;
///   • MISE À JOUR CONSEILLÉE — un bandeau qu'on peut écarter ;
///   • TROP ANCIENNE — un écran qu'on ne peut PAS écarter.
///
/// ─────────────────────────────────────────────────────────────────────────────
/// TOUT ÉCHEC REND « À JOUR », ET C'EST LA RÈGLE À NE PAS TOUCHER.
///
/// Serveur injoignable, pas de réseau, route pas encore déployée : l'enfant
/// s'affiche. Bloquer sur un échec rendrait l'application inutilisable hors
/// connexion — et elle sert précisément à LIRE HORS CONNEXION. Quelqu'un dans
/// un car, sans réseau, avec un ouvrage téléchargé, ne doit pas se retrouver
/// devant un écran « mettez à jour ».
///
/// ─────────────────────────────────────────────────────────────────────────────
/// LE PREMIER AFFICHAGE NE L'ATTEND PAS.
///
/// La vérification part en arrière-plan et l'enfant s'affiche immédiatement.
/// Attendre la réponse du serveur avant de montrer quoi que ce soit mettrait un
/// écran blanc d'une à trois secondes au démarrage de CHAQUE lancement, pour un
/// verdict qui est « à jour » dans la quasi-totalité des cas.
///
/// L'écran de blocage apparaît donc une fraction de seconde après l'interface,
/// et c'est le bon arbitrage : la version trop ancienne est l'exception, et
/// elle reste bloquée dès que la réponse arrive.
/// ─────────────────────────────────────────────────────────────────────────────
class GardeDeVersion extends StatefulWidget {
  const GardeDeVersion({super.key, required this.enfant, this.service});

  final Widget enfant;

  /// Injectable pour les tests, selon la convention des services du dépôt.
  final VersionService? service;

  @override
  State<GardeDeVersion> createState() => _GardeDeVersionState();
}

class _GardeDeVersionState extends State<GardeDeVersion> {
  EtatDeLApplication _etat = EtatDeLApplication.aJour;
  bool _avisEcarte = false;

  @override
  void initState() {
    super.initState();
    _verifier();
  }

  Future<void> _verifier() async {
    final service = widget.service ?? VersionService();
    final etat = await service.etat();
    if (!mounted) return;
    setState(() => _etat = etat);
  }

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    // L'ABONNEMENT EST LA PREMIÈRE LIGNE, et un test du dépôt l'exige de TOUT
    // `build` d'un fichier qui lit la palette — même celui-ci, qui n'en lit
    // aucune directement. La règle est mécanique, et elle a raison : le jour
    // où ce build gagnerait une couleur, l'oubli ne se verrait pas.
    //
    // Ici, l'abonnement sert à autre chose aussi : une bascule clair/sombre
    // reconstruit tout le garde, donc l'avis et l'écran de blocage avec lui.

    if (_etat.tropAncienne) {
      return _EcranDeBlocage(etat: _etat);
    }

    if (_etat.miseAJourConseillee && !_avisEcarte) {
      return Stack(
        children: [
          widget.enfant,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _AvisDeMiseAJour(
              etat: _etat,
              onEcarte: () => setState(() => _avisEcarte = true),
            ),
          ),
        ],
      );
    }

    return widget.enfant;
  }
}

/// L'ÉCRAN QU'ON NE PEUT PAS ÉCARTER.
///
/// Pas de `Navigator`, pas de bouton de retour, pas de croix : la personne ne
/// peut rien faire d'autre que mettre à jour. C'est le seul endroit de
/// l'application où ce soit vrai, et c'est pourquoi les garde-fous du serveur
/// protègent ce verdict si farouchement.
class _EcranDeBlocage extends StatelessWidget {
  const _EcranDeBlocage({required this.etat});

  final EtatDeLApplication etat;

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    // L'ABONNEMENT CI-DESSUS EST LA PREMIÈRE LIGNE DU BUILD, et doit le
    // rester : un test du dépôt (coherence_couleurs_test.dart) lit les deux
    // cents premiers caractères qui suivent la signature.

    return MaterialApp(
      // SA PROPRE MaterialApp, parce qu'il remplace l'application entière :
      // l'enfant n'est pas construit, donc il n'y a ni thème ni Directionality
      // au-dessus de nous.
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.system_update_rounded,
                    size: 64,
                    color: AppColors.secondaryVariant,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Mise à jour nécessaire",
                    textAlign: TextAlign.center,
                    style: AppTextStyles.cardTitle,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    // LA PHRASE VIENT DU SERVEUR : un correctif de formulation
                    // n'exige pas une nouvelle publication sur la boutique.
                    etat.message.isNotEmpty
                        ? etat.message
                        : "Cette version de l'application n'est plus prise en "
                              "charge. Mettez-la à jour pour continuer.",
                    textAlign: TextAlign.center,
                    style: AppTextStyles.greyMedium14,
                  ),

                  // CE QU'ELLE A, ET CE QU'ON DEMANDE. Sans ces deux numéros,
                  // quelqu'un qui vient de mettre à jour et voit encore cet
                  // écran n'a aucun moyen de comprendre pourquoi.
                  if (versionInstallee.isNotEmpty ||
                      etat.versionMinimale.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      [
                        if (versionInstallee.isNotEmpty)
                          "Votre version : $versionInstallee",
                        if (etat.versionMinimale.isNotEmpty)
                          "Version demandée : ${etat.versionMinimale}",
                      ].join("   ·   "),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.greyMedium14,
                    ),
                  ],

                  const SizedBox(height: 24),

                  // LE BOUTON N'APPARAÎT QUE S'IL MÈNE QUELQUE PART. Un
                  // « Mettre à jour » qui ne fait rien est pire que pas de
                  // bouton : on appuie, rien ne se passe, et on conclut que
                  // l'application est cassée.
                  if (etat.boutique.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => _ouvrirLaBoutique(etat.boutique),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondaryVariant,
                          foregroundColor: AppColors.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text("Mettre à jour"),
                      ),
                    )
                  else
                    Text(
                      "Rendez-vous sur la boutique d'applications de votre "
                      "téléphone et recherchez Space Learn.",
                      textAlign: TextAlign.center,
                      style: AppTextStyles.greyMedium14,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// L'AVIS QU'ON PEUT ÉCARTER.
///
/// Il s'écarte, et il ne revient pas pendant cette session : un avis qui
/// reparaît à chaque écran se fait haïr, et on apprend à ne plus le lire — y
/// compris le jour où il annonce un blocage.
class _AvisDeMiseAJour extends StatelessWidget {
  const _AvisDeMiseAJour({required this.etat, required this.onEcarte});

  final EtatDeLApplication etat;
  final VoidCallback onEcarte;

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);

    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.radiusInner),
          border: Border.all(
            color: AppColors.secondaryVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.system_update_rounded,
              size: 20,
              color: AppColors.secondaryVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    etat.message.isNotEmpty
                        ? etat.message
                        : "Une nouvelle version de l'application est disponible.",
                    style: AppTextStyles.greyMedium14,
                  ),
                  if (etat.boutique.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => _ouvrirLaBoutique(etat.boutique),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text("Mettre à jour"),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              onPressed: onEcarte,
              icon: const Icon(Icons.close_rounded, size: 18),
              tooltip: "Plus tard",
            ),
          ],
        ),
      ),
    );
  }
}

/// Ouvre la boutique. Silencieuse en cas d'échec : l'écran de blocage ne peut
/// pas afficher de message d'erreur sans redevenir une impasse.
Future<void> _ouvrirLaBoutique(String adresse) async {
  final uri = Uri.tryParse(adresse);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // Rien : le texte de repli du bouton dit déjà où aller à la main.
  }
}
