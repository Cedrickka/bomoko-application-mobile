import 'dart:convert';
import 'dart:io';

import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PartitionGardee {
  const PartitionGardee({
    required this.id,
    required this.titre,
    required this.compositeur,
    required this.fichiers,
    this.paroles = '',
  });

  final String id;
  final String titre;
  final String compositeur;
  final List<String> fichiers;
  final String paroles;

  Map<String, dynamic> toJson() => {
    'id': id,
    'titre': titre,
    'compositeur': compositeur,
    'fichiers': fichiers,
    'paroles': paroles,
  };

  factory PartitionGardee.fromJson(Map<String, dynamic> json) =>
      PartitionGardee(
        id: json['id'] as String,
        titre: json['titre'] as String,
        compositeur: json['compositeur'] as String? ?? '',
        fichiers: (json['fichiers'] as List).cast<String>(),
        paroles: json['paroles'] as String? ?? '',
      );
}

/// Partitions gardées sur le téléphone, lisibles sans réseau.
class HorsConnexion extends ChangeNotifier {
  HorsConnexion._();

  static final HorsConnexion instance = HorsConnexion._();
  static const _cle = 'bomoko.horsconnexion.v1';

  List<PartitionGardee> partitions = const [];
  bool _lu = false;

  bool contient(String id) => partitions.any((p) => p.id == id);

  Future<void> charger() async {
    if (_lu) return;
    _lu = true;
    final reglages = await SharedPreferences.getInstance();
    partitions = [
      for (final texte in reglages.getStringList(_cle) ?? const <String>[])
        PartitionGardee.fromJson(jsonDecode(texte) as Map<String, dynamic>),
    ];
    notifyListeners();
  }

  Future<Directory> _dossier() async {
    final base = await getApplicationDocumentsDirectory();
    return Directory('${base.path}/partitions').create(recursive: true);
  }

  Future<void> garder(SongDto chant) async {
    await charger();
    final sources = partitionsDe(chant);
    if (sources.isEmpty) {
      throw Exception('Ce chant n’a pas encore de partition.');
    }
    final dossier = await _dossier();
    final noms = <String>[];
    for (var rang = 0; rang < sources.length; rang++) {
      final contenu = await BmkSession.depot.downloadMediaFile(sources[rang]);
      final extension = Uri.parse(sources[rang]).path.split('.').last;
      final nom = '${chant.id}-$rang.$extension';
      await File('${dossier.path}/$nom').writeAsBytes(contenu, flush: true);
      noms.add(nom);
    }
    partitions = [
      ...partitions.where((p) => p.id != chant.id),
      PartitionGardee(
        id: chant.id,
        titre: chant.title,
        compositeur: chant.composer,
        fichiers: noms,
        paroles: chant.lyricsText,
      ),
    ]..sort((a, b) => a.titre.toLowerCase().compareTo(b.titre.toLowerCase()));
    await _enregistrer();
  }

  Future<void> retirer(String id) async {
    final cible = partitions.where((p) => p.id == id).firstOrNull;
    if (cible == null) return;
    final dossier = await _dossier();
    for (final nom in cible.fichiers) {
      final fichier = File('${dossier.path}/$nom');
      if (await fichier.exists()) await fichier.delete();
    }
    partitions = partitions.where((p) => p.id != id).toList();
    await _enregistrer();
  }

  Future<Uint8List> lire(String nom) async {
    final dossier = await _dossier();
    return File('${dossier.path}/$nom').readAsBytes();
  }

  Future<void> _enregistrer() async {
    final reglages = await SharedPreferences.getInstance();
    await reglages.setStringList(_cle, [
      for (final p in partitions) jsonEncode(p.toJson()),
    ]);
    notifyListeners();
  }
}

/// Adresses des partitions d'un chant, sans doublon.
List<String> partitionsDe(SongDto chant) => <String>{
  ...chant.sheetUrls.where((adresse) => adresse.trim().isNotEmpty),
  if (chant.sheetUrl.trim().isNotEmpty) chant.sheetUrl,
}.toList(growable: false);
