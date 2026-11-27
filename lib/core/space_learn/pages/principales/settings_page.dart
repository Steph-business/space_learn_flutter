import 'package:flutter/material.dart';
import 'package:space_learn_flutter/core/themes/app_dimensions.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/uploadService.dart';
import 'package:space_learn_flutter/core/themes/app_colors.dart';
import 'package:space_learn_flutter/core/themes/theme_provider.dart';
import 'package:space_learn_flutter/core/utils/app_notifications.dart';
import 'package:space_learn_flutter/core/utils/token_storage.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/authServices.dart';
import 'package:space_learn_flutter/core/utils/message_erreur.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/favoriteService.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/libraryService.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/readerStatsService.dart';
import 'package:space_learn_flutter/core/space_learn/data/model/library_model.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/profilePage.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/readingPreferencesPage.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/base_settings_layout.dart';
import 'package:space_learn_flutter/core/utils/profile_storage.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/ecrivain/accueil_auteur_page.dart'
    as ecrivainHome;

// Nouvelles pages de paramètres
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/password_change_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/help_faq_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/privacy_policy_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/language_selection_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/download_manager_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/notification_settings_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/suppression_compte.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/terms_of_use_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/remboursements/mes_remboursements_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/refund_policy_page.dart';
import 'package:space_learn_flutter/core/space_learn/pages/principales/settings/mentions_legales_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int _favoritesCount = 0;

  /// Livres réellement terminés, tels que le serveur les compte.
  ///
  /// À ne pas confondre avec la taille de la bibliothèque : « Livres lus »
  /// affichait autrefois le nombre de livres POSSÉDÉS.
  int _livresLus = 0;
  int _inProgressCount = 0;

  /// Repli hors ligne : compter depuis la bibliothèque déjà chargée.
  ///
  /// La règle est celle du serveur — un livre possédé ET dont la progression
  /// atteint 100 %. La bibliothèque ne contient que des livres possédés, la
  /// jointure est donc implicite ici.
  int _compterLocalement(List<LibraryModel> livres, {required bool termines}) {
    return livres.where((b) {
      final progressions = b.livre?.progressions;
      if (progressions == null || progressions.isEmpty) return false;
      final pourcentage = progressions.first.pourcentage;
      return termines
          ? pourcentage >= 100
          : pourcentage > 0 && pourcentage < 100;
    }).length;
  }

  bool _isLoadingStats = true;

  /// Empêche un second appel pendant que le serveur répond. Sur un réseau lent,
  /// la boîte de dialogue se referme aussitôt et rien n'indique qu'il se passe
  /// quelque chose : sans ce garde-fou, on tape deux fois.
  bool _basculeEnCours = false;

  // Il n'y a plus de drapeau `_suppressionEnCours` : le dialogue de
  // suppression est modal et `barrierDismissible: false`, donc l'entrée de
  // liste qui l'ouvre est hors d'atteinte tant qu'il tient l'écran. Le drapeau
  // ne gardait rien, et sa branche « Suppression en cours, veuillez
  // patienter… » n'a jamais pu s'afficher : un garde-fou inatteignable se
  // fait prendre pour le vrai. Le parcours vit maintenant dans
  // settings/suppression_compte.dart, partagé avec les réglages auteur.

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final token = await TokenStorage.getToken();
      if (token != null) {
        final favService = FavoriteService();
        final libService = LibraryService();

        final favs = await favService.getFavorites(token);
        List<LibraryModel> libBooks = [];
        try {
          libBooks = await libService.getUserLibrary(token);
        } catch (_) {}

        // Le serveur compte les livres lus et en cours ; c'est lui qui fait foi.
        //
        // Cet écran affichait `libBooks.length` sous le libellé « Livres lus ».
        // C'est la TAILLE DE LA BIBLIOTHÈQUE : deux livres possédés, un seul
        // terminé — d'où « 1 » sur l'accueil et « 2 » ici, le même jour, pour
        // le même lecteur.
        //
        // « En cours » était pire encore : quand aucun livre n'était en cours,
        // on en affichait un quand même (`if (inProgress == 0) inProgress = 1`).
        // Un chiffre inventé est plus grave qu'un chiffre absent — il ne se
        // corrige jamais, puisque rien ne signale qu'il est faux.
        final bilan = await ReaderStatsService().lireBilan();

        if (mounted) {
          setState(() {
            _favoritesCount = favs.length;
            _livresLus =
                bilan?['lus'] ?? _compterLocalement(libBooks, termines: true);
            _inProgressCount =
                bilan?['en_cours'] ??
                _compterLocalement(libBooks, termines: false);
            _isLoadingStats = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingStats = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    AppColors.suivreLeTheme(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        _construireLesReglages(context, isDark),
        // Le drapeau _basculeEnCours ne se voyait nulle part : la confirmation
        // se referme avant l'appel (showPremiumDialog ferme puis exécute
        // onConfirm), et l'écran restait affiché et inerte le temps de la
        // requête. Le voile le dit, et absorbe les appuis.
        if (_basculeEnCours)
          Positioned.fill(
            child: AbsorbPointer(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.35),
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
          ),
      ],
    );
  }

  Widget _construireLesReglages(BuildContext context, bool isDark) {
    return BaseSettingsLayout(
      title: "Paramètres",
      primaryAccentColor: AppColors.primary,
      children: [
        // Section Statistiques de lecture (Demandée par l'utilisateur)
        SettingSectionHeader(
          title: "Vos Statistiques",
          accentColor: AppColors.primary,
        ),
        _buildStatsCard(isDark),
        SizedBox(height: 10),

        // Section Profil
        SettingSectionHeader(title: "Profil", accentColor: AppColors.primary),
        SettingItemTile(
          icon: Icons.person_outline_rounded,
          title: "Informations personnelles",
          subtitle: "Modifier vos informations",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfilePage()),
            ).then((_) => _loadStats()); // Recharger après modification
          },
        ),
        SettingItemTile(
          icon: Icons.photo_camera_outlined,
          title: "Photo de profil",
          subtitle: "Changer votre photo",
          onTap: () {
            _pickProfilePhoto(context);
          },
        ),
        SettingItemTile(
          icon: Icons.switch_account_outlined,
          title: "Passer au mode Auteur",
          subtitle: "Basculer vers votre espace créateur",
          onTap: () => _switchToAuthorMode(context),
        ),

        // Section Lecture
        SettingSectionHeader(title: "Lecture", accentColor: AppColors.primary),
        SettingItemTile(
          icon: Icons.book_outlined,
          title: "Préférences de lecture",
          subtitle: "Police, taille du texte, thème",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ReadingPreferencesPage(),
              ),
            );
          },
        ),
        SettingItemTile(
          icon: Icons.notifications_outlined,
          title: "Notifications de lecture",
          subtitle: "Rappels de lecture, nouveaux chapitres",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    const NotificationSettingsPage(isAuthorMode: false),
              ),
            );
          },
        ),

        // Section Achats
        SettingSectionHeader(title: "Achats", accentColor: AppColors.primary),
        SettingItemTile(
          icon: Icons.currency_exchange_rounded,
          title: "Mes remboursements",
          subtitle: "Suivre vos demandes de remboursement",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const MesRemboursementsPage(),
              ),
            );
          },
        ),

        // Section Application
        SettingSectionHeader(
          title: "Application",
          accentColor: AppColors.primary,
        ),
        SettingItemTile(
          icon: Icons.language_outlined,
          title: "Langue",
          subtitle: "Français",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const LanguageSelectionPage(),
              ),
            );
          },
        ),
        SettingItemTile(
          icon: Icons.dark_mode_outlined,
          title: "Thème",
          subtitle: "Changer le thème de l'application",
          onTap: () {
            _showThemeSelectorDialog(context);
          },
        ),
        SettingItemTile(
          icon: Icons.download_outlined,
          title: "Téléchargements",
          subtitle: "Gérer les livres téléchargés",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const DownloadManagerPage(),
              ),
            );
          },
        ),

        // Section Sécurité
        SettingSectionHeader(title: "Sécurité", accentColor: AppColors.primary),
        SettingItemTile(
          icon: Icons.lock_outline,
          title: "Mot de passe",
          subtitle: "Changer votre mot de passe",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PasswordChangePage(),
              ),
            );
          },
        ),
        SettingItemTile(
          icon: Icons.security_outlined,
          title: "Confidentialité",
          subtitle: "Gérer vos données personnelles et lire la politique",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PrivacyPolicyPage(),
              ),
            );
          },
        ),
        SettingItemTile(
          icon: Icons.delete_forever_outlined,
          title: "Supprimer mon compte",
          // Le libellé dit le contrat réel du serveur, et il a dit tour à tour
          // les deux contraires. Il a d'abord annoncé une « suppression après
          // 30 jours » qu'aucun travail périodique n'exécutait ; on l'a réduit
          // à la seule désactivation immédiate. La purge différée existe
          // maintenant pour de bon — `service.PurgerComptesSupprimes`
          // (space_learn_auth), montée en routes/routes.go — et le libellé
          // redit les deux temps, comme le dialogue qu'il ouvre
          // (settings/suppression_compte.dart).
          //
          // (Les accents s'écrivent en clair, comme dans tout le fichier : ce
          // bloc était le seul rédigé en échappements Unicode bruts —
          // illisible à la relecture, trace d'une réécriture interrompue.)
          // « Réversible » n'est pas un ornement : c'est le fait que les deux
          // dialogues détaillent, et que le serveur applique — se reconnecter
          // pendant le délai annule la suppression.
          subtitle:
              "Fermeture immédiate, effacement dans trente jours — réversible d'ici là",
          // Le parcours est PARTAGÉ avec les réglages auteur, qui n'avaient
          // pas cette entrée du tout (settings/suppression_compte.dart).
          onTap: () => afficherLaSuppressionDeCompte(context),
        ),

        // Section Support
        //
        // Le guide d'utilisation a quitté cet écran : il est désormais sous
        // l'icône « ? » de l'en-tête, présente sur toutes les pages. On a
        // besoin d'un mode d'emploi au moment où l'on ne sait pas quoi faire,
        // pas au moment où l'on règle ses préférences.
        SettingSectionHeader(title: "Support", accentColor: AppColors.primary),
        SettingItemTile(
          icon: Icons.contact_support_outlined,
          title: "Contacter le support",
          subtitle: "Nous contacter",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const HelpFaqPage()),
            );
          },
        ),

        // Section À propos
        SettingSectionHeader(title: "À propos", accentColor: AppColors.primary),
        SettingItemTile(
          icon: Icons.description_outlined,
          title: "Conditions d'utilisation",
          subtitle: "Lire les conditions",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const TermsOfUsePage()),
            );
          },
        ),
        SettingItemTile(
          icon: Icons.currency_exchange_rounded,
          title: "Politique de remboursement",
          subtitle: "Comment une demande est traitée",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const RefundPolicyPage()),
            );
          },
        ),
        SettingItemTile(
          icon: Icons.gavel_rounded,
          title: "Mentions légales",
          subtitle: "Éditeur, hébergement, prestataires",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const MentionsLegalesPage(),
              ),
            );
          },
        ),
        SettingItemTile(
          icon: Icons.info_outline,
          title: "Version de l'application",
          subtitle: "1.0.0",
          onTap: () {
            AppNotifications.showPremiumDialog(
              context,
              title: "Version de l'application",
              message:
                  "SpaceLearn Mobile\nVersion: 1.0.0\nConstruit avec amour par Steph-business.",
              confirmText: "Fermer",
              isSuccess: true,
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatsCard(bool isDark) {
    if (_isLoadingStats) {
      return Container(
        margin: EdgeInsets.symmetric(vertical: 8),
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
          border: Border.all(
            color: isDark ? AppColors.textHint : Colors.black12,
          ),
        ),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              color: AppColors.accentInk,
              strokeWidth: 2,
            ),
          ),
        ),
      );
    }

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: isDark ? AppColors.textHint : Colors.black12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatCol("Livres lus", "$_livresLus"),
          _buildStatCol("En cours", "$_inProgressCount"),
          _buildStatCol("Favoris", "$_favoritesCount"),
        ],
      ),
    );
  }

  Widget _buildStatCol(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.accentInk,
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Future<void> _pickProfilePhoto(BuildContext context) async {
    try {
      final picker = ImagePicker();
      // L'IMAGE EST RÉDUITE AVANT DE PARTIR, et c'est `maxWidth`/`maxHeight`
      // qui le font — pas `imageQuality`, qui ne fait que réencoder à
      // définition constante. Le serveur plafonne l'avatar à 2 Mo
      // (space_learn_livres, `tailleMaxAvatar`) : une photo de capteur courant
      // réencodée à 80 pèse déjà 1,5 à 2,5 Mo, et un capteur de 50 Mpx passe
      // largement au-dessus. Sans ces deux bornes, la photo traversait le
      // réseau mobile en entier pour se faire refuser en 413, sans que l'écran
      // offre le moindre moyen d'y remédier. 1024 px reste généreux : la photo
      // s'affiche dans une pastille de 120 px.
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (image == null) return;

      // Le sélecteur ouvre une ACTIVITÉ SÉPARÉE : Android peut réclamer la
      // mémoire de l'application pendant qu'elle est au premier plan, et cet
      // écran est alors démonté avant le retour. `ScaffoldMessenger.of` sur un
      // contexte défunt lève — dans un `try` dont le `catch` réutilise ce même
      // contexte.
      if (!context.mounted) return;

      AppNotifications.showSnackBar(
        context,
        message: "Téléversement de l'image en cours...",
      );

      final token = await TokenStorage.getToken();
      if (!context.mounted) return;
      if (token == null) {
        AppNotifications.showSnackBar(
          context,
          message: "Votre session a expiré. Reconnectez-vous.",
          isError: true,
        );
        return;
      }

      // L'image part au serveur, qui la range et rend son adresse publique.
      // Elle était auparavant déposée directement dans le stockage Supabase
      // avec une clé de service embarquée dans l'APK : celle-ci ouvrait toute
      // la base à qui décompressait le fichier.
      //
      // Aucun repli ne rattrape plus un échec d'envoi. L'écran encodait alors
      // l'image en « data:image/...;base64,... » et enregistrait CELA comme
      // photo : le champ n'accepte que 500 caractères côté serveur, une image
      // encodée en fait des dizaines de milliers. L'enregistrement échouait ou
      // tronquait pendant que la personne lisait « Photo de profil mise à
      // jour ». Un envoi raté se dit, et l'ancienne photo reste.
      final photoUrl = await UploadService.envoyerAvatar(
        authToken: token,
        octets: await image.readAsBytes(),
        nomFichier: image.name.isNotEmpty ? image.name : 'avatar.jpg',
      );

      final authService = AuthService();
      final user = await authService.getUser(token);
      if (!context.mounted) return;
      if (user == null) {
        AppNotifications.showSnackBar(
          context,
          message: "Profil introuvable : la photo n'a pas été enregistrée.",
          isError: true,
        );
        return;
      }

      await authService.updateProfileDetails(
        userId: user.id,
        profilePhoto: photoUrl,
      );

      if (!context.mounted) return;
      AppNotifications.showSnackBar(
        context,
        message: "Photo de profil mise à jour !",
        isSuccess: true,
      );
    } catch (e) {
      if (!context.mounted) return;
      AppNotifications.showSnackBar(
        context,
        message: messageLisible(
          e,
          repli: "La photo de profil n'a pas pu être changée.",
        ),
        isError: true,
      );
    }
  }

  void _showThemeSelectorDialog(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
              border: Border.all(
                color: isDark
                    ? AppColors.textHint
                    : Colors.black.withOpacity(0.05),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Sélectionner le thème",
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16),
                _buildThemeOption(
                  context,
                  "Thème Clair",
                  ThemeMode.light,
                  Icons.light_mode_outlined,
                  themeProvider,
                ),
                _buildThemeOption(
                  context,
                  "Thème Sombre",
                  ThemeMode.dark,
                  Icons.dark_mode_outlined,
                  themeProvider,
                ),
                _buildThemeOption(
                  context,
                  "Thème Système",
                  ThemeMode.system,
                  Icons.phone_android_outlined,
                  themeProvider,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _switchToAuthorMode(BuildContext context) {
    // CEINTURE ET BRETELLES, ET LE VRAI GARDE-FOU EST AILLEURS : que ce
    // message ne se lise pas comme la protection éprouvée contre le double
    // appui. Le drapeau est posé par `setState` dans le même appel synchrone
    // que la fermeture de la confirmation (showPremiumDialog ferme puis
    // exécute onConfirm), et dès la trame suivante le Positioned.fill /
    // AbsorbPointer de build() couvre l'écran : c'est LUI qui empêche l'entrée
    // de liste de recevoir un second appui. Il ne reste ici que la trame
    // intercalaire — et la sécurité du jour où quelqu'un retirerait le voile.
    // On garde donc la branche, sans prétendre qu'elle s'observe.
    if (_basculeEnCours) {
      AppNotifications.showSnackBar(
        context,
        message: "Bascule en cours, veuillez patienter…",
      );
      return;
    }
    AppNotifications.showPremiumDialog(
      context,
      title: "Mode Auteur",
      message: "Voulez-vous vraiment basculer vers votre espace Auteur ?",
      confirmText: "Basculer",
      cancelText: "Annuler",
      onConfirm: () => _executeSwitchToAuthorMode(context),
    );
  }

  /// Bascule vers l'espace auteur — côté SERVEUR, et pas seulement à l'écran.
  ///
  /// Cette bascule n'écrivait que dans le stockage local : elle changeait la
  /// page affichée sans rien dire au serveur. Le compte restait « lecteur », et
  /// c'est le rôle porté par le jeton qui décide de ce qui est permis. Tant que
  /// la publication n'était gardée par rien, personne ne s'en apercevait ;
  /// depuis qu'elle exige le rôle Auteur, le parcours se terminait par un refus
  /// au dernier geste — après avoir écrit le livre, choisi la couverture et
  /// fixé le prix.
  ///
  /// On demande donc le profil au serveur, on attend son accord, et on ne
  /// navigue qu'ensuite. Le jeton renvoyé porte le nouveau rôle ; le service
  /// l'enregistre à la place de l'ancien.
  Future<void> _executeSwitchToAuthorMode(BuildContext context) async {
    if (_basculeEnCours) return;
    setState(() => _basculeEnCours = true);

    try {
      // Le serveur résout le profil par son libellé aussi bien que par son
      // identifiant, et n'accepte que les profils librement attribuables —
      // lecteur, auteur, éditeur. « Auteur » en fait partie.
      final tokenUser = await AuthService().updateProfileForUser("Auteur");

      await ProfileStorage.saveSelectedProfileRole("auteur");
      // Le nouveau profil remplace l'ancien dans le stockage : sans cela, un
      // démarrage hors ligne relisait l'identifiant du profil précédent avec
      // le rôle tout juste enregistré — un attelage incohérent.
      await ProfileStorage.saveSelectedProfile(tokenUser.user.profilId);
      if (!context.mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => ecrivainHome.HomePageAuteur(
            key: ecrivainHome.HomePageAuteur.navKey,
            profileId: tokenUser.user.profilId,
            userName: tokenUser.user.nomComplet,
          ),
        ),
        (route) => false,
      );
    } catch (e) {
      if (context.mounted) {
        // Le service relaie le message du serveur dans l'exception. Le montrer
        // vaut mieux qu'un « Erreur » générique : c'est lui qui dit si le
        // profil est refusé, si le compte n'est plus actif, ou si le réseau a
        // lâché.
        AppNotifications.showSnackBar(
          context,
          message: messageLisible(
            e,
            repli: "Le passage en mode auteur a échoué.",
          ),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _basculeEnCours = false);
    }
  }

  Widget _buildThemeOption(
    BuildContext context,
    String title,
    ThemeMode mode,
    IconData icon,
    ThemeProvider themeProvider,
  ) {
    final isSelected = themeProvider.themeMode == mode;
    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? AppColors.accentInk : (AppColors.textSecondary),
      ),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          color: isSelected ? AppColors.accentInk : (AppColors.textPrimary),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: AppColors.accentInk)
          : null,
      onTap: () {
        themeProvider.setThemeMode(mode);
        Navigator.of(context).pop();
      },
    );
  }
}
