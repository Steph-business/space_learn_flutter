import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/remboursementService.dart';
import 'package:space_learn_flutter/core/space_learn/data/model/remboursement_model.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/remboursements/mes_remboursements_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/widgets/communs/etat_de_page.dart';
import 'package:space_learn_flutter/core/themes/app_colors.dart';
import 'package:space_learn_flutter/core/themes/app_dimensions.dart';
import 'package:space_learn_flutter/core/utils/app_notifications.dart';
import 'package:space_learn_flutter/core/utils/message_erreur.dart';
import 'package:space_learn_flutter/core/utils/token_storage.dart';

/// DEMANDER UN REMBOURSEMENT, depuis le livre qu'on tient en main.
///
/// Le montant remboursable affiché est celui que le SERVEUR a calculé. Le
/// lecteur peut demander moins — un geste partiel —, jamais plus : le champ
/// est borné ici pour le confort, et le serveur le re-borne de toute façon.
///
/// UN SEUL ENVOI. Le bouton se verrouille au premier appui ; et si deux
/// requêtes partaient quand même, le serveur n'en garderait qu'une et
/// renverrait la première — affichée ici comme un succès, pas comme une erreur.
class DemanderRemboursementPage extends StatefulWidget {
  final String livreId;
  final RemboursementService? service;

  const DemanderRemboursementPage({
    super.key,
    required this.livreId,
    this.service,
  });

  @override
  State<DemanderRemboursementPage> createState() =>
      _DemanderRemboursementPageState();
}

class _DemanderRemboursementPageState extends State<DemanderRemboursementPage> {
  static const _motifMin = 10;
  static const _motifMax = 1000;

  late final RemboursementService _service =
      widget.service ?? RemboursementService();

  final _motif = TextEditingController();
  final _montant = TextEditingController();

  EligibiliteRemboursement? _elig;
  Object? _erreur;
  bool _chargement = true;
  bool _partiel = false;
  bool _envoi = false;

  @override
  void initState() {
    super.initState();
    _charger();
    _motif.addListener(() => setState(() {}));
    _montant.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _motif.dispose();
    _montant.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final jeton = await TokenStorage.getToken() ?? '';
      final e = await _service.eligibilite(jeton, widget.livreId);
      if (mounted) setState(() => _elig = e);
    } catch (e) {
      if (mounted) setState(() => _erreur = e);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  bool get _motifValide {
    final n = _motif.text.trim().length;
    return n >= _motifMin && n <= _motifMax;
  }

  /// Le franc CFA n'a pas de centimes : le champ n'accepte que des chiffres.
  double? get _montantSaisi => double.tryParse(_montant.text);

  bool get _montantValide {
    if (!_partiel) return true;
    final m = _montantSaisi;
    return m != null && m > 0 && _elig != null && m <= _elig!.remboursable;
  }

  Future<void> _envoyer() async {
    if (_envoi || !_motifValide || !_montantValide || _elig == null) return;
    setState(() => _envoi = true);
    try {
      final jeton = await TokenStorage.getToken() ?? '';
      final resultat = await _service.demander(
        token: jeton,
        livreId: _elig!.livreId,
        motif: _motif.text.trim(),
        montant: _partiel ? _montantSaisi : null,
      );
      if (!mounted) return;
      AppNotifications.showSnackBar(
        context,
        message: resultat.dejaOuverte
            ? 'Une demande était déjà en cours pour cet achat : la voici.'
            : 'Votre demande a été envoyée.',
        isSuccess: true,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => MesRemboursementsPage(service: widget.service),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      AppNotifications.showSnackBar(
        context,
        message: messageLisible(
          e,
          repli: "La demande n'a pas pu être envoyée.",
        ),
        isError: true,
      );
      setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.scaffoldBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.accentInk),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Demander un remboursement',
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.screenPadding),
        children: [
          Text(
            'Expliquez ce qui ne va pas. Notre équipe examine chaque demande et '
            'vous prévient à chaque étape.',
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          _contenu(),
        ],
      ),
    );
  }

  Widget _contenu() {
    if (_chargement) return const SqueletteDeListe(nombre: 1, hauteur: 260);

    final erreur = _erreur;
    if (erreur != null) {
      if (erreur is RemboursementException && erreur.achatIntrouvable) {
        return const EtatDePage(
          icone: Icons.menu_book_outlined,
          titre: 'Aucun achat trouvé pour ce livre',
          texte:
              "Seul un livre acheté avec ce compte peut faire l'objet d'une demande.",
        );
      }
      return EtatDePage.erreur(erreur, onReessayer: _charger);
    }

    final e = _elig!;
    if (e.demandeEnCours != null) {
      return EtatDePage(
        icone: Icons.hourglass_top_rounded,
        titre: 'Une demande est déjà en cours',
        texte:
            '« ${e.titreLivre} » : '
            '${StatutRemboursement.libelle(e.demandeEnCours!.statut)}.',
        libelleAction: 'Suivre cette demande',
        onAction: () => Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => MesRemboursementsPage(service: widget.service),
          ),
        ),
      );
    }
    if (!e.possible) {
      return EtatDePage(
        icone: Icons.block_rounded,
        titre: 'Demande impossible pour cet achat',
        texte: e.raison ?? "Cet achat ne peut pas faire l'objet d'une demande.",
      );
    }
    return _formulaire(e);
  }

  Widget _formulaire(EligibiliteRemboursement e) {
    final aide = GoogleFonts.poppins(fontSize: 12, color: AppColors.textHint);
    final longueur = _motif.text.trim().length;

    return Container(
      padding: const EdgeInsets.all(AppDimensions.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            e.titreLivre,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Payé ${fcfa(e.montantInitial)}'
            '${e.dejaRembourse > 0 ? ' · déjà remboursé ${fcfa(e.dejaRembourse)}' : ''}'
            ' · remboursable ${fcfa(e.remboursable)}',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _motif,
            maxLength: _motifMax,
            maxLines: 5,
            minLines: 3,
            decoration: InputDecoration(
              labelText: "Que s'est-il passé ?",
              hintText:
                  "Par exemple : le fichier ne s'ouvre pas, le contenu ne "
                  'correspond pas à la description…',
              helperText: longueur < _motifMin
                  ? 'Au moins $_motifMin caractères.'
                  : null,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          RadioListTile<bool>(
            contentPadding: EdgeInsets.zero,
            value: false,
            groupValue: _partiel,
            onChanged: (v) => setState(() => _partiel = v ?? false),
            title: Text(
              'Tout ce qui est remboursable (${fcfa(e.remboursable)})',
              style: GoogleFonts.poppins(fontSize: 13.5),
            ),
          ),
          RadioListTile<bool>(
            contentPadding: EdgeInsets.zero,
            value: true,
            groupValue: _partiel,
            onChanged: (v) => setState(() => _partiel = v ?? false),
            title: Text(
              'Une partie seulement',
              style: GoogleFonts.poppins(fontSize: 13.5),
            ),
          ),
          if (_partiel)
            TextField(
              controller: _montant,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Montant en FCFA',
                helperText: 'Entre 1 et ${fcfa(e.remboursable)}.',
                errorText: _montant.text.isNotEmpty && !_montantValide
                    ? 'Montant hors limites.'
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            'Un remboursement intégral retire le livre de votre bibliothèque. '
            'Un remboursement partiel vous le laisse.',
            style: aide,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: (_envoi || !_motifValide || !_montantValide)
                  ? null
                  : _envoyer,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onAccent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppDimensions.radiusSmall,
                  ),
                ),
              ),
              child: Text(_envoi ? 'Envoi…' : 'Envoyer la demande'),
            ),
          ),
        ],
      ),
    );
  }
}
