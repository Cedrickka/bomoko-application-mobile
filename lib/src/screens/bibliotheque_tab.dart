import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/screens/correction_chant_screen.dart';
import 'package:bomoko_mobile/src/screens/fiche_chant.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:bomoko_mobile/src/widgets/chant_carte.dart';
import 'dart:io';
import 'package:bomoko_mobile/src/constants/music_reference.dart';
import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_confirm_dialog.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

class BibliothequeTab extends StatefulWidget {
  const BibliothequeTab({
    super.key,
    required this.authRepository,
    required this.profile,
  });

  final AuthRepository authRepository;
  final ProfileDto profile;

  @override
  State<BibliothequeTab> createState() => _BibliothequeTabState();
}

class _BibliothequeTabState extends State<BibliothequeTab> {
  final TextEditingController _queryController = TextEditingController();
  final TextEditingController _newTitleController = TextEditingController();
  final TextEditingController _newComposerController = TextEditingController();
  final TextEditingController _newDescriptionController =
      TextEditingController();
  final TextEditingController _newLyricsController = TextEditingController();
  final TextEditingController _newRefrainController = TextEditingController();
  final List<TextEditingController> _newVerseControllers = [
    TextEditingController(),
  ];
  final List<FocusNode> _newVerseFocusNodes = [FocusNode()];
  final TextEditingController _newTagsController = TextEditingController();

  static const List<String> _fallbackLiturgicalSeasons = [
    'Temps ordinaire',
    'Avent',
    'Temps de Noël',
    'Carême',
    'Triduum pascal',
    'Temps pascal',
    'Solennité',
    'Fête',
    'Mémoire',
    'Célébrations particulières',
  ];
  static const List<String> _fallbackSongTypes = [
    'Entrée',
    'Kyrie',
    'Aspersion',
    'Gloria',
    'Psaume',
    'Alléluia / Acclamation',
    'Credo',
    'Prière universelle',
    'Préparation des dons',
    'Sanctus',
    'Anamnèse',
    'Agnus Dei',
    'Pax Dei',
    'Communion',
    'Post-communion',
    'Action de grâce',
    'Renvoi / Final',
    'Autre',
  ];
  static const List<String> _fallbackLevels = [
    'Facile',
    'Moyen',
    'Difficile',
    'Très difficile',
    'Tous',
  ];

  List<String> _liturgicalSeasons = List<String>.from(
    _fallbackLiturgicalSeasons,
  );
  List<String> _songTypes = List<String>.from(_fallbackSongTypes);
  List<String> _levels = List<String>.from(_fallbackLevels);

  String? _liturgicalSeason;
  String? _songType;
  String? _level;
  String _librarySort = 'recent';
  DateTime? _createdFrom;
  DateTime? _createdTo;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<SongDto> _songs = [];

  bool get _canManageLibrary => widget.profile.roles.any(
    (role) => role == 'Administrator' || role == 'LibraryModerator',
  );

  bool get _canReviewLiturgically =>
      _canManageLibrary ||
      widget.profile.roles.any((role) => role == 'LiturgicalReferent');

  @override
  void initState() {
    super.initState();
    final recherche = BmkSession.rechercheAOuvrir;
    if (recherche != null) {
      BmkSession.rechercheAOuvrir = null;
      _queryController.text = recherche;
      _onglet = 1;
    }
    _loadSongs();
    _chargerFavoris();
  }

  Future<void> _chargerFavoris() async {
    if (!BmkSession.connecte) return;
    try {
      final liste = await widget.authRepository.getFavoriteSongs();
      if (mounted) {
        setState(() => _favoris = {for (final c in liste.items) c.id});
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _queryController.dispose();
    _newTitleController.dispose();
    _newComposerController.dispose();
    _newDescriptionController.dispose();
    _newLyricsController.dispose();
    _newRefrainController.dispose();
    for (final controller in _newVerseControllers) {
      controller.dispose();
    }
    for (final focusNode in _newVerseFocusNodes) {
      focusNode.dispose();
    }
    _newTagsController.dispose();
    super.dispose();
  }

  int _onglet = 0;
  static const _onglets = [
    'Récents',
    'Tous',
    'Sélection',
    'Favoris',
    'Déjà ouverts',
    'Mes chants',
  ];
  bool _avancee = false;
  Set<String> _favoris = {};

  int get _filtresActifs => [
    _liturgicalSeason,
    _songType,
    _level,
    _createdFrom,
    _createdTo,
  ].nonNulls.length;

  Future<List<SongDto>> _chercher() async {
    final depot = widget.authRepository;
    final recherche = _queryController.text.trim();
    if (_onglet == 5) {
      final recus = await depot.lire('songs/my-submissions');
      final liste = recus is List
          ? recus
          : (recus as Map?)?['items'] as List? ?? [];
      return [
        for (final item in liste)
          SongDto.fromJson(Map<String, dynamic>.from(item as Map)),
      ];
    }
    if (_onglet == 4) return (await depot.getRecentlyViewedSongs()).items;
    final reponse = await depot.getSongs(
      query: recherche.isEmpty ? null : recherche,
      liturgicalSeason: _liturgicalSeason,
      songType: _songType,
      level: _level,
      createdFrom: _createdFrom,
      createdTo: _createdTo,
      sort: _onglet == 1 && _librarySort == 'recent' ? 'title' : _librarySort,
      favoritesOnly: _onglet == 3,
      featuredOnly: _onglet == 2,
    );
    return reponse.items;
  }

  void _changerOnglet(int rang) {
    if (rang > 2 && !BmkSession.connecte) {
      BmkNavigation.ouvrir(context, BmkPage.connexion);
      return;
    }
    setState(() => _onglet = rang);
    _loadSongs();
  }

  void _viderFiltres() {
    setState(() {
      _liturgicalSeason = null;
      _songType = null;
      _level = null;
      _createdFrom = null;
      _createdTo = null;
      _queryController.clear();
    });
    _loadSongs();
  }

  @override
  Widget build(BuildContext context) {
    final songs = _songs;
    return RefreshIndicator(
      onRefresh: _loadSongs,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            sliver: SliverList.list(
              children: [
                BmkHero(
                  surtitre: 'Bibliothèque musicale',
                  titre: 'Trouvez le chant juste pour chaque messe',
                  intro:
                      'Écoutez les chants, consultez les partitions et les paroles, puis ajoutez-les à votre programme de messe.',
                  actions: [
                    BmkBoutonOrange(
                      texte: _canManageLibrary
                          ? 'Ajouter un chant'
                          : 'Proposer un chant',
                      onPressed: _saving
                          ? null
                          : BmkSession.connecte
                          ? _openCreateSongDialog
                          : () => BmkNavigation.ouvrir(
                              context,
                              BmkPage.connexion,
                            ),
                    ),
                    BmkBoutonClair(
                      texte: 'Préparer un programme',
                      onPressed: () =>
                          BmkNavigation.ouvrir(context, BmkPage.assistant),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                BmkRecherche(
                  controleur: _queryController,
                  indication: 'Nom du chant, compositeur, refrain…',
                  onChercher: () {
                    FocusScope.of(context).unfocus();
                    if (_onglet > 2) _onglet = 1;
                    _loadSongs();
                  },
                ),
                Row(
                  children: [
                    Flexible(
                      child: BmkRechercheAvancee(
                        ouverte: _avancee,
                        onChange: () => setState(() => _avancee = !_avancee),
                      ),
                    ),
                    if (_filtresActifs > 0 || _queryController.text.isNotEmpty)
                      TextButton(
                        onPressed: _viderFiltres,
                        child: const Text('Effacer'),
                      ),
                  ],
                ),
                if (_avancee) _buildFiltres(),
                const SizedBox(height: 6),
                BmkOnglets(
                  titres: _onglets,
                  actif: _onglet,
                  onChange: _changerOnglet,
                ),
                const SizedBox(height: 16),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  BmkVide.erreur(reessayer: _loadSongs)
                else if (songs.isEmpty)
                  BmkVide(
                    titre: switch (_onglet) {
                      3 => 'Aucun favori pour le moment',
                      4 => 'Aucun chant ouvert récemment',
                      5 => 'Vous n’avez pas encore proposé de chant',
                      _ => 'Aucun chant trouvé',
                    },
                    texte: switch (_onglet) {
                      3 =>
                        'Touchez « Favori » sous un chant pour le garder ici.',
                      4 => 'Les partitions que vous ouvrez apparaîtront ici.',
                      5 =>
                        'Déposez une partition : elle sera relue, puis partagée avec toute la communauté.',
                      _ => 'Essayez avec moins de mots ou moins de filtres.',
                    },
                    icone: BmkIcone.chant,
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      '${songs.length} chant${songs.length > 1 ? 's' : ''}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
              ],
            ),
          ),
          if (!_loading && _error == null)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.builder(
                itemCount: songs.length,
                itemBuilder: (context, rang) {
                  final song = songs[rang];
                  return ChantCarte(
                    key: ValueKey(song.id),
                    chant: song,
                    file: songs,
                    favori: _favoris.contains(song.id),
                    onFavori: () => _favoriteSong(song),
                    onInfos: () => _showSongDetails(song),
                  );
                },
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _buildFiltres() => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: LayoutBuilder(
      builder: (context, contraintes) {
        final largeur = contraintes.maxWidth > 560
            ? (contraintes.maxWidth - 20) / 3
            : (contraintes.maxWidth - 10) / 2;
        Widget cadre(Widget enfant) => SizedBox(width: largeur, child: enfant);
        return Wrap(
          spacing: 10,
          runSpacing: 12,
          children: [
            cadre(
              _buildLibraryFilter(
                label: 'Partie de la messe',
                value: _songType,
                values: _songTypes,
                onChanged: (value) {
                  setState(() => _songType = value);
                  _loadSongs();
                },
              ),
            ),
            cadre(
              _buildLibraryFilter(
                label: 'Temps liturgique',
                value: _liturgicalSeason,
                values: _liturgicalSeasons,
                onChanged: (value) {
                  setState(() => _liturgicalSeason = value);
                  _loadSongs();
                },
              ),
            ),
            cadre(
              _buildLibraryFilter(
                label: 'Niveau',
                value: _level,
                values: _levels,
                onChanged: (value) {
                  setState(() => _level = value);
                  _loadSongs();
                },
              ),
            ),
            cadre(
              DropdownButtonFormField<String>(
                initialValue: _librarySort,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Trier par'),
                items: [
                  for (final entry in const {
                    'recent': 'Plus récents',
                    'oldest': 'Plus anciens',
                    'title': 'Nom A–Z',
                    'title-desc': 'Nom Z–A',
                    'popular': 'Plus utilisés',
                  }.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _librarySort = value ?? 'recent');
                  _loadSongs();
                },
              ),
            ),
            _buildLibraryDateFilter(
              label: 'Ajouté depuis',
              value: _createdFrom,
              onChanged: (value) {
                setState(() => _createdFrom = value);
                _loadSongs();
              },
            ),
            _buildLibraryDateFilter(
              label: 'Ajouté jusqu’au',
              value: _createdTo,
              onChanged: (value) {
                setState(() => _createdTo = value);
                _loadSongs();
              },
            ),
          ],
        );
      },
    ),
  );

  Future<void> _favoriteSong(SongDto song) async {
    final ajouter = !_favoris.contains(song.id);
    await ChantActions.favori(context, song, ajouter: ajouter);
    if (!mounted || !BmkSession.connecte) return;
    setState(
      () => _favoris = ajouter
          ? {..._favoris, song.id}
          : ({..._favoris}..remove(song.id)),
    );
  }

  Future<void> _corriger(SongDto song) async {
    final navigateur = Navigator.of(context);
    final envoye = await navigateur.push<bool>(
      MaterialPageRoute(
        builder: (_) => CorrectionChantScreen(
          chant: song,
          temps: _liturgicalSeasons,
          parties: _songTypes,
          niveaux: _levels,
        ),
      ),
    );
    if (envoye != true || !mounted) return;
    navigateur.popUntil((route) => route.isFirst);
    annoncer(context, 'Chant renvoyé. Il sera relu avant publication.');
    await _loadSongs();
  }

  Widget _buildLibraryFilter({
    required String label,
    required String? value,
    required List<String> values,
    required ValueChanged<String?> onChanged,
  }) {
    final uniqueValues = values
        .where((item) => item.trim().isNotEmpty && item != 'Tous')
        .toSet()
        .toList();
    final safeValue = uniqueValues.contains(value) ? value : null;

    return SizedBox(
      child: DropdownButtonFormField<String>(
        initialValue: safeValue,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          const DropdownMenuItem<String>(value: null, child: Text('Tous')),
          ...uniqueValues.map(
            (item) => DropdownMenuItem<String>(
              value: item,
              child: Text(item, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildLibraryDateFilter({
    required String label,
    required DateTime? value,
    required ValueChanged<DateTime?> onChanged,
  }) {
    final dateLabel = value == null
        ? label
        : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
    return InputChip(
      avatar: const Icon(Icons.calendar_month_outlined, size: 18),
      label: Text(dateLabel),
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime.now().add(const Duration(days: 366)),
        );
        if (picked != null) onChanged(picked);
      },
      onDeleted: value == null ? null : () => onChanged(null),
    );
  }

  Future<void> _openCreateSongDialog() async {
    _newTitleController.clear();
    _newComposerController.clear();
    _newDescriptionController.clear();
    _newLyricsController.clear();
    _newRefrainController.clear();
    for (final controller in _newVerseControllers) {
      controller.dispose();
    }
    for (final focusNode in _newVerseFocusNodes) {
      focusNode.dispose();
    }
    _newVerseControllers
      ..clear()
      ..add(TextEditingController());
    _newVerseFocusNodes
      ..clear()
      ..add(FocusNode());
    _newTagsController.clear();

    var selectedSeason = _liturgicalSeason ?? _liturgicalSeasons.first;
    var selectedType = _songType ?? _songTypes.first;
    var selectedLevel =
        _level ??
        _levels.firstWhere(
          (item) => item != 'Tous',
          orElse: () => _levels.first,
        );
    var selectedKeySignature = '';
    var selectedLyricsFormat = 'Hymne';
    PlatformFile? selectedAudio;
    List<PlatformFile> selectedSheets = [];
    PlatformFile? selectedLyricsFile;
    String? sheetError;
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 18,
                  right: 18,
                  top: 18,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 18,
                ),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nouveau chant',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _newTitleController,
                          decoration: const InputDecoration(
                            labelText: 'Titre *',
                          ),
                          validator: (value) => (value ?? '').trim().isEmpty
                              ? 'Le titre du chant est obligatoire.'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _newComposerController,
                          decoration: const InputDecoration(
                            labelText: 'Compositeur *',
                          ),
                          validator: (value) => (value ?? '').trim().isEmpty
                              ? 'Le compositeur est obligatoire.'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: selectedSeason,
                          decoration: const InputDecoration(
                            labelText: 'Temps liturgique',
                          ),
                          items: _liturgicalSeasons
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(item),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setSheetState(
                            () => selectedSeason = value ?? selectedSeason,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: selectedKeySignature,
                          decoration: const InputDecoration(
                            labelText: 'Tonalité par défaut',
                          ),
                          items: bomokoKeySignatures
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(
                                    item.isEmpty ? 'Non renseignée' : item,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setSheetState(
                            () => selectedKeySignature = value ?? '',
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: selectedType,
                          decoration: const InputDecoration(
                            labelText: 'Partie de messe',
                          ),
                          items: _songTypes
                              .where((item) => item != 'Tous')
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(item),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setSheetState(
                            () => selectedType = value ?? selectedType,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: selectedLevel,
                          decoration: const InputDecoration(
                            labelText: 'Niveau de difficulté',
                          ),
                          items: _levels
                              .where((item) => item != 'Tous')
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(item),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setSheetState(
                            () => selectedLevel = value ?? selectedLevel,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _newTagsController,
                          decoration: const InputDecoration(
                            labelText: 'Tags séparés par virgule',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _newDescriptionController,
                          minLines: 2,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Description / usage liturgique',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: BomokoTokens.indigo50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: BomokoTokens.indigo100),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Paroles du chant',
                                style: TextStyle(
                                  color: BomokoTokens.indigo900,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Les champs s’adaptent au type de chant choisi.',
                                style: TextStyle(
                                  color: BomokoTokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<String>(
                                initialValue: selectedLyricsFormat,
                                decoration: const InputDecoration(
                                  labelText: 'Structure des paroles',
                                  prefixIcon: Icon(
                                    Icons.format_align_left_rounded,
                                  ),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Hymne',
                                    child: Text('Hymne — texte continu'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'RefrainCouplet',
                                    child: Text('Refrain et couplets'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Autre',
                                    child: Text('Autre — texte continu'),
                                  ),
                                ],
                                onChanged: (value) => setSheetState(
                                  () => selectedLyricsFormat = value ?? 'Hymne',
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (selectedLyricsFormat == 'RefrainCouplet') ...[
                                TextField(
                                  controller: _newRefrainController,
                                  minLines: 2,
                                  maxLines: 5,
                                  decoration: const InputDecoration(
                                    labelText: 'Refrain',
                                    alignLabelWithHint: true,
                                    prefixIcon: Icon(Icons.repeat_rounded),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Couplets',
                                            style: TextStyle(
                                              color: BomokoTokens.indigo900,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            'Appuyez sur Entrée pour créer le couplet suivant.',
                                            style: TextStyle(
                                              color: BomokoTokens.textSecondary,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton.filledTonal(
                                      tooltip: 'Ajouter un couplet',
                                      onPressed: () => setSheetState(() {
                                        _newVerseControllers.add(
                                          TextEditingController(),
                                        );
                                        _newVerseFocusNodes.add(FocusNode());
                                        WidgetsBinding.instance
                                            .addPostFrameCallback((_) {
                                              _newVerseFocusNodes.last
                                                  .requestFocus();
                                            });
                                      }),
                                      icon: const Icon(Icons.add_rounded),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ...List.generate(_newVerseControllers.length, (
                                  index,
                                ) {
                                  final controller =
                                      _newVerseControllers[index];
                                  final focusNode = _newVerseFocusNodes[index];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        10,
                                        6,
                                        8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: BomokoTokens.indigo100,
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 34,
                                            height: 34,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: BomokoTokens.indigo900,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              '${index + 1}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: TextField(
                                              controller: controller,
                                              focusNode: focusNode,
                                              minLines: 2,
                                              maxLines: 5,
                                              textInputAction:
                                                  TextInputAction.newline,
                                              onChanged: (value) {
                                                if (!value.endsWith('\n')) {
                                                  return;
                                                }
                                                controller
                                                    .value = TextEditingValue(
                                                  text: value.substring(
                                                    0,
                                                    value.length - 1,
                                                  ),
                                                  selection:
                                                      TextSelection.collapsed(
                                                        offset:
                                                            value.length - 1,
                                                      ),
                                                );
                                                setSheetState(() {
                                                  _newVerseControllers.insert(
                                                    index + 1,
                                                    TextEditingController(),
                                                  );
                                                  _newVerseFocusNodes.insert(
                                                    index + 1,
                                                    FocusNode(),
                                                  );
                                                });
                                                WidgetsBinding.instance
                                                    .addPostFrameCallback((_) {
                                                      if (index + 1 <
                                                          _newVerseFocusNodes
                                                              .length) {
                                                        _newVerseFocusNodes[index +
                                                                1]
                                                            .requestFocus();
                                                      }
                                                    });
                                              },
                                              decoration: InputDecoration(
                                                labelText:
                                                    'Couplet ${index + 1}',
                                                hintText:
                                                    'Saisir le texte du couplet',
                                                border: InputBorder.none,
                                                filled: false,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            tooltip:
                                                'Supprimer le couplet ${index + 1}',
                                            onPressed: () => setSheetState(() {
                                              if (_newVerseControllers.length ==
                                                  1) {
                                                controller.clear();
                                                return;
                                              }
                                              _newVerseControllers
                                                  .removeAt(index)
                                                  .dispose();
                                              _newVerseFocusNodes
                                                  .removeAt(index)
                                                  .dispose();
                                            }),
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              color: BomokoTokens.stateError,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ] else
                                TextField(
                                  controller: _newLyricsController,
                                  minLines: 5,
                                  maxLines: 12,
                                  decoration: InputDecoration(
                                    labelText: selectedLyricsFormat == 'Hymne'
                                        ? 'Texte complet de l’hymne'
                                        : 'Paroles',
                                    alignLabelWithHint: true,
                                    prefixIcon: const Icon(Icons.notes_rounded),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final result = await FilePicker.platform.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: const [
                                'mp3',
                                'wav',
                                'm4a',
                                'aac',
                                'ogg',
                              ],
                            );
                            if (result != null) {
                              setSheetState(
                                () => selectedAudio = result.files.single,
                              );
                            }
                          },
                          icon: const Icon(Icons.audio_file_outlined),
                          label: Text(
                            selectedAudio == null
                                ? 'Joindre un audio (facultatif)'
                                : selectedAudio!.name,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: 4, bottom: 8),
                          child: Text(
                            'MP3, WAV, M4A, AAC ou OGG · 250 Mo maximum.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final result = await FilePicker.platform.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: const ['pdf'],
                              allowMultiple: true,
                            );
                            if (result != null) {
                              setSheetState(() {
                                selectedSheets = result.files;
                                sheetError = null;
                              });
                            }
                          },
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: Text(
                            selectedSheets.isEmpty
                                ? 'Joindre une ou plusieurs partitions PDF'
                                : accorder(
                                    '${selectedSheets.length} partition(s) sélectionnée(s)',
                                  ),
                          ),
                        ),
                        if (sheetError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            sheetError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final result = await FilePicker.platform.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: const [
                                'pdf',
                                'txt',
                                'doc',
                                'docx',
                              ],
                            );
                            if (result != null) {
                              setSheetState(
                                () => selectedLyricsFile = result.files.single,
                              );
                            }
                          },
                          icon: const Icon(Icons.description_outlined),
                          label: Text(
                            selectedLyricsFile == null
                                ? 'Joindre un fichier de paroles (facultatif)'
                                : selectedLyricsFile!.name,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _saving
                              ? null
                              : () {
                                  final validFields =
                                      formKey.currentState?.validate() ?? false;
                                  if (selectedSheets.isEmpty) {
                                    setSheetState(
                                      () => sheetError =
                                          'Une partition PDF est obligatoire.',
                                    );
                                  }
                                  if (!validFields || selectedSheets.isEmpty) {
                                    return;
                                  }
                                  _createSong(
                                    sheetContext,
                                    selectedSeason,
                                    selectedType,
                                    selectedLevel,
                                    selectedKeySignature,
                                    selectedLyricsFormat,
                                    selectedAudio,
                                    selectedSheets,
                                    selectedLyricsFile,
                                  );
                                },
                          icon: const Icon(Icons.library_add_outlined),
                          label: Text(
                            _canManageLibrary
                                ? 'Ajouter le chant'
                                : 'Soumettre le chant',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _createSong(
    BuildContext sheetContext,
    String season,
    String type,
    String level,
    String keySignature,
    String lyricsFormat,
    PlatformFile? audioFile,
    List<PlatformFile> sheetFiles,
    PlatformFile? lyricsFile,
  ) async {
    final title = _newTitleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le titre du chant est obligatoire.')),
      );
      return;
    }
    final composer = _newComposerController.text.trim();
    if (composer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le compositeur est obligatoire.')),
      );
      return;
    }
    if (sheetFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Une partition PDF est obligatoire.')),
      );
      return;
    }

    setState(() => _saving = true);
    SongDto? createdSong;
    try {
      Future<void> validateFile(PlatformFile file, String kind) async {
        final allowed =
            AuthRepository.songFileExtensions[kind] ?? const <String>[];
        final extension = file.name.contains('.')
            ? file.name.split('.').last.toLowerCase()
            : '';
        if (!allowed.contains(extension)) {
          throw Exception(
            'Le fichier « ${file.name} » doit être au format ${allowed.map((item) => item.toUpperCase()).join(', ')}.',
          );
        }
        final size = file.size > 0
            ? file.size
            : (file.path == null
                  ? file.bytes?.length ?? 0
                  : await File(file.path!).length());
        if (size == 0) {
          throw Exception(
            'Le fichier « ${file.name} » est vide ou inaccessible.',
          );
        }
        if (size > AuthRepository.maxSongFileSizeBytes) {
          throw Exception(
            'Le fichier « ${file.name} » dépasse la limite autorisée de 250 Mo.',
          );
        }
      }

      for (final file in sheetFiles) {
        await validateFile(file, 'sheet');
      }
      if (audioFile != null) await validateFile(audioFile, 'audio');
      if (lyricsFile != null) await validateFile(lyricsFile, 'lyrics');

      final tags = _newTagsController.text
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
      final created = await widget.authRepository.createSong(
        CreateSongPayload(
          title: title,
          author: '',
          composer: composer,
          description: _newDescriptionController.text.trim().isEmpty
              ? ''
              : _newDescriptionController.text.trim(),
          lyricsText: _buildStructuredLyrics(lyricsFormat),
          liturgicalSeason: season,
          compatibleLiturgicalSeasons: [season],
          songType: type,
          level: level,
          keySignature: keySignature,
          tags: tags,
          contexts: [season, type],
          liturgicalCompatibilities: [type],
          validationStatus: _canManageLibrary
              ? 'Approved'
              : 'PendingValidation',
          isPublished: _canManageLibrary,
        ),
      );
      createdSong = created;

      Future<void> upload(PlatformFile file, String kind) async {
        await widget.authRepository.uploadSongFile(
          created.id,
          kind: kind,
          bytes: file.bytes,
          filePath: file.path,
          fileName: file.name,
        );
      }

      for (final file in sheetFiles) {
        await upload(file, 'sheet');
      }
      if (audioFile != null) await upload(audioFile, 'audio');
      if (lyricsFile != null) await upload(lyricsFile, 'lyrics');

      if (mounted && sheetContext.mounted) {
        Navigator.of(sheetContext).pop();
        await _loadSongs();
        if (!mounted) return;
        await showBomokoMessage(
          context,
          title: _canManageLibrary
              ? 'Chant ajouté avec succès'
              : 'Proposition transmise',
          message: _canManageLibrary
              ? '« ${created.title} » et tous ses fichiers sont enregistrés dans la bibliothèque.'
              : '« ${created.title} » et tous ses fichiers ont été transmis. Le chant sera visible après validation administrative.',
          icon: Icons.library_add_check_rounded,
        );
      }
    } catch (e) {
      if (mounted) {
        await showBomokoMessage(
          context,
          title: 'Ajout du chant impossible',
          message: createdSong == null
              ? _formatSongErrorMessage(e)
              : 'Le chant a été créé, mais un fichier n’a pas pu être joint. ${_formatSongErrorMessage(e)}',
          success: false,
          icon: Icons.error_outline_rounded,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  String _buildStructuredLyrics(String format) {
    if (format != 'RefrainCouplet') {
      return _newLyricsController.text.trim();
    }
    final sections = <String>['[BNM-LYRICS:REFRAIN-COUPLET]'];
    final refrain = _newRefrainController.text.trim();
    if (refrain.isNotEmpty) sections.add('[REFRAIN]\n$refrain');
    final verses = _newVerseControllers
        .map((controller) => controller.text.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    for (var index = 0; index < verses.length; index += 1) {
      sections.add('[COUPLET_${index + 1}]\n${verses[index]}');
    }
    return sections.join('\n\n');
  }

  Future<void> _showSongDetails(SongDto song) async {
    final gerable =
        _canManageLibrary ||
        song.canCorrect ||
        (song.isOwnedByCurrentUser &&
            const [
              'PendingValidation',
              'Draft',
              'CorrectionRequested',
            ].contains(song.validationStatus));
    await FicheChantScreen.ouvrir(
      context,
      song,
      file: _songs,
      gestion: gerable || _canReviewLiturgically
          ? (context) => _buildGestion(context, song, gerable)
          : null,
    );
  }

  Widget _buildGestion(
    BuildContext context,
    SongDto song,
    bool gerable,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (song.canCorrect) ...[
        FilledButton(
          onPressed: () => _corriger(song),
          child: const Text('Corriger et renvoyer'),
        ),
        const SizedBox(height: 16),
      ],
      if (gerable) ...[
        Text(
          'Fichiers déjà attachés',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (song.audioUrl.trim().isNotEmpty)
          _ExistingSongFileRow(
            label: 'Audio MP3',
            icon: Icons.audio_file_outlined,
            onOpen: () => _openSongUrl(song.audioUrl),
            onRemove: _canManageLibrary
                ? () => _removeSongFile(song, 'audio')
                : null,
          ),
        ...List.generate(
          <String>{
            ...song.sheetUrls.where((value) => value.trim().isNotEmpty),
            if (song.sheetUrl.trim().isNotEmpty) song.sheetUrl,
          }.length,
          (index) {
            final partitions = <String>{
              ...song.sheetUrls.where((value) => value.trim().isNotEmpty),
              if (song.sheetUrl.trim().isNotEmpty) song.sheetUrl,
            }.toList(growable: false);
            final url = partitions[index];
            return _ExistingSongFileRow(
              label: 'Partition ${index + 1}',
              icon: Icons.picture_as_pdf_outlined,
              onOpen: () => _openSongUrl(url),
              onRemove: _canManageLibrary
                  ? () => _removeSongFile(song, 'sheet', url: url)
                  : null,
            );
          },
        ),
        if (song.lyricsFileUrl.trim().isNotEmpty)
          _ExistingSongFileRow(
            label: 'Paroles jointes',
            icon: Icons.article_outlined,
            onOpen: () => _openSongUrl(song.lyricsFileUrl),
            onRemove: _canManageLibrary
                ? () => _removeSongFile(song, 'lyrics')
                : null,
          ),
        const SizedBox(height: 12),
        Text('Administration', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () => _pickAndUploadSongFile(song, 'audio'),
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('Audio'),
            ),
            OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () => _pickAndUploadSongFile(song, 'sheet'),
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('Partition'),
            ),
            OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () => _pickAndUploadSongFile(song, 'lyrics'),
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('Paroles'),
            ),
            if (_canManageLibrary)
              OutlinedButton.icon(
                onPressed: _saving ? null : () => _archiveSong(song),
                icon: const Icon(Icons.archive_outlined),
                label: const Text('Archiver'),
              ),
            if (_canManageLibrary)
              OutlinedButton.icon(
                onPressed: _saving ? null : () => _deleteSong(song),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Supprimer'),
              ),
          ],
        ),
      ],
      if (_canReviewLiturgically) ...[
        const SizedBox(height: 12),
        Text(
          'Revue liturgique',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: _saving ? null : () => _reviewSong(song, 'Approved'),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Valider'),
            ),
            OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () => _reviewSong(song, 'CorrectionRequested'),
              icon: const Icon(Icons.edit_note_outlined),
              label: const Text('Correction'),
            ),
            OutlinedButton.icon(
              onPressed: _saving ? null : () => _reviewSong(song, 'Rejected'),
              icon: const Icon(Icons.block_outlined),
              label: const Text('Rejeter'),
            ),
          ],
        ),
      ],
    ],
  );

  Future<void> _openSongUrl(String value) async {
    final absolute = widget.authRepository.toAbsoluteUrl(value);
    if (absolute.isEmpty) {
      return;
    }

    final uri = Uri.tryParse(absolute);
    if (uri == null) {
      return;
    }

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _pickAndUploadSongFile(SongDto song, String kind) async {
    final allowedExtensions =
        AuthRepository.songFileExtensions[kind] ?? const <String>[];
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    if (result == null || result.files.isEmpty) {
      return;
    }
    final file = result.files.single;

    setState(() => _saving = true);
    try {
      await widget.authRepository.uploadSongFile(
        song.id,
        kind: kind,
        bytes: file.bytes,
        filePath: file.path,
        fileName: file.name,
      );
      await _loadSongs();
      if (mounted) {
        Navigator.of(context).maybePop();
        await showBomokoMessage(
          context,
          title: 'Fichier ajouté',
          message: '« ${file.name} » est maintenant attaché au chant.',
          icon: Icons.attach_file_rounded,
        );
      }
    } catch (e) {
      if (mounted) {
        await showBomokoMessage(
          context,
          title: 'Téléversement impossible',
          message: _formatSongErrorMessage(e),
          success: false,
          icon: Icons.cloud_off_outlined,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _removeSongFile(SongDto song, String kind, {String? url}) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Retirer ce fichier ?',
      message:
          'Le fichier ne sera plus associé au chant. Les autres partitions et médias resteront disponibles.',
      confirmLabel: 'Retirer',
      icon: Icons.link_off_rounded,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _saving = true);
    try {
      await widget.authRepository.removeSongFile(song.id, kind: kind, url: url);
      if (!mounted) return;
      Navigator.of(context).maybePop();
      await _loadSongs();
      if (!mounted) return;
      await showBomokoMessage(
        context,
        title: 'Fichier retiré',
        message: 'Le fichier a été retiré du chant avec succès.',
        icon: Icons.check_circle_outline_rounded,
      );
    } catch (error) {
      if (!mounted) return;
      await showBomokoMessage(
        context,
        title: 'Retrait impossible',
        message: 'Le fichier n’a pas pu être retiré. Détail : $error',
        success: false,
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reviewSong(SongDto song, String validationStatus) async {
    var correctionNote = '';
    if (validationStatus == 'CorrectionRequested') {
      correctionNote = await _askCorrectionNote() ?? '';
      if (correctionNote.isEmpty) return;
    }
    setState(() => _saving = true);
    try {
      final updated = await widget.authRepository
          .reviewSongLiturgicalCompatibility(
            song.id,
            ReviewSongLiturgicalCompatibilityPayload(
              validationStatus: validationStatus,
              liturgicalCompatibilities: validationStatus == 'Approved'
                  ? [song.liturgicalSeason, song.songType]
                  : const [],
              correctionNote: correctionNote,
            ),
          );
      if (!mounted) {
        return;
      }
      setState(() {
        final index = _songs.indexWhere((item) => item.id == updated.id);
        if (index >= 0) {
          _songs[index] = updated;
        }
      });
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_reviewStatusMessage(validationStatus))),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Revue impossible : $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<String?> _askCorrectionNote() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Correction demandée'),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Indications pour le contributeur',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _archiveSong(SongDto song) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Archiver ce chant ?',
      message:
          'Le chant sera retiré de la bibliothèque publique mais restera conservé dans l’historique.',
      confirmLabel: 'Archiver',
      icon: Icons.archive_outlined,
    );
    if (!confirmed || !mounted) return;
    setState(() => _saving = true);
    try {
      await widget.authRepository.archiveSong(song.id);
      if (mounted) {
        Navigator.of(context).pop();
        await _loadSongs();
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Chant archivé.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Archivage impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteSong(SongDto song) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Supprimer ce chant ?',
      message:
          'S’il est déjà lié à un programme, il sera archivé afin de préserver les documents et l’historique liturgique.',
      confirmLabel: 'Supprimer',
      icon: Icons.delete_forever_outlined,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _saving = true);
    try {
      await widget.authRepository.deleteSong(song.id);
      if (mounted) {
        Navigator.of(context).pop();
        await _loadSongs();
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chant supprimé ou archivé.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Suppression impossible : $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _reviewStatusMessage(String validationStatus) {
    return switch (validationStatus) {
      'Approved' => 'Compatibilité liturgique validée.',
      'CorrectionRequested' => 'Correction demandée au contributeur.',
      'Rejected' => 'Chant rejeté.',
      _ => 'Statut du chant mis à jour.',
    };
  }

  Future<void> _loadSongs() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final taxonomies = BmkSession.connecte
          ? await widget.authRepository.getTaxonomies()
          : await widget.authRepository.getPublicTaxonomies();
      _liturgicalSeasons = taxonomies.librarySeasons.isEmpty
          ? List<String>.from(_fallbackLiturgicalSeasons)
          : List<String>.from(taxonomies.librarySeasons);
      _songTypes = taxonomies.librarySongTypes.isEmpty
          ? List<String>.from(_fallbackSongTypes)
          : List<String>.from(taxonomies.librarySongTypes);
      _levels = taxonomies.libraryLevels.isEmpty
          ? List<String>.from(_fallbackLevels)
          : List<String>.from(taxonomies.libraryLevels);

      if (!_liturgicalSeasons.contains(_liturgicalSeason)) {
        _liturgicalSeason = null;
      }
      if (!_songTypes.contains(_songType)) {
        _songType = null;
      }
      if (!_levels.contains(_level)) {
        _level = null;
      }

      final onglet = _onglet;
      final chants = await _chercher();
      if (!mounted || onglet != _onglet) return;
      setState(() => _songs = chants);
      if (onglet == 3) _favoris = {for (final chant in chants) chant.id};
    } catch (e) {
      if (mounted) setState(() => _error = messageErreur(e));
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }
}

class _ExistingSongFileRow extends StatelessWidget {
  const _ExistingSongFileRow({
    required this.label,
    required this.icon,
    required this.onOpen,
    this.onRemove,
  });

  final String label;
  final IconData icon;
  final VoidCallback onOpen;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: BomokoTokens.indigo50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: BomokoTokens.borderSoft),
      ),
      child: Row(
        children: [
          Icon(icon, color: BomokoTokens.indigo700),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            tooltip: 'Prévisualiser',
            onPressed: onOpen,
            icon: const Icon(Icons.visibility_outlined),
          ),
          if (onRemove != null)
            IconButton(
              tooltip: 'Retirer',
              onPressed: onRemove,
              color: BomokoTokens.stateError,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
    );
  }
}

String _formatSongErrorMessage(Object error) {
  final message = error
      .toString()
      .replaceFirst(RegExp(r'^(Exception|ApiException):\s*'), '')
      .trim();
  if (message.contains('TimeoutException')) {
    return 'Le téléversement a dépassé 20 minutes. Vérifiez votre connexion puis réessayez.';
  }
  if (message.contains('SocketException') ||
      message.contains('ClientException')) {
    return 'Le serveur n’a pas reçu le fichier. Vérifiez votre connexion puis réessayez.';
  }
  return message.isEmpty
      ? 'Le chant n’a pas pu être enregistré. Vérifiez les champs et les fichiers sélectionnés.'
      : message;
}
