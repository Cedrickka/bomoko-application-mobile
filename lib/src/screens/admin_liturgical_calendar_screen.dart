import 'dart:io';

import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

class AdminLiturgicalCalendarScreen extends StatefulWidget {
  const AdminLiturgicalCalendarScreen({
    super.key,
    required this.authRepository,
    required this.profile,
  });

  final AuthRepository authRepository;
  final ProfileDto profile;

  @override
  State<AdminLiturgicalCalendarScreen> createState() =>
      _AdminLiturgicalCalendarScreenState();
}

class _AdminLiturgicalCalendarScreenState
    extends State<AdminLiturgicalCalendarScreen> {
  static const List<String> _fallbackSeasons = [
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

  static const List<String> _colors = [
    'Vert',
    'Violet',
    'Blanc',
    'Rouge',
    'Rose',
  ];

  static const List<MapEntry<String, String>> _sections = [
    MapEntry('Entree', 'Entrée'),
    MapEntry('Kyrie', 'Kyrie'),
    MapEntry('Aspersion', 'Aspersion'),
    MapEntry('Gloria', 'Gloria'),
    MapEntry('Psaume', 'Psaume'),
    MapEntry('Alleluia', 'Alléluia / Acclamation'),
    MapEntry('Credo', 'Credo'),
    MapEntry('PriereUniverselle', 'Prière universelle'),
    MapEntry('Offertoire', 'Offertoire'),
    MapEntry('Sanctus', 'Sanctus'),
    MapEntry('Anamnese', 'Anamnèse'),
    MapEntry('Agnus', 'Agnus'),
    MapEntry('PaxDei', 'Pax Dei'),
    MapEntry('Communion', 'Communion'),
    MapEntry('PostCommunion', 'Post-communion'),
    MapEntry('ActionGrace', 'Action de grâce'),
    MapEntry('Sortie', 'Sortie'),
  ];

  final _titleController = TextEditingController();
  final _celebrationController = TextEditingController(text: 'Dimanche');
  final _summaryController = TextEditingController();
  final _notesController = TextEditingController();
  final _firstReferenceController = TextEditingController();
  final _firstTextController = TextEditingController();
  final _psalmReferenceController = TextEditingController();
  final _psalmTextController = TextEditingController();
  final _secondReferenceController = TextEditingController();
  final _secondTextController = TextEditingController();
  final _gospelReferenceController = TextEditingController();
  final _gospelTextController = TextEditingController();
  final _songQueryController = TextEditingController();

  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _lastImportFileName;
  String? _lastDownloadedTemplatePath;
  DateTime _selectedDate = DateTime.now();
  String _language = 'Français';
  String _liturgicalSeason = _fallbackSeasons.first;
  String _liturgicalColor = _colors.first;
  String _sectionKey = _sections.first.key;
  List<String> _seasons = List<String>.from(_fallbackSeasons);
  List<SongDto> _songs = const [];
  Set<String> _requiredSections = <String>{};
  List<LiturgicalCalendarDaySuggestionDto> _suggestions = const [];
  LiturgicalCalendarImportResultDto? _importResult;

  bool get _canManage => widget.profile.roles.any((role) {
    final normalized = role.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    return normalized == 'administrator' ||
        normalized == 'admin' ||
        normalized == 'superadmin' ||
        normalized == 'liturgicalreferent' ||
        normalized == 'referentliturgique';
  });

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _celebrationController.dispose();
    _summaryController.dispose();
    _notesController.dispose();
    _firstReferenceController.dispose();
    _firstTextController.dispose();
    _psalmReferenceController.dispose();
    _psalmTextController.dispose();
    _secondReferenceController.dispose();
    _secondTextController.dispose();
    _gospelReferenceController.dispose();
    _gospelTextController.dispose();
    _songQueryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BmkAppBar(),
      body: Container(
        color: Colors.white,
        child: Stack(
          children: [
            Positioned.fill(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : !_canManage
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Accès réservé à l’administration et au référent liturgique.',
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          BomokoTokens.pagePadding,
                          BomokoTokens.pagePadding,
                          BomokoTokens.pagePadding,
                          MediaQuery.paddingOf(context).bottom + 32,
                        ),
                        children: [
                          _buildHero(context),
                          const SizedBox(height: 12),
                          if (_error != null && _error!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                _error ?? '',
                                style: Theme.of(context).textTheme.bodyMedium!
                                    .copyWith(color: BomokoTokens.stateError),
                              ),
                            ),
                          _buildDayForm(context),
                          const SizedBox(height: 12),
                          _buildReadingsCard(context),
                          const SizedBox(height: 12),
                          _buildExcelImportCard(context),
                          const SizedBox(height: 12),
                          _buildSuggestionsCard(context),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _busy ? null : _save,
                            icon: const Icon(Icons.save_outlined),
                            label: const Text('Enregistrer le jour'),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero(BuildContext context) => const BmkEntete(
    surtitre: 'Administration',
    titre: 'Calendrier liturgique',
    intro:
        'Préparez les lectures du jour et les chants proposés pour chaque '
        'partie de la messe.',
  );

  Widget _buildDayForm(BuildContext context) {
    return _PanelCard(
      title: 'Jour liturgique',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _language,
            decoration: const InputDecoration(labelText: 'Langue de la messe'),
            items: const [
              DropdownMenuItem(value: 'Français', child: Text('Français')),
              DropdownMenuItem(value: 'Lingala', child: Text('Lingala')),
            ],
            onChanged: _busy
                ? null
                : (value) async {
                    setState(() => _language = value ?? 'Français');
                    await _loadDay();
                    await _searchSongs();
                  },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Titre du jour'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _celebrationController,
            decoration: const InputDecoration(labelText: 'Type de célébration'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _liturgicalSeason,
            decoration: const InputDecoration(labelText: 'Temps liturgique'),
            items: _seasons
                .map(
                  (item) =>
                      DropdownMenuItem<String>(value: item, child: Text(item)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _liturgicalSeason = value);
                _searchSongs();
              }
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _liturgicalColor,
            decoration: const InputDecoration(labelText: 'Couleur liturgique'),
            items: _colors
                .map(
                  (item) =>
                      DropdownMenuItem<String>(value: item, child: Text(item)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _liturgicalColor = value);
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _summaryController,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Résumé des lectures'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Notes'),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Parties obligatoires pour cette journée',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Aucune partie n’est obligatoire par défaut. Sélectionnez uniquement celles imposées pour ce jour.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _sections
                .map(
                  (section) => FilterChip(
                    label: Text(section.value),
                    selected: _requiredSections.contains(section.key),
                    onSelected: _busy
                        ? null
                        : (selected) {
                            setState(() {
                              if (selected) {
                                _requiredSections.add(section.key);
                              } else {
                                _requiredSections.remove(section.key);
                              }
                            });
                          },
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildReadingsCard(BuildContext context) {
    return _PanelCard(
      title: 'Textes liturgiques',
      child: Column(
        children: [
          TextField(
            controller: _firstReferenceController,
            decoration: const InputDecoration(
              labelText: '1re lecture : référence',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _firstTextController,
            minLines: 4,
            maxLines: 6,
            decoration: const InputDecoration(labelText: '1re lecture : texte'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _psalmReferenceController,
            decoration: const InputDecoration(labelText: 'Psaume : référence'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _psalmTextController,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'Psaume : texte'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _secondReferenceController,
            decoration: const InputDecoration(
              labelText: '2e lecture : référence',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _secondTextController,
            minLines: 4,
            maxLines: 6,
            decoration: const InputDecoration(labelText: '2e lecture : texte'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _gospelReferenceController,
            decoration: const InputDecoration(
              labelText: 'Évangile : référence',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _gospelTextController,
            minLines: 4,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Évangile : texte'),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionsCard(BuildContext context) {
    return _PanelCard(
      title: 'Suggestions de chants',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _sections
                .map(
                  (section) => ChoiceChip(
                    label: Text('${section.value} (${_countFor(section.key)})'),
                    selected: _sectionKey == section.key,
                    onSelected: _busy
                        ? null
                        : (_) {
                            setState(() => _sectionKey = section.key);
                            _searchSongs();
                          },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _songQueryController,
            decoration: InputDecoration(
              labelText: 'Recherche chant pour ${_labelFor(_sectionKey)}',
              suffixIcon: IconButton(
                onPressed: _busy ? null : _searchSongs,
                icon: const Icon(Icons.search_rounded),
              ),
            ),
            onSubmitted: (_) => _searchSongs(),
          ),
          const SizedBox(height: 12),
          ..._songs
              .take(8)
              .map(
                (song) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: BomokoTokens.surfaceStrong,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: BomokoTokens.neutral200.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${song.composer} · ${song.songType}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _busy ? null : () => _addSuggestion(song),
                        icon: const Icon(
                          Icons.add_circle_rounded,
                          color: BomokoTokens.indigo800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 6),
          Text(
            'Suggestions retenues',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          ..._sections.map((section) {
            final items = _suggestions
                .where((item) => item.sectionKey == section.key)
                .toList();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: BomokoTokens.surface,
                borderRadius: BomokoTokens.borderRadius24,
                border: Border.all(
                  color: BomokoTokens.neutral200.withValues(alpha: 0.65),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section.value,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (items.isEmpty)
                    Text(
                      'Aucune suggestion.',
                      style: Theme.of(context).textTheme.bodySmall,
                    )
                  else
                    ...items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.sequence}. ${item.songTitle}',
                              ),
                            ),
                            IconButton(
                              onPressed: _busy
                                  ? null
                                  : () => _removeSuggestion(item),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: BomokoTokens.stateError,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildExcelImportCard(BuildContext context) {
    return _PanelCard(
      title: 'Import Excel',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Importez plusieurs jours liturgiques depuis un fichier .xlsx avec les lectures et les suggestions par section.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _importExcel,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(
                    _lastImportFileName == null
                        ? 'Importer un fichier Excel'
                        : 'Importer $_lastImportFileName',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _downloadTemplate,
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('Télécharger le modèle Excel'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Colonnes reconnues : Date, Titre, Type célébration, Temps, Couleur, lectures, résumé, notes et Suggestions-Entrée ... Suggestions-Sortie.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: BomokoTokens.textSecondary),
          ),
          if (_lastDownloadedTemplatePath != null) ...[
            const SizedBox(height: 10),
            Text(
              'Modèle enregistré sur ce téléphone : $_lastDownloadedTemplatePath',
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: BomokoTokens.indigo800,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (_importResult != null) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ResultChip(
                  label: 'Créés ${_importResult!.createdCount}',
                  color: BomokoTokens.stateSuccess.withValues(alpha: 0.18),
                  textColor: BomokoTokens.stateSuccess,
                ),
                _ResultChip(
                  label: 'Mis à jour ${_importResult!.updatedCount}',
                  color: BomokoTokens.gold500.withValues(alpha: 0.18),
                  textColor: BomokoTokens.indigo800,
                ),
                _ResultChip(
                  label: 'Avertissements ${_importResult!.warningCount}',
                  color: BomokoTokens.stateWarning.withValues(alpha: 0.18),
                  textColor: BomokoTokens.stateWarning,
                ),
              ],
            ),
            if (_importResult!.warnings.isNotEmpty) ...[
              const SizedBox(height: 12),
              ..._importResult!.warnings
                  .take(6)
                  .map(
                    (warning) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '- $warning',
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(
                          color: BomokoTokens.textSecondary,
                        ),
                      ),
                    ),
                  ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      try {
        final taxonomies = await widget.authRepository.getTaxonomies();
        _seasons = taxonomies.librarySeasons.isEmpty
            ? List<String>.from(_fallbackSeasons)
            : taxonomies.librarySeasons;
        if (!_seasons.contains(_liturgicalSeason)) {
          _liturgicalSeason = _seasons.first;
        }
      } catch (_) {
        _seasons = List<String>.from(_fallbackSeasons);
      }
      await _loadDay();
      await _searchSongs();
    } catch (e) {
      _error = 'Le calendrier ne peut pas être chargé pour le moment.';
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      _selectedDate = picked;
    });

    await _loadDay();
    await _searchSongs();
  }

  Future<void> _loadDay() async {
    final day = await widget.authRepository.getLiturgicalDay(
      _formatDate(_selectedDate),
      language: _language,
    );
    if (!mounted) {
      return;
    }

    setState(() {
      _titleController.text = day.title;
      _celebrationController.text = day.celebrationType;
      _liturgicalSeason = day.liturgicalSeason.isEmpty
          ? _liturgicalSeason
          : day.liturgicalSeason;
      _liturgicalColor = day.liturgicalColor.isEmpty
          ? _liturgicalColor
          : day.liturgicalColor;
      _summaryController.text = day.readingsSummary;
      _notesController.text = day.notes;
      _firstReferenceController.text = day.firstReadingReference;
      _firstTextController.text = day.firstReadingText;
      _psalmReferenceController.text = day.psalmReference;
      _psalmTextController.text = day.psalmText;
      _secondReferenceController.text = day.secondReadingReference;
      _secondTextController.text = day.secondReadingText;
      _gospelReferenceController.text = day.gospelReference;
      _gospelTextController.text = day.gospelText;
      _suggestions = List<LiturgicalCalendarDaySuggestionDto>.from(
        day.suggestions,
      );
      _requiredSections = day.requiredSections.toSet();
    });
  }

  Future<void> _searchSongs() async {
    try {
      final response = await widget.authRepository.getSongs(
        query: _songQueryController.text.trim().isEmpty
            ? null
            : _songQueryController.text.trim(),
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _songs = response.items
            .where((song) => _isSongCompatible(song, _sectionKey))
            .toList();
      });
    } catch (e) {
      _error = e.toString();
    }
  }

  void _addSuggestion(SongDto song) {
    final exists = _suggestions.any(
      (item) => item.songId == song.id && item.sectionKey == _sectionKey,
    );
    if (exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ce chant est déjà suggéré pour cette section.'),
        ),
      );
      return;
    }

    final sectionLabel = _labelFor(_sectionKey);
    final nextSequence =
        _suggestions
            .where((item) => item.sectionKey == _sectionKey)
            .fold<int>(
              0,
              (max, item) => item.sequence > max ? item.sequence : max,
            ) +
        1;

    setState(() {
      _suggestions = [
        ..._suggestions,
        LiturgicalCalendarDaySuggestionDto(
          songId: song.id,
          songTitle: song.title,
          songComposer: song.composer,
          sectionKey: _sectionKey,
          sectionLabel: sectionLabel,
          sequence: nextSequence,
          note: '',
        ),
      ];
    });
  }

  void _removeSuggestion(LiturgicalCalendarDaySuggestionDto target) {
    setState(() {
      _suggestions = _suggestions
          .where(
            (item) =>
                !(item.songId == target.songId &&
                    item.sectionKey == target.sectionKey &&
                    item.sequence == target.sequence),
          )
          .toList();
    });
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final payload = UpsertLiturgicalCalendarDayPayload(
        language: _language,
        title: _titleController.text.trim().isEmpty
            ? 'Jour liturgique ${_formatDate(_selectedDate)}'
            : _titleController.text.trim(),
        celebrationType: _celebrationController.text.trim().isEmpty
            ? 'Dimanche'
            : _celebrationController.text.trim(),
        liturgicalSeason: _liturgicalSeason,
        liturgicalColor: _liturgicalColor,
        firstReadingReference: _nullIfEmpty(_firstReferenceController.text),
        firstReadingText: _nullIfEmpty(_firstTextController.text),
        psalmReference: _nullIfEmpty(_psalmReferenceController.text),
        psalmText: _nullIfEmpty(_psalmTextController.text),
        secondReadingReference: _nullIfEmpty(_secondReferenceController.text),
        secondReadingText: _nullIfEmpty(_secondTextController.text),
        gospelReference: _nullIfEmpty(_gospelReferenceController.text),
        gospelText: _nullIfEmpty(_gospelTextController.text),
        readingsSummary: _nullIfEmpty(_summaryController.text),
        notes: _nullIfEmpty(_notesController.text),
        requiredSections: _requiredSections.toList(),
        suggestions: _suggestions
            .map(
              (item) => LiturgicalCalendarSuggestionWriteDto(
                songId: item.songId,
                sectionKey: item.sectionKey,
                sectionLabel: item.sectionLabel,
                sequence: item.sequence,
                note: item.note,
              ),
            )
            .toList(),
      );

      await widget.authRepository.upsertLiturgicalDay(
        _formatDate(_selectedDate),
        payload,
      );
      await _loadDay();
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jour liturgique enregistré.')),
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _importExcel() async {
    setState(() {
      _error = null;
    });

    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
      withData: true,
    );

    if (picked == null || picked.files.isEmpty) {
      return;
    }

    final file = picked.files.single;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      setState(() {
        _error = 'Le fichier sélectionné est vide ou inaccessible.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _lastImportFileName = file.name;
    });

    try {
      final result = await widget.authRepository.importLiturgicalCalendarExcel(
        bytes: bytes,
        fileName: file.name,
      );
      await _loadDay();
      await _searchSongs();
      if (!mounted) {
        return;
      }

      setState(() {
        _importResult = result;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accorder(
              'Import terminé : ${result.createdCount} création(s), ${result.updatedCount} mise(s) à jour.',
            ),
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _downloadTemplate() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final bytes = await widget.authRepository
          .downloadLiturgicalCalendarImportTemplate();
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/bomoko-calendrier-liturgique-template.xlsx',
      );
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) {
        return;
      }

      setState(() {
        _lastDownloadedTemplatePath = file.path;
      });
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done) {
        throw Exception(result.message);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Modèle Excel téléchargé et ouvert.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  int _countFor(String sectionKey) =>
      _suggestions.where((item) => item.sectionKey == sectionKey).length;

  bool _isSongCompatible(SongDto song, String sectionKey) {
    String canonical(String value) {
      var normalized = value
          .toLowerCase()
          .replaceAll(RegExp(r'[éèêë]'), 'e')
          .replaceAll(RegExp(r'[àâä]'), 'a')
          .replaceAll(RegExp(r'[îï]'), 'i')
          .replaceAll(RegExp(r'[ôö]'), 'o')
          .replaceAll(RegExp(r'[ùûü]'), 'u')
          .replaceAll(RegExp(r'[^a-z0-9]'), '');
      const aliases = <String, String>{
        'preparationdesdons': 'offertoire',
        'preparationdons': 'offertoire',
        'renvoifinal': 'sortie',
        'final': 'sortie',
        'alleluiaacclamation': 'alleluia',
        'acclamation': 'alleluia',
        'agnusdei': 'agnus',
        'actiondegrace': 'actiongrace',
        'actiondegraces': 'actiongrace',
      };
      return aliases[normalized] ?? normalized;
    }

    final expected = canonical(sectionKey);
    return <String>[
      song.songType,
      ...song.liturgicalCompatibilities,
    ].any((value) => canonical(value) == expected);
  }

  String _labelFor(String sectionKey) => _sections
      .firstWhere(
        (item) => item.key == sectionKey,
        orElse: () => MapEntry(sectionKey, sectionKey),
      )
      .value;

  String _formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  String? _nullIfEmpty(String value) {
    final normalized = value.trim();
    return normalized.isEmpty ? null : normalized;
  }
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final icon = title.contains('Jour')
        ? Icons.event_note_rounded
        : title.contains('Textes')
        ? Icons.menu_book_outlined
        : title.contains('Import')
        ? Icons.table_view_outlined
        : Icons.library_music_outlined;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: BomokoTokens.surface,
        borderRadius: BomokoTokens.borderRadius24,
        border: Border.all(
          color: BomokoTokens.neutral200.withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: BomokoTokens.indigo800,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: Colors.white, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _ResultChip extends StatelessWidget {
  const _ResultChip({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge!.copyWith(
          color: textColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
