import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:flutter/foundation.dart';

/// État commun aux écrans : compte, notifications non lues, onglet affiché.
class BmkSession {
  BmkSession._();

  static late AuthRepository depot;

  /// Profil du membre ; null pour un visiteur.
  static final ValueNotifier<ProfileDto?> profil = ValueNotifier(null);
  static final ValueNotifier<int> nonLues = ValueNotifier(0);

  /// Onglet demandé : 0 accueil, 1 bibliothèque, 2 messe, 3 espace, 4 profil.
  static final ValueNotifier<int> onglet = ValueNotifier(0);

  /// Programme à reprendre dans l'assistant.
  static String? programmeAOuvrir;

  /// Mots à chercher en ouvrant la bibliothèque.
  static String? rechercheAOuvrir;

  static bool connecte = false;

  static bool aRole(Iterable<String> roles) =>
      profil.value?.roles.any(roles.contains) ?? false;

  static bool get estAdmin => aRole(const ['Administrator']);

  static Future<void> charger() async {
    connecte = await depot.getStoredTokens() != null;
    if (!connecte) {
      profil.value = null;
      nonLues.value = 0;
      return;
    }
    try {
      profil.value = await depot.getProfile();
    } catch (_) {
      // Sans réseau, le profil précédent reste affiché.
    }
    await rafraichirNotifications();
  }

  static Future<void> rafraichirNotifications() async {
    if (!connecte) return;
    try {
      final reponse = await depot.lire(
        'me/notifications',
        parametres: {'page': '1', 'pageSize': '1'},
      );
      nonLues.value = ((reponse as Map)['unread'] as num?)?.toInt() ?? 0;
    } catch (_) {}
  }

  static Future<void> fermer() async {
    await depot.logout();
    connecte = false;
    profil.value = null;
    nonLues.value = 0;
    onglet.value = 0;
  }
}
