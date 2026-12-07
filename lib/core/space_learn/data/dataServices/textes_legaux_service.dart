import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../services/api_client.dart';
import '../../../utils/api_routes.dart';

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
/// TOUT ÉCHEC REND UNE CARTE VIDE, ET C'EST LE REPLI VOULU.
///
/// Serveur injoignable, réponse illisible, route pas encore déployée : la page
/// affiche alors le marqueur « [À compléter : …] ». Il se voit, il ne prétend
/// rien. Une valeur vide silencieuse aurait produit « Raison sociale : » suivi
/// de rien, ce qui se lit comme une page terminée. Même repli que le site
/// (Stepace_learn_web, src/lib/legal.ts).
///
/// Une valeur vide est écartée pour la même raison : une clé présente mais
/// blanche ne doit pas effacer le marqueur.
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
