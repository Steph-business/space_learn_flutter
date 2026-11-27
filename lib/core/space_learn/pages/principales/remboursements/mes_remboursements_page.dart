import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/remboursementService.dart';
import 'package:space_learn_flutter/core/space_learn/data/model/remboursement_model.dart';
import 'package:space_learn_flutter/core/space_learn/pages/widgets/communs/etat_de_page.dart';
import 'package:space_learn_flutter/core/themes/app_colors.dart';
import 'package:space_learn_flutter/core/themes/app_dimensions.dart';
import 'package:space_learn_flutter/core/utils/app_notifications.dart';
import 'package:space_learn_flutter/core/utils/message_erreur.dart';
import 'package:space_learn_flutter/core/utils/token_storage.dart';

/// MES REMBOURSEMENTS — le suivi, dans l'application.
///
/// Un lecteur mobile n'avait aucun moyen de suivre une demande : il fallait
/// passer par le site. Cet écran montre les mêmes informations, avec les
/// mêmes mots (voir remboursement_model.dart).
///
/// Ce qui est statique — le titre, l'explication — s'affiche tout de suite.
/// Seule la liste attend le serveur, sous des cartes grises à sa place.
/// L'historique d'une demande n'est demandé que si on l'ouvre.
class MesRemboursementsPage extends StatefulWidget {
  /// Injecté par les tests ; en usage réel, le service par défaut.
  final RemboursementService? service;

  const MesRemboursementsPage({super.key, this.service});

  @override
  State<MesRemboursementsPage> createState() => _MesRemboursementsPageState();
}

class _MesRemboursementsPageState extends State<MesRemboursementsPage> {
  static const _parPage = 20;

  late final RemboursementService _service =
      widget.service ?? RemboursementService();

  List<RemboursementModel> _liste = [];
  bool _suite = false;
  bool _chargement = true;
  bool _chargementSuite = false;
  Object? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = _liste.isEmpty;
      _erreur = null;
    });
    try {
      final jeton = await TokenStorage.getToken() ?? '';
      final page = await _service.mesRemboursements(jeton, limit: _parPage);
      if (!mounted) return;
      setState(() {
        _liste = page.remboursements;
        _suite = page.aUneSuite;
      });
    } catch (e) {
      if (!mounted) return;
      // Une liste déjà affichée reste à l'écran : on la garde, et l'on dit
      // seulement que l'actualisation a échoué.
      if (_liste.isEmpty) {
        setState(() => _erreur = e);
      } else {
        AppNotifications.showSnackBar(
          context,
          message: messageLisible(e, repli: "L'actualisation a échoué."),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _chargerLaSuite() async {
    setState(() => _chargementSuite = true);
    try {
      final jeton = await TokenStorage.getToken() ?? '';
      final page = await _service.mesRemboursements(
        jeton,
        offset: _liste.length,
        limit: _parPage,
      );
      if (!mounted) return;
      setState(() {
        _liste = [..._liste, ...page.remboursements];
        _suite = page.aUneSuite;
      });
    } catch (e) {
      if (mounted) {
        AppNotifications.showSnackBar(
          context,
          message: messageLisible(
            e,
            repli: "La suite n'a pas pu être chargée.",
          ),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _chargementSuite = false);
    }
  }

  /// Une action rend la demande telle qu'elle est désormais écrite : on
  /// remplace la ligne, sans recharger la liste.
  void _remplacer(RemboursementModel maj) {
    setState(() {
      _liste = [
        for (final r in _liste) r.id == maj.id ? r.remplacePar(maj) : r,
      ];
    });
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
          'Mes remboursements',
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _charger,
        color: AppColors.accentInk,
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          children: [
            Text(
              'Chaque demande est examinée par notre équipe ; vous êtes prévenu '
              'à chaque étape. Pour en ouvrir une, allez dans votre bibliothèque '
              'et choisissez le livre concerné.',
              style: GoogleFonts.poppins(
                fontSize: 13.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            ..._contenu(),
          ],
        ),
      ),
    );
  }

  List<Widget> _contenu() {
    if (_chargement) return const [SqueletteDeListe()];
    if (_erreur != null) {
      return [EtatDePage.erreur(_erreur!, onReessayer: _charger)];
    }
    if (_liste.isEmpty) {
      return const [
        EtatDePage(
          icone: Icons.receipt_long_outlined,
          titre: "Aucune demande de remboursement",
          texte:
              "Si un achat pose problème, ouvrez le livre depuis votre "
              "bibliothèque : la demande se fait de là.",
        ),
      ];
    }
    return [
      for (final r in _liste)
        _CarteRemboursement(
          key: ValueKey(r.id),
          remboursement: r,
          service: _service,
          onChange: _remplacer,
        ),
      if (_suite)
        TextButton(
          onPressed: _chargementSuite ? null : _chargerLaSuite,
          child: Text(
            _chargementSuite
                ? 'Chargement…'
                : 'Afficher les demandes plus anciennes',
            style: GoogleFonts.poppins(color: AppColors.accentInk),
          ),
        ),
    ];
  }
}

class _CarteRemboursement extends StatefulWidget {
  final RemboursementModel remboursement;
  final RemboursementService service;
  final ValueChanged<RemboursementModel> onChange;

  const _CarteRemboursement({
    super.key,
    required this.remboursement,
    required this.service,
    required this.onChange,
  });

  @override
  State<_CarteRemboursement> createState() => _CarteRemboursementState();
}

class _CarteRemboursementState extends State<_CarteRemboursement> {
  bool _ouvert = false;
  List<EvenementRemboursement>? _historique;
  bool _annulation = false;

  RemboursementModel get r => widget.remboursement;

  static String _date(DateTime? d) =>
      d == null ? '—' : DateFormat('d MMMM yyyy', 'fr_FR').format(d);

  /// La couleur dit s'il faut attendre, se réjouir ou lire le motif.
  Color get _teinte => switch (r.statut) {
    StatutRemboursement.effectue => AppColors.success,
    StatutRemboursement.refuse || StatutRemboursement.echec => AppColors.error,
    StatutRemboursement.annule => AppColors.textHint,
    _ => AppColors.accentInk,
  };

  Future<void> _basculer() async {
    setState(() => _ouvert = !_ouvert);
    if (!_ouvert || _historique != null) return;
    try {
      final jeton = await TokenStorage.getToken() ?? '';
      final (_, historique) = await widget.service.detail(jeton, r.id);
      if (mounted) setState(() => _historique = historique);
    } catch (e) {
      if (!mounted) return;
      setState(() => _historique = const []);
      AppNotifications.showSnackBar(
        context,
        message: messageLisible(
          e,
          repli: "L'historique n'a pas pu être chargé.",
        ),
        isError: true,
      );
    }
  }

  Future<void> _annuler() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Retirer cette demande ?'),
        content: const Text(
          'Vous pourrez en faire une nouvelle plus tard si besoin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Garder'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;

    setState(() => _annulation = true);
    try {
      final jeton = await TokenStorage.getToken() ?? '';
      final maj = await widget.service.annuler(jeton, r.id);
      widget.onChange(maj);
      if (mounted) {
        AppNotifications.showSnackBar(
          context,
          message: 'Demande retirée.',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted) {
        AppNotifications.showSnackBar(
          context,
          message: messageLisible(
            e,
            repli: "La demande n'a pas pu être retirée.",
          ),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _annulation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    final style = GoogleFonts.poppins(
      fontSize: 13,
      color: AppColors.textSecondary,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(AppDimensions.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.titreLivre ?? 'Livre',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text('Demandé le ${_date(r.demandeLe)}', style: style),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _teinte.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                ),
                child: Text(
                  StatutRemboursement.libelle(r.statut),
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _teinte,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(StatutRemboursement.explication(r.statut), style: style),
          const SizedBox(height: 12),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _chiffre('Prix payé', fcfa(r.montantInitial)),
              _chiffre('Demandé', fcfa(r.montantDemande)),
              _chiffre(
                'Accordé',
                r.montantApprouve > 0 ? fcfa(r.montantApprouve) : '—',
              ),
              _chiffre(
                'Remboursé',
                r.montantRembourse > 0 ? fcfa(r.montantRembourse) : '—',
              ),
            ],
          ),
          if (r.statut == StatutRemboursement.refuse &&
              r.commentaireAdmin != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: Text(
                'Motif du refus : ${r.commentaireAdmin}',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
          // Un Wrap, pas un Row : avec un grand corps de texte (réglage
          // d'accessibilité du téléphone), les deux boutons ne tiennent plus
          // sur une ligne — le second passe dessous au lieu de déborder.
          Wrap(
            children: [
              TextButton(
                onPressed: _basculer,
                child: Text(
                  _ouvert ? 'Masquer le détail' : 'Voir le détail',
                  style: GoogleFonts.poppins(color: AppColors.accentInk),
                ),
              ),
              if (r.annulable)
                TextButton(
                  onPressed: _annulation ? null : _annuler,
                  child: Text(
                    _annulation ? 'Retrait…' : 'Retirer ma demande',
                    style: GoogleFonts.poppins(color: AppColors.textSecondary),
                  ),
                ),
            ],
          ),
          if (_ouvert) ..._detail(style),
        ],
      ),
    );
  }

  List<Widget> _detail(TextStyle style) => [
    Divider(color: AppColors.border),
    Text('Motif : ${r.motif}', style: style),
    if (r.methode != null)
      Text('Moyen : ${libelleMethode(r.methode)}', style: style),
    if (r.referenceTransaction != null)
      SelectableText(
        'Référence de transaction : ${r.referenceTransaction}',
        style: style,
      ),
    if (r.finaliseLe != null)
      Text('Clôturé le ${_date(r.finaliseLe)}', style: style),
    const SizedBox(height: 8),
    if (_historique == null)
      const SqueletteDeListe(nombre: 1, hauteur: 48)
    else if (_historique!.isEmpty)
      Text('Historique indisponible.', style: style)
    else
      for (final e in _historique!)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '${_date(e.creeLe)} · ${StatutRemboursement.libelle(e.versStatut)}'
            '${e.commentaire != null ? ' — ${e.commentaire}' : ''}',
            style: style,
          ),
        ),
  ];

  Widget _chiffre(String titre, String valeur) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        titre,
        style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textHint),
      ),
      Text(
        valeur,
        style: GoogleFonts.poppins(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    ],
  );
}
