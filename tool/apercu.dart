// Aperçu des écrans dans un navigateur, avec des données d'exemple. Jamais publié.
import 'package:bomoko_mobile/src/app.dart';
import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/navigation/menu_screen.dart';
import 'package:bomoko_mobile/src/screens/main_shell_screen.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await preparerFrancais();
  final repo = BmkSession.depot = AuthRepository();
  await repo.initialize();
  await BmkSession.charger();
  final ecran = (Uri.base.queryParameters['ecran'] ?? '0').replaceAll(
    'public-',
    '',
  );
  final onglet = int.tryParse(ecran);
  if (onglet != null) BmkSession.onglet.value = onglet;
  runApp(
    BomokoApp(
      accueil: onglet != null
          ? MainShellScreen(authRepository: repo)
          : ecran == 'menu'
          ? const MenuScreen()
          : BmkNavigation.ecran(BmkPage.values.byName(ecran)),
    ),
  );
}
