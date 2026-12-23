import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:flutter/foundation.dart';

/// Lecteur unique de l'application : un seul chant joue à la fois et la lecture
/// continue quand on change d'écran.
class Lecteur extends ChangeNotifier {
  Lecteur._();

  static final Lecteur instance = Lecteur._();

  AudioPlayer? _lecteur;
  final List<StreamSubscription<dynamic>> _ecoutes = [];
  List<SongDto> _file = const [];

  SongDto? chant;
  String voix = '';
  bool joue = false;
  bool charge = false;
  String? erreur;
  Duration duree = Duration.zero;
  Duration position = Duration.zero;

  double get avancement => duree.inMilliseconds <= 0
      ? 0
      : (position.inMilliseconds / duree.inMilliseconds).clamp(0.0, 1.0);

  bool estActif(SongDto autre) => chant?.id == autre.id;

  AudioPlayer _preparer() {
    final existant = _lecteur;
    if (existant != null) return existant;
    final lecteur = _lecteur = AudioPlayer();
    _ecoutes.addAll([
      lecteur.onDurationChanged.listen((valeur) {
        duree = valeur;
        notifyListeners();
      }),
      lecteur.onPositionChanged.listen((valeur) {
        position = valeur;
        charge = false;
        notifyListeners();
      }),
      lecteur.onPlayerStateChanged.listen((etat) {
        joue = etat == PlayerState.playing;
        notifyListeners();
      }),
      lecteur.onPlayerComplete.listen((_) {
        position = Duration.zero;
        joue = false;
        notifyListeners();
        if (voix.isEmpty && aSuivant) unawaited(suivant());
      }),
    ]);
    return lecteur;
  }

  /// Joue [nouveau], ou met en pause et reprend s'il est déjà chargé.
  Future<void> basculer(
    SongDto nouveau, {
    List<SongDto>? file,
    SongVoiceDto? partie,
  }) async {
    if (file != null) {
      _file = file.where((c) => c.audioUrl.trim().isNotEmpty).toList();
    }
    final source = (partie?.audioUrl ?? nouveau.audioUrl).trim();
    final nomVoix = partie?.label ?? '';
    if (source.isEmpty) return;
    final lecteur = _preparer();
    try {
      if (estActif(nouveau) && voix == nomVoix && erreur == null) {
        if (joue) {
          await lecteur.pause();
        } else if (position > Duration.zero) {
          await lecteur.resume();
        } else {
          await _lancer(lecteur, source);
        }
        return;
      }
      chant = nouveau;
      voix = nomVoix;
      await _lancer(lecteur, source);
    } catch (_) {
      _echec();
    }
  }

  Future<void> _lancer(AudioPlayer lecteur, String source) async {
    position = Duration.zero;
    duree = Duration.zero;
    erreur = null;
    charge = true;
    notifyListeners();
    await lecteur.stop();
    await lecteur.play(UrlSource(BmkSession.depot.toAbsoluteUrl(source)));
  }

  void _echec() {
    joue = false;
    charge = false;
    erreur = 'Lecture impossible. Vérifiez votre connexion.';
    notifyListeners();
  }

  int get _rang => _file.indexWhere((c) => c.id == chant?.id);
  bool get aSuivant => _rang >= 0 && _rang < _file.length - 1;
  bool get aPrecedent => _rang > 0;

  Future<void> suivant() async {
    if (aSuivant) await basculer(_file[_rang + 1]);
  }

  Future<void> precedent() async {
    if (aPrecedent) await basculer(_file[_rang - 1]);
  }

  Future<void> aller(double fraction) async {
    if (duree == Duration.zero) return;
    await _lecteur?.seek(
      Duration(
        milliseconds: (duree.inMilliseconds * math.min(fraction, 0.995))
            .round(),
      ),
    );
  }

  Future<void> fermer() async {
    await _lecteur?.stop();
    chant = null;
    voix = '';
    joue = false;
    charge = false;
    position = duree = Duration.zero;
    notifyListeners();
  }
}

String dureeLisible(Duration valeur) =>
    '${valeur.inMinutes}:${valeur.inSeconds.remainder(60).toString().padLeft(2, '0')}';
