import 'dart:async';
import 'package:bomoko_mobile/src/constants/music_reference.dart';
import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/screens/document_pdf_screen.dart';
import 'package:bomoko_mobile/src/screens/programmes_screen.dart';
import 'package:bomoko_mobile/src/services/assistant_local_draft_store.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_confirm_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

LiturgicalCalendarDayDto _emptyLiturgicalDay() => LiturgicalCalendarDayDto(
  dateKey: '',
  title: 'Jour liturgique à confirmer',
  celebrationType: 'Messe dominicale',
  liturgicalSeason: 'Temps ordinaire',
  liturgicalColor: '',
  isConfiguredByAdmin: false,
);

LiturgicalStructureDto _emptyLiturgicalStructure() => LiturgicalStructureDto(
  liturgicalSeason: 'Temps ordinaire',
  contextType: 'Sunday',
  celebrationType: 'Messe dominicale',
  rite: 'Roman',
  advice: const [],
  sections: const [],
);

ProgramValidationDto _emptyProgramValidation() =>
    ProgramValidationDto(isValid: false, warnings: const [], errors: const []);

class BomokoAssistantTab extends StatefulWidget {
  const BomokoAssistantTab({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<BomokoAssistantTab> createState() => _BomokoAssistantTabState();
}

class _BomokoAssistantTabState extends State<BomokoAssistantTab> {
  static const List<String> _steps = [
    'Contexte',
    'Structure',
    'Chants',
    'Personnalisation',
    'Finalisation',
    'Archivage',
  ];
  static const List<MapEntry<String, String>> _fallbackSections = [
    MapEntry('Entree', 'Entrée'),
    MapEntry('Kyrie', 'Kyrie'),
    MapEntry('Aspersion', 'Aspersion'),
    MapEntry('Gloria', 'Gloria'),
    MapEntry('Psaume', 'Psaume'),
    MapEntry('Alleluia', 'Alléluia / Acclamation'),
    MapEntry('Credo', 'Credo'),
    MapEntry('PriereUniverselle', 'Prière universelle'),
    MapEntry('Offertoire', 'Préparation des dons'),
    MapEntry('Sanctus', 'Sanctus'),
    MapEntry('Anamnese', 'Anamnèse'),
    MapEntry('Agnus', 'Agnus'),
    MapEntry('Communion', 'Communion'),
    MapEntry('ActionGrace', 'Action de grâce'),
    MapEntry('Sortie', 'Renvoi / Final'),
  ];
  static const List<MapEntry<String, String>> _fallbackZairoisSections = [
    MapEntry('Entree', 'Entrée'),
    MapEntry('Gloria', 'Gloria'),
    MapEntry('Psaume', 'Psaume'),
    MapEntry('Alleluia', 'Alléluia / Acclamation'),
    MapEntry('Credo', 'Credo'),
    MapEntry('Kyrie', 'Kyrie'),
    MapEntry('Aspersion', 'Aspersion'),
    MapEntry('PaxDei', 'Pax Dei'),
    MapEntry('PriereUniverselle', 'Prière universelle'),
    MapEntry('Offertoire', 'Préparation des dons'),
    MapEntry('Sanctus', 'Sanctus'),
    MapEntry('Anamnese', 'Anamnèse'),
    MapEntry('Agnus', 'Agnus Dei'),
    MapEntry('Communion', 'Communion'),
    MapEntry('ActionGrace', 'Action de grâce'),
    MapEntry('Sortie', 'Renvoi / Final'),
  ];
  static const List<MapEntry<String, String>> _contexts = [
    MapEntry('Sunday', 'Dimanche'),
    MapEntry('Weekday', 'Semaine'),
    MapEntry('Solemnity', 'Solennité'),
    MapEntry('Marriage', 'Mariage'),
    MapEntry('Funeral', 'Funérailles'),
    MapEntry('Ordination', 'Ordination'),
    MapEntry('ReligiousProfession', 'Profession religieuse'),
    MapEntry('PatronalFeast', 'Fête patronale'),
    MapEntry('Thanksgiving', 'Messe d’action de grâce'),
    MapEntry('Other', 'Autre'),
  ];
  static const List<MapEntry<String, String>> _rites = [
    MapEntry('Roman', 'Rite romain'),
    MapEntry('Zairois', 'Rite zaïrois'),
  ];
  static const List<String> _celebrationTypes = [
    'Messe dominicale',
    'Messe en semaine',
    'Solennité',
    'Mariage',
    'Funérailles',
    'Ordination',
    'Profession religieuse',
    'Fête patronale',
    'Messe d’action de grâce',
    'Autre célébration',
  ];
  static const List<String> _fallbackDifficultyLevels = [
    '',
    'Facile',
    'Moyen',
    'Difficile',
    'Très difficile',
  ];

  final _titleController = TextEditingController();
  final _choirController = TextEditingController();
  final _choirLogoController = TextEditingController();
  final _locationController = TextEditingController();
  final _displayDateLabelController = TextEditingController();
  final _celebrantController = TextEditingController();
  final _maestroController = TextEditingController();
  final _themeController = TextEditingController();
  final _queryController = TextEditingController();
  final _compatibleQueryController = TextEditingController();
  final _authorController = TextEditingController();
  final _notesController = TextEditingController();
  final _templateNameController = TextEditingController();
  final _localDraftStore = AssistantLocalDraftStore();
  Timer? _autoSaveTimer;
  bool _loading = true;
  bool _busy = false;
  bool _canUseAssistant = true;
  String? _error;
  String _generationState = 'idle';
  int _step = 0;
  List<MapEntry<String, String>> _sections =
      List<MapEntry<String, String>>.from(_fallbackSections);
  List<String> _difficultyLevels = List<String>.from(_fallbackDifficultyLevels);
  DateTime? _celebrationDate;
  String _liturgicalLanguage = 'Français';
  String _liturgicalSeason = 'Temps ordinaire';
  String _rite = 'Roman';
  String _contextType = 'Sunday';
  String _celebrationType = 'Messe dominicale';
  String _sectionKey = 'Communion';
  String? _expandedSectionKey = 'Communion';
  LiturgicalCalendarDayDto _day = _emptyLiturgicalDay();
  LiturgicalStructureDto _structure = _emptyLiturgicalStructure();
  MassProgramDto _program = MassProgramDto(
    id: 'local-initial',
    title: 'Programme de la messe',
    liturgicalSeason: 'Temps ordinaire',
    contextType: 'Sunday',
    primaryType: 'Messe dominicale',
    status: 'Draft',
    createdAtUtc: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    items: const [],
  );
  List<MassProgramListItemDto> _drafts = [];
  final Set<String> _favoriteSongIds = <String>{};
  List<SongRecommendationDto> _recommendations = [];
  final Set<String> _dismissedSuggestionKeys = <String>{};
  String? _recommendationError;
  List<LiturgicalAdviceDto> _advice = [];
  ProgramValidationDto _validation = _emptyProgramValidation();
  String _difficulty = '';
  String _localSyncStatus = 'synced';
  String? _localSyncError;
  DateTime? _serverSnapshotUpdatedAtUtc;
  bool get _isArchived => _program.status.toLowerCase() == 'archived';
  String get _localSyncLabel => switch (_localSyncStatus) {
    'localDraft' => 'Brouillon du téléphone',
    'conflict' => 'Conflit détecté',
    'syncError' => 'Erreur de synchronisation',
    _ => 'Synchronisé',
  };

  /// Ouvre le programme demandé depuis un autre écran.
  void _reprendre() {
    if (BmkSession.onglet.value != BmkPage.assistant.onglet) return;
    final id = BmkSession.programmeAOuvrir;
    if (id == null || _loading) return;
    BmkSession.programmeAOuvrir = null;
    _avecAttente(() async {
      if (_localSyncStatus == 'localDraft') await _syncLocalDraft();
      await _loadDraft(id);
      _step = 2;
    });
  }

  @override
  void initState() {
    super.initState();
    BmkSession.onglet.addListener(_reprendre);
    _autoSaveTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _persistLocalDraftSilently();
    });
    _load();
  }

  @override
  void dispose() {
    BmkSession.onglet.removeListener(_reprendre);
    _autoSaveTimer?.cancel();
    _titleController.dispose();
    _choirController.dispose();
    _choirLogoController.dispose();
    _locationController.dispose();
    _displayDateLabelController.dispose();
    _celebrantController.dispose();
    _maestroController.dispose();
    _themeController.dispose();
    _queryController.dispose();
    _compatibleQueryController.dispose();
    _authorController.dispose();
    _notesController.dispose();
    _templateNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!_canUseAssistant) {
      return ListView(
        padding: const EdgeInsets.all(BomokoTokens.pagePadding),
        children: const [
          BmkVide(
            icone: BmkIcone.messe,
            titre: 'Assistant non disponible',
            texte:
                'Votre accès à l’assistant liturgique est désactivé. Contactez un responsable.',
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          BomokoTokens.pagePadding,
          BomokoTokens.pagePadding,
          BomokoTokens.pagePadding,
          MediaQuery.paddingOf(context).bottom + 112,
        ),
        children: [
          BmkHero(
            surtitre: 'Assistant liturgique',
            titre: 'Préparez votre messe',
            intro:
                'Indiquez la date et la célébration. L’assistant vous propose '
                'la structure de la messe et des chants adaptés à chaque partie.',
            actions: [
              BmkBoutonOrange(
                texte: 'Nouveau programme',
                onPressed: _busy ? null : _startNewDraft,
              ),
              BmkBoutonClair(
                texte: 'Mes programmes',
                onPressed: () =>
                    BmkNavigation.ouvrir(context, BmkPage.programmes),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _AssistantJourneyCard(
            labels: _steps,
            currentStep: _step,
            syncLabel: _localSyncLabel,
            error: _error ?? _localSyncError,
            onStepSelected: _busy
                ? null
                : (index) => setState(() => _step = index),
          ),
          const SizedBox(height: 12),
          _buildStepContent(context),
          const SizedBox(height: 12),
          if (_step == 4) _buildSummary(context),
        ],
      ),
    );
  }

  Widget _buildStepContent(BuildContext context) {
    if (_step == 0) {
      return _CardBlock(
        title: '1. Jour liturgique',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                _celebrationDate == null
                    ? 'Choisir la date de la messe'
                    : majuscule(dateLongue(_celebrationDate!)),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _liturgicalLanguage,
              decoration: const InputDecoration(
                labelText: 'Langue de la messe',
              ),
              items: const [
                DropdownMenuItem(value: 'Français', child: Text('Français')),
                DropdownMenuItem(value: 'Lingala', child: Text('Lingala')),
              ],
              onChanged: _busy
                  ? null
                  : (value) async {
                      setState(() => _liturgicalLanguage = value ?? 'Français');
                      await _loadLiturgicalDay();
                      await _refreshLiturgicalStructure(showLoader: false);
                      await _refreshRecommendations(showLoader: false);
                    },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _liturgicalSeason,
              decoration: const InputDecoration(labelText: 'Temps liturgique'),
              items: const [
                DropdownMenuItem(
                  value: 'Temps ordinaire',
                  child: Text('Temps ordinaire'),
                ),
                DropdownMenuItem(value: 'Avent', child: Text('Avent')),
                DropdownMenuItem(value: 'Noël', child: Text('Noël')),
                DropdownMenuItem(value: 'Carême', child: Text('Carême')),
                DropdownMenuItem(value: 'Pâques', child: Text('Pâques')),
                DropdownMenuItem(value: 'Fête', child: Text('Fête')),
              ],
              onChanged: _busy
                  ? null
                  : (value) async {
                      setState(
                        () => _liturgicalSeason = value ?? _liturgicalSeason,
                      );
                      await _refreshLiturgicalStructure(showLoader: false);
                    },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _safeDropdownValue(_rite, _rites.map((x) => x.key)),
              decoration: const InputDecoration(labelText: 'Rite'),
              items: _rites
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item.key,
                      child: Text(item.value),
                    ),
                  )
                  .toList(),
              onChanged: _busy
                  ? null
                  : (value) async {
                      setState(() => _rite = _normalizeRite(value ?? _rite));
                      await _refreshLiturgicalStructure(showLoader: false);
                      await _refreshRecommendations(showLoader: false);
                    },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _safeDropdownValue(
                _celebrationType,
                _celebrationTypes,
              ),
              decoration: const InputDecoration(
                labelText: 'Type de célébration',
              ),
              items: _celebrationTypes
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item,
                      child: Text(item),
                    ),
                  )
                  .toList(),
              onChanged: _busy
                  ? null
                  : (value) async {
                      setState(
                        () => _celebrationType = value ?? _celebrationType,
                      );
                      await _refreshLiturgicalStructure(showLoader: false);
                    },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _normalizeContextType(_contextType),
              decoration: const InputDecoration(labelText: 'Contexte'),
              items: _contexts
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item.key,
                      child: Text(item.value),
                    ),
                  )
                  .toList(),
              onChanged: _busy
                  ? null
                  : (value) async {
                      setState(() => _contextType = value ?? _contextType);
                      await _refreshLiturgicalStructure(showLoader: false);
                    },
            ),
            const SizedBox(height: 12),
            _LiturgicalDayPanel(
              day: _day,
              contextLabel: _contextLabel(_contextType),
            ),
            ...[
              const SizedBox(height: 12),
              _LiturgicalStructurePanel(structure: _structure),
            ],
            const SizedBox(height: 16),
            _WizardNav(
              canGoBack: false,
              canGoNext: _canResolveContext && !_busy,
              onNext: _goNext,
            ),
          ],
        ),
      );
    }

    if (_step == 1) {
      return _CardBlock(
        title: '2. Structure de la messe',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rite : ${_riteLabel(_rite)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _LiturgicalStructurePanel(structure: _structure),
            const SizedBox(height: 12),
            Text(
              'Les parties obligatoires sont signalées. Celles que la liturgie du jour exclut ne sont pas proposées.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            _WizardNav(
              canGoBack: true,
              canGoNext: !_busy && _sections.isNotEmpty,
              onBack: _goBack,
              onNext: _goNext,
            ),
          ],
        ),
      );
    }

    if (_step == 2) {
      return _CardBlock(
        title: '3. Choix des chants',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Parties de la messe',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ..._sections.map(
              (section) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: section.key == _sectionKey
                        ? BomokoTokens.surfaceStrong
                        : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: section.key == _sectionKey
                          ? BomokoTokens.indigo800
                          : Colors.black12,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: _busy
                        ? null
                        : () {
                            final isOpening =
                                _expandedSectionKey != section.key;
                            setState(
                              () => _expandedSectionKey = isOpening
                                  ? section.key
                                  : null,
                            );
                            if (isOpening) _updateSection(section.key);
                          },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      section.value,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                    for (final item in _program.items)
                                      if (_normalizeSectionKey(
                                            item.sectionKey,
                                          ) ==
                                          _normalizeSectionKey(section.key))
                                        Text(
                                          item.songTitle,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              _LiturgicalSectionChevron(
                                expanded: _expandedSectionKey == section.key,
                              ),
                            ],
                          ),
                          if (_expandedSectionKey == section.key) ...[
                            const SizedBox(height: 8),
                            _buildSectionSongPicker(context, section),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _WizardNav(
              canGoBack: true,
              canGoNext: _program.items.isNotEmpty && !_busy,
              onBack: _goBack,
              onNext: _goNext,
            ),
          ],
        ),
      );
    }

    if (_step == 3) {
      return _CardBlock(
        title: '4. Personnalisation',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Le nom de la chorale personnalise le programme. Il ne sert pas à proposer les chants.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _choirController,
              decoration: const InputDecoration(labelText: 'Nom de la chorale'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _choirLogoController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Logo de la chorale',
                      helperText: "Sélectionnez une image depuis l'appareil.",
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _busy ? null : _pickChoirLogo,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text('Choisir'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Titre du programme',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _locationController,
              decoration: const InputDecoration(labelText: 'Lieu'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _displayDateLabelController,
              decoration: const InputDecoration(labelText: 'Date affichée'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _celebrantController,
              decoration: const InputDecoration(
                labelText: 'Nom du célébrant (optionnel)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _maestroController,
              decoration: const InputDecoration(
                labelText: 'Maestros de la chorale (optionnel)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _themeController,
              decoration: const InputDecoration(labelText: 'Thème (optionnel)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 16),
            _WizardNav(
              canGoBack: true,
              canGoNext: !_busy,
              onBack: _goBack,
              onNext: _goNext,
            ),
          ],
        ),
      );
    }

    return _CardBlock(
      title: _step == 4
          ? '5. Finalisation du programme'
          : '6. Archivage et réutilisation',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_step == 4) ...[
            const Text('Relisez les informations, puis générez vos documents.'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton(
                  onPressed: _busy ? null : _finalizeAndGenerate,
                  child: Text(
                    _generationState == 'generating'
                        ? 'Génération en cours…'
                        : 'Valider et générer',
                  ),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : _validateProgram,
                  child: const Text('Vérifier'),
                ),
              ],
            ),
            if (_generationState == 'success') ...[
              const SizedBox(height: 10),
              const Text(
                'Votre programme est prêt. Que Dieu bénisse votre service.',
                style: TextStyle(
                  color: BomokoTokens.stateSuccess,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (_generationState == 'error') ...[
              const SizedBox(height: 10),
              Text(
                _error ?? 'La génération n’a pas abouti.',
                style: const TextStyle(color: BomokoTokens.stateError),
              ),
            ],
            const SizedBox(height: 24),
          ],
          if (_step == 4) ...[
            Text(
              'Envoyer à la chorale',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                BmkBoutonWhatsApp(
                  onPressed: _busy
                      ? null
                      : () => _partagerLien(
                          (lien) => envoyerWhatsApp(
                            context,
                            messageProgramme(_program.title, lien),
                          ),
                        ),
                ),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _partagerLien(
                          (lien) =>
                              copier(context, lien, 'Lien du programme copié.'),
                        ),
                  child: const Text('Copier le lien'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Le lien reste ouvert 90 jours, sans compte à créer.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            Text(
              'Documents de la messe',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            BmkListe(
              lignes: [
                BmkLigne(
                  icone: BmkIcone.programme,
                  titre: 'Programme',
                  detail: 'Une page A4 à lire, imprimer ou envoyer',
                  onTap: _busy ? null : _lireProgramme,
                ),
                for (final document in _documents)
                  BmkLigne(
                    icone: document.icone,
                    titre: document.titre,
                    detail: document.detail,
                    onTap: _busy ? null : () => _exporter(document),
                  ),
              ],
            ),
          ] else ...[
            FilledButton(
              onPressed: _busy || _isArchived ? null : _saveDraft,
              child: const Text('Enregistrer le programme'),
            ),
            const SizedBox(height: 20),
            Text(
              'Réutiliser cette messe',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _templateNameController,
              decoration: const InputDecoration(labelText: 'Nom du modèle'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton(
                  onPressed: _busy ? null : _saveTemplate,
                  child: const Text('Enregistrer comme modèle'),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : _duplicateProgram,
                  child: const Text('Dupliquer'),
                ),
                if (_localSyncStatus != 'synced')
                  OutlinedButton(
                    onPressed: _busy ? null : _syncLocalDraft,
                    child: const Text('Synchroniser'),
                  ),
                TextButton(
                  onPressed: _busy || _isArchived ? null : _archiveProgram,
                  child: const Text('Archiver'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          _WizardNav(
            canGoBack: true,
            canGoNext: _step < _steps.length - 1 && !_busy,
            onBack: _goBack,
            onNext: _goNext,
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(BuildContext context) {
    return _CardBlock(
      title: 'Récapitulatif',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...[
            _PreviewCard(
              title: _program.title,
              subtitle: _day.title,
              choir: _choirController.text.trim().isEmpty
                  ? 'Chorale BOMOKO'
                  : _choirController.text.trim(),
              dateLabel: _celebrationDate == null
                  ? 'Date à préciser'
                  : dateCourte(_celebrationDate!),
              season: _liturgicalSeason,
              items: _program.items,
            ),
            const SizedBox(height: 12),
          ],
          if (_localSyncStatus == 'conflict') ...[
            _ConflictBanner(
              message:
                  _localSyncError ??
                  'Une version en ligne plus récente existe. Choisissez comment poursuivre.',
              onUseServer: _busy ? null : _acceptServerVersion,
              onKeepLocal: _busy ? null : _forceSyncLocalDraft,
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'Date : ${_celebrationDate == null ? 'à préciser' : dateLongue(_celebrationDate!)}',
          ),
          const SizedBox(height: 4),
          Text('Jour : ${_day.title}'),
          const SizedBox(height: 4),
          Text('Temps liturgique : $_liturgicalSeason'),
          const SizedBox(height: 4),
          Text('Rite : ${_riteLabel(_rite)}'),
          const SizedBox(height: 4),
          Text('Contexte : ${_contextLabel(_contextType)}'),
          const SizedBox(height: 4),
          Text('Type de célébration : $_celebrationType'),
          const SizedBox(height: 4),
          Text(
            'Chorale : ${_choirController.text.trim().isEmpty ? 'Non renseignée' : _choirController.text.trim()}',
          ),
          if (_locationController.text.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Lieu : ${_locationController.text.trim()}'),
          ],
          if (_displayDateLabelController.text.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Date affichée : ${_displayDateLabelController.text.trim()}'),
          ],
          if (_celebrantController.text.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Célébrant : ${_celebrantController.text.trim()}'),
          ],
          if (_maestroController.text.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Maestros : ${_maestroController.text.trim()}'),
          ],
          if (_themeController.text.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Thème : ${_themeController.text.trim()}'),
          ],
          const SizedBox(height: 12),
          if (_advice.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Conseils liturgiques',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ..._advice
                .take(3)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '- ${item.message}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
          ],
          ...[
            const SizedBox(height: 12),
            Text(
              _validation.isValid
                  ? 'Validation : programme complet'
                  : 'Validation : points à vérifier',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ..._validation.errors.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'Erreur : ${item.message}',
                  style: const TextStyle(color: BomokoTokens.stateError),
                ),
              ),
            ),
            ..._validation.warnings
                .take(3)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'Avertissement : ${item.message}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
          ],
          const SizedBox(height: 12),
          if (_program.items.isEmpty)
            Text(
              "Ajoutez des chants à l’étape 3.",
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            Text(
              accorder(
                "${_program.items.length} chant(s) sélectionné(s). Les détails restent visibles dans l'aperçu du programme.",
              ),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
        ],
      ),
    );
  }

  Widget _buildSectionSongPicker(
    BuildContext context,
    MapEntry<String, String> section,
  ) {
    final selected = _program.items
        .where(
          (item) =>
              _normalizeSectionKey(item.sectionKey) ==
              _normalizeSectionKey(section.key),
        )
        .toList();
    final configuredSuggestions = _recommendations
        .where(
          (song) =>
              !_dismissedSuggestionKeys.contains(
                '${section.key}|${song.songId}',
              ) &&
              song.reasons.any(
                (reason) => reason.toLowerCase().contains('jour liturgique'),
              ),
        )
        .toList();
    final compatibleSearch = _compatibleQueryController.text
        .trim()
        .toLowerCase();
    final allCompatibleAlternatives = _recommendations
        .where(
          (song) =>
              !_dismissedSuggestionKeys.contains(
                '${section.key}|${song.songId}',
              ) &&
              !song.reasons.any(
                (reason) => reason.toLowerCase().contains('jour liturgique'),
              ),
        )
        .toList();
    final compatibleAlternatives = allCompatibleAlternatives
        .where(
          (song) =>
              (compatibleSearch.isEmpty ||
              song.title.toLowerCase().contains(compatibleSearch) ||
              song.composer.toLowerCase().contains(compatibleSearch) ||
              song.tags.any(
                (tag) => tag.toLowerCase().contains(compatibleSearch),
              )),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selected.isNotEmpty) ...[
          const SizedBox(height: 10),
          _SongGroupHeading(
            icon: Icons.playlist_add_check_circle_rounded,
            title: accorder('${selected.length} chant(s) retenu(s)'),
            subtitle:
                'La tonalité et la partition choisies seront utilisées dans les documents.',
          ),
          const SizedBox(height: 8),
          ...selected.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _SelectedProgramSongCard(
                item: item,
                onRemove: _busy || _isArchived
                    ? null
                    : () => _removeSelectedSong(item),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _queryController,
          onChanged: (_) => _refreshRecommendations(showLoader: false),
          decoration: const InputDecoration(
            labelText: 'Rechercher un chant',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _difficulty,
          decoration: const InputDecoration(labelText: 'Niveau de difficulté'),
          items: _difficultyLevels
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(item.isEmpty ? 'Tous les niveaux' : item),
                ),
              )
              .toList(),
          onChanged: _busy
              ? null
              : (value) async {
                  setState(() => _difficulty = value ?? '');
                  await _refreshRecommendations(showLoader: false);
                },
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _authorController,
          onChanged: (_) => _refreshRecommendations(showLoader: false),
          decoration: const InputDecoration(labelText: 'Compositeur'),
        ),
        const SizedBox(height: 12),
        if (_busy)
          const Center(child: CircularProgressIndicator())
        else if (_recommendationError != null)
          Text(
            _recommendationError!,
            style: const TextStyle(color: BomokoTokens.stateError),
          )
        else if (_recommendations.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Aucun chant compatible trouvé pour cette partie et ces filtres.',
            ),
          )
        else ...[
          if (configuredSuggestions.isNotEmpty) ...[
            _SongGroupHeading(
              icon: Icons.auto_awesome_rounded,
              title: 'Suggestions pour ce jour liturgique',
              subtitle:
                  'Chants configurés en priorité pour la date sélectionnée.',
            ),
            const SizedBox(height: 8),
            ...configuredSuggestions.map(
              (song) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SongCard(
                  song: song,
                  isFavorite: _favoriteSongIds.contains(song.songId),
                  onPreview: () => _showSongPreview(song),
                  onToggleFavorite: _busy
                      ? null
                      : () => _toggleFavorite(song.songId),
                  onAdd: _busy || _isArchived ? null : () => _addSong(song),
                  onDismiss: () => _dismissSuggestion(section.key, song.songId),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (allCompatibleAlternatives.isNotEmpty) ...[
            _SongGroupHeading(
              icon: Icons.library_music_outlined,
              title: 'Autres chants compatibles',
              subtitle:
                  'Alternatives de la bibliothèque pour cette même partie.',
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _compatibleQueryController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Rechercher parmi les chants compatibles',
                hintText: 'Titre, compositeur ou tag',
                prefixIcon: const Icon(Icons.manage_search_rounded),
                suffixIcon: compatibleSearch.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Effacer la recherche',
                        onPressed: () {
                          _compatibleQueryController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            if (compatibleAlternatives.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  'Aucun autre chant compatible ne correspond à cette recherche.',
                ),
              )
            else
              ...compatibleAlternatives.map(
                (song) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _SongCard(
                    song: song,
                    isFavorite: _favoriteSongIds.contains(song.songId),
                    onPreview: () => _showSongPreview(song),
                    onToggleFavorite: _busy
                        ? null
                        : () => _toggleFavorite(song.songId),
                    onAdd: _busy || _isArchived ? null : () => _addSong(song),
                    onDismiss: () =>
                        _dismissSuggestion(section.key, song.songId),
                  ),
                ),
              ),
          ],
        ],
      ],
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await widget.authRepository.getProfile();
      _canUseAssistant = profile.assistantAccessEnabled;
      if (!_canUseAssistant) {
        return;
      }
      if (_choirController.text.trim().isEmpty &&
          profile.choirName.trim().isNotEmpty) {
        _choirController.text = profile.choirName.trim();
      }

      final response = await widget.authRepository.getMassPrograms(
        includeArchived: true,
      );
      _drafts = response.items;
      await _refreshReusableData();
      final demande = BmkSession.programmeAOuvrir;
      BmkSession.programmeAOuvrir = null;
      final brouillon = _drafts
          .where((item) => item.status.toLowerCase() != 'archived')
          .firstOrNull;
      if (demande != null) {
        await _loadDraft(demande);
      } else {
        if (brouillon != null) await _loadDraft(brouillon.id);
        await _restoreLocalDraftIfNeeded();
      }
      await _refreshLiturgicalStructure(showLoader: false);
    } catch (e) {
      _error = messageErreur(e);
      await _restoreLocalDraftIfNeeded();
      await _refreshLiturgicalStructure(showLoader: false);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadDraft(String id) async {
    final program = await widget.authRepository.getMassProgram(id);
    _applyServerProgram(program);
    _hydrateDraftEditors(program);
    _templateNameController.text = _buildDefaultTemplateName();
    _day = await widget.authRepository.getLiturgicalDay(
      _formatDate(_celebrationDate),
      language: _liturgicalLanguage,
    );
    await _refreshLiturgicalStructure(showLoader: false);
    await _refreshRecommendations(showLoader: false);
    await _validateProgram(showMessage: false);
    if (mounted) setState(() {});
  }

  void _startNewDraft() {
    _localDraftStore.clear();
    setState(() {
      _program = MassProgramDto(
        id: 'local-${DateTime.now().microsecondsSinceEpoch}',
        title: 'Programme de la messe',
        liturgicalSeason: 'Temps ordinaire',
        contextType: 'Sunday',
        primaryType: 'Messe dominicale',
        status: 'Draft',
        createdAtUtc: DateTime.now().toUtc(),
        updatedAtUtc: DateTime.now().toUtc(),
        items: const [],
      );
      _day = _emptyLiturgicalDay();
      _step = 0;
      _celebrationDate = null;
      _liturgicalSeason = 'Temps ordinaire';
      _rite = 'Roman';
      _contextType = 'Sunday';
      _celebrationType = 'Messe dominicale';
      _sectionKey = _normalizeSectionKey('Communion');
      _structure = _emptyLiturgicalStructure();
      _titleController.clear();
      _choirController.clear();
      _choirLogoController.clear();
      _locationController.clear();
      _displayDateLabelController.clear();
      _celebrantController.clear();
      _maestroController.clear();
      _themeController.clear();
      _queryController.clear();
      _authorController.clear();
      _notesController.clear();
      _templateNameController.clear();
      _recommendations = [];
      _advice = [];
      _validation = _emptyProgramValidation();
      _error = null;
      _localSyncStatus = 'synced';
      _localSyncError = null;
      _serverSnapshotUpdatedAtUtc = null;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _celebrationDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (selected == null) return;
    setState(() {
      _celebrationDate = selected;
      if (_displayDateLabelController.text.trim().isEmpty) {
        _displayDateLabelController.text = _formatDate(selected);
      }
    });
    await _loadLiturgicalDay();
  }

  Future<void> _pickChoirLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      return;
    }

    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      return;
    }

    setState(() => _busy = true);
    try {
      final url = await widget.authRepository.uploadMassProgramLogo(
        bytes: bytes,
        fileName: file.name,
      );
      if (!mounted) return;
      setState(() => _choirLogoController.text = url);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Logo de chorale chargé.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(messageErreur(error))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadLiturgicalDay() async {
    _day = await widget.authRepository.getLiturgicalDay(
      _formatDate(_celebrationDate),
      language: _liturgicalLanguage,
    );
    _liturgicalSeason = _day.liturgicalSeason;
    if (_day.title.trim().isNotEmpty &&
        (_titleController.text.trim().isEmpty ||
            _titleController.text.startsWith('Programme de la messe'))) {
      _titleController.text = 'Programme de la messe — ${_day.title.trim()}';
    }
    if (_day.celebrationType.trim().isNotEmpty) {
      _celebrationType = _normalizeCelebrationType(_day.celebrationType);
    }
    await _refreshLiturgicalStructure(showLoader: false);
    await _refreshRecommendations(showLoader: false);
    if (mounted) setState(() {});
  }

  Future<void> _refreshLiturgicalStructure({bool showLoader = true}) async {
    if (!_canResolveContext) {
      return;
    }

    if (showLoader && mounted) {
      setState(() => _busy = true);
    }

    try {
      final structure = await widget.authRepository.getLiturgicalStructure(
        date: _formatDate(_celebrationDate),
        liturgicalSeason: _liturgicalSeason,
        contextType: _contextType,
        celebrationType: _celebrationType,
        rite: _rite,
      );

      _structure = structure;
      _rite = _normalizeRite(structure.rite);
      _liturgicalSeason = structure.liturgicalSeason.isEmpty
          ? _liturgicalSeason
          : structure.liturgicalSeason;
      _contextType = _normalizeContextType(
        structure.contextType.isEmpty ? _contextType : structure.contextType,
      );
      _celebrationType = structure.celebrationType.isEmpty
          ? _celebrationType
          : _normalizeCelebrationType(structure.celebrationType);
      _advice = structure.advice;

      final visibleSections = structure.sections
          .where((item) => !item.isHidden)
          .map((item) => MapEntry(item.sectionKey, item.sectionLabel))
          .toList();

      if (visibleSections.isNotEmpty) {
        _sections = visibleSections;
      }

      _sectionKey = _normalizeSectionKey(_sectionKey);
    } catch (_) {
      _sections = _fallbackSectionsForRite(_rite);
      _sectionKey = _normalizeSectionKey(_sectionKey);
    } finally {
      if (showLoader && mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<MassProgramDto> _ensureDraft() async {
    if (!_canResolveContext) {
      setState(
        () => _error =
            'Renseignez au moins le temps liturgique, le type de célébration et le contexte.',
      );
      return _program;
    }

    final payload = MassProgramPayload(
      title: _titleController.text.trim().isEmpty
          ? 'Programme de la messe'
          : _titleController.text.trim(),
      choirName: _choirController.text.trim().isEmpty
          ? ''
          : _choirController.text.trim(),
      choirLogoUrl: _choirLogoController.text.trim().isEmpty
          ? ''
          : _choirLogoController.text.trim(),
      location: _locationController.text.trim().isEmpty
          ? ''
          : _locationController.text.trim(),
      displayDateLabel: _displayDateLabelController.text.trim().isEmpty
          ? ''
          : _displayDateLabelController.text.trim(),
      celebrantName: _celebrantController.text.trim().isEmpty
          ? ''
          : _celebrantController.text.trim(),
      themeName: _themeController.text.trim().isEmpty
          ? ''
          : _themeController.text.trim(),
      rite: _rite,
      maestroNames: _maestroController.text.trim().isEmpty
          ? ''
          : _maestroController.text.trim(),
      celebrationDateUtc: _celebrationDate ?? DateTime.now(),
      liturgicalSeason: _liturgicalSeason,
      contextType: _contextType,
      primaryType: _celebrationType,
      notes: _notesController.text.trim().isEmpty
          ? ''
          : _notesController.text.trim(),
    );

    try {
      final program = _program.id.startsWith('local-')
          ? await widget.authRepository.createMassProgram(payload)
          : await widget.authRepository.updateMassProgram(_program.id, payload);

      _applyServerProgram(program);
      final drafts = await widget.authRepository.getMassPrograms(
        includeArchived: true,
      );
      _drafts = drafts.items;
      if (_templateNameController.text.trim().isEmpty) {
        _templateNameController.text = _buildDefaultTemplateName();
      }

      _localSyncStatus = 'synced';
      _localSyncError = null;
      await _localDraftStore.clear();
      return program;
    } catch (e) {
      _program = _buildLocalProgramShell();
      _localSyncStatus = 'syncError';
      _localSyncError = 'Sauvegarde locale en attente de synchronisation.';
      await _persistLocalDraft(status: 'syncError', error: e.toString());
      if (mounted) setState(() {});
      return _program;
    }
  }

  Future<void> _saveDraft() async {
    await _ensureDraft();
    await _validateProgram(showMessage: false);
    await _persistLocalDraftSilently();
    if (mounted) setState(() {});
  }

  Future<void> _refreshRecommendations({bool showLoader = true}) async {
    if (showLoader && mounted) setState(() => _busy = true);
    _recommendationError = null;
    try {
      final response = await widget.authRepository.getRecommendations(
        date: _formatDate(_celebrationDate),
        language: _liturgicalLanguage,
        liturgicalSeason: _liturgicalSeason,
        contextType: _contextType,
        celebrationType: _celebrationType,
        sectionKey: _sectionKey,
        difficulty: _difficulty.isEmpty ? null : _difficulty,
        author: _authorController.text.trim().isEmpty
            ? null
            : _authorController.text.trim(),
        favoritesOnly: false,
        sortByPopularity: false,
        query: _queryController.text.trim().isEmpty
            ? null
            : _queryController.text.trim(),
      );
      _recommendations = response.items;
      _advice = response.advice;
    } catch (_) {
      _recommendations = [];
      _recommendationError =
          'Les chants compatibles ne peuvent pas être chargés pour le moment.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addSong(SongRecommendationDto song) async {
    final keySignature = await _chooseTonality(song.keySignature);
    if (keySignature == null) return;
    final selectedSheetUrl = await _choosePartition([
      ...song.sheetUrls,
      if (song.sheetUrl.trim().isNotEmpty) song.sheetUrl,
    ]);
    if (selectedSheetUrl == null) return;
    final draft = await _ensureDraft();
    try {
      final program = await widget.authRepository.addMassProgramItem(
        draft.id,
        AddMassProgramItemPayload(
          songId: song.songId,
          sectionKey: _sectionKey,
          sectionLabel: _sectionLabel(_sectionKey),
          keySignature: keySignature,
          selectedSheetUrl: selectedSheetUrl,
          recommendationScore: song.score,
          selectionSource: song.isStronglyRecommended
              ? 'recommended'
              : 'manual',
          reasons: song.reasons,
          replaceExistingSection: false,
        ),
      );
      _applyServerProgram(program);
      _localSyncStatus = 'synced';
      _localSyncError = null;
      await _localDraftStore.clear();
    } catch (e) {
      _appendLocalItem(
        songId: song.songId,
        songTitle: song.title,
        songComposer: song.composer,
        keySignature: keySignature,
        selectedSheetUrl: selectedSheetUrl,
        recommendationScore: song.score,
        selectionSource: song.isStronglyRecommended ? 'recommended' : 'manual',
        reasons: song.reasons,
      );
      _localSyncStatus = 'syncError';
      _localSyncError = 'Ajout conservé localement.';
      await _persistLocalDraft(status: 'syncError', error: e.toString());
    }
    await _validateProgram(showMessage: false);
    if (mounted) setState(() {});
  }

  void _dismissSuggestion(String sectionKey, String songId) {
    setState(() {
      _dismissedSuggestionKeys.add('$sectionKey|$songId');
    });
  }

  Future<void> _removeSelectedSong(MassProgramItemDto item) async {
    setState(() => _busy = true);
    try {
      if (_program.id.startsWith('local-') ||
          item.id.startsWith('local-item-')) {
        _replaceLocalProgramItems(
          _program.items.where((candidate) => candidate.id != item.id).toList(),
        );
        await _persistLocalDraftSilently();
      } else {
        _applyServerProgram(
          await widget.authRepository.removeMassProgramItem(
            _program.id,
            item.id,
          ),
        );
      }
      await _validateProgram(showMessage: false);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Le chant n’a pas pu être retiré. ${error.toString()}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _chooseTonality(String defaultValue) async {
    var selected = defaultValue;
    const values = bomokoKeySignatures;
    if (!values.contains(selected)) selected = '';
    return showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tonalité du programme',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'La tonalité du chant est proposée par défaut. Vous pouvez la modifier pour ce programme.',
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selected,
                  decoration: const InputDecoration(labelText: 'Tonalité'),
                  items: values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.isEmpty ? 'Non renseignée' : value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setSheetState(() => selected = value ?? ''),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, selected),
                  child: const Text('Ajouter ce chant'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<String?> _choosePartition(List<String> values) async {
    final partitions = values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (partitions.isEmpty) return '';
    if (partitions.length == 1) return partitions.first;
    var selected = partitions.first;
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .86,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Choisir la partition',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Touchez une partition pour afficher son aperçu avant de la retenir pour le recueil.',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(partitions.length, (index) {
                      final value = partitions[index];
                      return ChoiceChip(
                        label: Text('Partition ${index + 1}'),
                        avatar: const Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 18,
                        ),
                        selected: selected == value,
                        onSelected: (_) =>
                            setSheetState(() => selected = value),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 330,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: PdfPreview(
                        key: ValueKey(selected),
                        build: (_) async => Uint8List.fromList(
                          await widget.authRepository.downloadMediaFile(
                            selected,
                          ),
                        ),
                        allowPrinting: false,
                        allowSharing: false,
                        canChangeOrientation: false,
                        canChangePageFormat: false,
                        useActions: false,
                        pdfFileName: 'partition.pdf',
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(sheetContext, selected),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Utiliser cette partition'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _duplicateProgram() async {
    _applyServerProgram(
      await widget.authRepository.duplicateMassProgram(_program.id),
    );
    if (mounted) setState(() {});
  }

  Future<void> _archiveProgram() async {
    _applyServerProgram(
      await widget.authRepository.archiveMassProgram(_program.id),
    );
    await _refreshReusableData();
    if (mounted) setState(() {});
  }

  Future<void> _goNext() async {
    if (_step == 3) {
      await _ensureDraft();
      await _validateProgram(showMessage: false);
    }
    if (_step < _steps.length - 1 && mounted) setState(() => _step++);
  }

  void _goBack() {
    if (_step > 0) setState(() => _step--);
  }

  void _updateSection(String value) {
    final sectionKey = _normalizeSectionKey(value);
    setState(() {
      _sectionKey = sectionKey;
      _expandedSectionKey = sectionKey;
      _compatibleQueryController.clear();
    });
    _refreshRecommendations(showLoader: false);
  }

  Future<void> _saveTemplate() async {
    final name = _templateNameController.text.trim().isEmpty
        ? _buildDefaultTemplateName()
        : _templateNameController.text.trim();
    await widget.authRepository.saveProgramTemplate(
      _program.id,
      SaveProgramTemplatePayload(name: name),
    );
    _templateNameController.text = name;
    await _refreshReusableData();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Modèle enregistré.')));
      setState(() {});
    }
  }

  Future<void> _toggleFavorite(String songId) async {
    final isFavorite = !_favoriteSongIds.contains(songId);
    await widget.authRepository.setSongFavorite(songId, isFavorite);
    await _refreshReusableData();
    if (mounted) setState(() {});
  }

  Future<void> _refreshReusableData() async {
    SongListDto? favorites;
    try {
      favorites = await widget.authRepository.getFavoriteSongs();
    } catch (_) {}

    _sections = _fallbackSectionsForRite(_rite);
    _difficultyLevels = [''];
    _difficultyLevels.addAll(
      _fallbackDifficultyLevels.where((item) => item.trim().isNotEmpty),
    );
    if (!_sections.any((item) => item.key == _sectionKey)) {
      _sectionKey = _normalizeSectionKey('Communion');
    }
    if (_difficulty.isNotEmpty && !_difficultyLevels.contains(_difficulty)) {
      _difficulty = '';
    }
    if (favorites != null) {
      _favoriteSongIds
        ..clear()
        ..addAll(favorites.items.map((song) => song.id));
    }
    await _refreshLiturgicalStructure(showLoader: false);
  }

  Future<void> _showSongPreview(SongRecommendationDto song) async {
    unawaited(
      widget.authRepository.markSongViewed(song.songId).catchError((_) {}),
    );

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _AssistantSongPreviewSheet(
        song: song,
        authRepository: widget.authRepository,
      ),
    );
  }

  String _sectionLabel(String key) => _sections
      .firstWhere((item) => item.key == key, orElse: () => MapEntry(key, key))
      .value;

  List<MapEntry<String, String>> _fallbackSectionsForRite(String rite) {
    return List<MapEntry<String, String>>.from(
      _normalizeRite(rite) == 'Zairois'
          ? _fallbackZairoisSections
          : _fallbackSections,
    );
  }

  bool get _canResolveContext =>
      _liturgicalSeason.trim().isNotEmpty &&
      _contextType.trim().isNotEmpty &&
      _celebrationType.trim().isNotEmpty;

  String _normalizeSectionKey(String key) {
    final visibleKeys = _sections.map((item) => item.key).toSet();

    if (visibleKeys.contains(key)) {
      return key;
    }

    if (visibleKeys.contains('Communion')) {
      return 'Communion';
    }

    return _sections.isEmpty ? 'Communion' : _sections.first.key;
  }

  String _contextLabel(String key) {
    final normalizedKey = _normalizeContextType(key);
    return _contexts
        .firstWhere(
          (item) => item.key == normalizedKey,
          orElse: () => MapEntry(normalizedKey, normalizedKey),
        )
        .value;
  }

  String _normalizeRite(String value) {
    final normalized = value.trim();
    if (normalized.toLowerCase().contains('zairo') ||
        normalized.toLowerCase().contains('zaïro')) {
      return 'Zairois';
    }

    return 'Roman';
  }

  String _riteLabel(String key) {
    final normalizedKey = _normalizeRite(key);
    return _rites
        .firstWhere(
          (item) => item.key == normalizedKey,
          orElse: () => MapEntry(normalizedKey, normalizedKey),
        )
        .value;
  }

  // ignore: unused_element
  static String _roleLabel(String role) => switch (role) {
    'Member' => 'Membre',
    'Committee' => 'Comité',
    'Administrator' => 'Administrateur',
    'LiturgicalReferent' => 'Référent liturgique',
    'StudioTechnicalManager' => 'Responsable technique studio',
    'SocialCommission' => 'Commission sociale',
    'Treasurer' => 'Trésorier',
    'LibraryModerator' => 'Modérateur de bibliothèque',
    'ReadOnlyAudit' => 'Lecture seule / audit',
    _ => role,
  };

  String _normalizeContextType(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      return 'Sunday';
    }

    for (final option in _contexts) {
      if (option.key.toLowerCase() == normalized.toLowerCase()) {
        return option.key;
      }

      if (option.value.toLowerCase() == normalized.toLowerCase()) {
        return option.key;
      }
    }

    return normalized;
  }

  String? _safeDropdownValue(String value, Iterable<String> options) {
    final matches = options.where((item) => item == value).length;
    return matches == 1 ? value : null;
  }

  String _normalizeCelebrationType(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      return 'Messe dominicale';
    }

    for (final option in _celebrationTypes) {
      if (option.toLowerCase() == normalized.toLowerCase()) {
        return option;
      }
    }

    final lower = normalized.toLowerCase();
    if (lower.contains('dimanche') || lower.contains('domin')) {
      return 'Messe dominicale';
    }
    if (lower.contains('semaine') || lower.contains('weekday')) {
      return 'Messe en semaine';
    }
    if (lower.contains('solenn')) {
      return 'Solennité';
    }
    if (lower.contains('mari')) {
      return 'Mariage';
    }
    if (lower.contains('fun')) {
      return 'Funérailles';
    }
    if (lower.contains('ordin')) return 'Ordination';
    if (lower.contains('profession')) return 'Profession religieuse';
    if (lower.contains('patron')) return 'Fête patronale';
    if (lower.contains('grâce') || lower.contains('grace')) {
      return 'Messe d’action de grâce';
    }

    return 'Autre célébration';
  }

  Future<void> _validateProgram({bool showMessage = true}) async {
    try {
      _validation = await widget.authRepository.validateMassProgram(
        _program.id,
      );
      _applyServerProgram(
        await widget.authRepository.getMassProgram(_program.id),
      );
      if (mounted && showMessage) {
        final details = <String>[
          ..._validation.errors.map((item) => '• ${item.message}'),
          ..._validation.warnings.map((item) => '• ${item.message}'),
        ];
        await showBomokoMessage(
          context,
          title: _validation.isValid
              ? 'Programme validé'
              : 'Programme à compléter',
          message: _validation.isValid
              ? 'La structure et les choix liturgiques sont cohérents. Le programme peut maintenant être généré.'
              : details.isEmpty
              ? 'Certains éléments doivent encore être vérifiés avant la génération.'
              : details.join('\n'),
          buttonLabel: 'Continuer',
          icon: _validation.isValid
              ? Icons.verified_rounded
              : Icons.rule_folder_outlined,
          success: _validation.isValid,
        );
      }
    } catch (error) {
      _localSyncStatus = 'syncError';
      _localSyncError = 'Validation distante indisponible.';
      await _persistLocalDraftSilently();
      if (mounted) setState(() {});
      if (mounted && showMessage) {
        await showBomokoMessage(
          context,
          title: 'Validation impossible',
          message:
              'Le programme n’a pas pu être validé. Vérifiez votre connexion puis réessayez.',
          buttonLabel: 'Fermer',
          icon: Icons.cloud_off_outlined,
          success: false,
        );
      }
    }
  }

  String _formatDate(DateTime? value) {
    if (value == null) {
      return 'Date non sélectionnée';
    }
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  String _buildDefaultTemplateName() {
    if (_titleController.text.trim().isNotEmpty) {
      return _titleController.text.trim();
    }
    return 'Modèle ${_formatDate(_celebrationDate)}';
  }

  void _hydrateDraftEditors(MassProgramDto program) {
    _titleController.text = program.title;
    _choirController.text = program.choirName;
    _choirLogoController.text = program.choirLogoUrl;
    _locationController.text = program.location;
    _displayDateLabelController.text = program.displayDateLabel;
    _celebrantController.text = program.celebrantName;
    _maestroController.text = program.maestroNames;
    _themeController.text = program.themeName;
    _notesController.text = program.notes;
    _celebrationDate = program.celebrationDateUtc?.toLocal();
    _liturgicalSeason = program.liturgicalSeason;
    _rite = _normalizeRite(program.rite);
    _contextType = _normalizeContextType(
      program.contextType.isEmpty ? _contextType : program.contextType,
    );
    _celebrationType = program.primaryType.trim().isEmpty
        ? _celebrationType
        : _normalizeCelebrationType(program.primaryType);
  }

  MassProgramDto _buildLocalProgramShell({List<MassProgramItemDto>? items}) {
    return MassProgramDto(
      id: _program.id.startsWith('local-') == true
          ? _program.id
          : 'local-${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim().isEmpty
          ? 'Programme local'
          : _titleController.text.trim(),
      choirName: _choirController.text.trim().isEmpty
          ? null
          : _choirController.text.trim(),
      choirLogoUrl: _choirLogoController.text.trim().isEmpty
          ? null
          : _choirLogoController.text.trim(),
      location: _locationController.text.trim().isEmpty
          ? null
          : _locationController.text.trim(),
      displayDateLabel: _displayDateLabelController.text.trim().isEmpty
          ? null
          : _displayDateLabelController.text.trim(),
      celebrantName: _celebrantController.text.trim().isEmpty
          ? null
          : _celebrantController.text.trim(),
      maestroNames: _maestroController.text.trim().isEmpty
          ? null
          : _maestroController.text.trim(),
      themeName: _themeController.text.trim().isEmpty
          ? null
          : _themeController.text.trim(),
      rite: _rite,
      celebrationDateUtc: _celebrationDate,
      liturgicalSeason: _liturgicalSeason,
      contextType: _contextType,
      primaryType: _celebrationType,
      status: 'Draft',
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      createdAtUtc: _program.createdAtUtc,
      updatedAtUtc: DateTime.now(),
      archivedAtUtc: _program.archivedAtUtc,
      generatedPdfUrl: _program.generatedPdfUrl,
      generatedZipUrl: _program.generatedZipUrl,
      items: items ?? _program.items,
    );
  }

  void _replaceLocalProgramItems(List<MassProgramItemDto> items) {
    _program = _buildLocalProgramShell(items: items);
  }

  void _appendLocalItem({
    required String songId,
    required String songTitle,
    String? songComposer,
    String keySignature = '',
    String selectedSheetUrl = '',
    double? recommendationScore,
    String? selectionSource,
    List<String> reasons = const [],
  }) {
    final current = List<MassProgramItemDto>.from(_program.items);
    final nextIndex = current.length + 1;
    current.add(
      MassProgramItemDto(
        id: 'local-item-${DateTime.now().microsecondsSinceEpoch}',
        songId: songId,
        sectionKey: _sectionKey,
        sectionLabel: _sectionLabel(_sectionKey),
        sequence: nextIndex,
        orderIndex: nextIndex,
        songTitle: songTitle,
        songComposer: songComposer ?? '',
        keySignature: keySignature,
        selectedSheetUrl: selectedSheetUrl,
        recommendationScore: recommendationScore ?? 0,
        selectionSource: selectionSource ?? 'manual',
        recommendationReasons: reasons,
      ),
    );

    _replaceLocalProgramItems(current);
  }

  void _applyServerProgram(MassProgramDto program) {
    _program = program;
    _serverSnapshotUpdatedAtUtc = program.updatedAtUtc.toUtc();
  }

  bool _programsDiffer(MassProgramDto remote, AssistantLocalDraft localDraft) {
    if (remote.title.trim() != localDraft.title.trim()) {
      return true;
    }

    if (remote.choirName.trim() != (localDraft.choirName ?? '').trim()) {
      return true;
    }

    if (remote.choirLogoUrl.trim() != localDraft.choirLogoUrl.trim() ||
        remote.location.trim() != localDraft.location.trim() ||
        remote.displayDateLabel.trim() != localDraft.displayDateLabel.trim() ||
        remote.celebrantName.trim() != localDraft.celebrantName.trim() ||
        remote.maestroNames.trim() != localDraft.maestroNames.trim() ||
        remote.themeName.trim() != localDraft.themeName.trim()) {
      return true;
    }

    if (!_sameMoment(
      remote.celebrationDateUtc,
      localDraft.celebrationDateUtc,
    )) {
      return true;
    }

    if (remote.liturgicalSeason != localDraft.liturgicalSeason ||
        remote.contextType != localDraft.contextType ||
        _normalizeRite(remote.rite) != _normalizeRite(localDraft.rite) ||
        remote.primaryType != localDraft.celebrationType ||
        remote.notes.trim() != (localDraft.notes ?? '').trim()) {
      return true;
    }

    final remoteItems = remote.items
        .map(
          (item) =>
              '${item.sectionKey}|${item.songId}|${item.sequence}|${item.orderIndex}',
        )
        .toList();
    final localItems = localDraft.items
        .map(
          (item) =>
              '${item.sectionKey}|${item.songId}|${item.sequence}|${item.orderIndex}',
        )
        .toList();

    if (remoteItems.length != localItems.length) {
      return true;
    }

    for (var index = 0; index < remoteItems.length; index++) {
      if (remoteItems[index] != localItems[index]) {
        return true;
      }
    }

    return false;
  }

  bool _sameMoment(DateTime? left, DateTime? right) {
    if (left == null && right == null) {
      return true;
    }
    if (left == null || right == null) {
      return false;
    }

    return left.toUtc().millisecondsSinceEpoch ==
        right.toUtc().millisecondsSinceEpoch;
  }

  AssistantLocalDraft _toLocalDraft({
    String status = 'localDraft',
    String? error,
  }) {
    final program = _buildLocalProgramShell();
    return AssistantLocalDraft(
      localId: program.id,
      serverProgramId: !_program.id.startsWith('local-') ? _program.id : null,
      title: program.title,
      choirName: program.choirName,
      choirLogoUrl: program.choirLogoUrl,
      location: program.location,
      displayDateLabel: program.displayDateLabel,
      celebrantName: program.celebrantName,
      maestroNames: program.maestroNames,
      themeName: program.themeName,
      rite: program.rite,
      liturgicalSeason: program.liturgicalSeason,
      contextType: program.contextType,
      celebrationType: program.primaryType,
      sectionKey: _sectionKey,
      notes: program.notes,
      celebrationDateUtc: program.celebrationDateUtc,
      serverSnapshotUpdatedAtUtc: _serverSnapshotUpdatedAtUtc,
      step: _step,
      templateName: _templateNameController.text.trim(),
      syncStatus: status,
      syncError: error ?? _localSyncError,
      updatedAtUtc: DateTime.now(),
      items: program.items
          .map(
            (item) => AssistantLocalDraftItem(
              id: item.id,
              songId: item.songId,
              sectionKey: item.sectionKey,
              sectionLabel: item.sectionLabel,
              sequence: item.sequence,
              orderIndex: item.orderIndex,
              songTitle: item.songTitle,
              songComposer: item.songComposer,
              keySignature: item.keySignature,
              selectedSheetUrl: item.selectedSheetUrl,
              recommendationScore: item.recommendationScore,
              selectionSource: item.selectionSource,
              recommendationReasons: item.recommendationReasons,
            ),
          )
          .toList(),
    );
  }

  Future<void> _persistLocalDraft({
    String status = 'localDraft',
    String? error,
  }) async {
    await _localDraftStore.save(_toLocalDraft(status: status, error: error));
  }

  Future<void> _persistLocalDraftSilently() async {
    if (_celebrationDate == null && _titleController.text.trim().isEmpty) {
      return;
    }

    if (_localSyncStatus == 'synced') {
      return;
    }

    await _persistLocalDraft(status: _localSyncStatus, error: _localSyncError);
  }

  Future<void> _restoreLocalDraftIfNeeded() async {
    final localDraft = await _localDraftStore.load();

    if (localDraft == null) {
      return;
    }

    if (localDraft.syncStatus == 'synced') {
      return;
    }

    _titleController.text = localDraft.title;
    _choirController.text = localDraft.choirName ?? '';
    _choirLogoController.text = localDraft.choirLogoUrl;
    _locationController.text = localDraft.location;
    _displayDateLabelController.text = localDraft.displayDateLabel;
    _celebrantController.text = localDraft.celebrantName;
    _maestroController.text = localDraft.maestroNames;
    _themeController.text = localDraft.themeName;
    _notesController.text = localDraft.notes ?? '';
    _templateNameController.text = localDraft.templateName;
    _celebrationDate = localDraft.celebrationDateUtc?.toLocal();
    _liturgicalSeason = localDraft.liturgicalSeason;
    _rite = _normalizeRite(localDraft.rite);
    _contextType = _normalizeContextType(localDraft.contextType);
    _celebrationType = localDraft.celebrationType.trim().isEmpty
        ? _celebrationType
        : _normalizeCelebrationType(localDraft.celebrationType);
    _sectionKey = _normalizeSectionKey(localDraft.sectionKey);
    _step = localDraft.step.clamp(0, _steps.length - 1).toInt();
    _localSyncStatus = localDraft.syncStatus;
    _localSyncError =
        localDraft.syncError ?? 'Brouillon du téléphone restauré.';
    _serverSnapshotUpdatedAtUtc = localDraft.serverSnapshotUpdatedAtUtc
        ?.toUtc();
    _program = MassProgramDto(
      id: localDraft.serverProgramId ?? localDraft.localId,
      title: localDraft.title,
      choirName: localDraft.choirName,
      choirLogoUrl: localDraft.choirLogoUrl,
      location: localDraft.location,
      displayDateLabel: localDraft.displayDateLabel,
      celebrantName: localDraft.celebrantName,
      maestroNames: localDraft.maestroNames,
      themeName: localDraft.themeName,
      rite: _rite,
      celebrationDateUtc: localDraft.celebrationDateUtc,
      liturgicalSeason: localDraft.liturgicalSeason,
      contextType: localDraft.contextType,
      primaryType: localDraft.celebrationType,
      status: 'Draft',
      notes: localDraft.notes,
      createdAtUtc: localDraft.updatedAtUtc,
      updatedAtUtc: localDraft.updatedAtUtc,
      archivedAtUtc: null,
      generatedPdfUrl: null,
      generatedZipUrl: null,
      items: localDraft.items
          .map(
            (item) => MassProgramItemDto(
              id: item.id,
              songId: item.songId,
              sectionKey: item.sectionKey,
              sectionLabel: item.sectionLabel,
              sequence: item.sequence,
              orderIndex: item.orderIndex,
              songTitle: item.songTitle,
              songComposer: item.songComposer ?? '',
              keySignature: item.keySignature,
              selectedSheetUrl: item.selectedSheetUrl,
              recommendationScore: item.recommendationScore ?? 0,
              selectionSource: item.selectionSource ?? 'manual',
              recommendationReasons: item.recommendationReasons,
            ),
          )
          .toList(),
    );
  }

  Future<void> _syncLocalDraft({bool forceLocal = false}) async {
    final localDraft = await _localDraftStore.load();
    if (localDraft == null) {
      return;
    }

    setState(() => _busy = true);
    try {
      if (!forceLocal &&
          localDraft.serverProgramId != null &&
          localDraft.serverSnapshotUpdatedAtUtc != null) {
        final remote = await widget.authRepository.getMassProgram(
          localDraft.serverProgramId!,
        );
        if (remote.updatedAtUtc.toUtc().isAfter(
              localDraft.serverSnapshotUpdatedAtUtc!.toUtc(),
            ) &&
            _programsDiffer(remote, localDraft)) {
          _localSyncStatus = 'conflict';
          _localSyncError =
              'Une version en ligne plus récente a été détectée. Choisissez la version à conserver.';
          await _persistLocalDraft(status: 'conflict', error: _localSyncError);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Conflit détecté entre le brouillon du téléphone et la version en ligne.',
                ),
              ),
            );
          }
          return;
        }
      }

      final payload = MassProgramPayload(
        title: localDraft.title.trim().isEmpty
            ? 'Programme de la messe'
            : localDraft.title.trim(),
        choirName: localDraft.choirName ?? '',
        choirLogoUrl: localDraft.choirLogoUrl,
        location: localDraft.location,
        displayDateLabel: localDraft.displayDateLabel,
        celebrantName: localDraft.celebrantName,
        themeName: localDraft.themeName,
        rite: localDraft.rite,
        maestroNames: localDraft.maestroNames,
        celebrationDateUtc: localDraft.celebrationDateUtc ?? DateTime.now(),
        liturgicalSeason: localDraft.liturgicalSeason,
        contextType: localDraft.contextType,
        primaryType: localDraft.celebrationType,
        notes: localDraft.notes ?? '',
      );

      var program = localDraft.serverProgramId == null
          ? await widget.authRepository.createMassProgram(payload)
          : await widget.authRepository.updateMassProgram(
              localDraft.serverProgramId!,
              payload,
            );

      for (final item in program.items) {
        program = await widget.authRepository.removeMassProgramItem(
          program.id,
          item.id,
        );
      }

      for (final item in localDraft.items) {
        program = await widget.authRepository.addMassProgramItem(
          program.id,
          AddMassProgramItemPayload(
            songId: item.songId,
            sectionKey: item.sectionKey,
            sectionLabel: item.sectionLabel,
            keySignature: item.keySignature,
            selectedSheetUrl: item.selectedSheetUrl,
            recommendationScore: item.recommendationScore ?? 0,
            selectionSource: item.selectionSource ?? 'local',
            reasons: item.recommendationReasons,
          ),
        );
      }

      _applyServerProgram(
        await widget.authRepository.getMassProgram(program.id),
      );
      _localSyncStatus = 'synced';
      _localSyncError = null;
      await _localDraftStore.clear();
      await _refreshReusableData();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Brouillon synchronisé.')));
      }
    } catch (e) {
      _localSyncStatus = 'syncError';
      _localSyncError = 'Synchronisation échouée.';
      await _persistLocalDraft(status: 'syncError', error: e.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Synchronisation impossible pour le moment.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forceSyncLocalDraft() async {
    await _syncLocalDraft(forceLocal: true);
  }

  Future<void> _acceptServerVersion() async {
    final localDraft = await _localDraftStore.load();
    if (localDraft?.serverProgramId == null) {
      return;
    }

    setState(() => _busy = true);
    try {
      final remote = await widget.authRepository.getMassProgram(
        localDraft!.serverProgramId!,
      );
      _applyServerProgram(remote);
      _hydrateDraftEditors(remote);
      _templateNameController.text = _buildDefaultTemplateName();
      _localSyncStatus = 'synced';
      _localSyncError = null;
      await _localDraftStore.clear();
      await _refreshLiturgicalStructure(showLoader: false);
      await _refreshRecommendations(showLoader: false);
      await _validateProgram(showMessage: false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Version en ligne chargée.')),
        );
      }
    } catch (e) {
      _localSyncStatus = 'syncError';
      _localSyncError = 'Impossible de charger la version en ligne.';
      await _persistLocalDraft(status: 'syncError', error: e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<_DocumentMesse> get _documents {
    final depot = widget.authRepository;
    return [
      _DocumentMesse(
        BmkIcone.programme,
        'Programme en Word',
        'Pour le modifier avant impression',
        'Programme',
        'docx',
        depot.downloadMassProgramWord,
      ),
      _DocumentMesse(
        BmkIcone.livre,
        'Carnet de chants',
        'Les paroles sur deux colonnes, avec les lectures',
        'Carnet de chants',
        'pdf',
        depot.downloadMassProgramSongbook,
      ),
      _DocumentMesse(
        BmkIcone.dossier,
        'Textes des chants',
        'Les paroles en Word',
        'Textes des chants',
        'docx',
        depot.downloadMassProgramLyricsWord,
      ),
      _DocumentMesse(
        BmkIcone.partition,
        'Recueil des partitions',
        'Toutes les partitions en un PDF',
        'Recueil de partitions',
        'pdf',
        depot.downloadMassProgramPartitions,
      ),
      _DocumentMesse(
        BmkIcone.telecharger,
        'Dossier complet',
        'Tous les documents dans un ZIP',
        'Dossier de messe',
        'zip',
        depot.downloadMassProgramZip,
      ),
    ];
  }

  /// Identifiant du programme en ligne, après envoi du brouillon si besoin.
  Future<String> _programmeEnLigne() async {
    await _ensureDraft();
    if (_program.id.startsWith('local-')) {
      throw Exception(
        'Connectez-vous à Internet pour envoyer ce programme, puis réessayez.',
      );
    }
    return _program.id;
  }

  Future<void> _avecAttente(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (erreur) {
      if (mounted) annoncer(context, messageErreur(erreur));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _lireProgramme() => _avecAttente(() async {
    final id = await _programmeEnLigne();
    if (!mounted) return;
    unawaited(
      ouvrirDocument(
        context,
        titre: _program.title,
        source: () => widget.authRepository.downloadMassProgramPdf(id),
        nom: _nomDocument('Programme', 'pdf'),
      ),
    );
  });

  Future<void> _exporter(_DocumentMesse document) => _avecAttente(() async {
    final id = await _programmeEnLigne();
    if (!mounted) return;
    await enregistrer(
      context,
      () => document.source(id),
      _nomDocument(document.type, document.extension),
    );
  });

  Future<void> _partagerLien(Future<void> Function(String lien) envoi) =>
      _avecAttente(() async {
        final lien = await lienProgramme(await _programmeEnLigne());
        if (mounted) await envoi(lien);
      });

  /// « Type - Titre court - Chorale - AAAA-MM-JJ.ext », à la date de la messe.
  String _nomDocument(String type, String extension) => nomDeFichier(
    type,
    _program.title.replaceFirst(
      RegExp(r'^Programme de la messe\s*[:—-]?\s*'),
      '',
    ),
    _choirController.text.trim().isEmpty
        ? _program.choirName
        : _choirController.text,
    extension,
    date: _celebrationDate,
  );

  Future<void> _finalizeAndGenerate() async {
    setState(() {
      _busy = true;
      _generationState = 'generating';
      _error = null;
    });
    try {
      final id = await _programmeEnLigne();
      _validation = await widget.authRepository.validateMassProgram(
        _program.id,
      );
      if (!_validation.isValid) {
        throw Exception(
          'Le programme contient encore des parties obligatoires manquantes ou incohérentes.',
        );
      }

      if (!mounted) return;
      await enregistrer(
        context,
        () => widget.authRepository.downloadMassProgramZip(id),
        _nomDocument('Dossier de messe', 'zip'),
      );
      _applyServerProgram(
        await widget.authRepository.getMassProgram(_program.id),
      );
      if (mounted) setState(() => _generationState = 'success');
    } catch (error) {
      if (mounted) {
        setState(() {
          _generationState = 'error';
          _error = messageErreur(error);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

/// Document que l'assistant sait produire pour une messe.
class _DocumentMesse {
  const _DocumentMesse(
    this.icone,
    this.titre,
    this.detail,
    this.type,
    this.extension,
    this.source,
  );

  final BmkIcone icone;
  final String titre;
  final String detail;
  final String type;
  final String extension;
  final Future<List<int>> Function(String id) source;
}

class _LiturgicalDayPanel extends StatelessWidget {
  const _LiturgicalDayPanel({required this.day, required this.contextLabel});
  final LiturgicalCalendarDayDto day;
  final String contextLabel;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: BomokoTokens.neutral200.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Contexte du jour',
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
              color: BomokoTokens.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 10),
          Text(day.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            day.celebrationType,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              color: BomokoTokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StepBadge(label: day.liturgicalSeason, active: true),
              if (day.liturgicalColor.isNotEmpty)
                _StepBadge(label: day.liturgicalColor, active: false),
              _StepBadge(label: contextLabel, active: false),
            ],
          ),
          if (day.firstReadingReference.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '1re lecture : ${day.firstReadingReference}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (day.psalmReference.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Psaume : ${day.psalmReference}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (day.secondReadingReference.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '2e lecture : ${day.secondReadingReference}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (day.gospelReference.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Évangile : ${day.gospelReference}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (day.readingsSummary.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              day.readingsSummary,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}

class _LiturgicalStructurePanel extends StatelessWidget {
  const _LiturgicalStructurePanel({required this.structure});

  final LiturgicalStructureDto structure;

  @override
  Widget build(BuildContext context) {
    final sections = structure.sections
        .where((item) => !item.isHidden)
        .toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: BomokoTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: BomokoTokens.neutral200.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Structure de la messe',
            style: Theme.of(
              context,
            ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: sections
                .map(
                  (section) => _StepBadge(
                    label: section.isRequired
                        ? '${section.sectionLabel} · obligatoire'
                        : section.isDiscouraged
                        ? '${section.sectionLabel} · à éviter'
                        : section.sectionLabel,
                    active: section.isRequired,
                  ),
                )
                .toList(),
          ),
          if (structure.advice.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...structure.advice
                .take(3)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${item.message}',
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(
                        color: BomokoTokens.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _AssistantSongPreviewSheet extends StatefulWidget {
  const _AssistantSongPreviewSheet({
    required this.song,
    required this.authRepository,
  });

  final SongRecommendationDto song;
  final AuthRepository authRepository;

  @override
  State<_AssistantSongPreviewSheet> createState() =>
      _AssistantSongPreviewSheetState();
}

class _AssistantSongPreviewSheetState
    extends State<_AssistantSongPreviewSheet> {
  late final AudioPlayer _player = AudioPlayer();
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _playing = false;

  String get _sheetUrl => widget.song.sheetUrls.isNotEmpty
      ? widget.song.sheetUrls.first
      : widget.song.sheetUrl;

  @override
  void initState() {
    super.initState();
    _player.onDurationChanged.listen((value) {
      if (mounted) setState(() => _duration = value);
    });
    _player.onPositionChanged.listen((value) {
      if (mounted) setState(() => _position = value);
    });
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playing = state == PlayerState.playing);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggleAudio() async {
    if (widget.song.audioUrl.trim().isEmpty) return;
    if (_playing) {
      await _player.pause();
    } else if (_position > Duration.zero && _position < _duration) {
      await _player.resume();
    } else {
      await _player.play(
        UrlSource(widget.authRepository.toAbsoluteUrl(widget.song.audioUrl)),
      );
    }
  }

  String _time(Duration value) {
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${value.inMinutes}:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: BomokoTokens.indigo800,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.song.title,
                  style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    widget.song.composer,
                    widget.song.songType,
                  ].where((value) => value.trim().isNotEmpty).join(' · '),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.84)),
                ),
                if (widget.song.audioUrl.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: BomokoTokens.indigo800,
                        ),
                        onPressed: _toggleAudio,
                        icon: Icon(
                          _playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Slider(
                          value: _duration.inMilliseconds == 0
                              ? 0
                              : (_position.inMilliseconds /
                                        _duration.inMilliseconds)
                                    .clamp(0.0, 1.0),
                          onChanged: _duration.inMilliseconds == 0
                              ? null
                              : (value) => _player.seek(
                                  Duration(
                                    milliseconds:
                                        (_duration.inMilliseconds * value)
                                            .round(),
                                  ),
                                ),
                        ),
                      ),
                      Text(
                        '${_time(_position)} / ${_time(_duration)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (_sheetUrl.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Partition',
              style: Theme.of(
                context,
              ).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 360,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: PdfPreview(
                  build: (_) async => Uint8List.fromList(
                    await widget.authRepository.downloadMediaFile(_sheetUrl),
                  ),
                  canChangeOrientation: false,
                  canChangePageFormat: false,
                  allowPrinting: false,
                  allowSharing: false,
                  pdfFileName: '${widget.song.title}.pdf',
                ),
              ),
            ),
          ],
          if (widget.song.lyricsText.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Paroles',
              style: Theme.of(
                context,
              ).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: BomokoTokens.surfaceStrong,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(parolesLisibles(widget.song.lyricsText)),
            ),
          ],
        ],
      ),
    );
  }
}

class _SongGroupHeading extends StatelessWidget {
  const _SongGroupHeading({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BomokoTokens.indigo50,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: BomokoTokens.indigo800,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SongCard extends StatelessWidget {
  const _SongCard({
    required this.song,
    required this.isFavorite,
    required this.onPreview,
    required this.onToggleFavorite,
    required this.onAdd,
    this.onDismiss,
  });
  final SongRecommendationDto song;
  final bool isFavorite;
  final VoidCallback? onPreview;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onAdd;
  final VoidCallback? onDismiss;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: BomokoTokens.neutral200.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                      song.composer,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton.filledTonal(
                    tooltip: isFavorite
                        ? 'Retirer des favoris'
                        : 'Ajouter aux favoris',
                    onPressed: onToggleFavorite,
                    icon: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: BomokoTokens.indigo800,
                    ),
                  ),
                  if (onDismiss != null)
                    IconButton(
                      tooltip: 'Masquer cette proposition',
                      onPressed: onDismiss,
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StepBadge(label: song.liturgicalSeason, active: false),
              _StepBadge(label: song.songType, active: false),
              if (song.difficultyLevel.trim().isNotEmpty)
                _StepBadge(label: song.difficultyLevel, active: false),
            ],
          ),
          if (song.reasons.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...song.reasons
                .take(1)
                .map(
                  (reason) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsets.only(top: 6, right: 8),
                          decoration: const BoxDecoration(
                            color: BomokoTokens.gold500,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            reason,
                            style: Theme.of(context).textTheme.bodySmall!
                                .copyWith(
                                  color: BomokoTokens.textSecondary,
                                  height: 1.4,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPreview,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Aperçu'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Choisir'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelectedProgramSongCard extends StatelessWidget {
  const _SelectedProgramSongCard({required this.item, this.onRemove});

  final MassProgramItemDto item;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: BomokoTokens.indigo50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: BomokoTokens.indigo800.withValues(alpha: .16),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: BomokoTokens.indigo800,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.music_note_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.songTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    item.songComposer,
                    item.keySignature,
                    if (item.selectedSheetUrl.trim().isNotEmpty)
                      'Partition retenue',
                  ].where((value) => value.trim().isNotEmpty).join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Retirer ce chant',
            onPressed: onRemove,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: BomokoTokens.stateError,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.title,
    required this.subtitle,
    required this.choir,
    required this.dateLabel,
    required this.season,
    required this.items,
  });

  final String title;
  final String subtitle;
  final String choir;
  final String dateLabel;
  final String season;
  final List<MassProgramItemDto> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: BomokoTokens.indigo800,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge!.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StepBadge(label: choir, active: true),
              _StepBadge(label: dateLabel, active: false),
              _StepBadge(label: season, active: false),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${item.sectionLabel} : ${item.songTitle}',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium!.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConflictBanner extends StatelessWidget {
  const _ConflictBanner({
    required this.message,
    this.onUseServer,
    this.onKeepLocal,
  });

  final String message;
  final VoidCallback? onUseServer;
  final VoidCallback? onKeepLocal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BomokoTokens.surfaceStrong,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BomokoTokens.gold500.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Conflit de synchronisation',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(message, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onUseServer,
                icon: const Icon(Icons.cloud_download_outlined),
                label: const Text('Prendre la version en ligne'),
              ),
              FilledButton.icon(
                onPressed: onKeepLocal,
                icon: const Icon(Icons.sync_rounded),
                label: const Text('Garder mon brouillon'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WizardNav extends StatelessWidget {
  const _WizardNav({
    required this.canGoBack,
    required this.canGoNext,
    this.onBack,
    this.onNext,
  });
  final bool canGoBack;
  final bool canGoNext;
  final VoidCallback? onBack;
  final VoidCallback? onNext;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TextButton(
          onPressed: canGoBack ? onBack : null,
          child: const Text('Retour'),
        ),
        FilledButton(
          onPressed: canGoNext ? onNext : null,
          child: const Text('Suivant'),
        ),
      ],
    );
  }
}

class _AssistantJourneyCard extends StatelessWidget {
  const _AssistantJourneyCard({
    required this.labels,
    required this.currentStep,
    required this.syncLabel,
    required this.error,
    required this.onStepSelected,
  });

  final List<String> labels;
  final int currentStep;
  final String syncLabel;
  final String? error;
  final ValueChanged<int>? onStepSelected;

  @override
  Widget build(BuildContext context) {
    final progress = labels.length <= 1
        ? 1.0
        : (currentStep / (labels.length - 1)).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BomokoTokens.borderSoft),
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
                child: const Icon(Icons.route_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Votre parcours',
                      style: Theme.of(context).textTheme.titleLarge!.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Étape ${currentStep + 1} sur ${labels.length}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: BomokoTokens.gold100,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  syncLabel,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall!.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: BomokoTokens.indigo100,
              valueColor: const AlwaysStoppedAnimation(BomokoTokens.gold500),
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(labels.length, (index) {
                final active = index == currentStep;
                final done = index < currentStep;
                return Padding(
                  padding: EdgeInsets.only(
                    right: index == labels.length - 1 ? 0 : 8,
                  ),
                  child: _VisibleSiActif(
                    actif: active,
                    child: Material(
                      color: active
                          ? BomokoTokens.indigo800
                          : done
                          ? BomokoTokens.indigo50
                          : BomokoTokens.surfaceStrong,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: onStepSelected == null
                            ? null
                            : () => onStepSelected!(index),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 11,
                                backgroundColor: active
                                    ? Colors.white
                                    : done
                                    ? BomokoTokens.stateSuccess
                                    : BomokoTokens.neutral200,
                                child: done
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      )
                                    : Text(
                                        '${index + 1}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: active
                                              ? BomokoTokens.indigo800
                                              : BomokoTokens.textPrimary,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                labels[index],
                                style: TextStyle(
                                  color: active
                                      ? Colors.white
                                      : BomokoTokens.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          if (error != null && error!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error!,
              style: const TextStyle(color: BomokoTokens.stateError),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.label, required this.active});
  final String label;
  final bool active;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? BomokoTokens.indigo800 : BomokoTokens.surfaceStrong,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium!.copyWith(
            color: active ? Colors.white : BomokoTokens.indigo800,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _CardBlock extends StatelessWidget {
  const _CardBlock({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: BomokoTokens.neutral200.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall!.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _LiturgicalSectionChevron extends StatelessWidget {
  const _LiturgicalSectionChevron({required this.expanded});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: BomokoTokens.indigo800,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        expanded
            ? Icons.keyboard_arrow_up_rounded
            : Icons.keyboard_arrow_down_rounded,
        color: Colors.white,
        size: 23,
      ),
    );
  }
}

/// Fait défiler la barre des étapes jusqu'à l'étape en cours.
class _VisibleSiActif extends StatefulWidget {
  const _VisibleSiActif({required this.actif, required this.child});

  final bool actif;
  final Widget child;

  @override
  State<_VisibleSiActif> createState() => _VisibleSiActifState();
}

class _VisibleSiActifState extends State<_VisibleSiActif> {
  @override
  void initState() {
    super.initState();
    _montrer();
  }

  @override
  void didUpdateWidget(covariant _VisibleSiActif ancien) {
    super.didUpdateWidget(ancien);
    if (!ancien.actif) _montrer();
  }

  void _montrer() {
    if (!widget.actif) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final boite = mounted ? context.findRenderObject() : null;
      if (boite == null) return;
      Scrollable.of(context).position.ensureVisible(
        boite,
        alignment: .5,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
