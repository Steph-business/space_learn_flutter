import 'package:flutter/material.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/page_legale.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/privacy_policy_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/refund_policy_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/terms_of_use_page.dart';
import 'package:space_learn_flutter/core/utils/contact.dart';

/// MENTIONS LÉGALES — le texte du site
/// (Stepace_learn_web, src/app/mentions-legales/page.tsx).
///
/// AUCUNE INFORMATION D'ENTREPRISE N'EST ÉCRITE ICI. La raison sociale, la
/// forme juridique, l'immatriculation, l'adresse, le directeur de la
/// publication et l'hébergeur viennent du SERVEUR (route publique /api/legal),
/// où l'administration les saisit dans « Textes » — la même source que le
/// site. Une valeur absente laisse un champ « À compléter », visible, pour ne
/// pas partir dans une version publiée sous une forme qui aurait l'air
/// définitive. C'est aussi le repli quand le serveur ne répond pas.
///
/// Une seule chose est écrite en dur : la plateforme est développée par
/// l'équipe de Synergy Network. C'est un fait donné par l'éditeur, et il ne
/// change pas avec une saisie d'administration.
///
/// Les prestataires, eux, sont nommés parce qu'ils sont vérifiables dans le
/// code : Supabase (stockage des fichiers).
class MentionsLegalesPage extends StatelessWidget {
  /// Injectable pour les tests ; le défaut interroge le serveur.
  final Future<Map<String, String>> Function()? lire;

  const MentionsLegalesPage({super.key, this.lire});

  @override
  Widget build(BuildContext context) {
    return TextesLegauxChargeur(
      lire: lire,
      construire: (context, textes) => _page(textes),
    );
  }

  Widget _page(Map<String, String> textes) {
    return PageLegale(
      titreBarre: "Mentions légales",
      titre: "Mentions légales",
      miseAJour: "21 septembre 2026",
      sections: [
        SectionLegale(
          titre: "1. Éditeur de la plateforme",
          corps: "La plateforme Space Learn est éditée par :",
          enPlus: [
            ACompleter(
              libelle: "Raison sociale",
              quoi: "nom de la société",
              valeur: textes['legal_raison_sociale'],
            ),
            ACompleter(
              libelle: "Forme juridique",
              quoi: "forme juridique et capital social",
              valeur: textes['legal_forme_juridique'],
            ),
            ACompleter(
              libelle: "Immatriculation",
              quoi: "numéro RCCM ou équivalent",
              valeur: textes['legal_immatriculation'],
            ),
            ACompleter(
              libelle: "Siège social",
              quoi: "adresse complète",
              valeur: textes['legal_siege_social'],
            ),
            ACompleter(
              libelle: "Directeur de la publication",
              quoi: "nom et qualité",
              valeur: textes['legal_directeur_publication'],
            ),
            const ParagrapheLegal(
              "Conception et développement : la plateforme Space Learn est "
              "développée par l'équipe de Synergy Network.",
            ),
            const ParagrapheLegal("Contact : $adresseContact"),
          ],
        ),
        SectionLegale(
          titre: "2. Hébergement",
          enPlus: [
            ACompleter(
              libelle: "Les serveurs de Space Learn sont hébergés par",
              quoi: "nom, adresse et contact de l'hébergeur",
              valeur: textes['legal_hebergeur'],
            ),
            const ParagrapheLegal(
              "Les fichiers des livres, les couvertures et les photos de "
              "profil sont conservés par Supabase, prestataire de stockage.",
            ),
          ],
        ),
        const SectionLegale(
          titre: "3. Paiements",
          corps:
              "Les paiements et les virements aux auteurs sont assurés par "
              "notre prestataire de paiement. Les coordonnées de paiement "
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
