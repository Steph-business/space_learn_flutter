import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../../../services/api_client.dart';
import '../../../utils/api_routes.dart';

/// LA VERSION DE CETTE APPLICATION, ET CE QUE LE SERVEUR EN DIT.
///
/// ─────────────────────────────────────────────────────────────────────────────
/// CE QUI MANQUAIT. Une application installée sur un téléphone n'avait AUCUN
/// moyen d'apprendre qu'elle devait se mettre à jour. Un défaut découvert dans
/// une version publiée — un calcul de prix faux, un téléversement qui corrompt
/// un fichier, une route qui a changé de forme — restait en service sur chaque
/// appareil jusqu'à ce que son propriétaire mette à jour de lui-même. Ce qui,
/// pour beaucoup, veut dire jamais.
///
/// ─────────────────────────────────────────────────────────────────────────────
/// LA VERSION VIENT DE pubspec.yaml, PAR LE SCRIPT DE BUILD.
///
/// `run.ps1` lit la ligne `version:` de pubspec.yaml et la passe en
/// `--dart-define`. C'est la MÊME source que celle dont la boutique tire le
/// numéro affiché : les deux ne peuvent pas diverger.
///
/// Aucune dépendance ajoutée pour cela. `package_info_plus` lirait la même
/// valeur depuis le paquet installé, mais ce dépôt a déjà le mécanisme — c'est
/// ainsi que l'adresse des serveurs arrive — et ajouter un greffon à une
/// application publiée se paie à chaque mise à jour des outils.
///
/// SI LE DRAPEAU MANQUE, la constante est vide. Le serveur traite alors une
/// version illisible comme « on ne sait pas », et ne bloque RIEN : c'est le
/// repli sûr, et c'est voulu — un build fait à la main ne doit pas se
/// retrouver bloqué.
/// ─────────────────────────────────────────────────────────────────────────────
const String versionInstallee = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '',
);

/// Les trois verdicts, tels que le serveur les nomme.
class VerdictVersion {
  static const aJour = 'a_jour';
  static const conseillee = 'conseillee';

  /// Le seul qui empêche d'utiliser l'application.
  static const tropAncienne = 'trop_ancienne';
}

/// Ce que le serveur dit de cette application.
class EtatDeLApplication {
  const EtatDeLApplication({
    required this.verdict,
    required this.message,
    required this.boutique,
    required this.versionMinimale,
  });

  final String verdict;

  /// La phrase à montrer. Elle vient du SERVEUR, et c'est délibéré : un
  /// correctif de formulation n'exige pas une nouvelle publication sur la
  /// boutique — ce qui serait absurde pour un écran qui parle justement de
  /// publication.
  final String message;

  /// Où envoyer la personne. Sans elle, un écran « mettez à jour » la laisse
  /// chercher elle-même, et beaucoup ne trouveront pas.
  final String boutique;

  final String versionMinimale;

  bool get tropAncienne => verdict == VerdictVersion.tropAncienne;
  bool get miseAJourConseillee => verdict == VerdictVersion.conseillee;

  /// L'état qui ne dit rien. C'est le repli de TOUS les échecs.
  static const aJour = EtatDeLApplication(
    verdict: VerdictVersion.aJour,
    message: '',
    boutique: '',
    versionMinimale: '',
  );

  factory EtatDeLApplication.fromJson(Map<String, dynamic> json) {
    return EtatDeLApplication(
      verdict: '${json['verdict'] ?? VerdictVersion.aJour}'.trim(),
      message: '${json['message'] ?? ''}'.trim(),
      boutique: '${json['boutique'] ?? ''}'.trim(),
      versionMinimale: '${json['version_minimale'] ?? ''}'.trim(),
    );
  }
}

class VersionService {
  VersionService({http.Client? client, String? version})
    : client = client ?? ApiClient.instance,
      version = version ?? versionInstallee;

  final http.Client client;

  /// LA VERSION À DÉCLARER AU SERVEUR.
  ///
  /// Injectable, et la constante `versionInstallee` est le défaut. Sans cette
  /// couture, le service serait INTESTABLE sur son comportement principal :
  /// `APP_VERSION` n'est pas passé à un `flutter test` nu, la constante y est
  /// donc vide, et l'appel se court-circuite avant d'atteindre le serveur.
  ///
  /// C'est un test qui l'a montré — deux cas vérifiant le verdict du serveur
  /// passaient « à jour » sans jamais l'interroger.
  final String version;

  /// La plateforme, telle que le serveur la nomme.
  ///
  /// `kIsWeb` d'abord : `Platform` lève sur le web, et l'application y tourne
  /// en développement.
  static String get plateforme {
    if (kIsWeb) return 'web';
    if (Platform.isIOS) return 'ios';
    return 'android';
  }

  /// Demande au serveur si cette application est encore acceptée.
  ///
  /// ───────────────────────────────────────────────────────────────────────
  /// TOUT ÉCHEC REND « À JOUR », ET C'EST LA RÈGLE À NE PAS TOUCHER.
  ///
  /// Serveur injoignable, réponse illisible, route pas encore déployée, pas de
  /// réseau : l'application continue comme avant. Bloquer sur un échec
  /// rendrait l'application inutilisable hors connexion — et elle sert
  /// précisément à lire hors connexion.
  ///
  /// Le pire qui puisse arriver d'une panne est donc que le dispositif ne
  /// serve à rien, ce qui est l'état d'avant.
  /// ───────────────────────────────────────────────────────────────────────
  Future<EtatDeLApplication> etat() async {
    // Sans version connue, il n'y a rien à demander : le serveur rendrait
    // « à jour » de toute façon, et l'appel serait du trafic pour rien.
    if (version.trim().isEmpty) return EtatDeLApplication.aJour;

    try {
      final adresse = Uri.parse(ApiRoutes.versionClient).replace(
        queryParameters: {
          'plateforme': plateforme,
          'version': version,
        },
      );

      final reponse = await client.get(adresse);
      if (reponse.statusCode != 200) return EtatDeLApplication.aJour;

      final corps = jsonDecode(reponse.body);
      final data = corps is Map<String, dynamic> ? corps['data'] : null;
      if (data is! Map<String, dynamic>) return EtatDeLApplication.aJour;

      return EtatDeLApplication.fromJson(data);
    } catch (_) {
      return EtatDeLApplication.aJour;
    }
  }
}
