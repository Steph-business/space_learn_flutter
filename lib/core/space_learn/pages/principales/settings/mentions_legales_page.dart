import 'package:flutter/material.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/page_legale.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/privacy_policy_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/refund_policy_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/terms_of_use_page.dart';
import 'package:space_learn_flutter/core/utils/contact.dart';

/// MENTIONS LÉGALES — le texte du site
/// (Stepace_learn_web, src/app/mentions-legales/page.tsx).
///
/// AUCUNE INFORMATION D'ENTREPRISE N'EST INVENTÉE ICI. La raison sociale, la
/// forme juridique, l'immatriculation, l'adresse, le directeur de la
/// publication et l'hébergeur ne figurent nulle part dans le code : ils
/// restent des champs « À compléter », visibles, pour ne pas partir dans une
/// version publiée sous une forme qui aurait l'air définitive.
///
/// Les prestataires, eux, sont nommés parce qu'ils sont vérifiables dans le
/// code : Supabase (stockage des fichiers), CinetPay (paiements et virements).
class MentionsLegalesPage extends StatelessWidget {
  const MentionsLegalesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageLegale(
      titreBarre: "Mentions légales",
      titre: "Mentions légales",
      miseAJour: "21 septembre 2026",
      sections: [
        const SectionLegale(
          titre: "1. Éditeur de la plateforme",
          corps: "La plateforme Space Learn est éditée par :",
          enPlus: [
            ACompleter(libelle: "Raison sociale", quoi: "nom de la société"),
            ACompleter(
              libelle: "Forme juridique",
              quoi: "forme juridique et capital social",
            ),
            ACompleter(
              libelle: "Immatriculation",
              quoi: "numéro RCCM ou équivalent",
            ),
            ACompleter(libelle: "Siège social", quoi: "adresse complète"),
            ACompleter(
              libelle: "Directeur de la publication",
              quoi: "nom et qualité",
            ),
            ParagrapheLegal("Contact : $adresseContact"),
          ],
        ),
        const SectionLegale(
          titre: "2. Hébergement",
          enPlus: [
            ACompleter(
              libelle: "Les serveurs de Space Learn sont hébergés par",
              quoi: "nom, adresse et contact de l'hébergeur",
            ),
            ParagrapheLegal(
              "Les fichiers des livres, les couvertures et les photos de "
              "profil sont conservés par Supabase, prestataire de stockage.",
            ),
          ],
        ),
        const SectionLegale(
          titre: "3. Paiements",
          corps:
              "Les paiements et les virements aux auteurs sont assurés par "
              "CinetPay, prestataire de paiement. Les coordonnées de paiement "
              "sont saisies directement sur sa page et ne transitent pas par "
              "les serveurs de Space Learn, qui n'en conservent que la "
              "référence de transaction.",
        ),
        const SectionLegale(
          titre: "4. Propriété intellectuelle",
          corps:
              "Les livres publiés sur Space Learn restent la propriété de leurs "
              "auteurs. La marque, le logo et l'interface de Space Learn sont la "
              "propriété de son éditeur. Toute reproduction non autorisée est "
              "interdite.",
        ),
        SectionLegale(
          titre: "5. Documents associés",
          enPlus: [
            LienLegal(
              libelle: "Conditions générales d'utilisation",
              vers: (_) => const TermsOfUsePage(),
            ),
            LienLegal(
              libelle: "Politique de confidentialité",
              vers: (_) => const PrivacyPolicyPage(),
            ),
            LienLegal(
              libelle: "Politique de remboursement",
              vers: (_) => const RefundPolicyPage(),
            ),
          ],
        ),
      ],
    );
  }
}
