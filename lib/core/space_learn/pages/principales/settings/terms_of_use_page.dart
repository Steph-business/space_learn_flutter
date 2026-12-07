import 'package:flutter/material.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/mentions_legales_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/page_legale.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/refund_policy_page.dart';
import 'package:space_learn_flutter/core/utils/contact.dart';

/// CONDITIONS GÉNÉRALES D'UTILISATION — le texte du site
/// (Stepace_learn_web, src/app/conditions/page.tsx).
///
/// L'ANCIENNE VERSION DE CET ÉCRAN tenait en cinq paragraphes génériques,
/// datés de juillet 2026, sans un mot sur les achats, les paiements, les
/// auteurs ni les remboursements — et elle ne disait pas la même chose que le
/// site. Un même service ne peut pas avoir deux contrats selon l'écran où on
/// le lit.
///
/// CHAQUE CHIFFRE VIENT DU CODE (space_learn_livres), relu le 21 septembre
/// 2026 :
///   prix minimum 2 000 FCFA          utils/extrait.go
///   commission 20 %                  modules/reversement/service.go
///   retrait dès 1 000 FCFA, 0 frais  modules/reversement/service.go
///   carence de 24 h                  modules/reversement/service.go
///   manuscrit de 10 pages minimum    PAGES_MINIMUM_PUBLICATION
/// Ils sont réglables par configuration : les changer en production impose de
/// changer ce texte — ici ET sur le site.
class TermsOfUsePage extends StatelessWidget {
  /// Injectable pour les tests ; le défaut interroge le serveur. Seul l'article
  /// 12 (droit applicable) en dépend : il est saisi dans l'administration, la
  /// même source que le site.
  final Future<Map<String, String>> Function()? lire;

  const TermsOfUsePage({super.key, this.lire});

  @override
  Widget build(BuildContext context) {
    return TextesLegauxChargeur(
      lire: lire,
      construire: (context, textes) => _page(textes),
    );
  }

  Widget _page(Map<String, String> textes) {
    return PageLegale(
      titreBarre: "Conditions d'utilisation",
      titre: "Conditions générales d'utilisation",
      miseAJour: "21 septembre 2026",
      sections: [
        const SectionLegale(
          titre: "1. Objet",
          corps:
              "Space Learn est une plateforme de découverte, d'achat, de "
              "lecture et de publication de livres numériques. Les présentes "
              "conditions régissent l'utilisation du site et des applications "
              "mobiles Space Learn, par les lecteurs comme par les auteurs. "
              "Utiliser le service implique de les accepter.",
        ),
        const SectionLegale(
          titre: "2. Le compte",
          corps:
              "La création d'un compte est gratuite. Elle demande une adresse "
              "électronique valide, vérifiée par un code, ou une connexion par "
              "Google. Vous vous engagez à fournir des informations exactes et "
              "à garder votre mot de passe confidentiel : toute action faite "
              "depuis votre compte est réputée faite par vous.\n\n"
              "Chaque compte est personnel. Vous choisissez à l'inscription un "
              "profil de lecteur ou d'auteur, que vous pouvez changer ensuite.\n\n"
              "Vous pouvez fermer votre compte à tout moment depuis vos "
              "réglages. La fermeture est immédiate ; vos données personnelles "
              "sont effacées trente jours plus tard, et vous reconnecter "
              "pendant ce délai annule la fermeture. Un compte auquel il reste "
              "de l'argent à verser n'est pas effacé avant ce versement.",
        ),
        const SectionLegale(
          titre: "3. Acheter et lire",
          corps:
              "Chaque livre payant propose un aperçu gratuit, tiré de ses "
              "premières pages, pour décider avant d'acheter. Le prix affiché "
              "est celui qui est facturé.\n\n"
              "Un livre acheté entre dans votre bibliothèque et y reste. Il "
              "peut en être retiré dans un seul cas : s'il vous est "
              "intégralement remboursé (voir l'article 5). Il est destiné à "
              "votre usage personnel : vous ne pouvez ni le copier, ni le "
              "partager, ni le revendre.",
        ),
        const SectionLegale(
          titre: "4. Paiements",
          corps:
              "Les paiements sont traités par notre prestataire de paiement : "
              "Mobile Money et cartes bancaires, selon ce que propose sa page "
              "de paiement. Vos coordonnées de paiement lui sont remises "
              "directement ; nos serveurs n'en conservent que la référence de "
              "transaction.\n\n"
              "Un livre ne vous est remis qu'une fois le paiement confirmé par "
              "l'opérateur. Un paiement qui n'aboutit pas n'est pas débité par "
              "Space Learn ; vous en êtes prévenu et pouvez réessayer.",
        ),
        SectionLegale(
          titre: "5. Remboursements",
          corps:
              "Vous pouvez demander le remboursement d'un achat. Chaque demande "
              "est examinée par notre équipe, qui peut l'accepter en tout ou en "
              "partie, ou la refuser en indiquant son motif. Un remboursement "
              "intégral retire le livre de votre bibliothèque. Les modalités "
              "complètes figurent dans la politique de remboursement.",
          enPlus: [
            LienLegal(
              libelle: "Politique de remboursement",
              vers: (_) => const RefundPolicyPage(),
            ),
          ],
        ),
        const SectionLegale(
          titre: "6. Publier en tant qu'auteur",
          corps:
              "En publiant un livre, vous déclarez en détenir les droits, ou "
              "être autorisé à le diffuser. Vous restez propriétaire de votre "
              "œuvre ; vous accordez à Space Learn le droit de la présenter, "
              "d'en diffuser un aperçu gratuit et de la vendre sur la "
              "plateforme.\n\n"
              "Un livre payant ne peut être proposé à moins de 2 000 FCFA ; "
              "vous pouvez aussi le publier gratuitement. Un manuscrit doit "
              "compter au moins dix pages pour être mis en vente, et un même "
              "fichier ne peut pas être vendu sous deux titres différents.\n\n"
              "La plateforme retient une commission de 20 % sur chaque vente. "
              "Le reste est porté au crédit de votre solde dès que le paiement "
              "est confirmé. Vous pouvez en demander le virement vers votre "
              "numéro Mobile Money à partir de 1 000 FCFA, sans frais. Après un "
              "changement de ce numéro, les virements sont suspendus "
              "vingt-quatre heures : c'est une protection contre le "
              "détournement de vos gains.\n\n"
              "Quand une vente est remboursée à son acheteur, la part que vous "
              "aviez perçue sur cette vente est retirée de votre solde, en "
              "proportion du montant remboursé.",
        ),
        const SectionLegale(
          titre: "7. Ce qui est interdit",
          enPlus: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PuceLegale(
                  "publier une œuvre dont vous ne détenez pas les droits ;",
                ),
                PuceLegale("copier, diffuser ou revendre un livre acheté ;"),
                PuceLegale(
                  "publier des contenus illicites, haineux, harcelants, ou "
                  "portant atteinte à la vie privée d'autrui, dans les livres "
                  "comme dans les avis, les salons de discussion et les "
                  "messages ;",
                ),
                PuceLegale("usurper l'identité d'une autre personne ;"),
                PuceLegale(
                  "chercher à contourner la sécurité du service, à accéder aux "
                  "données d'autrui ou à perturber son fonctionnement ;",
                ),
                PuceLegale(
                  "obtenir un remboursement de manière abusive, notamment en "
                  "demandant le remboursement d'un livre acheté dans ce seul "
                  "but.",
                ),
              ],
            ),
          ],
        ),
        const SectionLegale(
          titre: "8. Suspension et fermeture de compte",
          corps:
              "En cas de manquement aux présentes conditions, Space Learn peut "
              "retirer un contenu, suspendre un compte ou le fermer. Un livre "
              "retiré n'est plus proposé à la vente ; il n'est pas supprimé et "
              "peut être rétabli.",
          enPlus: [
            DecisionAValider(
              "la procédure applicable avant une suspension — avertissement "
              "préalable, délai de réponse, voie de recours — et le sort des "
              "sommes dues à un auteur dont le compte est fermé pour "
              "manquement restent à définir.",
            ),
          ],
        ),
        const SectionLegale(
          titre: "9. Propriété intellectuelle",
          corps:
              "Les livres, couvertures et textes publiés restent la propriété "
              "de leurs auteurs. La marque, le logo et l'interface de Space "
              "Learn appartiennent à son éditeur. Toute reproduction non "
              "autorisée est interdite.",
        ),
        const SectionLegale(
          titre: "10. Responsabilité",
          corps:
              "Space Learn met tout en œuvre pour assurer la disponibilité du "
              "service et la conservation de vos achats, sans pouvoir garantir "
              "une disponibilité ininterrompue. Chaque auteur est responsable "
              "du contenu qu'il publie.",
          enPlus: [
            DecisionAValider(
              "l'étendue et les limites de la responsabilité de l'éditeur "
              "dépendent du droit applicable : elles doivent être rédigées avec "
              "un conseil juridique. Aucune limitation n'est affirmée ici tant "
              "que ce travail n'est pas fait.",
            ),
          ],
        ),
        const SectionLegale(
          titre: "11. Modification des conditions",
          corps:
              "Ces conditions peuvent évoluer. La date de dernière mise à jour "
              "figure en tête de page ; une modification importante vous sera "
              "signalée.",
        ),
        SectionLegale(
          titre: "12. Droit applicable et contact",
          enPlus: [
            ACompleter(
              libelle: "Droit applicable et juridiction compétente",
              quoi: "droit applicable et tribunal compétent",
              valeur: textes['legal_droit_applicable'],
            ),
            const ParagrapheLegal(
              "Pour toute question, écrivez-nous à $adresseContact. Les "
              "informations sur l'éditeur figurent dans les mentions légales.",
            ),
            LienLegal(
              libelle: "Mentions légales",
              vers: (_) => const MentionsLegalesPage(),
            ),
          ],
        ),
      ],
    );
  }
}
