/// Les remboursements, tels que le serveur les décrit
/// (space_learn_livres, modules/remboursement).
///
/// CE MODÈLE NE CALCULE AUCUN MONTANT. Ce qui est remboursable, ce qui a été
/// rendu : tout vient du serveur. L'application affiche ; elle ne décide
/// jamais d'une somme.
///
/// LES LIBELLÉS SONT CEUX DU SITE (Stepace_learn_web, src/lib/remboursements.ts).
/// Un acheteur qui ouvre sa demande sur son téléphone puis sur son ordinateur
/// doit lire les mêmes mots pour le même état.
library;

double _nombre(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '') ?? 0;
}

DateTime? _date(dynamic v) =>
    v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

/// Les états d'une demande, écrits comme le serveur les écrit.
class StatutRemboursement {
  static const demande = 'demande';
  static const enVerification = 'en_verification';
  static const approuve = 'approuve';
  static const enTraitement = 'en_traitement';
  static const effectue = 'effectue';
  static const refuse = 'refuse';
  static const echec = 'echec';
  static const annule = 'annule';

  /// Une demande qui attend encore son issue.
  static bool enCours(String s) =>
      !const {effectue, refuse, annule}.contains(s);

  /// Un statut ne s'affiche jamais brut.
  static String libelle(String s) => switch (s) {
    demande => 'Demande envoyée',
    enVerification => "En cours d'examen",
    approuve => 'Approuvé',
    enTraitement => 'Versement en cours',
    effectue => 'Remboursé',
    refuse => 'Refusé',
    echec => 'Versement à renouveler',
    annule => 'Demande retirée',
    _ => s,
  };

  /// Ce que le statut signifie pour l'acheteur, en une phrase.
  static String explication(String s) => switch (s) {
    demande =>
      'Votre demande a été reçue. Elle sera examinée par notre équipe.',
    enVerification => 'Notre équipe examine votre demande.',
    approuve =>
      'Votre remboursement a été accepté. Le versement va être effectué.',
    enTraitement => "Le versement est en cours auprès de l'opérateur.",
    effectue => "L'argent vous a été rendu.",
    refuse =>
      "Votre demande n'a pas été acceptée. Le motif est indiqué ci-dessous.",
    echec =>
      "Le versement n'a pas encore abouti. Rien n'est perdu : une nouvelle tentative va être faite.",
    annule => 'Vous avez retiré cette demande.',
    _ => '',
  };
}

String libelleMethode(String? m) => switch (m) {
  'mobile_money' => 'Mobile Money',
  'cinetpay' => 'CinetPay',
  'autre' => 'Autre moyen',
  _ => m ?? '',
};

class RemboursementModel {
  final String id;
  final String paiementId;
  final String livreId;
  final String statut;
  final double montantInitial;
  final double montantDemande;
  final double montantApprouve;
  final double montantRembourse;
  final String devise;
  final String motif;
  final String? commentaireAdmin;
  final String? methode;
  final String? referenceTransaction;
  final DateTime? demandeLe;
  final DateTime? finaliseLe;
  final String? titreLivre;

  const RemboursementModel({
    required this.id,
    required this.paiementId,
    required this.livreId,
    required this.statut,
    required this.montantInitial,
    required this.montantDemande,
    required this.montantApprouve,
    required this.montantRembourse,
    required this.devise,
    required this.motif,
    this.commentaireAdmin,
    this.methode,
    this.referenceTransaction,
    this.demandeLe,
    this.finaliseLe,
    this.titreLivre,
  });

  factory RemboursementModel.fromJson(Map<String, dynamic> j) =>
      RemboursementModel(
        id: j['id']?.toString() ?? '',
        paiementId: j['paiement_id']?.toString() ?? '',
        livreId: j['livre_id']?.toString() ?? '',
        statut: j['statut']?.toString() ?? '',
        montantInitial: _nombre(j['montant_initial']),
        montantDemande: _nombre(j['montant_demande']),
        montantApprouve: _nombre(j['montant_approuve']),
        montantRembourse: _nombre(j['montant_rembourse']),
        devise: j['devise']?.toString() ?? 'XOF',
        motif: j['motif']?.toString() ?? '',
        commentaireAdmin: _texte(j['commentaire_admin']),
        methode: _texte(j['methode']),
        referenceTransaction: _texte(j['reference_transaction']),
        demandeLe: _date(j['demande_le']),
        finaliseLe: _date(j['finalise_le']),
        titreLivre: _texte(j['titre_livre']),
      );

  bool get enCours => StatutRemboursement.enCours(statut);

  /// Seule une demande pas encore examinée peut être retirée — c'est la règle
  /// du serveur, dite ici pour ne pas proposer un bouton qu'il refuserait.
  bool get annulable => statut == StatutRemboursement.demande;

  RemboursementModel remplacePar(RemboursementModel autre) =>
      RemboursementModel(
        id: autre.id,
        paiementId: autre.paiementId,
        livreId: autre.livreId,
        statut: autre.statut,
        montantInitial: autre.montantInitial,
        montantDemande: autre.montantDemande,
        montantApprouve: autre.montantApprouve,
        montantRembourse: autre.montantRembourse,
        devise: autre.devise,
        motif: autre.motif,
        commentaireAdmin: autre.commentaireAdmin,
        methode: autre.methode,
        referenceTransaction: autre.referenceTransaction,
        demandeLe: autre.demandeLe,
        finaliseLe: autre.finaliseLe,
        // Une action ne renvoie pas le titre : on garde celui de la liste.
        titreLivre: autre.titreLivre ?? titreLivre,
      );
}

String? _texte(dynamic v) {
  final t = v?.toString().trim();
  return (t == null || t.isEmpty) ? null : t;
}

class EvenementRemboursement {
  final String id;
  final int rang;
  final String versStatut;
  final String? commentaire;
  final DateTime? creeLe;

  const EvenementRemboursement({
    required this.id,
    required this.rang,
    required this.versStatut,
    this.commentaire,
    this.creeLe,
  });

  factory EvenementRemboursement.fromJson(Map<String, dynamic> j) =>
      EvenementRemboursement(
        id: j['id']?.toString() ?? '',
        rang: (j['rang'] as num?)?.toInt() ?? 0,
        versStatut: j['vers_statut']?.toString() ?? '',
        commentaire: _texte(j['commentaire']),
        creeLe: _date(j['cree_le']),
      );
}

/// Ce qu'un acheteur peut demander sur un achat, calculé par le serveur.
class EligibiliteRemboursement {
  final String paiementId;
  final String livreId;
  final String titreLivre;
  final double montantInitial;
  final double dejaRembourse;
  final double remboursable;
  final bool possible;
  final String? raison;
  final RemboursementModel? demandeEnCours;

  const EligibiliteRemboursement({
    required this.paiementId,
    required this.livreId,
    required this.titreLivre,
    required this.montantInitial,
    required this.dejaRembourse,
    required this.remboursable,
    required this.possible,
    this.raison,
    this.demandeEnCours,
  });

  factory EligibiliteRemboursement.fromJson(Map<String, dynamic> j) =>
      EligibiliteRemboursement(
        paiementId: j['paiement_id']?.toString() ?? '',
        livreId: j['livre_id']?.toString() ?? '',
        titreLivre: j['titre_livre']?.toString() ?? '',
        montantInitial: _nombre(j['montant_initial']),
        dejaRembourse: _nombre(j['deja_rembourse']),
        remboursable: _nombre(j['remboursable']),
        possible: j['possible'] == true,
        raison: _texte(j['raison']),
        demandeEnCours: j['demande_en_cours'] is Map<String, dynamic>
            ? RemboursementModel.fromJson(j['demande_en_cours'])
            : null,
      );
}
