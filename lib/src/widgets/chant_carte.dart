import 'dart:io';

import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/services/hors_connexion.dart';
import 'package:bomoko_mobile/src/services/lecteur.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:bomoko_mobile/src/widgets/mini_lecteur.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

/// Première page des partitions, gardée en petit pour ne pas la recharger.
class Vignettes {
  Vignettes._();

  static final Map<String, Future<Uint8List?>> _enCours = {};

  static Future<Uint8List?> pour(String adresse) {
    final cle = Uri.parse(adresse).path;
    return _enCours[cle] ??= _produire(adresse, cle);
  }

  static Future<Uint8List?> _produire(String adresse, String cle) async {
    try {
      File? fichier;
      if (!kIsWeb) {
        final dossier = await Directory(
          '${(await getTemporaryDirectory()).path}/vignettes',
        ).create(recursive: true);
        fichier = File(
          '${dossier.path}/${cle.replaceAll(RegExp(r'[^A-Za-z0-9.]'), '_')}.png',
        );
        if (await fichier.exists()) return fichier.readAsBytes();
      }
      final source = Uint8List.fromList(
        await BmkSession.depot.downloadMediaFile(adresse),
      );
      await for (final page in Printing.raster(
        source,
        pages: const [0],
        dpi: 40,
      )) {
        final image = await page.toPng();
        await fichier?.writeAsBytes(image);
        return image;
      }
    } catch (_) {
      _enCours.remove(cle);
    }
    return null;
  }
}

class VignettePartition extends StatefulWidget {
  const VignettePartition({super.key, required this.chant});

  final SongDto chant;

  @override
  State<VignettePartition> createState() => _VignettePartitionState();
}

class _VignettePartitionState extends State<VignettePartition> {
  late final String? _adresse = partitionsDe(widget.chant).firstOrNull;
  late final Future<Uint8List?>? _image = _adresse == null
      ? null
      : Vignettes.pour(_adresse);

  @override
  Widget build(BuildContext context) => Semantics(
    button: _adresse != null,
    label: _adresse == null ? 'Partition absente' : 'Ouvrir la partition',
    child: GestureDetector(
      onTap: _adresse == null
          ? null
          : () => ChantActions.ouvrirPartition(context, widget.chant),
      child: Container(
        width: 68,
        height: 86,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: BomokoTokens.neutral050,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: BomokoTokens.neutral200),
        ),
        child: FutureBuilder<Uint8List?>(
          future: _image,
          builder: (context, etat) => etat.data == null
              ? Center(
                  child: BmkIcon(
                    _adresse == null ? BmkIcone.chant : BmkIcone.partition,
                    couleur: BomokoTokens.dore,
                  ),
                )
              : Image.memory(
                  etat.data!,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
        ),
      ),
    ),
  );
}

/// Carte d'un chant, comme dans la bibliothèque du site.
class ChantCarte extends StatelessWidget {
  const ChantCarte({
    super.key,
    required this.chant,
    this.file,
    this.onInfos,
    this.favori = false,
    this.onFavori,
    this.enAvant = false,
  });

  final SongDto chant;

  /// Chants de la liste, pour passer au suivant dans le lecteur.
  final List<SongDto>? file;
  final VoidCallback? onInfos;
  final bool favori;
  final VoidCallback? onFavori;

  /// Version courte, sans les gestes, pour l'accueil.
  final bool enAvant;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final partitions = partitionsDe(chant).length;
    final audio = chant.audioUrl.trim().isNotEmpty;
    final valide =
        chant.validationStatus.isEmpty || chant.validationStatus == 'Approved';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: BmkCarte(
        marges: const EdgeInsets.all(14),
        onTap: onInfos,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VignettePartition(chant: chant),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chant.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: styles.titleMedium!.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          chant.composer.trim().isEmpty
                              ? 'Compositeur non renseigné'
                              : chant.composer.trim(),
                          if (chant.songType.trim().isNotEmpty) chant.songType,
                        ].join(' · '),
                        style: styles.bodyMedium,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          if (!enAvant)
                            _Repere(
                              BmkIcone.coche,
                              valide
                                  ? 'Validé'
                                  : chant.validationStatusLabel.isEmpty
                                  ? 'En attente'
                                  : chant.validationStatusLabel,
                            ),
                          _Repere(
                            BmkIcone.chant,
                            audio ? 'Audio disponible' : 'Audio absent',
                          ),
                          _Repere(
                            BmkIcone.programme,
                            partitions == 0
                                ? 'Sans partition'
                                : '$partitions partition${partitions > 1 ? 's' : ''}',
                          ),
                          if (chant.voices.isNotEmpty)
                            _Repere(
                              BmkIcone.micro,
                              '${chant.voices.length} voix',
                            ),
                          if (chant.matchedInLyrics)
                            const _Repere(
                              BmkIcone.recherche,
                              'Trouvé dans les paroles',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (audio) ...[
              const SizedBox(height: 12),
              BarreEcoute(chant: chant, file: file),
            ],
            if (!enAvant) ...[
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: HorsConnexion.instance,
                builder: (context, _) => GestesChant(
                  gestes: [
                    (
                      favori ? BmkIcone.coeurPlein : BmkIcone.coeur,
                      'Favori',
                      onFavori ?? () => ChantActions.favori(context, chant),
                    ),
                    (
                      BmkIcone.partage,
                      'Partager',
                      () => ChantActions.partager(context, chant),
                    ),
                    (
                      BmkIcone.whatsapp,
                      'WhatsApp',
                      () => ChantActions.whatsapp(context, chant),
                    ),
                    (
                      BmkIcone.telecharger,
                      'Télécharger',
                      () => ChantActions.telecharger(context, chant),
                    ),
                    if (partitions > 0)
                      HorsConnexion.instance.contient(chant.id)
                          ? (
                              BmkIcone.coche,
                              'Gardée',
                              () => ChantActions.garder(context, chant),
                            )
                          : (
                              BmkIcone.horsConnexion,
                              'Hors connexion',
                              () => ChantActions.garder(context, chant),
                            ),
                    if (onInfos != null) (BmkIcone.infos, 'Infos', onInfos!),
                    (
                      BmkIcone.plus,
                      'Ajouter',
                      () => ChantActions.ajouter(context, chant),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Repere extends StatelessWidget {
  const _Repere(this.icone, this.texte);

  final BmkIcone icone;
  final String texte;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      BmkIcon(icone, taille: 15, couleur: BomokoTokens.dore),
      const SizedBox(width: 5),
      Flexible(
        child: Text(texte, style: Theme.of(context).textTheme.bodySmall),
      ),
    ],
  );
}

/// Grille de gestes : icône dans un carré bleuté, libellé dessous.
class GestesChant extends StatelessWidget {
  const GestesChant({super.key, required this.gestes});

  final List<(BmkIcone, String, VoidCallback)> gestes;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      final colonnes = contraintes.maxWidth > 560 ? gestes.length : 4;
      final largeur = contraintes.maxWidth / colonnes;
      return Wrap(
        runSpacing: 8,
        children: [
          for (final (icone, libelle, geste) in gestes)
            SizedBox(
              width: largeur,
              child: Semantics(
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: geste,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      children: [
                        BmkCarreIcone(icone),
                        const SizedBox(height: 5),
                        Text(
                          libelle,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall!
                              .copyWith(
                                color: BomokoTokens.textPrimary,
                                height: 1.15,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Bouton de lecture, onde et temps ; suit le lecteur commun.
class BarreEcoute extends StatelessWidget {
  const BarreEcoute({super.key, required this.chant, this.file, this.voix});

  final SongDto chant;
  final List<SongDto>? file;
  final SongVoiceDto? voix;

  @override
  Widget build(BuildContext context) {
    final lecteur = Lecteur.instance;
    return ListenableBuilder(
      listenable: lecteur,
      builder: (context, _) {
        final actif =
            lecteur.estActif(chant) && lecteur.voix == (voix?.label ?? '');
        return Row(
          children: [
            BoutonLecture(
              joue: actif && lecteur.joue,
              onPressed: () =>
                  lecteur.basculer(chant, file: file, partie: voix),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, contraintes) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: actif
                      ? (appui) => lecteur.aller(
                          appui.localPosition.dx / contraintes.maxWidth,
                        )
                      : null,
                  child: CustomPaint(
                    size: Size(contraintes.maxWidth, 40),
                    painter: _OndePainter(
                      graine: chant.id.hashCode,
                      avancement: actif ? lecteur.avancement : 0,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 38,
              child: Text(
                actif && lecteur.duree > Duration.zero
                    ? dureeLisible(lecteur.duree - lecteur.position)
                    : '--:--',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OndePainter extends CustomPainter {
  const _OndePainter({required this.graine, required this.avancement});

  final int graine;
  final double avancement;

  @override
  void paint(Canvas canvas, Size size) {
    final barres = (size.width / 6).floor();
    final pas = size.width / barres;
    for (var i = 0; i < barres; i++) {
      final x = pas * (i + .5);
      final force = (((i * 37 + graine.abs() % 97) * 29) % 23) / 23;
      final hauteur = size.height * (.22 + .68 * force) / 2;
      canvas.drawLine(
        Offset(x, size.height / 2 - hauteur),
        Offset(x, size.height / 2 + hauteur),
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = x <= size.width * avancement
              ? BomokoTokens.gold500
              : const Color(0xFFAFABC6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OndePainter ancien) =>
      ancien.avancement != avancement || ancien.graine != graine;
}
