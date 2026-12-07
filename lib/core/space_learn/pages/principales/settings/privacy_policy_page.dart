import 'package:flutter/material.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/page_legale.dart';
import 'package:space_learn_flutter/core/utils/contact.dart';

/// LA PAGE DE CONFIDENTIALITÉ, ET CE QU'ELLE DISAIT DE FAUX.
///
/// Trois défauts, dont un grave.
///
/// LE GRAVE : « Toutes vos transactions et données personnelles sont cryptées
/// de bout en bout. » C'était faux, et le dépôt le documentait lui-même à
/// vingt lignes d'intervalle — voir l'avertissement de `main.dart`, « Dit tout
/// haut que l'application parle EN CLAIR à une adresse publique » : les deux
/// serveurs écoutent 8083 et 8084 hors du proxy, et « un jeton de session, un
/// mot de passe et un OTP traversent le réseau lisibles par qui écoute le
/// Wi-Fi ». Une application qui encaisse des paiements promettait donc à ses
/// utilisateurs une garantie exactement inverse de ce que son propre code
/// décrit. Ce n'est pas une imprécision de rédaction : c'est la seule phrase
/// de l'application sur laquelle quelqu'un pourrait fonder une décision de
/// confiance.
///
/// La phrase ne revient PAS sous une forme atténuée. On ne remplace pas une
/// promesse fausse par une promesse vague ; on dit ce qui est vrai — le mot de
/// passe n'est pas conservé en clair, aucune coordonnée bancaire ne transite
/// par nos serveurs — et l'on se tait sur le reste. Le jour où le trafic
/// passera en HTTPS *et* où une version reconstruite de l'application sera
/// installée (les deux, dans cet ordre : un APK déjà posé sur un téléphone ne
/// se rattrape pas à distance), la phrase sur le transport pourra être ajoutée.
/// Pas avant.
///
/// LE DEUXIÈME : deux interrupteurs de consentement qui ne consentaient à
/// rien. « Partager les statistiques d'utilisation » et « Recommandations
/// personnalisées » n'étaient lus par personne, n'étaient enregistrés nulle
/// part — ils repartaient à leur valeur d'usine au lancement suivant — et
/// chaque bascule affichait « Préférences mises à jour ». Aucun SDK
/// d'analytique n'existe dans `pubspec.yaml` : il n'y avait pas même de
/// collecte à refuser. Un interrupteur de consentement qui ne gouverne rien
/// est pire que son absence : il fabrique la trace d'un choix qui n'a pas eu
/// lieu. Ils sont retirés. Le jour où une collecte existera, le réglage
/// reviendra AVEC elle.
///
/// LE TROISIÈME : trois paragraphes de remplissage là où le site porte une
/// vraie politique. Le texte ci-dessous est celui du site
/// (`Stepace_learn_web/src/app/politique-de-confidentialite/page.tsx`), moins
/// la même phrase fausse sur le chiffrement, qui y figurait aussi.
///
/// SECTIONS 5 À 8, AJOUTÉES LE 21 SEPTEMBRE 2026, en même temps que sur le
/// site : paiements et remboursements, prestataires, stockage, conservation.
/// Deux d'entre elles sont ADAPTÉES AU TÉLÉPHONE, parce que les faits y
/// diffèrent :
///   6 — l'application télécharge ses POLICES chez Google Fonts (le paquet
///       `google_fonts`, sans police embarquée), là où le site n'y charge que
///       ses icônes ;
///   7 — ce que l'application garde sur le téléphone : la session dans le
///       coffre du système (TokenStorage), les préférences
///       (SharedPreferences), les livres téléchargés (BookCacheService) — et
///       ce que la déconnexion en efface (SessionService.terminer).
/// La section 2 nomme aussi ce que la connexion avec Google transmet — nom,
/// adresse, photo (space_learn_auth, service/google_identite.go) —, sur le
/// site comme ici.
///
/// POURQUOI RECOPIER PLUTÔT QUE POINTER. Un lien vers la politique en ligne
/// serait la bonne réponse — une source unique, corrigible sans reconstruire
/// l'application. Il suppose un site public : le domaine est acheté, le site
/// n'est pas encore déployé. Un lien mort dans une page de confidentialité
/// vaut moins que le texte lui-même. À rebrancher le jour du déploiement.
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  /// La date que porte la politique du site. Les deux doivent rester d'accord.
  static const String _derniereMiseAJour = "21 septembre 2026";

  @override
  Widget build(BuildContext context) {
    return const PageLegale(
      titreBarre: "Confidentialité",
      titre: "Politique de confidentialité",
      miseAJour: _derniereMiseAJour,
      sections: [
        SectionLegale(
          titre: "1. Introduction",
          corps:
              "La présente politique s'applique au site Space Learn et à ses "
              "applications mobiles. Elle décrit les données que nous "
              "recueillons, l'usage que nous en faisons, et les droits dont "
              "vous disposez sur elles.\n\n"
              "Space Learn est développée par l'équipe de Synergy Network. "
              "L'identité de l'éditeur, qui décide de l'usage de vos données, "
              "figure dans les mentions légales.",
        ),
        SectionLegale(
          titre: "2. Données collectées",
          corps:
              "Compte : nom complet, adresse électronique, rôle (lecteur ou "
              "auteur) et identifiant de profil.\n\n"
              "Connexion avec Google, si vous la choisissez : Google nous "
              "transmet votre nom, votre adresse électronique et, s'il y en a "
              "une, votre photo de profil. Nous ne recevons pas votre mot de "
              "passe Google.\n\n"
              "Lecture : progression, marque-pages, ouvrages ajoutés à votre "
              "bibliothèque et historique d'activité.\n\n"
              "Paiement : les références de transaction de notre prestataire de "
              "paiement et de Mobile "
              "Money. Aucune coordonnée bancaire brute n'est conservée sur "
              "nos serveurs.",
        ),
        SectionLegale(
          titre: "3. Conservation et sécurité",
          // CE QUI EST ÉCRIT ICI DOIT ÊTRE VÉRIFIABLE DANS LE CODE.
          //
          // L'empreinte du mot de passe : space_learn_auth, bcrypt à
          // l'inscription comme au changement. Les coordonnées de paiement :
          // le parcours passe par CinetPay, qui les reçoit directement — le
          // serveur ne voit qu'un identifiant de transaction.
          //
          // RIEN sur le transport, tant qu'il n'est pas chiffré : voir
          // l'en-tête de ce fichier.
          corps:
              "Votre mot de passe n'est jamais conservé en clair : nos "
              "serveurs n'en gardent qu'une empreinte irréversible, et "
              "personne — nous compris — ne peut le relire.\n\n"
              "Les paiements sont traités par notre prestataire de paiement : "
              "vos coordonnées de "
              "paiement lui sont remises directement et ne transitent pas "
              "par nos serveurs, qui n'en conservent que la référence de "
              "transaction.\n\n"
              "Vos données ne sont ni vendues ni communiquées à des tiers à "
              "des fins publicitaires.",
        ),
        SectionLegale(
          titre: "4. Suppression de compte et droit d'effacement",
          corps:
              "Vous disposez d'un droit d'accès, de rectification et "
              "d'effacement de vos données. La suppression se demande depuis "
              "les Réglages, dans l'application comme sur le site.\n\n"
              "La fermeture prend effet immédiatement. Vos données "
              "personnelles sont effacées trente jours plus tard ; d'ici là, "
              "vous reconnecter annule la suppression.\n\n"
              "S'il vous reste une somme à percevoir, l'effacement est "
              "retenu jusqu'à son versement : une créance ne s'éteint pas "
              "avec le compte.",
        ),
        SectionLegale(
          titre: "5. Paiements et remboursements",
          corps:
              "Pour chaque achat, nous conservons le livre acheté, le montant, "
              "la date et la référence de transaction fournie par notre "
              "prestataire de paiement. "
              "Ces informations prouvent votre achat et vous donnent accès au "
              "livre.\n\n"
              "Si vous demandez un remboursement, nous conservons le motif que "
              "vous avez écrit, les montants demandés, accordés et remboursés, "
              "le moyen de versement, la référence de l'opération et "
              "l'historique des étapes. Ces informations servent à traiter "
              "votre demande et à tenir une comptabilité exacte de l'argent "
              "rendu.\n\n"
              "Pour les auteurs, nous conservons le numéro Mobile Money vers "
              "lequel leurs gains sont versés, ainsi que l'historique des "
              "ventes et des virements.",
        ),
        SectionLegale(
          titre: "6. Prestataires",
          corps:
              "Certaines données sont traitées pour notre compte par des "
              "prestataires, uniquement pour ce qui est nécessaire au service :",
          enPlus: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PuceLegale(
                  "Notre prestataire de paiement — le traitement des paiements "
                  "et des virements ;",
                ),
                PuceLegale(
                  "Supabase — le stockage des fichiers des livres, des "
                  "couvertures et des photos de profil ;",
                ),
                PuceLegale(
                  "Google Fonts — le téléchargement des polices de caractères "
                  "de l'application, qui reçoit à ce titre l'adresse IP de "
                  "votre téléphone.",
                ),
              ],
            ),
            ParagrapheLegal(
              "Nous ne vendons pas vos données et ne les communiquons à aucun "
              "tiers à des fins publicitaires.",
            ),
          ],
        ),
        SectionLegale(
          titre: "7. Stockage sur votre téléphone",
          corps:
              "L'application ne dépose aucun cookie et n'utilise aucun outil "
              "de mesure d'audience ni de publicité. Elle conserve sur votre "
              "téléphone :",
          enPlus: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PuceLegale(
                  "votre session, dans le coffre chiffré du système "
                  "(Keystore sur Android, Keychain sur iOS) ;",
                ),
                PuceLegale(
                  "vos préférences d'affichage, de lecture et de "
                  "notification ;",
                ),
                PuceLegale(
                  "les livres que vous avez téléchargés pour les lire hors "
                  "connexion.",
                ),
              ],
            ),
            ParagrapheLegal(
              "La déconnexion efface la session et les livres téléchargés. "
              "Les préférences d'affichage restent attachées au téléphone.\n\n"
              "Le paiement se fait sur la page de notre prestataire de "
              "paiement, qui s'ouvre dans l'application. Cette page "
              "relève de ce prestataire, qui peut y "
              "utiliser ses propres cookies selon sa propre politique.",
            ),
          ],
        ),
        SectionLegale(
          titre: "8. Durée de conservation",
          corps:
              "Tant que votre compte est ouvert, vos données sont conservées "
              "pour vous rendre le service. Après la fermeture du compte, vos "
              "données personnelles sont effacées dans les conditions "
              "décrites à l'article 4.",
          enPlus: [
            DecisionAValider(
              "la durée de conservation des justificatifs de paiement et de "
              "remboursement après la fermeture d'un compte, qui peut être "
              "imposée par des obligations comptables ou fiscales, doit être "
              "fixée avec un conseil juridique.",
            ),
          ],
        ),
        SectionLegale(
          titre: "9. Contact",
          corps:
              "Pour toute question sur vos données, ou pour exercer l'un de "
              "ces droits, écrivez-nous à $adresseContact depuis l'adresse "
              "associée à votre compte.",
        ),
      ],
    );
  }
}
