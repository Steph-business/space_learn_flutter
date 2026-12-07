/// LES VALEURS DU CHAMP « GENRE », ET LA LIMITE QUE LE SERVEUR LEUR IMPOSE.
///
/// ═════════════════════════════════════════════════════════════════════════════
/// LE DÉFAUT, vu sur un téléphone : en enregistrant « Informations
/// personnelles », la personne lisait « Un champ obligatoire ne doit pas
/// dépasser 15 caractères. » — sans savoir lequel, ni pourquoi.
///
/// C'était le genre. La liste proposait « Ne pas spécifier », qui fait SEIZE
/// caractères, et le serveur (space_learn_auth, models/user.go) refuse tout ce
/// qui dépasse QUINZE : la colonne `sexe` est un `varchar(15)` et la requête la
/// borne aussi (`max=15`). Quiconque choisissait ce quatrième choix ne pouvait
/// donc PAS enregistrer son profil — et comme ce champ est requis pour
/// l'enregistrement, ni passer à la suite.
///
/// POURQUOI LA CORRECTION EST ICI ET NON SUR LE SERVEUR. Relever la limite de
/// validation seule ne suffirait pas : la colonne en base est elle aussi de 15,
/// et l'écriture échouerait à son tour. Allonger la colonne est une migration de
/// la base de production, pour un mot qu'on peut écrire plus court.
///
/// LA VALEUR AFFICHÉE EST LA VALEUR ENVOYÉE : la liste déroulante envoie le
/// texte du choix tel quel. Chaque choix doit donc tenir dans la limite — c'est
/// ce que garde test/choix_de_sexe_test.dart, pour qu'un cinquième choix, ou un
/// libellé « amélioré », ne la dépasse pas à son tour sans que rien ne le dise.
/// ═════════════════════════════════════════════════════════════════════════════

/// La longueur maximale que le serveur accepte pour le genre.
///
/// Copie de `max=15` (models/user.go, UpdateUserRequest.Sexe) et de
/// `varchar(15)` (la colonne). Si l'un des deux change, celle-ci change avec.
const int longueurMaximaleDuSexe = 15;

/// Les choix proposés. Aucun ne doit dépasser [longueurMaximaleDuSexe].
const List<String> choixDeSexe = ["Homme", "Femme", "Autre", "Non précisé"];
