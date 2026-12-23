import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// Correction par son auteur d'un chant renvoyé par la relecture.
class CorrectionChantScreen extends StatefulWidget {
  const CorrectionChantScreen({
    super.key,
    required this.chant,
    required this.temps,
    required this.parties,
    required this.niveaux,
  });

  final SongDto chant;
  final List<String> temps;
  final List<String> parties;
  final List<String> niveaux;

  @override
  State<CorrectionChantScreen> createState() => _CorrectionChantScreenState();
}

class _CorrectionChantScreenState extends State<CorrectionChantScreen> {
  final _cle = GlobalKey<FormState>();
  late final _titre = TextEditingController(text: widget.chant.title);
  late final _compositeur = TextEditingController(text: widget.chant.composer);
  late final _paroles = TextEditingController(text: widget.chant.lyricsText);
  late String _temps = widget.chant.liturgicalSeason;
  late String _partie = widget.chant.songType;
  late String _niveau = widget.chant.level;
  PlatformFile? _partition;
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _titre.dispose();
    _compositeur.dispose();
    _paroles.dispose();
    super.dispose();
  }

  Future<void> _renvoyer() async {
    if (!_cle.currentState!.validate()) return;
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    final chant = widget.chant;
    try {
      final fichier = _partition;
      if (fichier != null) {
        await BmkSession.depot.uploadSongFile(
          chant.id,
          kind: 'sheet',
          bytes: fichier.bytes,
          filePath: fichier.path,
          fileName: fichier.name,
        );
      }
      await BmkSession.depot.envoyer('PUT', 'songs/${chant.id}/correction', {
        'title': _titre.text.trim(),
        'author': chant.author,
        'composer': _compositeur.text.trim(),
        'description': chant.description,
        'liturgicalSeason': _temps,
        'compatibleLiturgicalSeasons': chant.compatibleLiturgicalSeasons,
        'songType': _partie,
        'level': _niveau,
        'keySignature': chant.keySignature,
        'tags': chant.tags,
        'contexts': chant.contexts,
        'lyricsText': _paroles.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (erreur) {
      if (mounted) {
        setState(() {
          _envoi = false;
          _erreur = messageErreur(erreur);
        });
      }
    }
  }

  Widget _liste(
    String libelle,
    String valeur,
    List<String> choix,
    ValueChanged<String> onChange,
  ) => DropdownButtonFormField<String>(
    initialValue: valeur.isEmpty ? null : valeur,
    isExpanded: true,
    decoration: InputDecoration(labelText: libelle),
    items: [
      for (final item in {if (valeur.isNotEmpty) valeur, ...choix})
        DropdownMenuItem(value: item, child: Text(item)),
    ],
    onChanged: (nouveau) => onChange(nouveau ?? valeur),
  );

  String? _requis(String? texte) =>
      (texte ?? '').trim().isEmpty ? 'Ce champ est obligatoire.' : null;

  @override
  Widget build(BuildContext context) => BmkEcran(
    children: [
      const BmkEntete(
        surtitre: 'Mes chants',
        titre: 'Corriger mon chant',
        intro: 'Votre chant sera relu avant sa publication.',
      ),
      if (widget.chant.correctionNote.trim().isNotEmpty) ...[
        const SizedBox(height: 16),
        BmkCarte(
          fond: BomokoTokens.gold100,
          child: Text('Remarque reçue : ${widget.chant.correctionNote}'),
        ),
      ],
      const SizedBox(height: 18),
      Form(
        key: _cle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            TextFormField(
              controller: _titre,
              decoration: const InputDecoration(labelText: 'Titre du chant'),
              validator: _requis,
            ),
            TextFormField(
              controller: _compositeur,
              decoration: const InputDecoration(labelText: 'Compositeur'),
              validator: _requis,
            ),
            _liste('Temps liturgique', _temps, widget.temps, (v) => _temps = v),
            _liste(
              'Partie de la messe',
              _partie,
              widget.parties,
              (v) => _partie = v,
            ),
            _liste(
              'Niveau de difficulté',
              _niveau,
              widget.niveaux,
              (v) => _niveau = v,
            ),
            TextFormField(
              controller: _paroles,
              minLines: 6,
              maxLines: 14,
              decoration: const InputDecoration(labelText: 'Paroles'),
            ),
            OutlinedButton(
              onPressed: () async {
                final choix = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: const ['pdf'],
                );
                if (choix != null) {
                  setState(() => _partition = choix.files.single);
                }
              },
              child: Text(
                _partition?.name ?? 'Nouvelle partition PDF (facultatif)',
              ),
            ),
            if (_erreur != null)
              Text(
                _erreur!,
                style: const TextStyle(color: BomokoTokens.stateError),
              ),
            FilledButton(
              onPressed: _envoi ? null : _renvoyer,
              child: Text(_envoi ? 'Envoi…' : 'Renvoyer pour validation'),
            ),
          ],
        ),
      ),
    ],
  );
}
