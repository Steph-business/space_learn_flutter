import 'package:flutter/material.dart';

import 'package:space_learn_flutter/core/themes/app_colors.dart';
import 'package:space_learn_flutter/core/themes/app_dimensions.dart';
import 'package:space_learn_flutter/core/themes/app_text_styles.dart';
import 'package:space_learn_flutter/core/utils/token_storage.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/editorial_service.dart';

/// LA VÉRIFICATION D'IDENTITÉ, VUE PAR L'AUTEUR.
///
/// CE BLOC NE DEMANDE JAMAIS DE PIÈCE D'IDENTITÉ, et il n'a aucun champ pour
/// en envoyer une. C'est la décision centrale du dispositif : la plateforme
/// n'en conserve aucune, parce que la preuve la plus forte existe déjà — un
/// auteur payé par Mobile Money a été vérifié par l'opérateur, dont c'est le
/// métier et l'obligation réglementaire.
///
/// LE TEXTE LE DIT, ET CE N'EST PAS DE L'ORNEMENT. Quelqu'un à qui l'on
/// demande de « se faire vérifier » s'attend à devoir envoyer une photo de sa
/// carte. S'il ne trouve pas le bouton d'envoi, il l'enverra par un message ou
/// un courriel — et la pièce restera là, dans la boîte de réception de
/// l'équipe. Toute la décision de ne rien stocker se perdrait ainsi. Le lui
/// dire d'emblée est donc la partie utile de ce bloc.
///
/// IL NE S'AFFICHE PAS QUAND IL N'A RIEN À DIRE. Un auteur vérifié voit une
/// ligne discrète ; un auteur qui n'a jamais demandé voit l'invitation ; un
/// auteur en attente voit qu'il n'a rien à faire — ce qui est une information,
/// pas un vide. Et si le dispositif n'est pas déployé, le bloc disparaît :
/// annoncer une panne à quelqu'un qui n'a rien demandé ne lui apprend rien.
class MaVerificationAuteur extends StatefulWidget {
  const MaVerificationAuteur({super.key, this.service});

  /// Injectable pour les tests, selon la convention des services du dépôt.
  final EditorialService? service;

  @override
  State<MaVerificationAuteur> createState() => _MaVerificationAuteurState();
}

class _MaVerificationAuteurState extends State<MaVerificationAuteur> {
  EditorialService get _service => widget.service ?? EditorialService();

  MaVerification? _etat;
  bool _occupe = false;
  String? _echec;
  bool _illisible = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        if (mounted) setState(() => _illisible = true);
        return;
      }
      final etat = await _service.maVerification(token);
      if (!mounted) return;
      setState(() => _etat = etat);
    } catch (_) {
      if (mounted) setState(() => _illisible = true);
    }
  }

  Future<void> _demander() async {
    setState(() {
      _occupe = true;
      _echec = null;
    });
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        if (mounted) {
          setState(() => _echec = "Votre session a expiré. Reconnectez-vous.");
        }
        return;
      }
      final etat = await _service.demanderLaVerification(token);
      if (!mounted) return;
      setState(() => _etat = etat);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _echec = "Votre demande n'a pas pu être enregistrée. Réessayez.",
      );
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    // L'ABONNEMENT CI-DESSUS EST LA PREMIÈRE LIGNE DU BUILD, et doit le
    // rester : un test du dépôt (coherence_couleurs_test.dart) lit les deux
    // cents premiers caractères qui suivent la signature et échoue s'il ne
    // l'y trouve pas. Un commentaire placé avant l'appel suffit à le faire
    // échouer — c'est ce qui vient de se produire.
    //
    // Sans cet abonnement, le bloc garde les couleurs du mode où il a été
    // construit et ne suit pas la bascule clair/sombre. Il vient AVANT le
    // retour anticipé ci-dessous, sans quoi un bloc qui commence invisible ne
    // s'abonnerait jamais.

    final etat = _etat;
    if (_illisible || etat == null) return const SizedBox.shrink();

    // VÉRIFIÉ : une ligne, et rien de plus. Il n'a rien à faire.
    if (etat.verifiee) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppDimensions.radiusInner),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_rounded, size: 20, color: AppColors.success),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Votre identité est vérifiée",
                      style: AppTextStyles.cardTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Aucune pièce n'est conservée : seule la décision est enregistrée.",
                      style: AppTextStyles.greyMedium14,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.radiusInner),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 20,
                  color: AppColors.secondaryVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        etat.libelle.isNotEmpty
                            ? etat.libelle
                            : "Vérification de votre identité",
                        style: AppTextStyles.cardTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        etat.phrase.isNotEmpty
                            ? etat.phrase
                            : "Faire vérifier votre identité rassure vos lecteurs "
                                  "et vous distingue d'un compte qui usurperait "
                                  "votre nom.",
                        style: AppTextStyles.greyMedium14,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // LA PHRASE QUI ÉVITE QU'IL ENVOIE SA CARTE PAR UN AUTRE CANAL.
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.only(left: 10),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: AppColors.border.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
              ),
              child: Text(
                "Nous ne vous demanderons jamais d'envoyer une photo de votre "
                "pièce d'identité, et nous n'en conservons aucune. Le plus "
                "souvent, un virement déjà reçu sur votre compte Mobile Money "
                "suffit — c'est l'opérateur qui a vérifié votre identité. Si un "
                "échange est nécessaire, nous vous contacterons.",
                style: AppTextStyles.greyMedium14,
              ),
            ),

            if (etat.motif.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(
                    AppDimensions.radiusInner,
                  ),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Raison", style: AppTextStyles.greyMedium14),
                    const SizedBox(height: 2),
                    Text(etat.motif, style: AppTextStyles.greyMedium14),
                  ],
                ),
              ),
            ],

            if (etat.peutDemander) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _occupe ? null : _demander,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondaryVariant,
                    foregroundColor: AppColors.onAccent,
                  ),
                  child: Text(
                    _occupe
                        ? "Enregistrement…"
                        : etat.demandes > 0
                        ? "Demander un nouvel examen"
                        : "Demander la vérification",
                  ),
                ),
              ),
            ],

            if (_echec != null) ...[
              const SizedBox(height: 8),
              Text(
                _echec!,
                style: AppTextStyles.greyMedium14.copyWith(
                  color: AppColors.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
