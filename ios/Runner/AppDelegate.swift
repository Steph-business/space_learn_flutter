import Flutter
import UIKit

/// LES CAPTURES SUR iOS : CE QUI EST POSSIBLE, ET CE QUI NE L'EST PAS.
///
/// ═════════════════════════════════════════════════════════════════════════════
/// iOS N'A AUCUN ÉQUIVALENT DE `FLAG_SECURE`. Il faut le dire d'emblée, parce
/// que c'est la question qu'on se pose en lisant ce fichier.
///
/// Sur Android, une seule ligne demande au compositeur du système de refuser la
/// lecture des pixels de la fenêtre : la capture rend du noir, et l'application
/// n'a rien à faire. Apple n'expose rien de tel. Une capture d'écran est un
/// geste du système, pris hors de portée de l'application, et aucune API
/// publique ne permet de s'y opposer.
///
/// CE FICHIER FAIT DONC LES TROIS CHOSES QUI SONT POSSIBLES :
///
///   1. L'ENREGISTREMENT VIDÉO ET LA RECOPIE D'ÉCRAN sont neutralisés. `UIScreen`
///      prévient quand l'écran est capturé — enregistrement, AirPlay, partage
///      en visioconférence — et l'on masque alors tout le contenu. C'est une
///      vraie protection : elle couvre le cas où quelqu'un filme un manuscrit
///      page après page, qui est la façon efficace de le copier.
///
///   2. LA VIGNETTE DU SÉLECTEUR D'APPLICATIONS est masquée. iOS photographie
///      l'écran au moment où l'on quitte l'application ; cette image reste
///      visible dans le sélecteur, et sur le disque. On couvre la fenêtre avant
///      qu'elle ne soit prise. C'est l'équivalent du gain que `FLAG_SECURE`
///      donne gratuitement sur Android.
///
///   3. UNE CAPTURE SIMPLE EST DÉTECTÉE, après coup, et journalisée. Elle n'est
///      pas empêchée. La détection ne sert à rien en soi — elle est là pour que
///      la décision « faut-il en faire quelque chose » puisse se prendre sur un
///      chiffre plutôt que sur une intuition.
///
/// ═════════════════════════════════════════════════════════════════════════════
/// CE QU'ON N'A PAS FAIT, ET POURQUOI C'EST UNE DÉCISION ET NON UN OUBLI.
///
/// Il existe un détournement connu, celui qu'emploient les applications
/// bancaires : placer tout le contenu dans la couche d'un `UITextField` réglé
/// sur `isSecureTextEntry`. iOS exclut cette couche des captures, et le contenu
/// y devient effectivement noir.
///
/// On ne l'emploie pas, pour trois raisons :
///
///   • C'est un effet de bord non documenté. Apple ne le garantit pas, et il a
///     déjà changé de comportement d'une version d'iOS à l'autre. Une
///     protection qui disparaît en silence à la prochaine mise à jour est pire
///     qu'une protection absente, parce qu'on croit l'avoir.
///
///   • Il demande de réparenter la vue de Flutter dans une hiérarchie que
///     Flutter ne connaît pas. Les régressions probables — clavier, saisie,
///     gestes, accessibilité — toucheraient toute l'application pour protéger
///     une page.
///
///   • Il n'arrête de toute façon pas la photographie de l'écran par un second
///     téléphone, qui reste le moyen le plus simple et qu'aucun logiciel ne
///     peut empêcher.
///
/// S'il faut l'adopter un jour, que ce soit par une décision écrite, en
/// connaissant ces trois points.
@main
@objc class AppDelegate: FlutterAppDelegate {

  /// Le voile noir. Une seule vue, posée et retirée, jamais recréée.
  private var voile: UIView?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    let centre = NotificationCenter.default

    // 1. L'écran est-il en cours de capture ? Enregistrement vidéo, recopie
    //    AirPlay, partage d'écran en visioconférence : les trois passent par
    //    `isCaptured`.
    centre.addObserver(
      self,
      selector: #selector(laCaptureAChange),
      name: UIScreen.capturedDidChangeNotification,
      object: nil
    )

    // 3. La capture simple, constatée après coup.
    centre.addObserver(
      self,
      selector: #selector(uneCaptureAEteFaite),
      name: UIApplication.userDidTakeScreenshotNotification,
      object: nil
    )

    // L'état peut être DÉJÀ en capture au lancement — on démarre une
    // visioconférence, puis on ouvre l'application. Sans cette vérification
    // initiale, le voile n'arriverait qu'au changement suivant.
    appliquerLeVoile(UIScreen.main.isCaptured)

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  @objc private func laCaptureAChange() {
    appliquerLeVoile(UIScreen.main.isCaptured)
  }

  @objc private func uneCaptureAEteFaite() {
    // RIEN À EMPÊCHER ICI : l'image est déjà prise quand cette notification
    // arrive. Voir l'en-tête du fichier.
    NSLog("[securite] une capture d'écran a été faite")
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 2. LA VIGNETTE DU SÉLECTEUR D'APPLICATIONS
  //
  // iOS photographie l'écran à `willResignActive`, avant même que
  // `didEnterBackground` n'arrive. Poser le voile plus tard serait trop tard :
  // l'image serait déjà prise.
  // ───────────────────────────────────────────────────────────────────────────
  override func applicationWillResignActive(_ application: UIApplication) {
    appliquerLeVoile(true)
    super.applicationWillResignActive(application)
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    // On ne retire le voile que si l'écran n'est pas en cours de capture :
    // revenir dans l'application pendant un enregistrement ne doit pas la
    // découvrir.
    appliquerLeVoile(UIScreen.main.isCaptured)
    super.applicationDidBecomeActive(application)
  }

  /// Pose ou retire le voile. Idempotent : appelé deux fois de suite avec la
  /// même valeur, il ne fait rien la seconde fois.
  private func appliquerLeVoile(_ ilFaut: Bool) {
    guard let fenetre = window else { return }

    if ilFaut {
      if voile != nil { return }

      let vue = UIView(frame: fenetre.bounds)
      vue.backgroundColor = .black
      vue.autoresizingMask = [.flexibleWidth, .flexibleHeight]

      // Un mot, pour que l'écran noir ne passe pas pour une panne. Quelqu'un
      // qui partage son écran en visioconférence et voit du noir sans
      // explication conclut que l'application a planté.
      let message = UILabel(frame: fenetre.bounds)
      message.text = "Contenu masqué pendant la capture d'écran"
      message.textColor = .white
      message.textAlignment = .center
      message.numberOfLines = 0
      message.font = .systemFont(ofSize: 15)
      message.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      vue.addSubview(message)

      fenetre.addSubview(vue)
      // Au-dessus de tout, y compris d'une éventuelle vue présentée en modal.
      fenetre.bringSubviewToFront(vue)
      voile = vue
    } else {
      voile?.removeFromSuperview()
      voile = nil
    }
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }
}
