import 'package:shared_preferences/shared_preferences.dart';

/// Personnes dont le membre ne veut plus lire les commentaires sur ce téléphone.
class PersonnesMasquees {
  static const _cle = 'bomoko.personnes_masquees';

  static Future<Set<String>> lire() async =>
      (await SharedPreferences.getInstance()).getStringList(_cle)?.toSet() ??
      {};

  static Future<void> basculer(String nom) async {
    final noms = await lire();
    if (!noms.remove(nom)) noms.add(nom);
    await (await SharedPreferences.getInstance()).setStringList(
      _cle,
      noms.toList(),
    );
  }
}
