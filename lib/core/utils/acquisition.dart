import 'package:flutter/material.dart';

import 'app_notifications.dart';

/// L'ADRESSE OÙ L'ON ACQUIERT UN OUVRAGE, ÉCRITE EN TOUTES LETTRES.
///
/// Volontairement une chaîne de texte, et non un lien : l'application
/// l'affiche, elle ne l'ouvre pas. Apple interdit à une application de
/// renvoyer vers un paiement extérieur pour du contenu numérique (règle
/// 3.1.1), et un bouton qui mène à la boutique est précisément ce qui fait
/// rejeter une mise à jour. Dire l'adresse n'est pas y conduire.
const String adresseDuSite = 'spacelearn.store';

/// Dit où s'obtient un ouvrage, quand le lecteur s'y intéresse.
///
/// L'ACHAT A QUITTÉ L'APPLICATION. La fiche d'un livre ouvrait CinetPay dans
/// une vue intégrée : le paiement se fait désormais sur le site, et le
/// téléphone sert à lire ce qu'on possède. Cette fenêtre est tout ce qui
/// reste de l'ancien parcours — elle explique, elle n'encaisse pas et elle ne
/// conduit nulle part.
///
/// Le texte dit aussi la suite, qui est la vraie bonne nouvelle pour le
/// lecteur : c'est le même compte des deux côtés, donc l'ouvrage apparaît ici
/// de lui-même, et se lit ensuite hors connexion.
Future<void> direOuObtenirLOuvrage(BuildContext context) {
  return AppNotifications.showPremiumDialog(
    context,
    title: "Cet ouvrage s'obtient sur le site",
    message:
        "Rendez-vous sur $adresseDuSite depuis votre navigateur pour "
        "l'acquérir.\n\n"
        "C'est le même compte des deux côtés : une fois l'ouvrage à vous, il "
        "apparaît dans votre bibliothèque ici, et vous pouvez le télécharger "
        "pour le lire hors connexion.",
    confirmText: "J'ai compris",
  );
}
