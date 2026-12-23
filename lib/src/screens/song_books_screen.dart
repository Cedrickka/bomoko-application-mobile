import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_confirm_dialog.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class SongBooksScreen extends StatefulWidget {
  const SongBooksScreen({
    super.key,
    required this.authRepository,
    required this.profile,
  });

  final AuthRepository authRepository;
  final ProfileDto profile;

  @override
  State<SongBooksScreen> createState() => _SongBooksScreenState();
}

class _SongBooksScreenState extends State<SongBooksScreen> {
  var _books = <SongBookSummaryDto>[];
  var _loading = true;
  var _importing = false;
  var _progress = 0;
  var _stage = '';
  String? _error;

  bool get _isAdministrator => widget.profile.roles.contains('Administrator');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final books = await widget.authRepository.getSongBooks();
      if (!mounted) return;
      setState(() {
        _books = books;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startImport() async {
    final draft = await showDialog<_BookUploadDraft>(
      context: context,
      builder: (_) => const _SongBookUploadDialog(),
    );
    if (draft == null || !mounted) return;
    setState(() {
      _importing = true;
      _progress = 0;
      _stage = 'Préparation du téléversement';
      _error = null;
    });
    try {
      final detail = await widget.authRepository.uploadSongBook(
        title: draft.title,
        edition: draft.edition,
        publisher: draft.publisher,
        description: draft.description,
        rightsNote: draft.rightsNote,
        fileName: draft.file.name,
        filePath: draft.file.path ?? '',
        bytes: draft.file.bytes,
        onProgress: (percent, stage) {
          if (!mounted) return;
          setState(() {
            _progress = percent;
            _stage = stage;
          });
        },
      );
      await _load();
      if (!mounted) return;
      await showBomokoMessage(
        context,
        title: 'Livre analysé',
        message: accorder(
          '${detail.entries.length} texte(s) ont été détectés. Vérifiez les correspondances avant de valider les paroles.',
        ),
        buttonLabel: 'Vérifier',
      );
      if (mounted) await _openBook(detail.book);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _message(error));
      await showBomokoMessage(
        context,
        title: 'Import impossible',
        message: _message(error),
        buttonLabel: 'Corriger',
        icon: Icons.error_outline_rounded,
        success: false,
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _openBook(SongBookSummaryDto book) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _SongBookDetailScreen(
          authRepository: widget.authRepository,
          profile: widget.profile,
          bookId: book.id,
        ),
      ),
    );
    await _load();
  }

  Future<void> _deleteBook(SongBookSummaryDto book) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Supprimer ce livre ?',
      message:
          'Le fichier « ${book.title} » et tous ses textes extraits seront supprimés.',
      confirmLabel: 'Supprimer',
      destructive: true,
      icon: Icons.menu_book_outlined,
    );
    if (!confirmed) return;
    try {
      await widget.authRepository.deleteSongBook(book.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      await showBomokoMessage(
        context,
        title: 'Suppression impossible',
        message: _message(error),
        success: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BmkAppBar(),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 110),
          children: [
            BmkEntete(
              surtitre: 'Paroles',
              titre: 'Livres de chants',
              intro:
                  'Consultez les livres ajoutés par l’administration et '
                  'vérifiez les paroles avant de les utiliser dans vos carnets.',
              actions: [
                if (_isAdministrator)
                  FilledButton(
                    onPressed: _importing ? null : _startImport,
                    child: const Text('Ajouter un livre'),
                  ),
              ],
            ),
            if (_importing) ...[
              const SizedBox(height: 16),
              _ImportProgressCard(percent: _progress, stage: _stage),
            ],
            if (_error != null) ...[
              const SizedBox(height: 14),
              _ErrorCard(message: _error!),
            ],
            const SizedBox(height: 20),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_books.isEmpty)
              const BmkVide(
                icone: BmkIcone.livre,
                titre: 'Aucun livre pour le moment',
                texte:
                    'Les livres ajoutés par l’administration apparaîtront ici.',
              )
            else
              ..._books.map(
                (book) => Padding(
                  padding: const EdgeInsets.only(bottom: 13),
                  child: _SongBookCard(
                    book: book,
                    isAdministrator: _isAdministrator,
                    onOpen: () => _openBook(book),
                    onDelete: () => _deleteBook(book),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SongBookCard extends StatelessWidget {
  const _SongBookCard({
    required this.book,
    required this.isAdministrator,
    required this.onOpen,
    required this.onDelete,
  });

  final SongBookSummaryDto book;
  final bool isAdministrator;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final processing = book.progressPercent < 100;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BomokoTokens.borderSoft),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 58,
                decoration: BoxDecoration(
                  color: BomokoTokens.indigo800,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.menu_book, color: Colors.white),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: BomokoTokens.indigo900,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        book.publisher,
                        book.edition,
                      ].where((value) => value.isNotEmpty).join(' · '),
                      style: const TextStyle(color: BomokoTokens.textSecondary),
                    ),
                  ],
                ),
              ),
              _StatusPill(label: statutLisible(book.status)),
            ],
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _MetaPill(label: accorder('${book.entryCount} texte(s)')),
              _MetaPill(
                label: accorder('${book.validatedEntryCount} validé(s)'),
              ),
              if (book.extractionMethod.isNotEmpty)
                _MetaPill(label: book.extractionMethod),
            ],
          ),
          if (processing) ...[
            const SizedBox(height: 13),
            _ImportProgressCard(
              percent: book.progressPercent,
              stage: book.progressStage,
              compact: true,
            ),
          ],
          if (book.importError.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              book.importError,
              style: const TextStyle(color: BomokoTokens.stateError),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.fact_check_outlined),
                  label: Text(processing ? 'Voir la progression' : 'Ouvrir'),
                ),
              ),
              if (isAdministrator) ...[
                const SizedBox(width: 9),
                IconButton.outlined(
                  tooltip: 'Supprimer',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SongBookDetailScreen extends StatefulWidget {
  const _SongBookDetailScreen({
    required this.authRepository,
    required this.profile,
    required this.bookId,
  });

  final AuthRepository authRepository;
  final ProfileDto profile;
  final String bookId;

  @override
  State<_SongBookDetailScreen> createState() => _SongBookDetailScreenState();
}

class _SongBookDetailScreenState extends State<_SongBookDetailScreen> {
  SongBookDetailDto? _detail;
  String? _error;

  bool get _canReview => widget.profile.roles.any(
    (role) => role == 'Administrator' || role == 'LibraryModerator',
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final detail = await widget.authRepository.getSongBook(widget.bookId);
      if (mounted) setState(() => _detail = detail);
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    return Scaffold(
      appBar: const BmkAppBar(),
      body: detail == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(20),
                      child: _ErrorCard(message: _error!),
                    ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 100),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: BomokoTokens.indigo50,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Contrôle humain obligatoire',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: BomokoTokens.indigo900,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Comparer la page originale, corriger le texte puis associer le bon chant. La validation remplace les paroles du chant utilisées dans le carnet.',
                        style: TextStyle(height: 1.45),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => launchUrl(
                          Uri.parse(
                            widget.authRepository.toAbsoluteUrl(
                              detail.book.fileUrl,
                            ),
                          ),
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: const Text('Voir le livre original'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (detail.book.progressPercent < 100)
                  _ImportProgressCard(
                    percent: detail.book.progressPercent,
                    stage: detail.book.progressStage,
                  )
                else if (detail.entries.isEmpty)
                  const _EmptyCard(
                    label:
                        'Aucun texte exploitable n’a été détecté dans ce livre.',
                  )
                else
                  ...detail.entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: _SongBookEntryEditor(
                        key: ValueKey('${entry.id}-${entry.status}'),
                        entry: entry,
                        canReview: _canReview,
                        sourceUrl: widget.authRepository.toAbsoluteUrl(
                          detail.book.fileUrl,
                        ),
                        repository: widget.authRepository,
                        onChanged: _load,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SongBookEntryEditor extends StatefulWidget {
  const _SongBookEntryEditor({
    super.key,
    required this.entry,
    required this.canReview,
    required this.sourceUrl,
    required this.repository,
    required this.onChanged,
  });

  final SongBookEntryDto entry;
  final bool canReview;
  final String sourceUrl;
  final AuthRepository repository;
  final Future<void> Function() onChanged;

  @override
  State<_SongBookEntryEditor> createState() => _SongBookEntryEditorState();
}

class _SongBookEntryEditorState extends State<_SongBookEntryEditor> {
  late final TextEditingController _title;
  late final TextEditingController _composer;
  late final TextEditingController _firstLine;
  late final TextEditingController _language;
  late final TextEditingController _lyrics;
  late final TextEditingController _structured;
  late String _songId;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.entry.extractedTitle);
    _composer = TextEditingController(text: widget.entry.composer);
    _firstLine = TextEditingController(text: widget.entry.firstLine);
    _language = TextEditingController(text: widget.entry.language);
    _lyrics = TextEditingController(text: widget.entry.lyricsText);
    _structured = TextEditingController(
      text: widget.entry.structuredLyricsText,
    );
    _songId = widget.entry.matchedSongId;
  }

  SongBookEntryDto get _value => SongBookEntryDto(
    id: widget.entry.id,
    extractedTitle: _title.text.trim(),
    composer: _composer.text.trim(),
    firstLine: _firstLine.text.trim(),
    language: _language.text.trim(),
    lyricsText: _lyrics.text.trim(),
    structuredLyricsText: _structured.text.trim(),
    startPage: widget.entry.startPage,
    endPage: widget.entry.endPage,
    status: widget.entry.status,
    matchedSongId: _songId,
    candidates: widget.entry.candidates,
  );

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      await showBomokoMessage(context, title: success, message: success);
      await widget.onChanged();
    } catch (error) {
      if (!mounted) return;
      await showBomokoMessage(
        context,
        title: 'Action impossible',
        message: _message(error),
        success: false,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: BomokoTokens.borderSoft),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Text(
          _title.text.isEmpty ? 'Texte extrait' : _title.text,
          style: const TextStyle(
            color: BomokoTokens.indigo900,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          'Page ${widget.entry.startPage} · ${statutLisible(widget.entry.status)}',
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => launchUrl(
                Uri.parse('${widget.sourceUrl}#page=${widget.entry.startPage}'),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Comparer avec la page originale'),
            ),
          ),
          const SizedBox(height: 10),
          _field(_title, 'Titre extrait'),
          _field(_composer, 'Compositeur'),
          _field(_firstLine, 'Première ligne'),
          _field(_language, 'Langue'),
          _field(_lyrics, 'Texte extrait', lines: 7),
          _field(_structured, 'Paroles structurées', lines: 9),
          if (widget.entry.candidates.isNotEmpty) ...[
            const SizedBox(height: 4),
            DropdownButtonFormField<String>(
              initialValue:
                  widget.entry.candidates.any(
                    (candidate) => candidate.songId == _songId,
                  )
                  ? _songId
                  : null,
              decoration: const InputDecoration(
                labelText: 'Chant correspondant',
              ),
              items: widget.entry.candidates
                  .map(
                    (candidate) => DropdownMenuItem(
                      value: candidate.songId,
                      child: Text(
                        '${candidate.title} · ${(candidate.score * 100).round()} %',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: widget.canReview
                  ? (value) => setState(() => _songId = value ?? '')
                  : null,
            ),
          ],
          if (widget.canReview) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () async => widget.repository.updateSongBookEntry(
                            _value,
                            matchedSongId: _songId,
                          ),
                          'Corrections enregistrées',
                        ),
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Enregistrer'),
                ),
                FilledButton.icon(
                  onPressed: _busy || _songId.isEmpty
                      ? null
                      : () => _run(
                          () async => widget.repository.validateSongBookEntry(
                            _value,
                            _songId,
                          ),
                          'Paroles validées',
                        ),
                  icon: const Icon(Icons.verified_outlined),
                  label: const Text('Valider'),
                ),
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => widget.repository.rejectSongBookEntry(
                            widget.entry.id,
                          ),
                          'Texte rejeté',
                        ),
                  icon: const Icon(Icons.block_outlined),
                  label: const Text('Rejeter'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: controller,
      enabled: widget.canReview,
      minLines: lines,
      maxLines: lines,
      decoration: InputDecoration(labelText: label),
    ),
  );
}

class _SongBookUploadDialog extends StatefulWidget {
  const _SongBookUploadDialog();

  @override
  State<_SongBookUploadDialog> createState() => _SongBookUploadDialogState();
}

class _SongBookUploadDialogState extends State<_SongBookUploadDialog> {
  final _key = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _edition = TextEditingController();
  final _publisher = TextEditingController();
  final _description = TextEditingController();
  final _rights = TextEditingController();
  PlatformFile? _file;
  var _confirmed = false;

  Future<void> _pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'docx',
        'txt',
        'png',
        'jpg',
        'jpeg',
        'webp',
        'tif',
        'tiff',
        'zip',
      ],
      withData: false,
    );
    if (result != null && mounted) setState(() => _file = result.files.single);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: BomokoTokens.indigo800,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ajouter un livre de chants',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'PDF et Word sont lus directement. L’OCR est utilisé uniquement pour les pages scannées.',
                        style: TextStyle(color: Color(0xFFDCDAF0), height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _requiredField(_title, 'Titre du livre'),
                TextField(
                  controller: _edition,
                  decoration: const InputDecoration(labelText: 'Édition'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _publisher,
                  decoration: const InputDecoration(labelText: 'Éditeur'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _description,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _pick,
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text(_file?.name ?? 'Choisir le livre'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _rights,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Note sur les droits',
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _confirmed,
                  onChanged: (value) =>
                      setState(() => _confirmed = value ?? false),
                  title: const Text(
                    'Je confirme que Bomoko possède l’autorisation d’exploiter ces textes.',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Annuler'),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          if (!_key.currentState!.validate()) return;
                          if (_file == null || !_confirmed) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Choisissez le livre et confirmez les droits.',
                                ),
                              ),
                            );
                            return;
                          }
                          Navigator.pop(
                            context,
                            _BookUploadDraft(
                              title: _title.text.trim(),
                              edition: _edition.text.trim(),
                              publisher: _publisher.text.trim(),
                              description: _description.text.trim(),
                              rightsNote: _rights.text.trim(),
                              file: _file!,
                            ),
                          );
                        },
                        child: const Text('Importer'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _requiredField(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        validator: (value) => value == null || value.trim().isEmpty
            ? 'Ce champ est obligatoire.'
            : null,
      );
}

class _BookUploadDraft {
  const _BookUploadDraft({
    required this.title,
    required this.edition,
    required this.publisher,
    required this.description,
    required this.rightsNote,
    required this.file,
  });

  final String title;
  final String edition;
  final String publisher;
  final String description;
  final String rightsNote;
  final PlatformFile file;
}

class _ImportProgressCard extends StatelessWidget {
  const _ImportProgressCard({
    required this.percent,
    required this.stage,
    this.compact = false,
  });

  final int percent;
  final String stage;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(compact ? 12 : 16),
    decoration: BoxDecoration(
      color: compact ? BomokoTokens.indigo50 : Colors.white,
      border: Border.all(color: BomokoTokens.borderSoft),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(stage, maxLines: 2)),
            const SizedBox(width: 10),
            Text(
              '$percent %',
              style: const TextStyle(
                color: BomokoTokens.indigo800,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        LinearProgressIndicator(
          value: percent.clamp(0, 100) / 100,
          minHeight: 8,
          borderRadius: BorderRadius.circular(999),
        ),
      ],
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: BomokoTokens.indigo50,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: BomokoTokens.indigo800,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFFEFF3FF),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(label, style: const TextStyle(fontSize: 11)),
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1EF),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      message,
      style: const TextStyle(color: BomokoTokens.stateError, height: 1.4),
    ),
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    this.label = 'Aucun livre de chants n’a encore été ajouté.',
  });
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: BomokoTokens.borderSoft),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(label, textAlign: TextAlign.center),
  );
}

String _message(Object error) =>
    error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
