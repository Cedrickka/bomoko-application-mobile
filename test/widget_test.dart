import 'package:bomoko_mobile/src/app.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> ouvrir(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const BomokoApp());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 1)),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('un visiteur arrive sur l’accueil', (tester) async {
    await ouvrir(tester);
    expect(BmkSession.connecte, isFalse);
    expect(find.text('Trouver un chant'), findsOneWidget);
    expect(find.text('Connexion'), findsOneWidget);
  });

  testWidgets('« Connexion » ouvre l’écran du site', (tester) async {
    await ouvrir(tester);
    await tester.tap(find.text('Connexion'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Se connecter'), findsAtLeastNWidgets(1));
    expect(find.text('Créer un compte'), findsOneWidget);
  });
}
