import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../services/api_client.dart';
import '../../../utils/api_routes.dart';

/// Les informations de l'éditeur, fournies par lui, affichées quand le serveur
/// ne répond pas ou qu'un champ n'est pas encore enregistré dans
/// l'administration. Ce que l'administration enregistre les remplace toujours.
/// Mêmes valeurs que le site (Stepace_learn_web, src/lib/legal.ts).
const Map<String, String> textesLegauxParDefaut = {
  'legal_raison_sociale': 'SYNERGY NETWORK TECH LLC',
  'legal_forme_juridique':
      "Limited Liability Company (LLC), société de droit de l'État du Wyoming (États-Unis)",
  'legal_immatriculation':
      'Wyoming Secretary of State — dépôt n° 2026-001959858, le 24 avril 2026',
  'legal_siege_social': '30 N Gould St, Ste R, Sheridan, WY 82801, États-Unis',
  'legal_directeur_publication': "N'dah Stéphane",
  'legal_hebergeur':
      'Contabo GmbH — Aschauer Straße 32a, 81549 Munich, Allemagne',
  'legal_droit_applicable':
      "Tout litige relève de la juridiction compétente du pays ou de la ville de résidence de l'utilisateur ou, à défaut, du lieu où la société est établie.",
};

/// LES MENTIONS LÉGALES DE L'ÉDITEUR, TELLES QUE LE SERVEUR LES DIT.
///
/// ─────────────────────────────────────────────────────────────────────────────
/// CE QUI MANQUAIT. La page « Mentions légales » de l'application portait ses
/// six informations d'éditeur écrites en dur, en champs « À compléter » — alors
/// que le site les lit sur le serveur, où l'administration les saisit. Remplir
/// la raison sociale dans l'administration aurait donc corrigé le site, et
/// laissé l'application afficher « [À compléter] » jusqu'à une nouvelle
/// publication en boutique : une mise à jour de plusieurs jours pour une ligne
/// de texte, sur la page qui identifie l'éditeur.
///
/// ─────────────────────────────────────────────────────────────────────────────
/// TOUT ÉCHEC REND UNE CARTE VIDE.
///
/// Serveur injoignable, réponse illisible, route pas encore déployée : la page
/// garde alors [textesLegauxParDefaut]. Même repli que le site
/// (Stepace_learn_web, src/lib/legal.ts).
///
/// Une valeur vide est écartée : une clé présente mais blanche ne doit pas
/// effacer la valeur par défaut.
///
/// LES PAGES N'AFFICHENT PLUS DE MARQUEUR « À COMPLÉTER ». Ce service rend ce
/// que dit le serveur, rien de plus ; c'est [TextesLegauxChargeur] qui le pose
/// sur [textesLegauxParDefaut]. Même filet que le site (src/lib/legal.ts).
class TextesLegauxService {
  TextesLegauxService({http.Client? client})
    : client = client ?? ApiClient.instance;

  final http.Client client;

  /// Les textes lisibles, par clé (`legal_raison_sociale`…). Jamais d'erreur.
  Future<Map<String, String>> lire() async {
    try {
      final reponse = await client.get(Uri.parse(ApiRoutes.textesLegaux));
      if (reponse.statusCode != 200) return const {};

      final corps = jsonDecode(utf8.decode(reponse.bodyBytes));
      final data = corps is Map<String, dynamic> ? corps['data'] : null;
      final textes = data is Map<String, dynamic> ? data['textes'] : null;
      if (textes is! Map<String, dynamic>) return const {};

      final rendu = <String, String>{};
      textes.forEach((cle, valeur) {
        if (valeur is String && valeur.trim().isNotEmpty) {
          rendu[cle] = valeur.trim();
        }
      });
      return rendu;
    } catch (_) {
      return const {};
    }
  }
}
