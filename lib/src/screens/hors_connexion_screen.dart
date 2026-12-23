import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/screens/partition_screen.dart';
import 'package:bomoko_mobile/src/services/hors_connexion.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:flutter/material.dart';

/// Partitions gardées sur le téléphone.
class HorsConnexionScreen extends StatelessWidget {
  const HorsConnexionScreen({super.key});

  Future<void> _paroles(BuildContext context, PartitionGardee partition) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                partition.titre,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              SelectableText(
                parolesLisibles(partition.paroles),
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge!.copyWith(fontSize: 17, height: 1.55),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: HorsConnexion.instance,
    builder: (context, _) {
      final partitions = HorsConnexion.instance.partitions;
      final styles = Theme.of(context).textTheme;
      return BmkEcran(
        children: [
          const BmkEntete(
            titre: 'Mes partitions hors connexion',
            intro:
                'Ces partitions sont gardées sur ce téléphone. Vous pouvez les ouvrir sans réseau, par exemple à l’église.',
          ),
          const SizedBox(height: 20),
          if (partitions.isNotEmpty)
            BmkListe(
              lignes: [
                for (final partition in partitions)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(partition.titre, style: styles.titleMedium),
                        if (partition.compositeur.isNotEmpty)
                          Text(partition.compositeur, style: styles.bodyMedium),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PartitionScreen(
                                    titre: partition.titre,
                                    sousTitre: partition.compositeur,
                                    sources: partition.fichiers,
                                    local: true,
                                  ),
                                ),
                              ),
                              child: const Text('Ouvrir'),
                            ),
                            if (partition.paroles.trim().isNotEmpty)
                              OutlinedButton(
                                onPressed: () => _paroles(context, partition),
                                child: const Text('Paroles'),
                              ),
                            TextButton(
                              onPressed: () =>
                                  HorsConnexion.instance.retirer(partition.id),
                              child: const Text('Retirer'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          BmkVide(
            titre: 'Ajouter une partition',
            texte:
                'Avec du réseau, ouvrez la bibliothèque et touchez « Hors connexion » sous un chant. Désinstaller l’application efface aussi ces partitions.',
            icone: BmkIcone.horsConnexion,
            action: 'Ouvrir la bibliothèque',
            onAction: () => BmkNavigation.ouvrir(context, BmkPage.bibliotheque),
          ),
        ],
      );
    },
  );
}
