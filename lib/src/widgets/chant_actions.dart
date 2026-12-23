import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/screens/partition_screen.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/services/hors_connexion.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

/// Parties de la messe acceptées par l'API, avec leur libellé.
const Map<String, String> partiesDeMesse = {
  'Entree': 'Entrée',
  'Kyrie': 'Kyrie',
  'Aspersion': 'Aspersion',
  'Gloria': 'Gloria',
  'Psaume': 'Psaume',
  'Alleluia': 'Alléluia / Acclamation',
  'Credo': 'Credo',
  'PriereUniverselle': 'Prière universelle',
  'Offertoire': 'Préparation des dons',
  'Sanctus': 'Sanctus',
  'Anamnese': 'Anamnèse',
  'Agnus': 'Agnus Dei',
  'Communion': 'Communion',
  'ActionGrace': 'Action de grâce',
  'Sortie': 'Renvoi / Final',
};

String lienChant(SongDto chant) =>
    'https://bomokonamindule.com/bibliotheque-des-chants/?chant=${Uri.encodeComponent(chant.id)}';

/// Nom clair pour un fichier : « Type - Titre court - Précision - date.ext ».
String nomDeFichier(
  String type,
  String titre,
  String precision,
  String extension, {
  DateTime? date,
}) {
  String propre(String texte) => texte
      .replaceAll(RegExp(r'[\\/:*?"<>|\r\n]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final court = propre(titre);
  final nom = [
    type,
    court.length > 60 ? court.substring(0, 60).trim() : court,
    if (propre(precision).isNotEmpty) propre(precision),
    DateFormat('yyyy-MM-dd').format(date ?? DateTime.now()),
  ].join(' - ');
  return '$nom.$extension';
}

Future<void> ouvrirAdresse(BuildContext context, String adresse) async {
  var ouvert = false;
  try {
    ouvert = await launchUrl(
      Uri.parse(adresse),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {}
  if (!ouvert && context.mounted) {
    annoncer(context, 'Ouverture impossible sur ce téléphone.');
  }
}

Future<void> envoyerWhatsApp(BuildContext context, String texte) =>
    ouvrirAdresse(context, 'https://wa.me/?text=${Uri.encodeComponent(texte)}');

Future<void> copier(BuildContext context, String texte, String message) async {
  await Clipboard.setData(ClipboardData(text: texte));
  if (context.mounted) annoncer(context, message);
}

/// Gestes possibles sur un chant, communs à tous les écrans.
class ChantActions {
  const ChantActions._();

  static bool _membre(BuildContext context) {
    if (BmkSession.connecte) return true;
    BmkNavigation.ouvrir(context, BmkPage.connexion);
    return false;
  }

  static String _texte(SongDto chant) =>
      '🎶 *${chant.title.trim()}*'
      '${chant.composer.trim().isEmpty ? '' : '\n${chant.composer.trim()}'}'
      '\n${lienChant(chant)}';

  static Future<void> whatsapp(BuildContext context, SongDto chant) =>
      envoyerWhatsApp(context, _texte(chant));

  static Future<void> partager(BuildContext context, SongDto chant) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (feuille) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BmkLigne(
                icone: BmkIcone.whatsapp,
                titre: 'Envoyer sur WhatsApp',
                onTap: () {
                  Navigator.pop(feuille);
                  whatsapp(context, chant);
                },
              ),
              BmkLigne(
                icone: BmkIcone.lien,
                titre: 'Copier le lien',
                onTap: () {
                  Navigator.pop(feuille);
                  copier(context, lienChant(chant), 'Lien du chant copié.');
                },
              ),
              if (BmkSession.connecte && partitionsDe(chant).isNotEmpty)
                BmkLigne(
                  icone: BmkIcone.partition,
                  titre: 'Envoyer la partition',
                  detail: 'Choisissez l’application qui recevra le PDF.',
                  onTap: () {
                    Navigator.pop(feuille);
                    _envoyerPartition(context, chant);
                  },
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );

  static Future<void> _envoyerPartition(
    BuildContext context,
    SongDto chant,
  ) async {
    annoncer(context, 'Préparation de la partition…');
    try {
      final contenu = await BmkSession.depot.downloadMediaFile(
        partitionsDe(chant).first,
      );
      await Printing.sharePdf(
        bytes: Uint8List.fromList(contenu),
        filename: nomDeFichier('Partition', chant.title, chant.composer, 'pdf'),
      );
    } catch (erreur) {
      if (context.mounted) annoncer(context, messageErreur(erreur));
    }
  }

  static Future<void> favori(
    BuildContext context,
    SongDto chant, {
    bool ajouter = true,
  }) async {
    if (!_membre(context)) return;
    try {
      await BmkSession.depot.setSongFavorite(chant.id, ajouter);
      if (context.mounted) {
        annoncer(
          context,
          ajouter
              ? '${chant.title} ajouté aux favoris.'
              : '${chant.title} retiré des favoris.',
        );
      }
    } catch (erreur) {
      if (context.mounted) annoncer(context, messageErreur(erreur));
    }
  }

  static Future<void> ouvrirPartition(
    BuildContext context,
    SongDto chant,
  ) async {
    final adresses = partitionsDe(chant);
    if (adresses.isEmpty) {
      annoncer(context, 'Ce chant n’a pas encore de partition.');
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartitionScreen(
          titre: chant.title,
          sousTitre: chant.composer,
          sources: adresses,
        ),
      ),
    );
    if (BmkSession.connecte) {
      try {
        await BmkSession.depot.markSongViewed(chant.id);
      } catch (_) {}
    }
  }

  static Future<void> telecharger(BuildContext context, SongDto chant) async {
    if (!_membre(context)) return;
    final choix = <(BmkIcone, String, String, String)>[
      for (final (rang, adresse) in partitionsDe(chant).indexed)
        (
          BmkIcone.partition,
          partitionsDe(chant).length == 1
              ? 'Partition'
              : 'Partition ${rang + 1}',
          adresse,
          'Partition',
        ),
      if (chant.audioUrl.trim().isNotEmpty)
        (BmkIcone.chant, 'Audio', chant.audioUrl, 'Audio'),
      for (final voix in chant.voices)
        (
          BmkIcone.micro,
          'Voix : ${voix.label}',
          voix.audioUrl,
          'Audio ${voix.label}',
        ),
      if (chant.lyricsFileUrl.trim().isNotEmpty)
        (BmkIcone.programme, 'Paroles', chant.lyricsFileUrl, 'Paroles'),
    ];
    if (choix.isEmpty) {
      annoncer(context, 'Aucun fichier à télécharger pour ce chant.');
      return;
    }
    final retenu = choix.length == 1
        ? choix.first
        : await showModalBottomSheet<(BmkIcone, String, String, String)>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (feuille) => SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final c in choix)
                      BmkLigne(
                        icone: c.$1,
                        titre: c.$2,
                        onTap: () => Navigator.pop(feuille, c),
                      ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          );
    if (retenu == null || !context.mounted) return;
    await enregistrer(
      context,
      () => BmkSession.depot.downloadMediaFile(retenu.$3),
      nomDeFichier(
        retenu.$4,
        chant.title,
        chant.composer,
        Uri.parse(retenu.$3).path.split('.').last,
      ),
    );
  }

  static Future<void> garder(BuildContext context, SongDto chant) async {
    if (!_membre(context)) return;
    final reserve = HorsConnexion.instance;
    try {
      if (reserve.contient(chant.id)) {
        await reserve.retirer(chant.id);
        if (context.mounted) {
          annoncer(context, 'Partition retirée du téléphone.');
        }
        return;
      }
      annoncer(context, 'Enregistrement de la partition…');
      await reserve.garder(chant);
      if (context.mounted) {
        annoncer(context, 'Partition gardée. Elle s’ouvre sans réseau.');
      }
    } catch (erreur) {
      if (context.mounted) annoncer(context, messageErreur(erreur));
    }
  }

  /// Ajoute le chant à un programme en préparation.
  static Future<void> ajouter(BuildContext context, SongDto chant) async {
    if (!_membre(context)) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AjoutProgramme(chant: chant, origine: context),
    );
  }
}

/// Télécharge un fichier puis propose de l'enregistrer sur le téléphone.
Future<void> enregistrer(
  BuildContext context,
  Future<List<int>> Function() source,
  String nom,
) async {
  annoncer(context, 'Téléchargement en cours…');
  try {
    final contenu = Uint8List.fromList(await source());
    final chemin = await FilePicker.platform.saveFile(
      dialogTitle: 'Enregistrer le fichier',
      fileName: nom,
      bytes: contenu,
    );
    if (context.mounted) {
      annoncer(
        context,
        chemin == null ? 'Téléchargement annulé.' : 'Fichier enregistré : $nom',
      );
    }
  } catch (erreur) {
    if (context.mounted) annoncer(context, messageErreur(erreur));
  }
}

class _AjoutProgramme extends StatefulWidget {
  const _AjoutProgramme({required this.chant, required this.origine});

  final SongDto chant;
  final BuildContext origine;

  @override
  State<_AjoutProgramme> createState() => _AjoutProgrammeState();
}

class _AjoutProgrammeState extends State<_AjoutProgramme> {
  late final Future<List<MassProgramListItemDto>> _programmes = _charger();
  late String _partie = _partieProbable();
  bool _envoi = false;

  Future<List<MassProgramListItemDto>> _charger() async {
    final liste = await BmkSession.depot.getMassPrograms();
    return liste.items
        .where((p) => p.status.toLowerCase() != 'archived')
        .toList();
  }

  String _partieProbable() {
    final type = widget.chant.songType.toLowerCase();
    for (final partie in partiesDeMesse.entries) {
      if (partie.value.toLowerCase() == type) return partie.key;
    }
    return 'Entree';
  }

  Future<void> _ajouter(MassProgramListItemDto programme) async {
    setState(() => _envoi = true);
    final navigateur = Navigator.of(context);
    try {
      await BmkSession.depot.addMassProgramItem(
        programme.id,
        AddMassProgramItemPayload(
          songId: widget.chant.id,
          sectionKey: _partie,
          sectionLabel: partiesDeMesse[_partie]!,
          selectionSource: 'Bibliothèque',
          keySignature: widget.chant.keySignature,
        ),
      );
      BmkSession.programmeAOuvrir = programme.id;
      navigateur.pop();
      if (widget.origine.mounted) {
        annoncer(
          widget.origine,
          'Ajouté à « ${programme.title} », ${partiesDeMesse[_partie]}.',
        );
      }
    } catch (erreur) {
      if (!mounted) return;
      setState(() => _envoi = false);
      navigateur.pop();
      if (widget.origine.mounted) {
        annoncer(widget.origine, messageErreur(erreur));
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ajouter au programme',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            widget.chant.title,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _partie,
            decoration: const InputDecoration(labelText: 'Partie de la messe'),
            items: [
              for (final partie in partiesDeMesse.entries)
                DropdownMenuItem(value: partie.key, child: Text(partie.value)),
            ],
            onChanged: (valeur) => setState(() => _partie = valeur ?? _partie),
          ),
          const SizedBox(height: 16),
          BmkChargement(
            futur: _programmes,
            builder: (context, programmes) => programmes.isEmpty
                ? BmkVide(
                    titre: 'Aucun programme en préparation',
                    texte: 'Commencez un programme, puis ajoutez-y ce chant.',
                    icone: BmkIcone.programme,
                    action: 'Créer un programme',
                    onAction: () =>
                        BmkNavigation.ouvrir(context, BmkPage.assistant),
                  )
                : BmkListe(
                    lignes: [
                      for (final programme in programmes)
                        BmkLigne(
                          icone: BmkIcone.programme,
                          titre: programme.title,
                          detail: accorder('${programme.itemsCount} chant(s)'),
                          onTap: _envoi ? null : () => _ajouter(programme),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    ),
  );
}
