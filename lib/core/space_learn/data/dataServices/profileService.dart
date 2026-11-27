import 'dart:convert';
import 'dart:developer' as developer;

import 'package:space_learn_flutter/core/space_learn/data/model/profilModel.dart';
import 'package:space_learn_flutter/core/utils/api_routes.dart';
import 'package:space_learn_flutter/core/utils/profile_storage.dart';
import 'package:space_learn_flutter/core/services/api_client.dart';

class ProfileService {
  /// ✅ Récupérer les profils disponibles (Lecteur, Auteur, etc.)
  Future<List<ProfilModel>> getProfils() async {
    final response = await ApiClient.instance.get(Uri.parse(ApiRoutes.profils));
    developer.log(
      'ProfileService.getProfils: status ${response.statusCode}',
      name: 'ProfileService',
    );
    developer.log(
      'ProfileService.getProfils: body ${response.body}',
      name: 'ProfileService',
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> responseData = jsonDecode(response.body);
      // The backend returns {"profils": [...]}, so we need to extract the list.
      if (responseData.containsKey('profils') &&
          responseData['profils'] is List) {
        final List<dynamic> data = responseData['profils'];
        return data.map((json) => ProfilModel.fromJson(json)).toList();
      } else {
        throw Exception(
          "Erreur: Le format de la réponse de l'API pour les profils est incorrect.",
        );
      }
    } else {
      // Gérer les erreurs (ex: 404, 500)
      throw Exception(
        "Les profils n'ont pas pu être chargés. Réessayez dans un instant.",
      );
    }
  }

  /// Sauvegarder le profil sélectionné localement
  Future<void> saveSelectedProfile(String profileId) async {
    await ProfileStorage.saveSelectedProfile(profileId);
  }

  /// Récupérer le profil sélectionné localement
  Future<String?> getSelectedProfile() async {
    return await ProfileStorage.getSelectedProfile();
  }

  /// Effacer le profil sélectionné localement
  Future<void> clearSelectedProfile() async {
    await ProfileStorage.clearSelectedProfile();
    await ProfileStorage.clearSelectedProfileRole();
  }
}
