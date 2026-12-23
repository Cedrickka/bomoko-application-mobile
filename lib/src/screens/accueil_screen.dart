import 'package:bomoko_mobile/src/models/ajouts_models.dart';
import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/screens/fiche_chant.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_carte.dart';
import 'package:flutter/material.dart';

/// Accueil du site : voûte, programme du dimanche, chants, communauté, galerie.
class AccueilScreen extends StatefulWidget {
  const AccueilScreen({super.key});

  @override
  State<AccueilScreen> createState() => _AccueilScreenState();
}

class _AccueilScreenState extends State<AccueilScreen> {
  late Future<ProgrammePropose?> _dimanche = _chargerDimanche();
  late Future<List<SongDto>> _chants = _chargerChants()..ignore();
  late Future<List<GalleryMediaDto>> _images = _chargerImages();
  bool _preparation = false;

  Future<ProgrammePropose?> _chargerDimanche() async {
    try {
      final programme = ProgrammePropose.fromJson(
        await BmkSession.depot.lire('liturgie/programme-propose') as Map,
      );
      return programme.aDesChants ? programme : null;
    } catch (_) {
      return null;
    }
  }

  /// Chants mis en avant ; à défaut, les derniers ajouts avec un audio.
  Future<List<SongDto>> _chargerChants() async {
    final liste = (await BmkSession.depot.getSongs(sort: 'recent')).items;
    int rang(SongDto c) =>
        (c.isFeatured ? 0 : 2) + (c.audioUrl.trim().isEmpty ? 1 : 0);
    final tries = [...liste.indexed]
      ..sort((a, b) {
        final ecart = rang(a.$2).compareTo(rang(b.$2));
        return ecart == 0 ? a.$1.compareTo(b.$1) : ecart;
      });
    return [for (final (_, chant) in tries.take(4)) chant];
  }

  Future<List<GalleryMediaDto>> _chargerImages() async {
    try {
      final page = await BmkSession.depot.getGalleryMediaCatalogue(
        mediaType: 'Image',
        pageSize: 6,
      );
      return page.items;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _rafraichir() async {
    setState(() {
      _dimanche = _chargerDimanche();
      _chants = _chargerChants()..ignore();
      _images = _chargerImages();
    });
    await Future.wait([
      _dimanche,
      _images,
      _chants.catchError((_) => const <SongDto>[]),
    ]);
  }

  Future<void> _adapter(ProgrammePropose programme) async {
    if (!BmkSession.connecte) {
      await BmkNavigation.ouvrir(context, BmkPage.connexion);
      return;
    }
    setState(() => _preparation = true);
    try {
      final brouillon =
          await BmkSession.depot.envoyer(
                'POST',
                'liturgie/programme-propose/brouillon',
                {
                  'date': programme.date,
                  'rite': programme.rite,
                  'language': programme.langue,
                  if (programme.ecartees.isNotEmpty)
                    'songIds': {
                      for (final cle in programme.ecartees) cle: null,
                    },
                },
              )
              as Map;
      BmkSession.programmeAOuvrir = brouillon['id'] as String?;
      if (mounted) await BmkNavigation.ouvrir(context, BmkPage.assistant);
    } catch (erreur) {
      if (mounted) {
        annoncer(
          context,
          'Le programme n’a pas pu être préparé. ${messageErreur(erreur)}',
        );
      }
    } finally {
      if (mounted) setState(() => _preparation = false);
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _rafraichir,
    child: ListView(
      padding: EdgeInsets.zero,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const _Voute(),
        FutureBuilder<ProgrammePropose?>(
          future: _dimanche,
          builder: (context, etat) => etat.data == null
              ? const SizedBox.shrink()
              : _Dimanche(
                  programme: etat.data!,
                  occupe: _preparation,
                  onAdapter: () => _adapter(etat.data!),
                ),
        ),
        const _DocumentsDeMesse(),
        _Section(
          fond: Colors.white,
          children: [
            const BmkEntete(
              titre: 'Les chants mis en avant',
              intro:
                  'Écoutez un enregistrement, ouvrez la fiche, puis retrouvez la partition dans la bibliothèque.',
            ),
            const SizedBox(height: 18),
            BmkChargement(
              futur: _chants,
              reessayer: () =>
                  setState(() => _chants = _chargerChants()..ignore()),
              builder: (context, chants) => Column(
                children: [
                  for (final chant in chants)
                    ChantCarte(
                      chant: chant,
                      file: chants,
                      enAvant: true,
                      onInfos: () =>
                          FicheChantScreen.ouvrir(context, chant, file: chants),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            FilledButton(
              onPressed: () =>
                  BmkNavigation.ouvrir(context, BmkPage.bibliotheque),
              child: const Text('Voir toute la bibliothèque'),
            ),
          ],
        ),
        const _Communaute(),
        FutureBuilder<List<GalleryMediaDto>>(
          future: _images,
          builder: (context, etat) => (etat.data ?? const []).isEmpty
              ? const SizedBox.shrink()
              : _EnImages(images: etat.data!),
        ),
        if (!BmkSession.connecte)
          _Section(
            fond: BomokoTokens.neutral050,
            children: [
              const BmkEntete(
                titre: 'Vous dirigez un chœur ?',
                intro:
                    'Créez votre compte pour composer vos programmes, proposer vos chants et suivre les formations.',
              ),
              const SizedBox(height: 18),
              BmkBoutonOrange(
                texte: 'Devenir membre',
                onPressed: () =>
                    BmkNavigation.ouvrir(context, BmkPage.inscription),
              ),
            ],
          ),
        const BmkPied(),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.fond, required this.children});

  final Color fond;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: fond,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class _Voute extends StatelessWidget {
  const _Voute();

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final largeur = MediaQuery.sizeOf(context).width;
    final arche = (largeur - 72).clamp(240.0, 420.0);
    Widget filet(double marge, double trait, Widget enfant) => Container(
      padding: EdgeInsets.fromLTRB(marge, marge, marge, 0),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(999)),
        border: Border.all(color: BomokoTokens.gold500, width: trait),
      ),
      child: enfant,
    );
    return ColoredBox(
      color: BomokoTokens.indigo800,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 40, 18, 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'L’unité autour du chant',
                    style: styles.displayLarge!.copyWith(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Partitions, paroles et programmes de messe, réunis par les chefs de chœur de l’Archidiocèse de Kinshasa.',
                  style: styles.bodyLarge!.copyWith(
                    fontSize: 18,
                    color: BomokoTokens.clairSurViolet,
                  ),
                ),
                const SizedBox(height: 26),
                BmkBoutonOrange(
                  texte: 'Trouver un chant',
                  onPressed: () =>
                      BmkNavigation.ouvrir(context, BmkPage.bibliotheque),
                ),
                const SizedBox(height: 12),
                BmkBoutonClair(
                  texte: BmkSession.connecte
                      ? 'Préparer une messe'
                      : 'Devenir membre',
                  onPressed: () => BmkNavigation.ouvrir(
                    context,
                    BmkSession.connecte
                        ? BmkPage.assistant
                        : BmkPage.inscription,
                  ),
                ),
              ],
            ),
          ),
          Center(
            child: SizedBox(
              width: arche + 34,
              child: ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: .985,
                  child: filet(
                    8,
                    1.2,
                    filet(
                      8,
                      1.6,
                      Container(
                        padding: const EdgeInsets.fromLTRB(5, 5, 5, 0),
                        decoration: const BoxDecoration(
                          color: BomokoTokens.gold500,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(999),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(999),
                          ),
                          child: Image.asset(
                            'assets/branding/maestros.jpg',
                            width: double.infinity,
                            height: arche * 1.02,
                            fit: BoxFit.cover,
                            alignment: const Alignment(.1, 0),
                            semanticLabel:
                                'Maestros aux Retrouvailles, en polo de la communauté',
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dimanche extends StatelessWidget {
  const _Dimanche({
    required this.programme,
    required this.occupe,
    required this.onAdapter,
  });

  final ProgrammePropose programme;
  final bool occupe;
  final VoidCallback onAdapter;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final jour = programme.jour;
    return _Section(
      fond: BomokoTokens.neutral050,
      children: [
        BmkEntete(
          titre: 'Des chants pour dimanche',
          intro: jour == null
              ? '${programme.titre}.'
              : '${programme.titre}, ${dateLongue(jour)}.',
        ),
        if (programme.lectures.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            programme.lectures.join(' · '),
            style: styles.labelLarge!.copyWith(
              color: BomokoTokens.brun,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 18),
        BmkCarte(
          marges: const EdgeInsets.fromLTRB(18, 18, 18, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Programme de la messe',
                      style: styles.titleLarge,
                    ),
                  ),
                  Image.asset(
                    'assets/branding/logo-arc-couleur.png',
                    height: 46,
                    excludeFromSemantics: true,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(color: BomokoTokens.gold500, thickness: 2),
              for (final partie in programme.parties)
                InkWell(
                  onTap: partie.titre.isEmpty
                      ? null
                      : () {
                          BmkSession.rechercheAOuvrir = partie.titre;
                          BmkNavigation.ouvrir(context, BmkPage.bibliotheque);
                        },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 112,
                          child: Text(
                            partie.libelle,
                            style: styles.bodySmall!.copyWith(height: 1.35),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: partie.titre.isEmpty
                              ? Text('À choisir', style: styles.bodySmall)
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      partie.titre,
                                      style: styles.titleSmall,
                                    ),
                                    if (partie.compositeur.isNotEmpty)
                                      Text(
                                        partie.compositeur,
                                        style: styles.bodySmall,
                                      ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Suggestion automatique de la plateforme. Vérifiez que chaque chant convient aux lectures et aux usages de votre paroisse.',
          style: styles.bodySmall,
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: occupe ? null : onAdapter,
          child: Text(
            occupe
                ? 'Préparation du programme…'
                : BmkSession.connecte
                ? 'Adapter ce programme'
                : 'Se connecter pour l’adapter',
          ),
        ),
      ],
    );
  }
}

class _DocumentsDeMesse extends StatelessWidget {
  const _DocumentsDeMesse();

  @override
  Widget build(BuildContext context) => _Section(
    fond: BomokoTokens.indigo900,
    children: [
      Text(
        'Votre programme de messe, de l’entrée à l’envoi',
        style: Theme.of(
          context,
        ).textTheme.headlineMedium!.copyWith(color: Colors.white),
      ),
      const SizedBox(height: 10),
      Text(
        'L’assistant liturgique part de la date et du temps liturgique, puis propose des chants compatibles pour chaque partie de la messe.',
        style: Theme.of(
          context,
        ).textTheme.bodyLarge!.copyWith(color: BomokoTokens.clairSurViolet),
      ),
      const SizedBox(height: 18),
      for (final (icone, titre, detail) in const [
        (BmkIcone.programme, 'Programme de la messe', 'En PDF ou en DOCX'),
        (
          BmkIcone.partition,
          'Recueil des partitions',
          'Toutes les partitions choisies, réunies pour le chœur',
        ),
        (BmkIcone.livre, 'Carnet de textes', 'Les paroles pour l’assemblée'),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: BomokoTokens.indigo800,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: BmkIcon(icone, couleur: BomokoTokens.gold500),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titre,
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium!.copyWith(color: Colors.white),
                    ),
                    Text(
                      detail,
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(
                        color: BomokoTokens.clairSurViolet,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 6),
      BmkBoutonOrange(
        texte: BmkSession.connecte
            ? 'Ouvrir l’assistant'
            : 'Créer un compte pour l’utiliser',
        onPressed: () => BmkNavigation.ouvrir(
          context,
          BmkSession.connecte ? BmkPage.assistant : BmkPage.inscription,
        ),
      ),
    ],
  );
}

class _Communaute extends StatelessWidget {
  const _Communaute();

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return _Section(
      fond: BomokoTokens.neutral050,
      children: [
        const BmkEntete(titre: 'Une fraternité qui se vit aussi hors du chœur'),
        const SizedBox(height: 18),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            'assets/branding/retrouvailles.jpg',
            fit: BoxFit.cover,
            semanticLabel:
                'Des membres de la communauté réunis en plein air lors des Retrouvailles des maestros',
          ),
        ),
        for (final (quand, titre, texte) in const [
          (
            '17 mai',
            'Retrouvailles des maestros',
            'Le rendez-vous annuel pour se revoir, partager et mieux se connaître.',
          ),
          (
            'Janvier',
            'Échange de vœux',
            'Commencer l’année ensemble, entre maestros de l’archidiocèse.',
          ),
          (
            'Toute l’année',
            'Solidarité',
            'La communauté entoure ses membres dans le deuil comme dans la joie du mariage.',
          ),
        ]) ...[
          const SizedBox(height: 20),
          Text(
            quand,
            style: styles.labelLarge!.copyWith(color: BomokoTokens.brun),
          ),
          const SizedBox(height: 2),
          Text(titre, style: styles.titleLarge),
          const SizedBox(height: 4),
          Text(texte, style: styles.bodyMedium),
        ],
        if (BmkSession.connecte) ...[
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => BmkNavigation.ouvrir(context, BmkPage.evenements),
            child: const Text('Voir les événements'),
          ),
        ],
      ],
    );
  }
}

class _EnImages extends StatelessWidget {
  const _EnImages({required this.images});

  final List<GalleryMediaDto> images;

  @override
  Widget build(BuildContext context) => _Section(
    fond: Colors.white,
    children: [
      const BmkEntete(titre: 'En images'),
      const SizedBox(height: 18),
      GridView.count(
        crossAxisCount: MediaQuery.sizeOf(context).width > 560 ? 3 : 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.3,
        shrinkWrap: true,
        primary: false,
        padding: EdgeInsets.zero,
        children: [
          for (final image in images)
            GestureDetector(
              onTap: () => BmkNavigation.ouvrir(context, BmkPage.galerie),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  BmkSession.depot.toAbsoluteUrl(
                    image.thumbnailUrl.isEmpty
                        ? image.mediaUrl
                        : image.thumbnailUrl,
                  ),
                  fit: BoxFit.cover,
                  cacheWidth: 480,
                  semanticLabel: image.albumTitle,
                  errorBuilder: (_, _, _) => const ColoredBox(
                    color: BomokoTokens.neutral050,
                    child: Center(child: BmkIcon(BmkIcone.image)),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: () => BmkNavigation.ouvrir(context, BmkPage.galerie),
        child: const Text('Voir toute la galerie'),
      ),
    ],
  );
}

/// Pied de page du site.
class BmkPied extends StatelessWidget {
  const BmkPied({super.key});

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return ColoredBox(
      color: BomokoTokens.indigo900,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 30, 16, 30),
        child: Row(
          children: [
            Image.asset(
              'assets/branding/logo-arc-blanc.png',
              height: 74,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'L’unité autour du chant',
                    style: styles.titleLarge!.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Communauté des chefs de chœur catholiques de l’Archidiocèse de Kinshasa.',
                    style: styles.bodySmall!.copyWith(
                      color: BomokoTokens.clairSurViolet,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
