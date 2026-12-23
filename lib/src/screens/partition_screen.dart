import 'dart:typed_data';

import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/services/hors_connexion.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/mini_lecteur.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

/// Lecture d'une partition ou d'un document PDF dans l'application.
class PartitionScreen extends StatefulWidget {
  const PartitionScreen({
    super.key,
    required this.titre,
    this.sousTitre = '',
    required this.sources,
    this.local = false,
  });

  final String titre;
  final String sousTitre;

  /// Adresses de l'API, ou noms de fichiers gardés si [local].
  final List<String> sources;
  final bool local;

  @override
  State<PartitionScreen> createState() => _PartitionScreenState();
}

class _PartitionScreenState extends State<PartitionScreen> {
  int _rang = 0;
  late Future<Uint8List> _contenu = _lire();

  Future<Uint8List> _lire() async => widget.local
      ? HorsConnexion.instance.lire(widget.sources[_rang])
      : Uint8List.fromList(
          await BmkSession.depot.downloadMediaFile(widget.sources[_rang]),
        );

  static bool _estPdf(Uint8List octets) =>
      octets.length > 4 && octets[0] == 0x25 && octets[1] == 0x50;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: BomokoTokens.neutral050,
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.titre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: styles.titleLarge,
            ),
            if (widget.sousTitre.isNotEmpty)
              Text(
                widget.sousTitre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: styles.bodySmall,
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (widget.sources.length > 1)
            ColoredBox(
              color: Colors.white,
              child: BmkOnglets(
                titres: [
                  for (var i = 1; i <= widget.sources.length; i++)
                    'Partition $i',
                ],
                actif: _rang,
                onChange: (rang) => setState(() {
                  _rang = rang;
                  _contenu = _lire();
                }),
              ),
            ),
          Expanded(
            child: FutureBuilder<Uint8List>(
              future: _contenu,
              builder: (context, etat) {
                if (etat.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final octets = etat.data;
                if (octets == null) {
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
                if (!_estPdf(octets)) {
                  return InteractiveViewer(
                    maxScale: 6,
                    child: Center(
                      child: Image.memory(
                        octets,
                        errorBuilder: (_, _, _) => const Text(
                          'Ce format ne peut pas être affiché ici.',
                        ),
                      ),
                    ),
                  );
                }
                return PdfPreview(
                  key: ValueKey(_rang),
                  build: (_) => octets,
                  useActions: false,
                  canDebug: false,
                  pdfPreviewPageDecoration: const BoxDecoration(
                    color: Colors.white,
                  ),
                  loadingWidget: const CircularProgressIndicator(),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: const MiniLecteur(margeBasse: true),
    );
  }
}
