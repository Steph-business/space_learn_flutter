import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:space_learn_flutter/core/themes/app_colors.dart';
import 'package:space_learn_flutter/core/themes/app_dimensions.dart';
import 'package:space_learn_flutter/core/themes/app_text_styles.dart';
import 'package:space_learn_flutter/core/utils/token_storage.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/editorial_service.dart';

/// LA VÉRIFICATION D'IDENTITÉ, VUE PAR L'AUTEUR, EN TÊTE DE SON ACCUEIL.
///
/// CE BLOC NE DEMANDE JAMAIS DE PIÈCE D'IDENTITÉ, et il n'a aucun champ pour
/// en envoyer une : la plateforme n'en conserve aucune. Une phrase courte le
/// dit, pour qu'un auteur n'aille pas en envoyer une par message.
///
/// ─────────────────────────────────────────────────────────────────────────
/// IL NE RESTE PAS EN PLACE INDÉFINIMENT.
///
/// L'ancienne version affichait, à chaque ouverture de l'accueil, une carte
/// de six lignes — y compris quand l'auteur n'avait plus rien à faire (demande
/// en attente, identité déjà vérifiée). Désormais :
///
///   • en attente ou vérifiée : une seule ligne, avec une croix ;
///   • à demander ou refusée : une carte courte avec le bouton, et une croix ;
///   • la croix masque le bloc POUR CET ÉTAT. S'il change — demande acceptée,
///     refusée, retirée — le bloc revient une fois, avec la nouvelle
///     information. Le choix est gardé sur l'appareil, par compte.
///
/// Si le dispositif n'est pas déployé ou ne répond pas, le bloc disparaît :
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

  /// L'état pour lequel l'auteur a fermé le bloc, lu sur l'appareil.
  String? _etatMasque;
  String _cleMasque = 'verification_masquee';

  @override
  void initState() {
    super.initState();
    _charger();
  }

  /// Le nom de l'état, tel que la croix le retient. Une demande jamais faite
  /// a un état vide sur le serveur : on lui donne un nom pour pouvoir la
  /// masquer aussi.
  static String _nomEtat(MaVerification e) =>
      e.verifiee ? 'verifiee' : (e.etat.isEmpty ? 'aucune' : e.etat);

  Future<void> _charger() async {
    try {
      final token = await TokenStorage.getToken();
      if (token == null) {
        if (mounted) setState(() => _illisible = true);
        return;
      }
      final idCompte = await TokenStorage.getUserId();
      _cleMasque = 'verification_masquee_${idCompte ?? ''}';
      final prefs = await SharedPreferences.getInstance();
      final masque = prefs.getString(_cleMasque);

      final etat = await _service.maVerification(token);
      if (!mounted) return;
      setState(() {
        _etat = etat;
        _etatMasque = masque;
      });
    } catch (_) {
      if (mounted) setState(() => _illisible = true);
    }
  }

  Future<void> _masquer() async {
    final etat = _etat;
    if (etat == null) return;
    final nom = _nomEtat(etat);
    setState(() => _etatMasque = nom);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cleMasque, nom);
    } catch (_) {
      // Non retenu : le bloc reviendra à la prochaine ouverture, sans plus.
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
    // l'y trouve pas. Il vient AVANT les retours anticipés, sans quoi un bloc
    // qui commence invisible ne s'abonnerait jamais.

    final etat = _etat;
    if (_illisible || etat == null) return const SizedBox.shrink();
    if (_etatMasque == _nomEtat(etat)) return const SizedBox.shrink();

    // VÉRIFIÉE : une ligne. Rien à faire.
    if (etat.verifiee) {
      return _ligne(
        icone: Icons.verified_rounded,
        couleur: AppColors.success,
        titre: "Identité vérifiée",
        texte: "Aucune pièce n'est conservée.",
      );
    }

    // EN ATTENTE : une ligne. Rien à faire non plus.
    if (!etat.peutDemander && etat.motif.isEmpty) {
      return _ligne(
        icone: Icons.hourglass_top_rounded,
        couleur: AppColors.secondaryVariant,
        titre: "Vérification en cours",
        texte: "Nous vous répondons dès qu'elle est examinée.",
      );
    }

    // À DEMANDER, OU REFUSÉE : une carte courte, avec le bouton.
    final refusee = etat.motif.isNotEmpty;
    return _cadre(
      couleur: refusee ? AppColors.warning : AppColors.secondaryVariant,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _entete(
            icone: refusee
                ? Icons.info_outline_rounded
                : Icons.verified_user_outlined,
            couleur: refusee ? AppColors.warning : AppColors.secondaryVariant,
            titre: refusee
                ? "Vérification non accordée"
                : "Faites vérifier votre identité",
            texte: refusee
                ? etat.motif
                : "Cela rassure vos lecteurs. Aucune pièce d'identité "
                      "ne vous sera demandée.",
          ),
          if (etat.peutDemander) ...[
            const SizedBox(height: 10),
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
              style: AppTextStyles.greyMedium13.copyWith(
                color: AppColors.error,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Une seule ligne : icône, titre, phrase courte, croix.
  Widget _ligne({
    required IconData icone,
    required Color couleur,
    required String titre,
    required String texte,
  }) {
    return _cadre(
      couleur: couleur,
      enfant: _entete(
        icone: icone,
        couleur: couleur,
        titre: titre,
        texte: texte,
      ),
    );
  }

  Widget _entete({
    required IconData icone,
    required Color couleur,
    required String titre,
    required String texte,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icone, size: 20, color: couleur),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titre, style: AppTextStyles.cardTitle),
              const SizedBox(height: 2),
              Text(texte, style: AppTextStyles.greyMedium13),
            ],
          ),
        ),
        // La croix : masque le bloc pour cet état.
        Semantics(
          button: true,
          label: "Masquer",
          child: InkWell(
            onTap: _masquer,
            borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _cadre({required Color couleur, required Widget enfant}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        decoration: BoxDecoration(
          color: couleur.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(AppDimensions.radiusInner),
          border: Border.all(color: couleur.withValues(alpha: 0.25)),
        ),
        child: enfant,
      ),
    );
  }
}
