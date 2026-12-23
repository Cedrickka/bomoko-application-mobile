import 'dart:convert';

import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/bomoko_text_encoding.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({
    super.key,
    required this.authRepository,
    required this.profile,
  });

  final AuthRepository authRepository;
  final ProfileDto profile;

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  static const JsonEncoder _encoder = JsonEncoder.withIndent('  ');

  AdminSettingsExportDto _settings = AdminSettingsExportDto(
    exportedAtUtc: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    version: '1.0',
    settings: const [],
    librarySeasons: const [],
    librarySongTypes: const [],
    libraryLevels: const [],
    socialAidCategories: const [],
  );
  AdminSettingsImportPreviewDto? _preview;
  ImportAdminSettingsPayload? _pendingImport;
  List<AdminSettingsImportHistoryDto> _history = const [];
  bool _loading = true;
  bool _busy = false;
  bool _replaceMissingSettings = false;
  String? _error;
  bool get _canManage =>
      widget.profile.roles.any((role) => role == 'Administrator');

  @override
  void initState() {
    super.initState();
    _load();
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
                          'Accès réservé à l’administration ou au comité.',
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
                          ...[
                            _buildTaxonomyCard(
                              context,
                              title: 'Temps liturgiques',
                              values: _settings.librarySeasons,
                            ),
                            const SizedBox(height: 12),
                            _buildTaxonomyCard(
                              context,
                              title: 'Types de chants',
                              values: _settings.librarySongTypes,
                            ),
                            const SizedBox(height: 12),
                            _buildTaxonomyCard(
                              context,
                              title: 'Niveaux',
                              values: _settings.libraryLevels,
                            ),
                            const SizedBox(height: 12),
                            _buildTaxonomyCard(
                              context,
                              title: 'Catégories aide sociale',
                              values: _settings.socialAidCategories,
                            ),
                            const SizedBox(height: 12),
                          ],
                          _buildImportExportCard(context),
                          ...[
                            const SizedBox(height: 12),
                            _buildPreviewCard(context),
                          ],
                          const SizedBox(height: 12),
                          _buildHistoryCard(context),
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
    titre: 'Réglages',
    intro:
        'Les listes utilisées par la bibliothèque, l’assistant liturgique et '
        'l’aide sociale.',
  );

  Widget _buildTaxonomyCard(
    BuildContext context, {
    required String title,
    required List<String> values,
  }) {
    final icon = title.contains('Temps')
        ? Icons.church_outlined
        : title.contains('chants')
        ? Icons.music_note_outlined
        : title.contains('Niveaux')
        ? Icons.signal_cellular_alt_rounded
        : Icons.volunteer_activism_outlined;
    return Container(
      decoration: BoxDecoration(
        color: BomokoTokens.surface,
        borderRadius: BomokoTokens.borderRadius24,
        border: Border.all(
          color: BomokoTokens.neutral200.withValues(alpha: 0.65),
        ),
      ),
      child: ExpansionTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: BomokoTokens.indigo50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: BomokoTokens.indigo800),
        ),
        title: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(accorder('${values.length} valeur(s) configurée(s)')),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          const Divider(height: 1),
          const SizedBox(height: 14),
          if (values.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Aucune valeur configurée pour le moment.'),
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: values
                    .map(
                      (value) => Chip(
                        avatar: const Icon(Icons.check_rounded, size: 16),
                        label: Text(value),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImportExportCard(BuildContext context) {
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
          Text(
            'Export / import',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Avant tout import, un aperçu montre les différences.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          SwitchListTile.adaptive(
            value: _replaceMissingSettings,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Supprimer aussi les réglages absents du fichier',
            ),
            subtitle: const Text(
              'Un aperçu est affiché avant la confirmation.',
            ),
            activeThumbColor: BomokoTokens.stateWarning,
            activeTrackColor: BomokoTokens.stateWarning.withValues(alpha: 0.35),
            onChanged: _busy
                ? null
                : (value) {
                    setState(() {
                      _replaceMissingSettings = value;
                      final current = _pendingImport;
                      if (current == null) {
                        return;
                      }
                      _pendingImport = ImportAdminSettingsPayload(
                        version: current.version,
                        replaceMissingSettings: value,
                        settings: current.settings,
                      );
                    });
                  },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : _copyExportJson,
                icon: const Icon(Icons.copy_all_rounded),
                label: const Text('Copier export'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _pickImportFile,
                icon: const Icon(Icons.file_open_rounded),
                label: const Text('Choisir JSON'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Actualiser'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard(BuildContext context) {
    final preview = _preview;
    if (preview == null) {
      return const SizedBox.shrink();
    }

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
          Text(
            'Aperçu avant import',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildInfoChip('Import ${preview.importVersion}'),
              _buildInfoChip('Ajouts ${preview.addedCount}'),
              _buildInfoChip('Modifiés ${preview.updatedCount}'),
              _buildInfoChip('Inchangés ${preview.unchangedCount}'),
              _buildInfoChip('Absents ${preview.missingFromImportCount}'),
              if (preview.replaceMissingSettings)
                _buildInfoChip('Suppressions ${preview.removedCount}'),
            ],
          ),
          if (preview.warnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final warning in preview.warnings)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  warning,
                  style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                    color: BomokoTokens.stateWarning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 12),
          for (final diff in preview.diffs.take(10))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: BomokoTokens.surfaceStrong,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: BomokoTokens.neutral200.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      diff.key,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatChangeType(diff.changeType),
                      style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                        color: BomokoTokens.indigo800,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Actuel : ${_shortValue(diff.currentJsonValue)}'),
                    const SizedBox(height: 2),
                    Text('Import : ${_shortValue(diff.incomingJsonValue)}'),
                  ],
                ),
              ),
            ),
          if (preview.diffs.length > 10)
            Text(
              '10 différences affichées sur ${preview.diffs.length}.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: !preview.isVersionSupported || _busy
                    ? null
                    : _confirmImport,
                icon: const Icon(Icons.file_download_done_rounded),
                label: const Text('Importer'),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () {
                        setState(() {
                          _preview = null;
                          _pendingImport = null;
                        });
                      },
                child: const Text('Annuler'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context) {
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
          Text(
            'Historique des imports',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Retrouvez les imports précédents et leurs effets.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          if (_history.isEmpty)
            Text(
              'Aucun import historisé pour le moment.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            ..._history
                .take(8)
                .map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: BomokoTokens.surfaceStrong,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: entry.replaceMissingSettings
                              ? BomokoTokens.stateWarning.withValues(
                                  alpha: 0.35,
                                )
                              : BomokoTokens.neutral200.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_formatDateTime(entry.importedAtUtc)} · v${entry.importVersion}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Ajouts ${entry.addedCount} · Modifiés ${entry.updatedCount} · Inchangés ${entry.unchangedCount} · Total ${entry.totalImportedSettings}',
                          ),
                          if (entry.removedCount > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Suppressions ${entry.removedCount}',
                                style: Theme.of(context).textTheme.bodyMedium!
                                    .copyWith(
                                      color: BomokoTokens.stateWarning,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            'Par ${entry.importedByDisplayName} · ${entry.replaceMissingSettings ? 'Mode destructif' : 'Mode fusion'}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.white.withValues(alpha: 0.14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final settings = await widget.authRepository.getAdminSettingsExport();
      if (!mounted) {
        return;
      }

      setState(() {
        _settings = settings;
        _history = const [];
      });

      try {
        final history = await widget.authRepository
            .getAdminSettingsImportHistory();
        if (!mounted) return;
        setState(() => _history = history);
      } catch (_) {
        // L'historique est secondaire; les réglages restent administrables.
      }
    } catch (e) {
      _error =
          'Les paramètres fonctionnels ne peuvent pas être chargés pour le moment.';
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _copyExportJson() async {
    final payload = {
      'exportedAtUtc': _settings.exportedAtUtc.toUtc().toIso8601String(),
      'version': _settings.version,
      'settings': _settings.settings
          .map(
            (item) => {
              'key': item.key,
              'jsonValue': item.jsonValue,
              'updatedAtUtc': item.updatedAtUtc.toUtc().toIso8601String(),
              'updatedByUserId': item.updatedByUserId,
            },
          )
          .toList(),
      'librarySeasons': _settings.librarySeasons,
      'librarySongTypes': _settings.librarySongTypes,
      'libraryLevels': _settings.libraryLevels,
      'socialAidCategories': _settings.socialAidCategories,
    };

    await Clipboard.setData(ClipboardData(text: _encoder.convert(payload)));
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Export JSON copié dans le presse-papiers.'),
      ),
    );
  }

  Future<void> _pickImportFile() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );

      if (result == null || result.files.single.bytes == null) {
        return;
      }

      final raw = utf8.decode(result.files.single.bytes!);
      final parsed = BomokoTextEncoding.decodeJson(raw) as Map<String, dynamic>;
      final export = AdminSettingsExportDto.fromJson(parsed);
      final payload = ImportAdminSettingsPayload(
        version: export.version,
        replaceMissingSettings: _replaceMissingSettings,
        settings: export.settings
            .map(
              (item) => AdminSettingEntryImportDto(
                key: item.key,
                jsonValue: item.jsonValue,
              ),
            )
            .toList(),
      );

      final preview = await widget.authRepository.previewAdminSettingsImport(
        payload,
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _pendingImport = payload;
        _preview = preview;
      });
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

  Future<void> _confirmImport() async {
    final payload = _pendingImport;
    if (payload == null) {
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await widget.authRepository.importAdminSettings(payload);
      await _load();

      if (!mounted) {
        return;
      }

      setState(() {
        _preview = null;
        _pendingImport = null;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Import terminé.')));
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

  String _formatDateTime(DateTime value) {
    final local = value.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$minute';
  }

  String _shortValue(String value) {
    if (value.trim().isEmpty) {
      return '-';
    }

    final normalized = value.replaceAll('\n', ' ');
    return normalized.length <= 96
        ? normalized
        : '${normalized.substring(0, 93)}...';
  }

  String _formatChangeType(String changeType) {
    switch (changeType) {
      case 'added':
        return 'Ajout';
      case 'updated':
        return 'Modifie';
      case 'missing-from-import':
        return 'Absent du fichier';
      default:
        return 'Inchange';
    }
  }
}
