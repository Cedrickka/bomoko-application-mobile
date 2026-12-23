import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/navigation/menu_screen.dart';
import 'package:bomoko_mobile/src/screens/admin_liturgical_calendar_screen.dart';
import 'package:bomoko_mobile/src/screens/admin_members_screen.dart';
import 'package:bomoko_mobile/src/screens/admin_settings_screen.dart';
import 'package:bomoko_mobile/src/screens/aide_screen.dart';
import 'package:bomoko_mobile/src/screens/annuaire_screen.dart';
import 'package:bomoko_mobile/src/screens/auth_login_screen.dart';
import 'package:bomoko_mobile/src/screens/evenements_screen.dart';
import 'package:bomoko_mobile/src/screens/hors_connexion_screen.dart';
import 'package:bomoko_mobile/src/screens/mentions_screen.dart';
import 'package:bomoko_mobile/src/screens/mobile_modules_screen.dart';
import 'package:bomoko_mobile/src/screens/notifications_screen.dart';
import 'package:bomoko_mobile/src/screens/program_templates_screen.dart';
import 'package:bomoko_mobile/src/screens/programmes_screen.dart';
import 'package:bomoko_mobile/src/screens/register_screen.dart';
import 'package:bomoko_mobile/src/screens/social_aid_screen.dart';
import 'package:bomoko_mobile/src/screens/song_books_screen.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:flutter/material.dart';

/// Écrans de l'application, dans l'ordre des rubriques du site.
enum BmkPage {
  accueil(public: true, onglet: 0),
  bibliotheque(public: true, onglet: 1),
  assistant(onglet: 2),
  espace(onglet: 3),
  profil(onglet: 4),
  formations(public: true),
  programmes(),
  modeles(),
  livres(),
  horsConnexion(public: true),
  evenements(),
  galerie(public: true),
  communication(),
  aideSociale(),
  cotisations(),
  documents(),
  sondages(),
  studio(),
  annuaire(),
  notifications(),
  aide(public: true),
  mentions(public: true),
  pilotage(),
  membres(),
  reglages(),
  calendrier(),
  connexion(public: true),
  inscription(public: true);

  const BmkPage({this.public = false, this.onglet});

  /// Écran ouvert aux visiteurs sans compte.
  final bool public;
  final int? onglet;
}

class BmkNavigation {
  const BmkNavigation._();

  static Future<void> menu(BuildContext context) => Navigator.of(context).push(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => const MenuScreen(),
      transitionDuration: const Duration(milliseconds: 160),
      transitionsBuilder: (_, animation, _, enfant) =>
          FadeTransition(opacity: animation, child: enfant),
    ),
  );

  /// Ouvre un écran. Un visiteur est conduit à la connexion si l'écran est
  /// réservé aux membres.
  static Future<void> ouvrir(BuildContext context, BmkPage page) async {
    final navigateur = Navigator.of(context);
    if (!page.public && !BmkSession.connecte) {
      await navigateur.push(
        MaterialPageRoute<void>(
          builder: (_) => LoginScreen(authRepository: BmkSession.depot),
        ),
      );
      return;
    }
    final onglet = page.onglet;
    navigateur.popUntil((route) => route.isFirst);
    if (onglet != null) {
      BmkSession.onglet.value = onglet;
      return;
    }
    await navigateur.push(MaterialPageRoute<void>(builder: (_) => ecran(page)));
    if (page == BmkPage.notifications) {
      await BmkSession.rafraichirNotifications();
    }
  }

  static Widget ecran(BmkPage page) {
    final depot = BmkSession.depot;
    final profil = BmkSession.profil.value ?? visiteur();
    Widget module(BomokoModuleKind kind) =>
        BomokoModuleScreen(kind: kind, authRepository: depot, profile: profil);
    return switch (page) {
      BmkPage.formations => module(BomokoModuleKind.formations),
      BmkPage.galerie => module(BomokoModuleKind.galerie),
      BmkPage.communication => module(BomokoModuleKind.communication),
      BmkPage.cotisations => module(BomokoModuleKind.cotisations),
      BmkPage.documents => module(BomokoModuleKind.documents),
      BmkPage.sondages => module(BomokoModuleKind.sondages),
      BmkPage.studio => module(BomokoModuleKind.studioLabel),
      BmkPage.pilotage => module(BomokoModuleKind.executif),
      BmkPage.programmes => const ProgrammesScreen(),
      BmkPage.modeles => ProgramTemplatesScreen(authRepository: depot),
      BmkPage.livres => SongBooksScreen(authRepository: depot, profile: profil),
      BmkPage.horsConnexion => const HorsConnexionScreen(),
      BmkPage.evenements => const EvenementsScreen(),
      BmkPage.aideSociale => SocialAidScreen(authRepository: depot),
      BmkPage.annuaire => const AnnuaireScreen(),
      BmkPage.notifications => const NotificationsScreen(),
      BmkPage.aide => const AideScreen(),
      BmkPage.mentions => const MentionsScreen(),
      BmkPage.membres => AdminMembersScreen(
        authRepository: depot,
        profile: profil,
      ),
      BmkPage.reglages => AdminSettingsScreen(
        authRepository: depot,
        profile: profil,
      ),
      BmkPage.calendrier => AdminLiturgicalCalendarScreen(
        authRepository: depot,
        profile: profil,
      ),
      BmkPage.inscription => RegisterScreen(authRepository: depot),
      _ => LoginScreen(authRepository: depot),
    };
  }

  /// Écran correspondant à une adresse du site, pour les notifications.
  static BmkPage? pourLien(String? lien) {
    final chemin = Uri.tryParse(lien ?? '')?.pathSegments.firstOrNull;
    return switch (chemin) {
      'bibliotheque-des-chants' => BmkPage.bibliotheque,
      'assistant-liturgique' => BmkPage.assistant,
      'programmes' => BmkPage.programmes,
      'livres-de-chants' => BmkPage.livres,
      'formations' => BmkPage.formations,
      'galerie' => BmkPage.galerie,
      'communication' => BmkPage.communication,
      'aide-sociale' => BmkPage.aideSociale,
      'cotisations' => BmkPage.cotisations,
      'documents' => BmkPage.documents,
      'sondages-votes' => BmkPage.sondages,
      'studio-label' => BmkPage.studio,
      'evenements' => BmkPage.evenements,
      'annuaire' => BmkPage.annuaire,
      'espace-membre' => BmkPage.espace,
      'profil' => BmkPage.profil,
      'administration' when BmkSession.estAdmin => BmkPage.membres,
      _ => null,
    };
  }

  static ProfileDto visiteur() => ProfileDto(
    userId: '',
    fullName: '',
    isAccountDisabled: false,
    assistantAccessEnabled: false,
    musicLibraryAccessEnabled: true,
    socialAidAccessEnabled: false,
    roles: const [],
  );
}
