// Le choix de la voix de synthèse, avec les données qu'Android renvoie.
//
// LE DÉFAUT CORRIGÉ : « Aucune voix française installée » sur un téléphone qui
// sait parfaitement lire en français. Le tri écartait toute voix dont
// `network_required` vaut 1 ; or sur beaucoup d'appareils, Google n'en
// installe pas d'autres. L'application conseillait alors d'installer une voix
// — qui était déjà là — et refusait de lire.
//
// Les formes de données viennent du greffon lui-même (FlutterTtsPlugin.kt,
// `readVoiceProperties`) : `locale` en étiquette de langue, `network_required`
// à « 0 » ou « 1 », `features` joints par une tabulation.
import 'package:flutter_test/flutter_test.dart';
import 'package:space_learn_flutter/core/services/tts_service.dart';

const tabulation = '\t';

Map<String, String> voix({
  required String nom,
  String locale = 'fr-FR',
  String qualite = 'normal',
  bool reseau = false,
  bool donneesAbsentes = false,
}) => {
  'name': nom,
  'locale': locale,
  'quality': qualite,
  'latency': 'normal',
  'network_required': reseau ? '1' : '0',
  'features': donneesAbsentes
      ? 'networkTimeoutMs${tabulation}notInstalled'
      : 'networkTimeoutMs${tabulation}networkRetriesCount',
};

void main() {
  test('une voix française en ligne vaut mieux que pas de lecture', () {
    // Le cas du téléphone qui affichait le message : du français, mais
    // uniquement en ligne.
    final retenues = voixFrancaisesUtilisables([
      voix(nom: 'en-us-x-sfg#female_1', locale: 'en-US'),
      voix(nom: 'fr-fr-x-frd#female_1', reseau: true, qualite: 'very high'),
      voix(nom: 'fr-fr-x-frc#male_1', reseau: true),
    ]);

    expect(
      retenues.map((v) => v['name']),
      ['fr-fr-x-frd#female_1', 'fr-fr-x-frc#male_1'],
      reason: 'deux voix françaises utilisables, la meilleure en tête',
    );
  });

  test('une voix hors connexion passe devant une voix en ligne', () {
    // Même de moindre qualité : elle lit partout, y compris sans réseau.
    final retenues = voixFrancaisesUtilisables([
      voix(nom: 'en-ligne-excellente', reseau: true, qualite: 'very high'),
      voix(nom: 'hors-ligne-ordinaire', qualite: 'normal'),
    ]);

    expect(retenues.first['name'], 'hors-ligne-ordinaire');
    expect(retenues, hasLength(2));
  });

  test('une voix annoncée sans ses données ne compte pas', () {
    // `notInstalled` : le moteur la déclare, mais elle ne peut pas parler.
    final retenues = voixFrancaisesUtilisables([
      voix(nom: 'fr-pas-telechargee', donneesAbsentes: true),
      voix(nom: 'fr-telechargee'),
    ]);

    expect(retenues.map((v) => v['name']), ['fr-telechargee']);
  });

  test(
    'aucune voix française : la liste est vide, et le message est juste',
    () {
      final retenues = voixFrancaisesUtilisables([
        voix(nom: 'en-us', locale: 'en-US'),
        voix(nom: 'es-es', locale: 'es-ES'),
        voix(nom: 'fr-mais-sans-donnees', donneesAbsentes: true),
      ]);

      expect(retenues, isEmpty);
    },
  );

  test('à qualité égale, le français de France est préféré', () {
    final retenues = voixFrancaisesUtilisables([
      voix(nom: 'fr-CA', locale: 'fr-CA'),
      voix(nom: 'fr-FR', locale: 'fr-FR'),
    ]);

    expect(retenues.first['name'], 'fr-FR');
  });

  test('la qualité prime sur le pays, entre voix hors connexion', () {
    final retenues = voixFrancaisesUtilisables([
      voix(nom: 'fr-FR-ordinaire', locale: 'fr-FR', qualite: 'normal'),
      voix(nom: 'fr-CA-excellente', locale: 'fr-CA', qualite: 'very high'),
    ]);

    expect(retenues.first['name'], 'fr-CA-excellente');
  });
}
