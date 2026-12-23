import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/screens/document_pdf_screen.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:flutter/material.dart';

String messageProgramme(String titre, String lien) =>
    '🎶 *${titre.trim()}*\n\nChers choristes, voici le programme de la messe :\n$lien\n\nQue Dieu bénisse notre service.';

/// Lien public d'un programme, ouvert 90 jours aux choristes sans compte.
Future<String> lienProgramme(String id) async {
  final lien = await BmkSession.depot.createMassProgramShareLink(
    id,
    CreateProgramShareLinkPayload(assetType: 'pdf', expiresInDays: 90),
  );
  return lien.publicUrl;
}

/// Programmes du membre : brouillons, prêts et archives.
class ProgrammesScreen extends StatefulWidget {
  const ProgrammesScreen({super.key});

  @override
  State<ProgrammesScreen> createState() => _ProgrammesScreenState();
}

class _ProgrammesScreenState extends State<ProgrammesScreen> {
  int _onglet = 0;
  String? _occupe;
  late Future<List<MassProgramListItemDto>> _programmes = _charger();

  Future<List<MassProgramListItemDto>> _charger() async {
    final depot = BmkSession.depot;
    final listes = await Future.wait([
      depot.getMassPrograms(),
      depot.getMassProgramHistory(),
    ]);
    final parId = <String, MassProgramListItemDto>{
      for (final liste in listes)
        for (final programme in liste.items) programme.id: programme,
    };
    return parId.values.toList()
      ..sort((a, b) => b.updatedAtUtc.compareTo(a.updatedAtUtc));
  }

  Future<void> _rafraichir() async {
    final futur = _charger();
    setState(() => _programmes = futur);
    await futur.catchError((_) => const <MassProgramListItemDto>[]);
  }

  static bool _archive(MassProgramListItemDto p) =>
      p.status.toLowerCase() == 'archived';
  static bool _brouillon(MassProgramListItemDto p) =>
      p.status.toLowerCase() == 'draft';

  void _reprendre(MassProgramListItemDto programme) {
    BmkSession.programmeAOuvrir = programme.id;
    BmkNavigation.ouvrir(context, BmkPage.assistant);
  }

  Future<void> _faire(
    MassProgramListItemDto programme,
    Future<void> Function() geste,
  ) async {
    setState(() => _occupe = programme.id);
    try {
      await geste();
    } catch (erreur) {
      if (mounted) annoncer(context, messageErreur(erreur));
    } finally {
      if (mounted) setState(() => _occupe = null);
    }
  }

  Future<void> _supprimer(MassProgramListItemDto programme) async {
    final accord = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text('Supprimer ce programme ?'),
        content: Text('« ${programme.title} » sera supprimé définitivement.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogue, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: BomokoTokens.stateError,
            ),
            onPressed: () => Navigator.pop(dialogue, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (accord != true) return;
    await _faire(programme, () async {
      await BmkSession.depot.deleteMassProgram(programme.id);
      if (mounted) annoncer(context, 'Programme supprimé.');
      await _rafraichir();
    });
  }

  void _plus(MassProgramListItemDto programme) {
    final depot = BmkSession.depot;
    final titre = programme.title;
    void telecharger(
      String type,
      String extension,
      Future<List<int>> Function(String id) source,
    ) => enregistrer(
      context,
      () => source(programme.id),
      nomDeFichier(type, titre, '', extension),
    );

    final gestes = <(BmkIcone, String, String, VoidCallback)>[
      (
        BmkIcone.lien,
        'Copier le lien',
        'Vos choristes l’ouvrent sans compte pendant 90 jours.',
        () => _faire(programme, () async {
          final lien = await lienProgramme(programme.id);
          if (mounted) await copier(context, lien, 'Lien du programme copié.');
        }),
      ),
      (
        BmkIcone.telecharger,
        'Programme en PDF',
        '',
        () => telecharger('Programme', 'pdf', depot.downloadMassProgramPdf),
      ),
      (
        BmkIcone.telecharger,
        'Programme en DOCX',
        '',
        () => telecharger('Programme', 'docx', depot.downloadMassProgramWord),
      ),
      (
        BmkIcone.livre,
        'Carnet de chants',
        'Les paroles pour l’assemblée',
        () => telecharger('Carnet', 'pdf', depot.downloadMassProgramSongbook),
      ),
      (
        BmkIcone.partition,
        'Recueil des partitions',
        '',
        () => telecharger(
          'Partitions',
          'pdf',
          depot.downloadMassProgramPartitions,
        ),
      ),
      (
        BmkIcone.dossier,
        'Tout télécharger (ZIP)',
        '',
        () => telecharger('Dossier', 'zip', depot.downloadMassProgramZip),
      ),
      (
        BmkIcone.plus,
        'Dupliquer',
        'Repartir de ce programme pour une autre messe',
        () => _faire(programme, () async {
          await depot.duplicateMassProgram(programme.id);
          if (mounted) annoncer(context, 'Copie créée dans vos brouillons.');
          await _rafraichir();
        }),
      ),
      if (!_archive(programme))
        (
          BmkIcone.dossier,
          'Archiver',
          '',
          () => _faire(programme, () async {
            await depot.archiveMassProgram(programme.id);
            if (mounted) annoncer(context, 'Programme archivé.');
            await _rafraichir();
          }),
        ),
      (BmkIcone.corbeille, 'Supprimer', '', () => _supprimer(programme)),
    ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (feuille) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (icone, libelle, detail, geste) in gestes)
                BmkLigne(
                  icone: icone,
                  titre: libelle,
                  detail: detail,
                  onTap: () {
                    Navigator.pop(feuille);
                    geste();
                  },
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BmkEcran(
    onRefresh: _rafraichir,
    children: [
      BmkEntete(
        surtitre: 'Programmes liturgiques',
        titre: 'Mes programmes',
        intro:
            'Retrouvez vos brouillons et vos programmes archivés, et téléchargez-les en PDF, DOCX ou ZIP.',
        actions: [
          FilledButton(
            onPressed: () => BmkNavigation.ouvrir(context, BmkPage.assistant),
            child: const Text('Nouveau programme'),
          ),
          OutlinedButton(
            onPressed: () => BmkNavigation.ouvrir(context, BmkPage.modeles),
            child: const Text('Mes modèles'),
          ),
        ],
      ),
      const SizedBox(height: 18),
      BmkOnglets(
        titres: const ['Tous', 'Brouillons', 'Prêts', 'Archivés'],
        actif: _onglet,
        onChange: (rang) => setState(() => _onglet = rang),
      ),
      const SizedBox(height: 16),
      BmkChargement(
        futur: _programmes,
        reessayer: _rafraichir,
        builder: (context, tous) {
          final visibles = tous.where(
            (p) => switch (_onglet) {
              1 => _brouillon(p),
              2 => !_brouillon(p) && !_archive(p),
              3 => _archive(p),
              _ => true,
            },
          );
          if (visibles.isEmpty) {
            return BmkVide(
              titre: 'Aucun programme ici',
              texte:
                  'L’assistant vous guide pas à pas, de la date au choix des chants.',
              icone: BmkIcone.programme,
              action: 'Préparer une messe',
              onAction: () => BmkNavigation.ouvrir(context, BmkPage.assistant),
            );
          }
          return BmkListe(
            lignes: [for (final programme in visibles) _ligne(programme)],
          );
        },
      ),
    ],
  );

  Widget _ligne(MassProgramListItemDto programme) {
    final styles = Theme.of(context).textTheme;
    final libre = _occupe != programme.id;
    final messe = programme.celebrationDateUtc;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(programme.title, style: styles.titleMedium),
          const SizedBox(height: 4),
          Text(
            [
              statutLisible(programme.status),
              if (programme.liturgicalSeason.isNotEmpty)
                programme.liturgicalSeason,
              riteLisible(programme.rite),
            ].join(' · '),
            style: styles.bodyMedium,
          ),
          Text(
            [
              if (messe != null) 'Messe du ${dateCourte(messe)}',
              '${programme.itemsCount} chant${programme.itemsCount > 1 ? 's' : ''}',
              'mis à jour le ${dateCourte(programme.updatedAtUtc)}',
            ].join(' · '),
            style: styles.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (_brouillon(programme))
                FilledButton(
                  onPressed: libre ? () => _reprendre(programme) : null,
                  child: const Text('Reprendre'),
                )
              else
                FilledButton(
                  onPressed: () => ouvrirDocument(
                    context,
                    titre: programme.title,
                    source: () =>
                        BmkSession.depot.downloadMassProgramPdf(programme.id),
                    nom: nomDeFichier('Programme', programme.title, '', 'pdf'),
                  ),
                  child: const Text('Ouvrir'),
                ),
              BmkBoutonWhatsApp(
                onPressed: libre
                    ? () => _faire(programme, () async {
                        final lien = await lienProgramme(programme.id);
                        if (!mounted) return;
                        await envoyerWhatsApp(
                          context,
                          messageProgramme(programme.title, lien),
                        );
                      })
                    : null,
              ),
              IconButton(
                tooltip: 'Plus d’actions',
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: BomokoTokens.neutral050,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: libre ? () => _plus(programme) : null,
                icon: const BmkIcon(BmkIcone.points),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
