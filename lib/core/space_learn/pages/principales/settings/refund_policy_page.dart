import 'package:flutter/material.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/remboursements/mes_remboursements_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/page_legale.dart';
import 'package:space_learn_flutter/core/utils/contact.dart';

/// POLITIQUE DE REMBOURSEMENT — le texte du site
/// (Stepace_learn_web, src/app/politique-de-remboursement/page.tsx).
///
/// Chaque phrase décrit ce que fait le module de remboursement du serveur
/// (space_learn_livres, modules/remboursement), et rien d'autre. Les règles
/// que l'équipe n'a pas arrêtées sont signalées comme telles : un délai ou un
/// seuil annoncé ici et absent du code serait une promesse que personne ne
/// tiendrait.
///
/// Seuls changent les chemins : « Réglages → Achats » au lieu d'une adresse
/// de page, et l'adresse de contact au lieu de la page Contact du site.
class RefundPolicyPage extends StatelessWidget {
  const RefundPolicyPage({super.key});

  static const String derniereMiseAJour = "21 septembre 2026";

  @override
  Widget build(BuildContext context) {
    return PageLegale(
      titreBarre: "Remboursements",
      titre: "Politique de remboursement",
      miseAJour: derniereMiseAJour,
      sections: [
        const SectionLegale(
          titre: "1. Qui peut demander un remboursement",
          corps:
              "Toute personne qui a acheté un livre avec son compte Space Learn "
              "peut demander à être remboursée de cet achat. La demande ne peut "
              "porter que sur un achat réellement réglé : une commande "
              "abandonnée ou refusée par l'opérateur n'a rien coûté, et il n'y "
              "a donc rien à rembourser. Un livre gratuit ne peut pas faire "
              "l'objet d'une demande.",
        ),
        SectionLegale(
          titre: "2. Comment faire la demande",
          corps:
              "Ouvrez votre bibliothèque, choisissez le livre concerné, puis "
              "« Un problème avec cet achat ? ». Décrivez ce qui ne va pas — le "
              "fichier ne s'ouvre pas, le contenu ne correspond pas à la "
              "description, un achat fait par erreur… — et indiquez si vous "
              "demandez le remboursement de la totalité, ou d'une partie "
              "seulement.\n\n"
              "Une seule demande peut être en cours pour un même achat. Si vous "
              "en envoyez une seconde par erreur, c'est la première qui vous "
              "est présentée : aucune demande n'est dupliquée.\n\n"
              "Tant que notre équipe n'a pas commencé à l'examiner, vous pouvez "
              "retirer votre demande depuis Réglages → Achats → Mes "
              "remboursements.",
          enPlus: [
            LienLegal(
              libelle: "Mes remboursements",
              vers: (_) => const MesRemboursementsPage(),
            ),
          ],
        ),
        const SectionLegale(
          titre: "3. Comment la demande est examinée",
          corps:
              "Chaque demande est examinée par une personne de l'équipe Space "
              "Learn : aucune décision n'est automatique. Elle peut accepter la "
              "demande, en tout ou en partie, ou la refuser. Un refus est "
              "toujours accompagné de son motif, que vous lisez dans votre "
              "espace.\n\n"
              "Vous êtes prévenu à chaque étape :",
          enPlus: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PuceLegale("Demande envoyée — votre demande a été reçue ;"),
                PuceLegale("En cours d'examen — notre équipe l'étudie ;"),
                PuceLegale("Approuvé — le montant accordé vous est indiqué ;"),
                PuceLegale("Versement en cours — l'argent est en route ;"),
                PuceLegale("Remboursé — l'argent vous a été rendu ;"),
                PuceLegale("Refusé — avec le motif du refus."),
              ],
            ),
            DecisionAValider(
              "les conditions d'acceptation d'une demande — délai maximal "
              "après l'achat, part du livre déjà lue au-delà de laquelle un "
              "remboursement serait refusé, motifs recevables — ne sont pas "
              "encore arrêtées. En attendant, chaque demande est étudiée au cas "
              "par cas.",
            ),
          ],
        ),
        const SectionLegale(
          titre: "4. Le montant remboursé",
          corps:
              "Le montant remboursé ne peut jamais dépasser ce que vous avez "
              "payé, déduction faite de ce qui vous a déjà été rendu sur le même "
              "achat. Ce calcul est fait par nos serveurs à partir de l'achat "
              "enregistré ; il ne dépend d'aucune saisie.\n\n"
              "La somme versée est exactement celle qui a été accordée. Elle "
              "vous est rendue par Mobile Money, ou par l'intermédiaire de "
              "CinetPay, notre prestataire de paiement. La référence de la "
              "transaction figure dans le détail de votre demande une fois le "
              "versement effectué.",
        ),
        const SectionLegale(
          titre: "5. Ce que devient le livre",
          corps:
              "Remboursement intégral : le livre est retiré de votre "
              "bibliothèque. Vous pourrez l'acheter de nouveau plus tard si "
              "vous le souhaitez.\n\n"
              "Remboursement partiel : le livre reste dans votre bibliothèque.",
          enPlus: [
            DecisionAValider(
              "le retrait du livre après un remboursement intégral, et son "
              "maintien après un remboursement partiel, sont la règle appliquée "
              "aujourd'hui par la plateforme. Elle reste à confirmer.",
            ),
          ],
        ),
        const SectionLegale(
          titre: "6. Si le versement n'aboutit pas",
          corps:
              "Il arrive qu'un versement échoue chez l'opérateur. Dans ce cas, "
              "rien n'est perdu : la somme reste due, votre demande l'indique, "
              "et une nouvelle tentative est faite. Une demande en échec ne "
              "peut pas être refusée pour cette raison.",
        ),
        const SectionLegale(
          titre: "7. Pour les auteurs",
          corps:
              "Quand une vente est remboursée, la part que l'auteur avait "
              "perçue sur cette vente est retirée de son solde, en proportion "
              "du montant rendu : si l'acheteur récupère la moitié de son "
              "paiement, l'auteur rend la moitié de ce qu'il avait perçu. Il en "
              "est prévenu par une notification.",
          enPlus: [
            DecisionAValider(
              "la répartition de la somme remboursée entre l'auteur et la "
              "plateforme, et le traitement d'un solde d'auteur qui deviendrait "
              "négatif, restent à arrêter. La règle proportionnelle ci-dessus "
              "est celle appliquée aujourd'hui.",
            ),
          ],
        ),
        const SectionLegale(
          titre: "8. Délais",
          enPlus: [
            DecisionAValider(
              "aucun délai de traitement n'est encore garanti. Les demandes "
              "sont traitées dans l'ordre de leur arrivée.",
            ),
          ],
        ),
        const SectionLegale(
          titre: "9. Droits légaux",
          corps:
              "La présente politique ne limite aucun des droits que la loi vous "
              "reconnaît en tant que consommateur.",
          enPlus: [
            DecisionAValider(
              "l'existence et les conditions d'un droit de rétractation pour "
              "l'achat de contenu numérique, selon le pays de résidence de "
              "l'acheteur, doivent être vérifiées par un conseil juridique "
              "avant d'être décrites ici.",
            ),
          ],
        ),
        const SectionLegale(
          titre: "10. Nous contacter",
          corps:
              "Pour toute question sur une demande, écrivez-nous à "
              "$adresseContact en indiquant le titre du livre concerné. N'y "
              "joignez jamais de mot de passe ni de code reçu par SMS : nous ne "
              "vous les demanderons pas.",
        ),
      ],
    );
  }
}
