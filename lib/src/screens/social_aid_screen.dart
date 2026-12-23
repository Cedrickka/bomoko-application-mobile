import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

SocialAidRequestDto _emptySocialAidRequest() => SocialAidRequestDto(
  id: '',
  category: '',
  subject: 'Aucun dossier sélectionné',
  description: 'Sélectionnez une demande pour afficher le détail.',
  status: '',
  createdByUserId: '',
  requesterDisplayName: '',
  submittedAtUtc: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  createdAtUtc: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  canManage: false,
  canUploadAttachments: false,
  canChangeStatus: false,
  attachments: const [],
  auditEntries: const [],
);

class SocialAidScreen extends StatefulWidget {
  const SocialAidScreen({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<SocialAidScreen> createState() => _SocialAidScreenState();
}

class _SocialAidScreenState extends State<SocialAidScreen> {
  static const List<String> _fallbackCategories = [
    'Maladie',
    'Décès d’un membre actif',
    'Décès d’un proche d’un membre',
    'Mariage d’un membre actif',
    'Urgence sociale',
    'Difficulté familiale',
    'Visite fraternelle',
    'Autre cas social',
  ];

  static const List<String> _urgencies = ['Normale', 'Importante', 'Urgente'];

  static const List<String> _statuses = [
    'Draft',
    'Submitted',
    'Analyzing',
    'InformationRequested',
    'SocialOfficerOpinion',
    'SocialCommissionOpinion',
    'PendingExecutiveDecision',
    'Approved',
    'Rejected',
    'ExceptionalContributionOpen',
    'CollectionInProgress',
    'AidRemitted',
    'Closed',
    'Archived',
  ];

  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _eventLocationController = TextEditingController();
  final _supportingSummaryController = TextEditingController();
  final _committeeNoteController = TextEditingController();

  bool _loading = true;
  bool _busy = false;
  String? _error;
  bool _canManage = false;
  List<String> _categories = List<String>.from(_fallbackCategories);
  String _category = _fallbackCategories.first;
  String _urgency = _urgencies.first;
  String _currency = 'CDF';
  DateTime? _eventDate;
  String? _subjectError;
  String? _descriptionError;
  String? _statusFilter;
  String _statusDraft = _statuses.first;
  List<SocialAidRequestListItemDto> _requests = [];
  SocialAidRequestDto _selected = _emptySocialAidRequest();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    _eventLocationController.dispose();
    _supportingSummaryController.dispose();
    _committeeNoteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BmkAppBar(),
      body: Container(
        color: Colors.white,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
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
                    const SizedBox(height: 14),
                    if (_canManage) ...[_buildCommissionOverview(context)],
                    const SizedBox(height: 14),
                    _buildCreateCard(context),
                    const SizedBox(height: 14),
                    _buildRequestsCard(context),
                    const SizedBox(height: 14),
                    _buildDetailCard(context),
                    if (_canManage && _selected.canChangeStatus) ...[
                      const SizedBox(height: 14),
                      _buildCommitteeCard(context),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHero(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const BmkEntete(
        surtitre: 'Aide sociale',
        titre: 'Demander une aide',
        intro:
            'Votre demande est traitée avec discrétion et fraternité, de '
            'l’étude du dossier à la remise de l’aide.',
      ),
      if ((_error ?? '').isNotEmpty) ...[
        const SizedBox(height: 16),
        BmkVide.erreur(reessayer: _load),
      ],
    ],
  );

  Widget _buildCommissionOverview(BuildContext context) {
    final etats = _statuses.where((etat) => _countByStatus(etat) > 0).toList();
    return _PanelCard(
      title: 'Dossiers de la commission',
      subtitle: etats.isEmpty ? 'Aucun dossier à suivre pour le moment.' : null,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final etat in etats)
            _MetaChip(label: '${_statusLabel(etat)} : ${_countByStatus(etat)}'),
        ],
      ),
    );
  }

  Widget _buildCreateCard(BuildContext context) {
    return _PanelCard(
      title: 'Nouvelle demande',
      subtitle:
          'Décrivez la situation. Vous pourrez ajouter les justificatifs juste après.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _categories
                .map(
                  (item) => ChoiceChip(
                    label: Text(categorieLisible(item)),
                    selected: _category == item,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _category = item),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _subjectController,
            onChanged: (_) {
              if (_subjectError != null) setState(() => _subjectError = null);
            },
            decoration: InputDecoration(
              labelText: 'Objet',
              prefixIcon: Icon(Icons.subject_rounded),
              errorText: _subjectError,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 390;
              final amount = TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Montant demandé (facultatif)',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
              );
              final currency = DropdownButtonFormField<String>(
                initialValue: _currency,
                decoration: const InputDecoration(labelText: 'Devise'),
                items: const ['CDF', 'USD']
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _currency = value ?? 'CDF'),
              );
              if (compact) {
                return Column(
                  children: [amount, const SizedBox(height: 12), currency],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 3, child: amount),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: currency),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _urgency,
            decoration: const InputDecoration(
              labelText: 'Niveau d’urgence',
              prefixIcon: Icon(Icons.priority_high_rounded),
            ),
            items: _urgencies
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: _busy
                ? null
                : (value) =>
                      setState(() => _urgency = value ?? _urgencies.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            minLines: 5,
            maxLines: 7,
            onChanged: (_) {
              if (_descriptionError != null) {
                setState(() => _descriptionError = null);
              }
            },
            decoration: InputDecoration(
              labelText: 'Description confidentielle',
              alignLabelWithHint: true,
              prefixIcon: Icon(Icons.lock_person_outlined),
              errorText: _descriptionError,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _busy ? null : _selectEventDate,
            icon: const Icon(Icons.event_outlined),
            label: Text(
              _eventDate == null
                  ? 'Date de l’événement (facultative)'
                  : 'Événement : ${_formatDate(_eventDate!)}',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _eventLocationController,
            decoration: const InputDecoration(
              labelText: 'Lieu concerné (facultatif)',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _supportingSummaryController,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Justificatifs ou informations disponibles',
              alignLabelWithHint: true,
              prefixIcon: Icon(Icons.description_outlined),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: BomokoTokens.surfaceStrong,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.privacy_tip_outlined,
                  color: BomokoTokens.indigo800,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Votre dossier est suivi avec discrétion. Chaque action de la commission est notée dans l’historique.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : _createRequest,
                icon: const Icon(Icons.send_rounded),
                label: const Text('Soumettre la demande'),
              ),
              OutlinedButton(
                onPressed: _busy ? null : _resetForm,
                child: const Text('Vider'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRequestsCard(BuildContext context) {
    return _PanelCard(
      title: 'Demandes',
      subtitle: _canManage
          ? 'Vue commission avec filtre rapide par statut.'
          : 'Vos demandes les plus récentes.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_canManage) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('Tous'),
                  selected: _statusFilter == null,
                  onSelected: _busy
                      ? null
                      : (_) async {
                          setState(() => _statusFilter = null);
                          await _reloadRequests(selectFirst: true);
                        },
                ),
                ..._statuses.map(
                  (status) => FilterChip(
                    label: Text(_statusLabel(status)),
                    selected: _statusFilter == status,
                    onSelected: _busy
                        ? null
                        : (_) async {
                            setState(() => _statusFilter = status);
                            await _reloadRequests(selectFirst: true);
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          if (_requests.isEmpty)
            Text(
              'Aucune demande pour le moment.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            ..._requests.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: _busy ? null : () => _selectRequest(item.id),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _selected.id == item.id
                          ? BomokoTokens.neutral050
                          : BomokoTokens.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _selected.id == item.id
                            ? BomokoTokens.indigo800.withValues(alpha: 0.5)
                            : BomokoTokens.neutral200.withValues(alpha: 0.65),
                        width: _selected.id == item.id ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.subject,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${categorieLisible(item.category)} · ${item.requesterDisplayName}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            _StatusChip(status: item.status),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _MetaChip(
                              label: accorder(
                                '${item.attachmentsCount} pièce(s)',
                              ),
                            ),
                            _MetaChip(
                              label: _formatAmount(item.requestedAmount),
                            ),
                            _MetaChip(
                              label:
                                  'Mise à jour ${_formatDateTime(item.updatedAtUtc.toLocal())}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailCard(BuildContext context) {
    final request = _selected;
    return _PanelCard(
      title: request.subject,
      subtitle: request.requesterDisplayName,
      trailing: _StatusChip(status: request.status),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: BomokoTokens.surfaceStrong,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              request.description,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetaChip(label: request.category),
              _MetaChip(label: 'Urgence : ${request.urgency}'),
              _MetaChip(
                label:
                    'Soumise le ${_formatDateTime(request.submittedAtUtc.toLocal())}',
              ),
              _MetaChip(
                label:
                    '${_formatAmount(request.requestedAmount)} ${request.currency}',
              ),
              if (request.eventDateUtc != null)
                _MetaChip(
                  label:
                      'Événement : ${_formatDate(request.eventDateUtc!.toLocal())}',
                ),
              if (request.eventLocation.trim().isNotEmpty)
                _MetaChip(label: request.eventLocation),
              if (request.reviewedAtUtc != null)
                _MetaChip(
                  label:
                      'Étudiée le ${_formatDateTime(request.reviewedAtUtc!.toLocal())}',
                ),
            ],
          ),
          if (request.supportingDocumentSummary.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            _InfoStrip(
              icon: Icons.description_outlined,
              text:
                  'Informations fournies : ${request.supportingDocumentSummary}',
            ),
          ],
          if (request.approvedAmount != null ||
              request.collectedAmount != null ||
              request.remittedAmount != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (request.approvedAmount != null)
                  _MetaChip(
                    label:
                        'Aide approuvée : ${_formatAmount(request.approvedAmount)} ${request.currency}',
                  ),
                if (request.collectedAmount != null)
                  _MetaChip(
                    label:
                        'Collecté : ${_formatAmount(request.collectedAmount)} ${request.currency}',
                  ),
                if (request.remittedAmount != null)
                  _MetaChip(
                    label:
                        'Remis : ${_formatAmount(request.remittedAmount)} ${request.currency}',
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          const _TimelineTile(
            title: 'Soumission',
            subtitle: 'Le dossier a été enregistré et transmis.',
            done: true,
          ),
          const SizedBox(height: 8),
          _TimelineTile(
            title: 'Analyse',
            subtitle:
                'La commission étudie le dossier et note ses observations.',
            done: request.reviewedAtUtc != null,
          ),
          const SizedBox(height: 8),
          _TimelineTile(
            title: 'décision',
            subtitle: _nextStepText(request),
            done:
                request.status == 'Approved' ||
                request.status == 'Rejected' ||
                request.status == 'Closed',
          ),
          if ((request.committeeNote ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: BomokoTokens.neutral050,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: BomokoTokens.neutral200.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.sticky_note_2_outlined,
                    color: BomokoTokens.indigo800,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Note de la commission : ${request.committeeNote}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_canManage &&
              request.exceptionalContributionPeriodId == null &&
              (request.status == 'Approved' ||
                  request.status == 'PendingExecutiveDecision')) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _busy ? null : _openExceptionalContribution,
              icon: const Icon(Icons.volunteer_activism_outlined),
              label: const Text('Ouvrir une cotisation exceptionnelle'),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                'Justificatifs',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              if (request.canUploadAttachments)
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pickAttachment,
                  icon: const Icon(Icons.attach_file_rounded),
                  label: const Text('Ajouter'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (request.attachments.isEmpty)
            Text(
              'Aucun justificatif ajouté.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            ...request.attachments.map(
              (attachment) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: BomokoTokens.surfaceStrong,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: BomokoTokens.neutral200.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: BomokoTokens.indigo800.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.description_outlined,
                          color: BomokoTokens.indigo800,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              attachment.fileName,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${attachment.uploadedByDisplayName} · ${_formatDateTime(attachment.createdAtUtc.toLocal())}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _openUrl(
                          widget.authRepository.toAbsoluteUrl(
                            attachment.fileUrl,
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          Text('Historique', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          if (request.auditEntries.isEmpty)
            Text(
              'Aucune action enregistrée.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            ...request.auditEntries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _TimelineTile(
                  title: entry.action,
                  subtitle:
                      '${entry.actorDisplayName} · ${_formatDateTime(entry.createdAtUtc.toLocal())}${(entry.note ?? '').trim().isEmpty ? '' : '\n${entry.note}'}',
                  done: true,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCommitteeCard(BuildContext context) {
    return _PanelCard(
      title: 'Traitement par la commission',
      subtitle: 'Mettre à jour le statut du dossier et justifier la décision.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _nextStatusesFor(_selected.status)
                .map(
                  (status) => ChoiceChip(
                    label: Text(_statusLabel(status)),
                    selected: _statusDraft == status,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _statusDraft = status),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _committeeNoteController,
            minLines: 4,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Note de la commission',
              alignLabelWithHint: true,
              prefixIcon: Icon(Icons.edit_note_rounded),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _busy ? null : _updateStatus,
            icon: const Icon(Icons.verified_outlined),
            label: const Text('Enregistrer le traitement'),
          ),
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
      final profile = await widget.authRepository.getProfile();
      final taxonomies = await widget.authRepository.getTaxonomies();
      final categories = taxonomies.socialAidCategories.isEmpty
          ? _fallbackCategories
          : taxonomies.socialAidCategories;
      _canManage = profile.roles.any(
        (role) =>
            role == 'Administrator' ||
            role == 'SocialCommission' ||
            role == 'Committee',
      );
      _categories = List<String>.from(categories);
      if (!_categories.contains(_category)) {
        _category = _categories.first;
      }
      await _reloadRequests(selectFirst: true);
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _reloadRequests({bool selectFirst = false}) async {
    final response = await widget.authRepository.getSocialAidRequests(
      status: _statusFilter,
      mineOnly: !_canManage,
    );

    _requests = response.items;

    SocialAidRequestListItemDto? match;
    for (final item in _requests) {
      if (item.id == _selected.id) {
        match = item;
        break;
      }
    }
    if (match != null) {
      await _selectRequest(match.id, notify: false);
    } else if (selectFirst && _requests.isNotEmpty) {
      await _selectRequest(_requests.first.id, notify: false);
    } else if (_requests.isEmpty) {
      _selected = _emptySocialAidRequest();
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _selectRequest(String id, {bool notify = true}) async {
    final request = await widget.authRepository.getSocialAidRequest(id);
    _selected = request;
    _statusDraft = request.status;
    _committeeNoteController.text = request.committeeNote ?? '';

    if (mounted) {
      setState(() {});
      if (notify) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dossier ouvert : ${request.subject}')),
        );
      }
    }
  }

  Future<void> _createRequest() async {
    final subject = _subjectController.text.trim();
    final description = _descriptionController.text.trim();
    setState(() {
      _subjectError = subject.isEmpty
          ? 'L’objet de la demande est obligatoire.'
          : null;
      _descriptionError = description.isEmpty
          ? 'Décrivez brièvement la situation pour transmettre la demande.'
          : null;
    });
    if (subject.isEmpty || description.isEmpty) {
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final amount = num.tryParse(
        _amountController.text.trim().replaceAll(',', '.'),
      );
      final created = await widget.authRepository.createSocialAidRequest(
        CreateSocialAidRequestPayload(
          category: _category,
          subject: subject,
          description: description,
          requestedAmount: amount,
          currency: _currency,
          urgency: _urgency,
          eventDateUtc: _eventDate,
          eventLocation: _eventLocationController.text.trim(),
          supportingDocumentSummary: _supportingSummaryController.text.trim(),
        ),
      );

      _resetForm();
      await _reloadRequests();
      _selected = created;
      _statusDraft = created.status;
      _committeeNoteController.text = created.committeeNote ?? '';

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Demande sociale soumise.')),
        );
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _updateStatus() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final updated = await widget.authRepository.updateSocialAidStatus(
        _selected.id,
        UpdateSocialAidStatusPayload(
          status: _statusDraft,
          committeeNote: _committeeNoteController.text.trim().isEmpty
              ? null
              : _committeeNoteController.text.trim(),
        ),
      );

      _selected = updated;
      await _reloadRequests();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Traitement enregistré.')));
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _pickAttachment() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      withData: true,
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
    );

    final file = result == null || result.files.isEmpty
        ? null
        : result.files.single;
    if (file == null) {
      _toast('Aucun fichier sélectionné.');
      return;
    }
    final bytes = file.bytes;
    if (bytes == null) {
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final updated = await widget.authRepository.uploadSocialAidAttachment(
        _selected.id,
        bytes: bytes,
        fileName: file.name,
      );

      _selected = updated;
      await _reloadRequests();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Justificatif ajouté.')));
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openUrl(String value) async {
    final uri = Uri.parse(value);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _resetForm() {
    setState(() {
      _category = _categories.first;
      _urgency = _urgencies.first;
      _currency = 'CDF';
      _eventDate = null;
      _subjectError = null;
      _descriptionError = null;
      _subjectController.clear();
      _descriptionController.clear();
      _amountController.clear();
      _eventLocationController.clear();
      _supportingSummaryController.clear();
    });
  }

  Future<void> _openExceptionalContribution() async {
    final amount = TextEditingController();
    final note = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ouvrir une collecte sociale'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Cette collecte reste liée au dossier « ${_selected.subject} » et sera suivie dans les cotisations.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Montant minimum par membre',
                  helperText:
                      'Décès : 5 USD recommandé · Mariage : 2 USD recommandé.',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: note,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Note de décision',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ouvrir la collecte'),
          ),
        ],
      ),
    );
    if (submitted != true) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await widget.authRepository.openExceptionalContribution(
        _selected.id,
        OpenExceptionalContributionPayload(
          minimumContributionPerMember: num.tryParse(
            amount.text.trim().replaceAll(',', '.'),
          ),
          currency: _selected.currency,
          startsOn: DateTime.now(),
          endsOn: DateTime.now().add(const Duration(days: 30)),
          note: note.text.trim(),
        ),
      );
      _selected = updated;
      await _reloadRequests();
      _toast('La cotisation exceptionnelle est ouverte.');
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<String> _nextStatusesFor(String current) {
    return switch (current) {
      'Draft' => const ['Submitted'],
      'Submitted' => const ['Analyzing'],
      'Analyzing' => const [
        'InformationRequested',
        'SocialOfficerOpinion',
        'SocialCommissionOpinion',
        'PendingExecutiveDecision',
        'Approved',
        'Rejected',
      ],
      'InformationRequested' => const ['Analyzing'],
      'SocialOfficerOpinion' => const [
        'SocialCommissionOpinion',
        'PendingExecutiveDecision',
      ],
      'SocialCommissionOpinion' => const ['PendingExecutiveDecision'],
      'PendingExecutiveDecision' => const [
        'Approved',
        'Rejected',
        'ExceptionalContributionOpen',
      ],
      'Approved' => const ['ExceptionalContributionOpen', 'AidRemitted'],
      'ExceptionalContributionOpen' => const ['CollectionInProgress'],
      'CollectionInProgress' => const ['AidRemitted'],
      'AidRemitted' => const ['Closed'],
      'Closed' => const ['Archived'],
      _ => const [],
    };
  }

  Future<void> _selectEventDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _eventDate ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
      helpText: 'Date de l’événement social',
    );
    if (selected != null && mounted) {
      setState(() => _eventDate = selected);
    }
  }

  void _toast(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  int _countByStatus(String status) =>
      _requests.where((item) => item.status == status).length;

  String _statusLabel(String status) {
    switch (status) {
      case 'Submitted':
        return 'Soumise';
      case 'Draft':
        return 'Brouillon';
      case 'Analyzing':
        return 'En analyse';
      case 'InformationRequested':
        return 'Informations complémentaires demandées';
      case 'SocialOfficerOpinion':
        return 'Avis du Chargé du Social';
      case 'SocialCommissionOpinion':
        return 'Avis de la Commission sociale';
      case 'PendingExecutiveDecision':
        return 'En attente de décision du Comité';
      case 'Approved':
        return 'Approuvée';
      case 'Rejected':
        return 'Refusée';
      case 'ExceptionalContributionOpen':
        return 'Cotisation exceptionnelle ouverte';
      case 'CollectionInProgress':
        return 'Collecte en cours';
      case 'AidRemitted':
        return 'Aide remise';
      case 'Closed':
        return 'Clôturée';
      case 'Archived':
        return 'Archivée';
      default:
        return status;
    }
  }

  String _nextStepText(SocialAidRequestDto request) {
    switch (request.status) {
      case 'Submitted':
        return 'La commission peut commencer l’étude et demander des pièces en plus si besoin.';
      case 'Analyzing':
        return 'Instruction en cours. Ajoutez un justificatif si la commission le demande.';
      case 'Approved':
        return 'Le dossier a été approuvé. Il reste à remettre l’aide, puis à clôturer le suivi.';
      case 'InformationRequested':
        return 'La commission attend une précision ou un justificatif complémentaire.';
      case 'PendingExecutiveDecision':
        return 'Le Comité Exécutif doit rendre une décision tracée.';
      case 'ExceptionalContributionOpen':
      case 'CollectionInProgress':
        return 'Une collecte exceptionnelle est ouverte ; les contributions restent traçables.';
      case 'AidRemitted':
        return 'L’aide a été remise. Le dossier peut être clôturé après justification.';
      case 'Rejected':
        return 'La décision de refus est notée. Le dossier peut ensuite être clôturé.';
      case 'Closed':
        return 'Le dossier est clôturé. L’historique reste conservé.';
      default:
        return 'Suivez les prochaines mises à jour.';
    }
  }

  String _formatAmount(num? amount) {
    if (amount == null) {
      return 'Montant non renseigné';
    }
    return amount == amount.roundToDouble()
        ? amount.toInt().toString()
        : amount.toString();
  }

  String _formatDateTime(DateTime value) {
    return '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year} ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: BomokoTokens.neutral200.withValues(alpha: 0.52),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge!.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.02,
                      ),
                    ),
                    if ((subtitle ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle ?? '',
                        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                          color: BomokoTokens.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              trailing ?? const SizedBox.shrink(),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final Color background = switch (status) {
      'Submitted' => BomokoTokens.indigo800,
      'Analyzing' => BomokoTokens.stateWarning,
      'InformationRequested' => BomokoTokens.stateWarning,
      'SocialOfficerOpinion' => BomokoTokens.indigo800,
      'SocialCommissionOpinion' => BomokoTokens.indigo800,
      'PendingExecutiveDecision' => BomokoTokens.stateWarning,
      'ExceptionalContributionOpen' => BomokoTokens.stateWarning,
      'CollectionInProgress' => BomokoTokens.stateWarning,
      'Approved' => BomokoTokens.stateSuccess,
      'AidRemitted' => BomokoTokens.stateSuccess,
      'Rejected' => BomokoTokens.stateError,
      _ => BomokoTokens.textSecondary,
    };

    final String label = switch (status) {
      'Submitted' => 'Soumise',
      'Analyzing' => 'En analyse',
      'InformationRequested' => 'Informations demandées',
      'SocialOfficerOpinion' => 'Avis social',
      'SocialCommissionOpinion' => 'Avis commission',
      'PendingExecutiveDecision' => 'Décision attendue',
      'Approved' => 'Approuvée',
      'Rejected' => 'Refusée',
      'ExceptionalContributionOpen' => 'Collecte ouverte',
      'CollectionInProgress' => 'Collecte en cours',
      'AidRemitted' => 'Aide remise',
      'Closed' => 'Clôturée',
      _ => status,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: background.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge!.copyWith(
          color: background,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: BomokoTokens.neutral050,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}

class _InfoStrip extends StatelessWidget {
  const _InfoStrip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BomokoTokens.neutral050,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: BomokoTokens.indigo800, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile({
    required this.title,
    required this.subtitle,
    required this.done,
  });

  final String title;
  final String subtitle;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: done ? BomokoTokens.surfaceStrong : BomokoTokens.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: done
              ? BomokoTokens.indigo800.withValues(alpha: 0.18)
              : BomokoTokens.neutral200.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? BomokoTokens.indigo800 : BomokoTokens.neutral050,
            ),
            child: Icon(
              done ? Icons.check_rounded : Icons.more_horiz_rounded,
              size: 18,
              color: done ? Colors.white : BomokoTokens.indigo800,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
