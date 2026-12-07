package store.spacelearn.app

import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.view.WindowManager
import com.ryanheise.audioservice.AudioServiceActivity

/**
 * L'activité hérite d'`AudioServiceActivity`, et non de `FlutterActivity`.
 *
 * `AudioServiceActivity` ne fait qu'une chose : redéfinir `provideFlutterEngine`
 * pour rendre le moteur PARTAGÉ du greffon audio_service. Sans elle, l'activité
 * fabrique son propre moteur, que le greffon ne trouve pas dans le cache — il en
 * crée alors un second et y relance `main()`.
 *
 * L'application tournait donc dans DEUX isolats. Deux isolats, deux
 * `ApiClient.instance`, donc deux verrous de renouvellement distincts — mais un
 * seul coffre de jetons, partagé au niveau du processus. Au démarrage, les deux
 * lisaient le même jeton d'accès périmé, prenaient chacun leur 401, et
 * envoyaient DEUX `POST /auth/refresh` avec le MÊME jeton de rafraîchissement.
 *
 * Le premier faisait tourner le jeton et recevait 200. Le second présentait un
 * jeton déjà consommé : le serveur y voit un rejeu — la signature d'un vol — et
 * révoque toute la famille, y compris le jeton neuf que le premier venait
 * d'obtenir. D'où le journal contradictoire : « Session renouvelée avec succès »
 * et « DÉCONNEXION DÉCLENCHÉE » dans la même seconde.
 *
 * Le défaut n'était donc ni dans le verrou du client, qui est correct, ni dans
 * la révocation de famille du serveur, qui protège d'un vol réel : il était ici,
 * dans une ligne d'héritage manquante. Le README d'audio_service l'exige
 * explicitement pour toute activité personnalisée.
 */
class MainActivity : AudioServiceActivity() {

    /**
     * LES CAPTURES D'ÉCRAN SONT REFUSÉES, SUR TOUTE L'APPLICATION.
     *
     * ═════════════════════════════════════════════════════════════════════════
     * CE QUE `FLAG_SECURE` FAIT RÉELLEMENT, et ce n'est pas un avertissement
     * poli : c'est le compositeur d'Android — SurfaceFlinger — qui refuse de
     * laisser lire les pixels de cette fenêtre. L'application n'est pas
     * prévenue et n'a rien à faire. Concrètement :
     *
     *   • une capture rend une image NOIRE, et le système affiche
     *     « Impossible de faire une capture d'écran, l'application ou votre
     *     organisation l'interdit » ;
     *   • un enregistrement vidéo de l'écran rend du noir pendant toute la
     *     durée où l'application est au premier plan ;
     *   • la vignette de l'application dans la liste des tâches récentes est
     *     vide — ce qui est un gain à part entière : le dernier manuscrit lu
     *     n'apparaît plus quand on passe d'une application à l'autre ;
     *   • la recopie d'écran vers un téléviseur ou un projecteur affiche du
     *     noir.
     *
     * ═════════════════════════════════════════════════════════════════════════
     * POURQUOI SUR TOUTE L'APPLICATION ET NON SUR LA SEULE PAGE DE LECTURE.
     *
     * Le drapeau est une propriété de la FENÊTRE, et l'application n'en a
     * qu'une : toutes les pages Flutter sont dessinées dedans. Le poser et le
     * retirer au fil de la navigation serait possible — par un canal de
     * méthode entre Dart et Kotlin — mais ouvrirait une fenêtre de quelques
     * images à chaque transition, pendant laquelle la capture repasse. Pour
     * une protection dont tout l'intérêt est de ne pas avoir de trou, c'est un
     * mauvais marché.
     *
     * CE QUE CELA COÛTE, ET IL FAUT LE SAVOIR : plus personne ne peut faire de
     * capture, y compris pour les bons usages. Un lecteur qui veut partager
     * une couverture ne le peut plus ; une personne qui écrit au support ne
     * peut plus joindre l'image de l'erreur qu'elle voit. Le formulaire de
     * support demande déjà un texte, pas une image, et la page de contact
     * donne une adresse — mais c'est un vrai renoncement, pas un détail.
     *
     * ═════════════════════════════════════════════════════════════════════════
     * CE QUE CELA NE PROTÈGE PAS, ET IL FAUT L'ÉCRIRE ICI.
     *
     * Rien n'empêche de photographier l'écran avec un second téléphone. Aucune
     * mesure logicielle ne le peut, sur aucune plateforme. `FLAG_SECURE` élève
     * le coût de la copie d'un manuscrit — d'un geste à deux doigts vers un
     * montage à deux appareils — il ne la rend pas impossible.
     *
     * La vraie protection des manuscrits est ailleurs, et elle existe déjà :
     * le seau de stockage est privé, les URL sont signées quinze minutes, et
     * le serveur substitue l'extrait au fichier complet pour qui ne possède
     * pas l'ouvrage (space_learn_livres, modules/livre/service.go).
     *
     * ═════════════════════════════════════════════════════════════════════════
     * iOS N'A AUCUN ÉQUIVALENT. Voir ios/Runner/AppDelegate.swift : là-bas, une
     * capture ne peut pas être empêchée, seulement détectée après coup.
     *
     * ═════════════════════════════════════════════════════════════════════════
     * SAUF DANS LA VERSION DE TEST (debug). Les captures de la fiche Play Store
     * et du support doivent pouvoir se faire ; une version debug n'est jamais
     * publiée. Le test lit le drapeau `debuggable` de l'application, que
     * Gradle pose en debug et retire en release : la version de production
     * garde le blocage, sans BuildConfig à activer.
     */
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val versionDeTest =
            (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (versionDeTest) return

        // Posé APRÈS `super.onCreate` : c'est lui qui crée la fenêtre dont on
        // règle ici le drapeau. Avant, `window` n'existe pas encore.
        window.setFlags(
            WindowManager.LayoutParams.FLAG_SECURE,
            WindowManager.LayoutParams.FLAG_SECURE,
        )
    }
}
