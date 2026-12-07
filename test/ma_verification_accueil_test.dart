import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:space_learn_flutter/core/space_learn/data/dataServices/editorial_service.dart';
import 'package:space_learn_flutter/core/space_learn/pages/widgets/auteur/accueil/ma_verification.dart';

/// LE BLOC « VÉRIFICATION » DE L'ACCUEIL AUTEUR NE RESTE PAS INDÉFINIMENT.
///
/// Il affichait à chaque ouverture une carte de six lignes, même quand
/// l'auteur n'avait plus rien à faire. Ce test tient :
///   1. en attente : une ligne courte, sans le long paragraphe ;
///   2. la croix le masque, et il reste masqué à la réouverture ;
///   3. il revient quand l'état change (ici : vérification accordée).
class _Service extends EditorialService {
  _Service(this.etat);
  MaVerification etat;

  @override
  Future<MaVerification> maVerification(String authToken) async => etat;
}

MaVerification _enAttente() => const MaVerification(
  etat: 'demandee',
  libelle: 'Vérification demandée',
  phrase: "Votre demande de vérification est enregistrée. Vous n'avez rien "
      "à faire : nous revenons vers vous dès qu'elle a été examinée.",
  motif: '',
  verifiee: false,
  demandes: 1,
  peutDemander: false,
);

MaVerification _verifiee() => const MaVerification(
  etat: 'verifiee',
  libelle: 'Identité vérifiée',
  phrase: '',
  motif: '',
  verifiee: true,
  demandes: 1,
  peutDemander: false,
);

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'jeton'});
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> afficher(WidgetTester tester, EditorialService service) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MaVerificationAuteur(service: service)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('en attente : une ligne courte, pas le long paragraphe', (
    tester,
  ) async {
    await afficher(tester, _Service(_enAttente()));

    expect(find.text('Vérification en cours'), findsOneWidget);
    expect(find.textContaining('Nous ne vous demanderons jamais'), findsNothing);
    expect(find.textContaining("Vous n'avez rien à faire"), findsNothing);
  });

  testWidgets('la croix masque le bloc, et il reste masqué', (tester) async {
    final service = _Service(_enAttente());
    await afficher(tester, service);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Vérification en cours'), findsNothing);

    // Réouverture de l'accueil : toujours masqué.
    await tester.pumpWidget(const SizedBox());
    await afficher(tester, service);
    expect(find.text('Vérification en cours'), findsNothing);
  });

  testWidgets('il revient quand l\'état change', (tester) async {
    final service = _Service(_enAttente());
    await afficher(tester, service);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    service.etat = _verifiee();
    await tester.pumpWidget(const SizedBox());
    await afficher(tester, service);
    expect(find.text('Identité vérifiée'), findsOneWidget);
  });

  testWidgets('jamais demandée : le bouton est là, la phrase est courte', (
    tester,
  ) async {
    await afficher(tester, _Service(MaVerification.aucune));

    expect(find.text('Demander la vérification'), findsOneWidget);
    expect(
      find.textContaining("Aucune pièce d'identité ne vous sera demandée"),
      findsOneWidget,
    );
  });
}
