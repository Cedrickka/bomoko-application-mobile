import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/hors_connexion.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:bomoko_mobile/src/widgets/chant_carte.dart';
import 'package:bomoko_mobile/src/widgets/mini_lecteur.dart';
import 'package:flutter/material.dart';

/// Fiche complète d'un chant : écoute, voix, partitions, paroles.
class FicheChantScreen extends StatelessWidget {
  const FicheChantScreen({
    super.key,
    required this.chant,
    this.file,
    this.gestion,
  });

  final SongDto chant;
  final List<SongDto>? file;

  /// Outils de l'auteur ou des responsables, ajoutés sous la fiche.
  final Widget Function(BuildContext context)? gestion;

  static Future<void> ouvrir(
    BuildContext context,
    SongDto chant, {
    List<SongDto>? file,
    Widget Function(BuildContext context)? gestion,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          FicheChantScreen(chant: chant, file: file, gestion: gestion),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final paroles = parolesLisibles(chant.lyricsText);
    final partitions = partitionsDe(chant);
    final reperes = <(String, String)>[
      ('Partie de la messe', chant.songType),
      ('Temps liturgique', chant.liturgicalSeason),
      ('Tonalité', chant.keySignature),
      ('Niveau', chant.level),
      ('Proposé par', chant.createdByDisplayName),
    ].where((r) => r.$2.trim().isNotEmpty).toList();

    return Scaffold(
      appBar: const BmkAppBar(),
      bottomNavigationBar: const MiniLecteur(margeBasse: true),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          20,
          16,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          BmkHero(
            surtitre: 'Fiche du chant',
            titre: chant.title,
            intro: chant.composer.trim().isEmpty
                ? 'Compositeur non renseigné'
                : chant.composer,
            actions: [
              if (partitions.isNotEmpty)
                BmkBoutonOrange(
                  texte: partitions.length == 1
                      ? 'Ouvrir la partition'
                      : 'Ouvrir les ${partitions.length} partitions',
                  icone: BmkIcone.partition,
                  onPressed: () => ChantActions.ouvrirPartition(context, chant),
                ),
              BmkBoutonClair(
                texte: 'Ajouter à un programme',
                onPressed: () => ChantActions.ajouter(context, chant),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (chant.audioUrl.trim().isNotEmpty)
            BmkCarte(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Écouter', style: styles.titleMedium),
                  const SizedBox(height: 10),
                  BarreEcoute(chant: chant, file: file),
                ],
              ),
            ),
          if (chant.voices.isNotEmpty) ...[
            const SizedBox(height: 14),
            BmkCarte(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Apprendre voix par voix', style: styles.titleMedium),
                  for (final voix in chant.voices) ...[
                    const SizedBox(height: 14),
                    Text(voix.label, style: styles.titleSmall),
                    const SizedBox(height: 6),
                    BarreEcoute(chant: chant, voix: voix),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          BmkCarte(
            child: ListenableBuilder(
              listenable: HorsConnexion.instance,
              builder: (context, _) => GestesChant(
                gestes: [
                  (
                    BmkIcone.coeur,
                    'Favori',
                    () => ChantActions.favori(context, chant),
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
                  if (partitions.isNotEmpty)
                    (
                      HorsConnexion.instance.contient(chant.id)
                          ? BmkIcone.coche
                          : BmkIcone.horsConnexion,
                      HorsConnexion.instance.contient(chant.id)
                          ? 'Gardée'
                          : 'Hors connexion',
                      () => ChantActions.garder(context, chant),
                    ),
                ],
              ),
            ),
          ),
          if (chant.correctionNote.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            BmkCarte(
              fond: BomokoTokens.gold100,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Correction demandée', style: styles.titleMedium),
                  const SizedBox(height: 4),
                  Text(chant.correctionNote, style: styles.bodyLarge),
                ],
              ),
            ),
          ],
          if (reperes.isNotEmpty || chant.description.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            BmkCarte(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Repères', style: styles.titleMedium),
                  for (final (nom, valeur) in reperes) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 130,
                          child: Text(nom, style: styles.bodyMedium),
                        ),
                        Expanded(child: Text(valeur, style: styles.bodyLarge)),
                      ],
                    ),
                  ],
                  if (chant.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(chant.description, style: styles.bodyLarge),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          BmkCarte(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Paroles', style: styles.titleMedium)),
                    if (paroles.isNotEmpty)
                      TextButton(
                        onPressed: () => copier(
                          context,
                          '${chant.title}\n\n$paroles',
                          'Paroles copiées.',
                        ),
                        child: const Text('Copier'),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                paroles.isEmpty
                    ? Text(
                        'Les paroles de ce chant ne sont pas encore saisies.',
                        style: styles.bodyMedium,
                      )
                    : SelectableText(
                        paroles,
                        style: styles.bodyLarge!.copyWith(
                          fontSize: 17,
                          height: 1.55,
                        ),
                      ),
              ],
            ),
          ),
          if (gestion != null) ...[
            const SizedBox(height: 14),
            BmkCarte(child: Builder(builder: gestion!)),
          ],
        ],
      ),
    );
  }
}
