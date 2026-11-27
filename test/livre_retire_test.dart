// UN LIVRE SUPPRIMÉ NE DOIT PLUS SE LIRE.
//
// La fiche reçoit l'ouvrage de l'écran qui l'ouvre — une copie, déjà en
// mémoire — puis le redemande au serveur. Quand le serveur répondait que le
// livre n'existe plus, cet échec tombait dans la branche des pannes : la
// fiche gardait la copie périmée, affichait « Réessayer » et laissait ses
// boutons de lecture. On lisait donc un ouvrage retiré du catalogue.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:space_learn_flutter/core/space_learn/data/dataServices/bookService.dart';
import 'package:space_learn_flutter/core/space_learn/data/model/book_model.dart';
import 'package:space_learn_flutter/core/space_learn/pages/widgets/details/book_detail_page.dart';
import 'package:space_learn_flutter/core/themes/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  BookModel livre() =>
      BookModel.fromJson({'id': 'b1', 'titre': 'CRYPTO', 'prix': 0});

  Future<void> rendre(WidgetTester tester, BookService service) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.clair,
        home: BookDetailPage(book: livre(), service: service),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('le serveur dit que le livre n’existe plus : la fiche le dit', (
    tester,
  ) async {
    // La réponse exacte du serveur (modules/livre/controller.go) : du jargon,
    // en anglais, que l'écran ne doit pas relayer tel quel.
    final service = BookService(
      client: MockClient(
        (req) async => http.Response(
          '{"success":false,"message":"Livre not found"}',
          404,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );

    await rendre(tester, service);

    expect(find.text("Ce livre n'est plus disponible"), findsOneWidget);
    expect(find.textContaining('Livre not found'), findsNothing);

    // Et surtout : plus rien qui laisse croire qu'on peut encore le lire.
    expect(find.text('CRYPTO'), findsNothing);
    expect(find.textContaining('Lire gratuitement'), findsNothing);
    expect(find.textContaining('Lire l’extrait'), findsNothing);
  });

  testWidgets('une panne ne fait pas disparaître le livre', (tester) async {
    // Le serveur ne répond pas : c'est un doute, pas un verdict. La fiche
    // garde ce qu'elle a et propose de réessayer.
    final service = BookService(
      client: MockClient(
        (req) async => throw http.ClientException('Failed host lookup'),
      ),
    );

    await rendre(tester, service);

    expect(find.text("Ce livre n'est plus disponible"), findsNothing);
    expect(
      find.text('CRYPTO'),
      findsWidgets,
      reason: 'une coupure réseau n’efface pas un livre',
    );
  });
}
