import 'dart:typed_data';

import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

/// Ouvre un PDF dans l'application, avec envoi, impression et enregistrement.
Future<void> ouvrirDocument(
  BuildContext context, {
  required String titre,
  required Future<List<int>> Function() source,
  required String nom,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => _DocumentScreen(titre: titre, source: source, nom: nom),
  ),
);

class _DocumentScreen extends StatefulWidget {
  const _DocumentScreen({
    required this.titre,
    required this.source,
    required this.nom,
  });

  final String titre;
  final Future<List<int>> Function() source;
  final String nom;

  @override
  State<_DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends State<_DocumentScreen> {
  late Future<Uint8List> _contenu = _lire();

  Future<Uint8List> _lire() async => Uint8List.fromList(await widget.source());

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: BomokoTokens.neutral050,
    appBar: AppBar(
      toolbarHeight: 64,
      title: Text(
        widget.titre,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      actions: [
        IconButton(
          tooltip: 'Enregistrer',
          onPressed: () => enregistrer(context, () => _contenu, widget.nom),
          icon: const BmkIcon(BmkIcone.telecharger),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: FutureBuilder<Uint8List>(
      future: _contenu,
      builder: (context, etat) {
        if (etat.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (etat.data == null) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.topCenter,
              child: BmkVide.erreur(
                reessayer: () => setState(() => _contenu = _lire()),
              ),
            ),
          );
        }
        return PdfPreview(
          build: (_) => etat.data!,
          pdfFileName: widget.nom,
          canChangeOrientation: false,
          canChangePageFormat: false,
          canDebug: false,
          pdfPreviewPageDecoration: const BoxDecoration(color: Colors.white),
        );
      },
    ),
  );
}
