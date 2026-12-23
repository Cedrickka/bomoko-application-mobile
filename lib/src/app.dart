import 'dart:math' as math;

import 'package:bomoko_mobile/src/screens/auth_login_screen.dart';
import 'package:bomoko_mobile/src/screens/main_shell_screen.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/services/hors_connexion.dart';
import 'package:bomoko_mobile/src/theme/bomoko_theme.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

class BomokoApp extends StatefulWidget {
  const BomokoApp({super.key, this.accueil});

  /// Premier écran imposé, pour les essais.
  final Widget? accueil;

  @override
  State<BomokoApp> createState() => _BomokoAppState();
}

class _BomokoAppState extends State<BomokoApp> {
  final _depot = BmkSession.depot = AuthRepository();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Bomoko na Mindule',
    theme: BomokoTheme.light,
    debugShowCheckedModeBanner: false,
    locale: const Locale('fr', 'FR'),
    supportedLocales: const [Locale('fr', 'FR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, child) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(
          padding: media.padding.copyWith(
            bottom: math.max(media.padding.bottom, media.viewPadding.bottom),
          ),
        ),
        child: child ?? const SizedBox.shrink(),
      );
    },
    home: widget.accueil ?? _Bootstrap(authRepository: _depot),
    onGenerateRoute: (settings) => MaterialPageRoute<void>(
      builder: (_) => settings.name == LoginScreen.routeName
          ? LoginScreen(authRepository: _depot)
          : MainShellScreen(authRepository: _depot),
    ),
  );
}

/// Dates en français dans toute l'application.
Future<void> preparerFrancais() async {
  Intl.defaultLocale = 'fr_FR';
  await initializeDateFormatting('fr_FR');
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap({required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late final Future<void> _demarrage = _initialiser();

  Future<void> _initialiser() async {
    await preparerFrancais();
    await widget.authRepository.initialize();
    // Sans réseau, l'application s'ouvre quand même : les partitions gardées
    // restent accessibles.
    await Future.any([
      BmkSession.charger(),
      Future<void>.delayed(const Duration(seconds: 4)),
    ]);
    await HorsConnexion.instance.charger();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _demarrage,
    builder: (context, etat) => etat.connectionState == ConnectionState.done
        ? MainShellScreen(authRepository: widget.authRepository)
        : const _Ouverture(),
  );
}

/// Écran d'ouverture : logo en arc sur le violet de la charte.
class _Ouverture extends StatelessWidget {
  const _Ouverture();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: BomokoTokens.indigo800,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/branding/logo-arc-blanc.png',
            width: 190,
            semanticLabel: 'Bomoko na Mindule',
          ),
          const SizedBox(height: 26),
          Text(
            'L’unité autour du chant',
            style: Theme.of(
              context,
            ).textTheme.titleLarge!.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 26),
          const SizedBox(
            width: 120,
            child: LinearProgressIndicator(backgroundColor: Color(0x33FFFFFF)),
          ),
        ],
      ),
    ),
  );
}
