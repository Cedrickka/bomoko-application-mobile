import 'dart:io';

import 'dart:async';

import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/screens/document_pdf_screen.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/services/personnes_masquees.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_password_eye.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_confirm_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

ProfileDto _emptyModuleProfile() => ProfileDto(
  userId: '',
  fullName: '',
  isAccountDisabled: false,
  assistantAccessEnabled: true,
  musicLibraryAccessEnabled: true,
  socialAidAccessEnabled: true,
  roles: const [],
);

CommunityOverviewDto _emptyCommunityOverview() => CommunityOverviewDto(
  trainings: 0,
  activeContributionPeriods: 0,
  pendingContributionPayments: 0,
  announcements: 0,
  documents: 0,
  galleryAlbums: 0,
  openPolls: 0,
  studioProjects: 0,
  socialAidMessages: 0,
  publishedSongs: 0,
  draftPrograms: 0,
);

enum BomokoModuleKind {
  formations,
  cotisations,
  documents,
  galerie,
  sondages,
  studioLabel,
  communication,
  executif,
}

class BomokoModuleScreen extends StatefulWidget {
  const BomokoModuleScreen({
    super.key,
    required this.kind,
    required this.authRepository,
    this.profile,
  });

  final BomokoModuleKind kind;
  final AuthRepository authRepository;
  final ProfileDto? profile;

  @override
  State<BomokoModuleScreen> createState() => _BomokoModuleScreenState();
}

class _BomokoModuleScreenState extends State<BomokoModuleScreen> {
  int _onglet = 0;
  bool _echec = false;
  final Map<String, String> _couvertures = {};
  int _totalAlbum = 0;
  int _pageAlbum = 0;
  String _themeAnnonce = '';
  final _titreAnnonce = TextEditingController();
  final _texteAnnonce = TextEditingController();
  final _dureeAnnonce = TextEditingController(text: '7');
  String _documentFilter = 'Tous';
  String _documentSearch = '';
  String _paymentMode = 'Mobile Money';
  String _contributionPeriodId = '';
  num _contributionAmount = 0;
  String _announcementAudience = 'Tous';
  String _editingAnnouncementId = '';
  String _studioTitle = '';
  String _studioType = 'Single';
  String _studioDescription = '';
  String _studioFileUrl = '';
  final List<PlatformFile> _studioFiles = [];
  bool _loading = false;
  bool _busy = false;
  bool _showStudioForm = false;
  bool _showTrainingAdmin = false;
  bool _showContributionAdmin = false;
  bool _showDocumentAdmin = false;
  bool _showGalleryAdmin = false;
  bool _showPollAdmin = false;
  bool _showCommunicationAdmin = false;
  CommunityOverviewDto _overview = _emptyCommunityOverview();

  final List<_TrainingItem> _trainings = [];

  final List<_PaymentItem> _payments = [];

  final List<ContributionPaymentMethodDto> _paymentMethods = [];
  ContributionModuleDto? _contributionModule;
  FinanceDashboardDto? _financeDashboard;
  final List<FinancialOperationDto> _financialOperations = [];

  final List<_DocumentItem> _documents = [];

  final List<CommunityItemDto> _albums = [];
  CommunityItemDto? _selectedGalleryAlbum;

  final List<GalleryMediaDto> _galleryMedia = [];

  final List<_PollItem> _polls = [];

  final List<_StudioProject> _studioProjects = [];

  final List<_NewsItem> _news = [];

  bool get _canManage {
    final roles = (widget.profile ?? _emptyModuleProfile()).roles;
    if (widget.kind == BomokoModuleKind.cotisations) {
      return roles.any(
        (role) => role == 'Administrator' || role == 'Treasurer',
      );
    }
    if (widget.kind == BomokoModuleKind.studioLabel) {
      return roles.any(
        (role) =>
            role == 'Administrator' ||
            role == 'Committee' ||
            role == 'StudioTechnicalManager' ||
            role == 'LiturgicalReferent',
      );
    }
    if (widget.kind == BomokoModuleKind.galerie) {
      return roles.contains('Administrator');
    }
    if (widget.kind == BomokoModuleKind.formations) {
      return roles.any((role) => role == 'Trainer' || role == 'Formateur');
    }
    return roles.any((role) => role == 'Administrator' || role == 'Committee');
  }

  bool get _canViewFinance {
    final roles = (widget.profile ?? _emptyModuleProfile()).roles;
    return roles.any(
      (role) =>
          role == 'Administrator' ||
          role == 'Treasurer' ||
          role == 'Committee' ||
          role == 'ReadOnlyAudit',
    );
  }

  /// Tout membre peut suivre un parcours publié. Seul le rôle Formateur peut
  /// créer, éditer ou structurer une formation.
  bool get _canManageTraining {
    final roles = (widget.profile ?? _emptyModuleProfile()).roles;
    return roles.any((role) => role == 'Trainer' || role == 'Formateur');
  }

  bool get _canManageCurrentModule => widget.kind == BomokoModuleKind.formations
      ? _canManageTraining
      : _canManage;

  List<ContributionPaymentMethodDto> get _availablePaymentMethods =>
      _paymentMethods.isEmpty
      ? [
          ContributionPaymentMethodDto(
            id: 'manual-proof',
            displayName: 'Preuve manuelle',
            providerName: 'Trésorerie BOMOKO',
            channel: 'Preuve',
            currency: 'CDF',
            instructions: 'Joignez une preuve de paiement pour validation.',
            isEnabled: true,
            apiConfigured: false,
          ),
        ]
      : _paymentMethods.where((method) => method.isEnabled).toList();

  ContributionPaymentMethodDto get _selectedPaymentMethod {
    final methods = _availablePaymentMethods;
    return methods.firstWhere(
      (method) => method.id == _paymentMode,
      orElse: () => methods.first,
    );
  }

  @override
  void initState() {
    super.initState();
    _loadModule();
  }

  @override
  void dispose() {
    _titreAnnonce.dispose();
    _texteAnnonce.dispose();
    _dureeAnnonce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (surtitre, titre, intro) = _entete(widget.kind);
    return PopScope(
      canPop: _selectedGalleryAlbum == null,
      onPopInvokedWithResult: (sorti, _) {
        if (!sorti) _fermerAlbum();
      },
      child: BmkEcran(
        onRefresh: _loadModule,
        children: [
          BmkEntete(
            surtitre: surtitre,
            titre: titre,
            intro: intro,
            actions: [
              if (widget.kind == BomokoModuleKind.studioLabel)
                FilledButton(
                  onPressed: () =>
                      setState(() => _showStudioForm = !_showStudioForm),
                  child: Text(
                    _showStudioForm ? 'Fermer' : 'Soumettre un projet',
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (_loading) ...[
            const LinearProgressIndicator(minHeight: 3),
            const SizedBox(height: 16),
          ],
          if (_echec)
            BmkVide.erreur(reessayer: _loadModule)
          else
            _buildModule(context),
          if (_canManageCurrentModule) ...[
            const SizedBox(height: 28),
            _buildAdminSection(context),
          ],
        ],
      ),
    );
  }

  Widget _buildModule(BuildContext context) {
    switch (widget.kind) {
      case BomokoModuleKind.formations:
        return _buildFormations(context);
      case BomokoModuleKind.cotisations:
        return _buildCotisations(context);
      case BomokoModuleKind.documents:
        return _buildDocuments(context);
      case BomokoModuleKind.galerie:
        return _buildGalerie(context);
      case BomokoModuleKind.sondages:
        return _buildSondages(context);
      case BomokoModuleKind.studioLabel:
        return _buildStudio(context);
      case BomokoModuleKind.communication:
        return _buildCommunication(context);
      case BomokoModuleKind.executif:
        return _buildExecutif(context);
    }
  }

  Widget _buildFormations(BuildContext context) {
    final formations = switch (_onglet) {
      1 => _trainings.where((item) => item.joined).toList(),
      2 =>
        _trainings
            .where((item) => item.joined && item.progress >= 100)
            .toList(),
      _ => _trainings,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BmkOnglets(
          titres: const ['Catalogue', 'Mes formations', 'Terminées'],
          actif: _onglet,
          onChange: (rang) => setState(() => _onglet = rang),
        ),
        const SizedBox(height: 16),
        if (formations.isEmpty && !_loading)
          BmkVide(
            icone: BmkIcone.livre,
            titre: switch (_onglet) {
              1 => 'Aucune formation commencée',
              2 => 'Aucune formation terminée',
              _ => 'Aucune formation publiée',
            },
            texte: _onglet == 0
                ? 'Les formations publiées apparaîtront ici.'
                : 'Choisissez une formation dans le catalogue pour commencer.',
            action: _onglet == 0 ? null : 'Voir le catalogue',
            onAction: () => setState(() => _onglet = 0),
          ),
        for (final formation in formations) ...[
          _carteFormation(context, formation),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _carteFormation(BuildContext context, _TrainingItem formation) {
    final styles = Theme.of(context).textTheme;
    final etat = formation.progress >= 100
        ? 'Terminée'
        : formation.joined
        ? 'En cours'
        : 'Non commencée';
    return BmkCarte(
      marges: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              _TrainingCover(
                imageUrl: widget.authRepository.toAbsoluteUrl(
                  formation.coverImageUrl,
                ),
              ),
              if (_canManageTraining && _showTrainingAdmin)
                Positioned(
                  right: 8,
                  top: 8,
                  child: PopupMenuButton<String>(
                    iconColor: Colors.white,
                    onSelected: (action) {
                      if (action == 'edit') {
                        _openTrainingEditor(formation);
                      } else if (action == 'archive') {
                        _archiveTraining(formation);
                      } else {
                        _deleteTraining(formation);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Modifier')),
                      PopupMenuItem(value: 'archive', child: Text('Archiver')),
                      PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                    ],
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${formation.category} · '
                  '${formation.isPaid ? '${formation.price.toStringAsFixed(0)} ${formation.currency}' : 'Accès gratuit'}',
                  style: styles.labelMedium?.copyWith(color: BomokoTokens.brun),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(formation.title, style: styles.titleLarge),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(formation.level, style: styles.bodySmall),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(formation.subtitle, style: styles.bodyMedium),
                if (formation.lessons.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(formation.lessons, style: styles.bodySmall),
                ],
                if (formation.trainer.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(formation.trainer, style: styles.bodySmall),
                ],
                const SizedBox(height: 14),
                LinearProgressIndicator(
                  value: formation.progress / 100,
                  minHeight: 7,
                  color: BomokoTokens.gold500,
                  backgroundColor: BomokoTokens.neutral050,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 6),
                Text(
                  '$etat · ${formation.progress} %',
                  style: styles.labelMedium,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (!formation.joined && !formation.paymentRequired)
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _reserveAuxMembres(
                                () => _enrollTraining(formation),
                              ),
                        child: const Text('S’inscrire'),
                      ),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _openTrainingPath(formation),
                      child: Text(
                        formation.joined
                            ? 'Continuer'
                            : 'Découvrir le parcours',
                      ),
                    ),
                  ],
                ),
                if (formation.paymentRequired) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Le paiement en ligne n’est pas encore ouvert. '
                    'Adressez-vous au Trésorier pour vous inscrire.',
                    style: styles.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Conduit un visiteur à la connexion avant une action de membre.
  void _reserveAuxMembres(VoidCallback action) {
    if (BmkSession.connecte) {
      action();
    } else {
      BmkNavigation.ouvrir(context, BmkPage.connexion);
    }
  }

  Widget _buildCotisations(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final module = _contributionModule;
    final periodes = (module?.periods ?? const <CommunityItemDto>[])
        .where((item) => item.remainingAmount > 0)
        .toList();
    final devise = module?.currency ?? 'CDF';
    final moyens = _availablePaymentMethods;
    final enLigne = _selectedPaymentMethod.apiConfigured;
    if (module == null && !_loading) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BmkCarte(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionLabel('Ma situation'),
              const SizedBox(height: 4),
              Text(
                statutLisible(module?.statusLabel ?? ''),
                style: styles.titleLarge,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _FinanceStat(
                    label: 'Reste à payer',
                    value: _montant(module?.totalOutstanding ?? 0, devise),
                  ),
                  const SizedBox(width: 8),
                  _FinanceStat(
                    label: 'En retard',
                    value: '${module?.overdueCount ?? 0}',
                  ),
                  const SizedBox(width: 8),
                  _FinanceStat(
                    label: 'À vérifier',
                    value: '${module?.pendingCount ?? 0}',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _busy ? null : _downloadContributionStatement,
                icon: const BmkIcon(BmkIcone.telecharger, taille: 19),
                label: const Text('Télécharger mon relevé'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const _SectionLabel('Cotisations à régler'),
        Text('Mes échéances', style: styles.titleLarge),
        const SizedBox(height: 12),
        if (periodes.isEmpty)
          const BmkVide(
            icone: BmkIcone.argent,
            titre: 'Rien à régler',
            texte: 'Vos prochaines échéances apparaîtront ici.',
          )
        else if (moyens.length > 1) ...[
          DropdownButtonFormField<String>(
            initialValue: _selectedPaymentMethod.id,
            decoration: const InputDecoration(labelText: 'Moyen de paiement'),
            items: [
              for (final moyen in moyens)
                DropdownMenuItem(
                  value: moyen.id,
                  child: Text(moyen.displayName),
                ),
            ],
            onChanged: (valeur) =>
                setState(() => _paymentMode = valeur ?? _paymentMode),
          ),
          const SizedBox(height: 12),
        ],
        for (final periode in periodes) ...[
          BmkCarte(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(periode.title, style: styles.titleMedium),
                    ),
                    const SizedBox(width: 8),
                    _StatusPill(
                      label: periode.isOverdue
                          ? 'En retard'
                          : statutLisible(periode.status),
                      color: periode.isOverdue
                          ? BomokoTokens.corail
                          : BomokoTokens.indigo800,
                    ),
                  ],
                ),
                if (periode.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(periode.description, style: styles.bodyMedium),
                ],
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: BomokoTokens.neutral050,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Reste à payer', style: styles.bodySmall),
                      Text(
                        _montant(periode.remainingAmount, periode.currency),
                        style: styles.titleLarge,
                      ),
                      if (periode.expiresAtUtc != null)
                        Text(
                          'Échéance : ${dateCourte(periode.expiresAtUtc!)}',
                          style: styles.bodySmall,
                        ),
                    ],
                  ),
                ),
                if (periode.alert.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    periode.alert,
                    style: styles.bodySmall?.copyWith(
                      color: BomokoTokens.corail,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (enLigne)
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () {
                                _choisirPeriode(periode);
                                _initiateContributionPayment();
                              },
                        child: const Text('Payer'),
                      ),
                    _preuve(periode, principal: !enLigne),
                  ],
                ),
                if (!enLigne) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Réglez auprès du Trésorier, puis envoyez la preuve de '
                    'paiement. Elle sera vérifiée avant validation.',
                    style: styles.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 18),
        Text('Mon historique', style: styles.titleLarge),
        const SizedBox(height: 12),
        if (_payments.isEmpty)
          Text(
            'Aucun paiement enregistré pour le moment.',
            style: styles.bodyMedium,
          )
        else
          BmkListe(
            lignes: [
              for (final paiement in _payments)
                BmkLigne(
                  icone: BmkIcone.argent,
                  titre: '${paiement.year} · ${paiement.amount}',
                  detail:
                      '${statutLisible(paiement.status)} · ${paiement.date}',
                  onTap: paiement.url.isEmpty
                      ? null
                      : () => _openExternalUrl(paiement.url),
                ),
            ],
          ),
        ..._suiviFinancier(context),
      ],
    );
  }

  Widget _preuve(CommunityItemDto periode, {required bool principal}) {
    final onPressed = _busy
        ? null
        : () {
            _choisirPeriode(periode);
            _submitContributionProof();
          };
    const texte = Text('Envoyer une preuve');
    return principal
        ? FilledButton(onPressed: onPressed, child: texte)
        : OutlinedButton(onPressed: onPressed, child: texte);
  }

  void _choisirPeriode(CommunityItemDto periode) => setState(() {
    _contributionPeriodId = periode.id;
    _contributionAmount = periode.remainingAmount;
  });

  String _montant(num montant, String devise) =>
      '${NumberFormat.decimalPattern('fr_FR').format(montant)} $devise';

  /// Suivi réservé au Trésorier, au Comité et à l'audit.
  List<Widget> _suiviFinancier(BuildContext context) {
    final finance = _financeDashboard;
    if (finance == null) return const [];
    final styles = Theme.of(context).textTheme;
    final aTraiter = _payments
        .where(
          (item) => RegExp(
            r'attente|vérif|pending',
            caseSensitive: false,
          ).hasMatch(item.status),
        )
        .toList();
    return [
      const SizedBox(height: 26),
      const _SectionLabel('Trésorerie'),
      Text('Suivi financier', style: styles.titleLarge),
      const SizedBox(height: 12),
      BmkListe(
        lignes: [
          BmkLigne(
            icone: BmkIcone.argent,
            titre: 'Cotisations reçues',
            detail: _montant(finance.contributionsCollected, 'CDF'),
          ),
          BmkLigne(
            icone: BmkIcone.coeur,
            titre: 'Collectes sociales',
            detail: _montant(finance.socialCollectionsCollected, 'CDF'),
          ),
          BmkLigne(
            icone: BmkIcone.dossier,
            titre: 'Dépenses validées',
            detail: _montant(finance.expensesValidated, 'CDF'),
          ),
          BmkLigne(
            icone: BmkIcone.cloche,
            titre: 'À traiter',
            detail: '${finance.pendingPaymentProofs + finance.pendingExpenses}',
          ),
        ],
      ),
      if (_canManage)
        for (final paiement in aTraiter) ...[
          const SizedBox(height: 10),
          BmkCarte(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${paiement.year} · ${paiement.amount}',
                  style: styles.titleSmall,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _setPaymentStatus(paiement, 'Validée'),
                      child: const Text('Valider'),
                    ),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _setPaymentStatus(paiement, 'Refusée'),
                      child: const Text('Refuser'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      if (_financialOperations.isNotEmpty) ...[
        const SizedBox(height: 18),
        Text('Registre récent', style: styles.titleMedium),
        const SizedBox(height: 10),
        BmkListe(
          lignes: [
            for (final operation in _financialOperations.take(5))
              BmkLigne(
                icone: operation.direction == 'Income'
                    ? BmkIcone.argent
                    : BmkIcone.dossier,
                titre: operation.description,
                detail:
                    '${operation.category} · ${_montant(operation.amount, operation.currency)} · ${statutLisible(operation.status)}',
                onTap: operation.direction == 'Expense' && _canManage && !_busy
                    ? () => _setFinancialOperationStatus(operation, 'Validée')
                    : null,
              ),
          ],
        ),
      ],
    ];
  }

  Widget _buildDocuments(BuildContext context) {
    final categories = [
      'Tous',
      ...{
        for (final doc in _documents)
          if (doc.category.isNotEmpty) doc.category,
      },
    ];
    final recherche = _documentSearch.trim().toLowerCase();
    final docs = _documents
        .where(
          (doc) =>
              (_documentFilter == 'Tous' || doc.category == _documentFilter) &&
              (recherche.isEmpty ||
                  '${doc.title} ${doc.category}'.toLowerCase().contains(
                    recherche,
                  )),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          decoration: const InputDecoration(hintText: 'Titre ou mot-clé'),
          onChanged: (value) => setState(() => _documentSearch = value),
        ),
        if (categories.length > 2) ...[
          const SizedBox(height: 6),
          BmkOnglets(
            titres: categories,
            actif: categories.indexOf(_documentFilter).clamp(0, 99),
            onChange: (rang) =>
                setState(() => _documentFilter = categories[rang]),
          ),
        ],
        const SizedBox(height: 16),
        if (docs.isEmpty && !_loading)
          const BmkVide(
            icone: BmkIcone.dossier,
            titre: 'Aucun document disponible',
            texte: 'Modifiez votre recherche ou revenez prochainement.',
          ),
        for (final doc in docs) ...[
          _DocumentCard(
            document: doc,
            onPreview: doc.url.isEmpty ? null : () => _previewDocument(doc),
            onDownload: doc.url.isEmpty
                ? null
                : () => enregistrer(
                    context,
                    () => widget.authRepository.downloadDocument(doc.url),
                    _nomDocument(doc),
                  ),
            onEdit: _canManage && _showDocumentAdmin
                ? () => _openDocumentEditor(doc)
                : null,
            onDelete: _canManage && _showDocumentAdmin
                ? () => _deleteDocument(doc)
                : null,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  String _nomDocument(_DocumentItem doc) => nomDeFichier(
    doc.category.isEmpty ? 'Document' : doc.category,
    doc.title,
    'Bomoko na Mindule',
    _extension(doc.url).toLowerCase(),
  );

  Future<void> _previewDocument(_DocumentItem document) async {
    final extension = _extension(document.url).toLowerCase();
    if (extension == 'pdf') {
      return ouvrirDocument(
        context,
        titre: document.title,
        source: () => widget.authRepository.downloadDocument(document.url),
        nom: _nomDocument(document),
      );
    }
    await _openExternalUrl(document.url);
  }

  Widget _buildGalerie(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final album = _selectedGalleryAlbum;
    if (album == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_albums.isEmpty && !_loading)
            const BmkVide(
              icone: BmkIcone.image,
              titre: 'Aucun album publié',
              texte: 'Les albums de la communauté apparaîtront ici.',
            ),
          for (final item in _albums) ...[
            _AlbumCard(
              titre: item.title,
              medias: item.count,
              couverture: widget.authRepository.toAbsoluteUrl(
                _couvertures[item.id] ?? '',
              ),
              onTap: () => _openGalleryAlbum(item),
              menu: _canManage && _showGalleryAdmin
                  ? PopupMenuButton<String>(
                      iconColor: Colors.white,
                      onSelected: (action) {
                        if (action == 'media') {
                          _openGalleryMediaEditor(item.id);
                        } else if (action == 'edit') {
                          _openAlbumEditor(item);
                        } else {
                          _deleteAlbum(item);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'media',
                          child: Text('Ajouter des médias'),
                        ),
                        PopupMenuItem(value: 'edit', child: Text('Modifier')),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Supprimer'),
                        ),
                      ],
                    )
                  : null,
            ),
            const SizedBox(height: 12),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.only(right: 12),
            ),
            onPressed: _fermerAlbum,
            icon: const BmkIcon(BmkIcone.retour, taille: 20),
            label: const Text('Tous les albums'),
          ),
        ),
        Text(album.title, style: styles.titleLarge),
        Text(accorder('${album.count} média(s)'), style: styles.bodySmall),
        const SizedBox(height: 14),
        if (_galleryMedia.isEmpty && !_loading)
          const BmkVide(
            icone: BmkIcone.image,
            titre: 'Album vide',
            texte: 'Cet album ne contient aucun média pour le moment.',
          ),
        GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 180,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: _galleryMedia.length,
          itemBuilder: (context, rang) => _vignette(rang),
        ),
        if (_galleryMedia.length < _totalAlbum) ...[
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: _loading ? null : _suiteAlbum,
            child: Text(
              'Voir la suite (${_totalAlbum - _galleryMedia.length})',
            ),
          ),
        ],
      ],
    );
  }

  Widget _vignette(int rang) {
    final media = _galleryMedia[rang];
    final video = _estVideo(media);
    return Semantics(
      button: true,
      label: video ? 'Lire la vidéo' : 'Ouvrir la photo',
      child: InkWell(
        onTap: () => _openGalleryMedia(rang),
        onLongPress: _canManage ? () => _openGalleryMediaManager(media) : null,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: BomokoTokens.neutral050,
                child: video && media.thumbnailUrl == media.mediaUrl
                    ? const ColoredBox(color: BomokoTokens.indigo800)
                    : Image.network(
                        widget.authRepository.toAbsoluteUrl(
                          media.thumbnailUrl.isEmpty
                              ? media.mediaUrl
                              : media.thumbnailUrl,
                        ),
                        fit: BoxFit.cover,
                        cacheWidth: 420,
                        errorBuilder: (_, _, _) =>
                            const Center(child: BmkIcon(BmkIcone.image)),
                      ),
              ),
              if (video)
                const Center(
                  child: CircleAvatar(
                    backgroundColor: BomokoTokens.gold500,
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: BomokoTokens.indigo900,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _estVideo(GalleryMediaDto media) =>
      media.mediaType.toLowerCase().contains('vid');

  void _fermerAlbum() => setState(() {
    _selectedGalleryAlbum = null;
    _galleryMedia.clear();
  });

  Future<void> _openGalleryAlbum(CommunityItemDto album) async {
    setState(() {
      _selectedGalleryAlbum = album;
      _galleryMedia.clear();
      _totalAlbum = 0;
      _pageAlbum = 0;
    });
    await _suiteAlbum();
  }

  Future<void> _suiteAlbum() async {
    final album = _selectedGalleryAlbum;
    if (album == null) return;
    setState(() => _loading = true);
    try {
      final page = await widget.authRepository.getGalleryMediaCatalogue(
        albumId: album.id,
        page: _pageAlbum + 1,
        pageSize: 30,
      );
      if (!mounted || _selectedGalleryAlbum != album) return;
      setState(() {
        _pageAlbum = page.page;
        _totalAlbum = page.items.isEmpty
            ? _galleryMedia.length
            : page.totalCount;
        _galleryMedia.addAll(page.items);
      });
    } catch (erreur) {
      if (mounted) _toast(_friendlyActionError(erreur));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Première photo de chaque album, utilisée comme couverture.
  Future<void> _chargerCouvertures() async {
    await Future.wait([
      for (final album in _albums)
        () async {
          try {
            final page = await widget.authRepository.getGalleryMediaCatalogue(
              albumId: album.id,
              mediaType: 'Image',
              pageSize: 12,
            );
            final photo = page.items.where((m) => !_estVideo(m)).firstOrNull;
            if (photo != null) {
              _couvertures[album.id] = photo.thumbnailUrl.isEmpty
                  ? photo.mediaUrl
                  : photo.thumbnailUrl;
            }
          } catch (_) {
            // L'album garde sa couverture violette.
          }
        }(),
    ]);
    if (mounted) setState(() {});
  }

  Future<void> _openGalleryMediaManager(GalleryMediaDto item) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(item.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text('${item.albumTitle} · ${item.status} · ${item.visibility}'),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, 'toggle'),
                icon: Icon(
                  item.status.toLowerCase().contains('masqu')
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                label: Text(
                  item.status.toLowerCase().contains('masqu')
                      ? 'Publier le média'
                      : 'Masquer le média',
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => Navigator.pop(context, 'delete'),
                icon: const Icon(Icons.delete_forever_outlined),
                label: const Text('Supprimer définitivement'),
              ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;
    if (action == 'delete') {
      final confirmed = await showBomokoConfirmation(
        context,
        title: 'Supprimer ce média ?',
        message: 'La photo ou vidéo sera retirée de la médiathèque.',
        confirmLabel: 'Supprimer',
        icon: Icons.delete_forever_outlined,
        destructive: true,
      );
      if (!confirmed || !mounted) return;
      await _runAction(
        () => widget.authRepository.deleteGalleryMedia(item.id),
        'Média supprimé.',
      );
      return;
    }
    final publish = item.status.toLowerCase().contains('masqu');
    await _runAction(
      () => widget.authRepository.updateGalleryMedia(
        item.id,
        UpsertGalleryMediaPayload(
          albumId: item.albumId,
          title: item.title,
          mediaType: item.mediaType,
          mediaUrl: item.mediaUrl,
          sortOrder: item.sortOrder,
          isHidden: !publish,
          description: item.description,
          thumbnailUrl: item.thumbnailUrl,
          eventName: item.eventName,
          credit: item.credit,
          eventDateUtc: item.eventDateUtc,
          visibility: item.visibility,
          status: publish ? 'Publié' : 'Masqué',
          isFeatured: item.isFeatured,
          allowDownload: item.allowDownload,
          allowLike: item.allowLike,
          allowShare: item.allowShare,
        ),
      ),
      publish ? 'Média publié.' : 'Média masqué.',
    );
  }

  Future<void> _toggleGalleryLike(int index) async {
    try {
      final updated = await widget.authRepository.toggleGalleryMediaLike(
        _galleryMedia[index].id,
      );
      if (mounted) setState(() => _galleryMedia[index] = updated);
    } catch (error) {
      if (mounted) _toast(_friendlyActionError(error));
    }
  }

  /// Visionneuse du site : photo sur fond sombre, puis Aimer, Partager,
  /// Télécharger.
  Future<void> _openGalleryMedia(int depart) async {
    void vue(int rang) => unawaited(
      widget.authRepository
          .registerGalleryMediaView(_galleryMedia[rang].id)
          .catchError((_) {}),
    );
    vue(depart);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _Visionneuse(
          medias: _galleryMedia,
          depart: depart,
          adresse: widget.authRepository.toAbsoluteUrl,
          onVue: vue,
          onLire: (media) => _openExternalUrl(media.mediaUrl),
          onAimer: (rang) async {
            if (!BmkSession.connecte) {
              return BmkNavigation.ouvrir(context, BmkPage.connexion);
            }
            await _toggleGalleryLike(rang);
          },
          onTelecharger: (contexte, media) => enregistrer(
            contexte,
            () => widget.authRepository.telechargerPublic(media.mediaUrl),
            nomDeFichier(
              _estVideo(media) ? 'Vidéo' : 'Photo',
              media.albumTitle,
              'Bomoko na Mindule ${media.title}',
              _extension(media.mediaUrl).toLowerCase(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSondages(BuildContext context) {
    final sondages = _polls
        .where(
          (poll) => switch (_onglet) {
            1 => poll.voted,
            2 => !poll.isOpen,
            _ => poll.isOpen,
          },
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BmkOnglets(
          titres: const ['En cours', 'Mes votes', 'Clôturés'],
          actif: _onglet,
          onChange: (rang) => setState(() => _onglet = rang),
        ),
        const SizedBox(height: 16),
        if (sondages.isEmpty && !_loading)
          BmkVide(
            icone: BmkIcone.sondage,
            titre: switch (_onglet) {
              1 => 'Aucun vote enregistré',
              2 => 'Aucun sondage clôturé',
              _ => 'Aucun sondage en cours',
            },
            texte: 'Les consultations de la communauté apparaîtront ici.',
          ),
        for (final poll in sondages) ...[
          _PollCard(poll: poll, busy: _busy, onVote: () => _voteInPoll(poll)),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildStudio(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (rang, etape) in _etapesStudio.indexed)
              _TinyChip(label: '${rang + 1}. $etape'),
          ],
        ),
        if (_showStudioForm) ...[
          const SizedBox(height: 16),
          BmkCarte(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Soumettre un projet',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Titre du projet',
                  ),
                  onChanged: (value) => _studioTitle = value,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _studioType,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: [
                    for (final type in const [
                      'Album',
                      'Single',
                      'Clip',
                      'Captation live',
                    ])
                      DropdownMenuItem(value: type, child: Text(type)),
                  ],
                  onChanged: (value) =>
                      setState(() => _studioType = value ?? _studioType),
                ),
                const SizedBox(height: 12),
                TextField(
                  minLines: 3,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Présentation du projet',
                    hintText:
                        'Intention artistique, destination liturgique et besoins techniques',
                  ),
                  onChanged: (value) => _studioDescription = value,
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Lien ou référence du projet',
                  ),
                  onChanged: (value) => _studioFileUrl = value,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _choisirPiecesStudio,
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text(
                    _studioFiles.isEmpty
                        ? 'Joindre paroles, partitions et maquettes'
                        : accorder(
                            '${_studioFiles.length} fichier(s) joint(s)',
                          ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _busy ? null : _submitStudioProject,
                  child: const Text('Envoyer le projet'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        if (_studioProjects.isEmpty && !_loading)
          const BmkVide(
            icone: BmkIcone.micro,
            titre: 'Aucun projet pour le moment',
            texte: 'Présentez une œuvre : vous suivrez ici chaque étape.',
          ),
        for (final projet in _studioProjects) ...[
          _StudioProjectCard(
            project: projet,
            onOuvrir: projet.publishedUrl.isEmpty
                ? null
                : () => _openExternalUrl(projet.publishedUrl),
            onTraiter: _canManage && !_busy
                ? () => _openStudioReview(projet)
                : null,
            onArchiver: _canManage && !_busy
                ? () => _archiveStudioProject(projet)
                : null,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Future<void> _choisirPiecesStudio() async {
    final choix = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'doc',
        'docx',
        'txt',
        'ppt',
        'pptx',
        'mp3',
        'wav',
        'm4a',
      ],
    );
    if (choix == null || !mounted) return;
    setState(() {
      _studioFiles
        ..clear()
        ..addAll(choix.files);
    });
  }

  Widget _buildCommunication(BuildContext context) {
    final maintenant = DateTime.now();
    final actives = _news
        .where((item) => item.expiresAt.isAfter(maintenant))
        .toList();
    final themes = [
      'Toutes les communications',
      ...{
        for (final item in actives)
          if (item.theme.isNotEmpty) item.theme,
      },
    ];
    final theme = themes.contains(_themeAnnonce) ? _themeAnnonce : themes.first;
    final annonces = [
      for (final item in actives)
        if (theme == themes.first || item.theme == theme) item,
    ]..sort((a, b) => (b.epinglee ? 1 : 0) - (a.epinglee ? 1 : 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_canManage && _showCommunicationAdmin) ...[
          _formulaireAnnonce(context),
          const SizedBox(height: 16),
        ],
        if (themes.length > 2) ...[
          DropdownButtonFormField<String>(
            initialValue: theme,
            decoration: const InputDecoration(labelText: 'Thème'),
            items: [
              for (final item in themes)
                DropdownMenuItem(value: item, child: Text(item)),
            ],
            onChanged: (valeur) => setState(() => _themeAnnonce = valeur ?? ''),
          ),
          const SizedBox(height: 14),
        ],
        if (annonces.isEmpty && !_loading)
          const BmkVide(
            icone: BmkIcone.annonce,
            titre: 'Aucune annonce en cours',
            texte: 'Les annonces de la communauté apparaîtront ici.',
          ),
        for (final annonce in annonces) ...[
          _AnnouncementCard(
            news: annonce,
            onConversation: () => _openAnnouncementConversation(annonce),
            onEdit: _canManage && _showCommunicationAdmin
                ? () => setState(() {
                    _titreAnnonce.text = annonce.title;
                    _texteAnnonce.text = annonce.body;
                    _announcementAudience = annonce.audience;
                    _editingAnnouncementId = annonce.id;
                    _dureeAnnonce.text =
                        '${annonce.expiresAt.difference(maintenant).inDays.clamp(1, 365)}';
                  })
                : null,
            onDelete: _canManage && _showCommunicationAdmin
                ? () => _deleteAnnouncement(annonce)
                : null,
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _formulaireAnnonce(BuildContext context) {
    final audiences = {
      'Tous',
      'Chefs de choeur',
      'Comité',
      'Commission sociale',
      _announcementAudience,
    };
    return BmkCarte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _editingAnnouncementId.isEmpty
                ? 'Publier une annonce'
                : 'Modifier l’annonce',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titreAnnonce,
            decoration: const InputDecoration(labelText: 'Titre'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey(_editingAnnouncementId),
            initialValue: _announcementAudience,
            decoration: const InputDecoration(labelText: 'Destinataires'),
            items: [
              for (final audience in audiences)
                DropdownMenuItem(
                  value: audience,
                  child: Text(audience.replaceAll('choeur', 'chœur')),
                ),
            ],
            onChanged: (value) => setState(
              () => _announcementAudience = value ?? _announcementAudience,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dureeAnnonce,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Durée en jours'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _texteAnnonce,
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(labelText: 'Message'),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _busy ? null : _saveAnnouncement,
            child: Text(
              _editingAnnouncementId.isEmpty ? 'Publier' : 'Enregistrer',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExecutif(BuildContext context) {
    final o = _overview;
    BmkLigne ligne(
      BmkIcone icone,
      String titre,
      int nombre,
      String detail,
      BmkPage page, {
      bool alerte = false,
    }) => BmkLigne(
      icone: icone,
      titre: titre,
      detail: accorder('$nombre $detail'),
      accent: alerte && nombre > 0,
      onTap: () => BmkNavigation.ouvrir(context, page),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('À traiter', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        BmkListe(
          lignes: [
            ligne(
              BmkIcone.ajout,
              'Comptes à valider',
              o.pendingAccounts,
              'en attente',
              BmkPage.membres,
              alerte: true,
            ),
            ligne(
              BmkIcone.chant,
              'Chants à valider',
              o.pendingSongs,
              'en attente',
              BmkPage.bibliotheque,
              alerte: true,
            ),
            ligne(
              BmkIcone.coeur,
              'Demandes d’aide sociale',
              o.openSocialAidRequests,
              'dossier(s) ouvert(s)',
              BmkPage.aideSociale,
              alerte: true,
            ),
            ligne(
              BmkIcone.argent,
              'Paiements à vérifier',
              o.pendingContributionPayments,
              'en attente',
              BmkPage.cotisations,
              alerte: true,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('La plateforme', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        BmkListe(
          lignes: [
            ligne(
              BmkIcone.membres,
              'Membres',
              o.activeMembers,
              'compte(s) actif(s)',
              BmkPage.annuaire,
            ),
            ligne(
              BmkIcone.chant,
              'Bibliothèque',
              o.publishedSongs,
              'chant(s) publié(s)',
              BmkPage.bibliotheque,
            ),
            ligne(
              BmkIcone.programme,
              'Programmes',
              o.draftPrograms,
              'brouillon(s)',
              BmkPage.programmes,
            ),
            ligne(
              BmkIcone.livre,
              'Formations',
              o.trainings,
              'publiée(s)',
              BmkPage.formations,
            ),
            ligne(
              BmkIcone.image,
              'Galerie',
              o.galleryAlbums,
              'album(s)',
              BmkPage.galerie,
            ),
            ligne(
              BmkIcone.dossier,
              'Documents',
              o.documents,
              'publié(s)',
              BmkPage.documents,
            ),
            ligne(
              BmkIcone.annonce,
              'Annonces',
              o.announcements,
              'en ligne',
              BmkPage.communication,
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _openAnnouncementConversation(_NewsItem news) async {
    final masquees = await PersonnesMasquees.lire();
    if (!mounted) return;
    final reponse = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (feuille) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.viewInsetsOf(feuille).bottom + 16,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(feuille).height * .68,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(news.title, style: Theme.of(feuille).textTheme.titleLarge),
              const SizedBox(height: 12),
              Expanded(
                child: news.comments.isEmpty
                    ? Text(
                        'Aucun commentaire pour le moment.',
                        style: Theme.of(feuille).textTheme.bodyMedium,
                      )
                    : ListView.separated(
                        itemCount: news.comments.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, rang) => _commentaire(
                          feuille,
                          news,
                          news.comments[rang],
                          masquees,
                        ),
                      ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: reponse,
                      maxLength: 800,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Votre commentaire…',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () async {
                      final texte = reponse.text.trim();
                      if (texte.isEmpty) return;
                      Navigator.pop(feuille);
                      await _runAction(
                        () => widget.authRepository.addAnnouncementComment(
                          news.id,
                          texte,
                        ),
                        'Votre commentaire a été envoyé.',
                      );
                    },
                    child: const Text('Envoyer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    reponse.dispose();
  }

  Widget _commentaire(
    BuildContext feuille,
    _NewsItem news,
    AnnouncementCommentDto commentaire,
    Set<String> masquees,
  ) {
    final styles = Theme.of(feuille).textTheme;
    final masquee = masquees.contains(commentaire.displayName);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BmkAvatar(nom: commentaire.displayName, taille: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: BomokoTokens.neutral050,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(commentaire.displayName, style: styles.titleSmall),
                const SizedBox(height: 2),
                Text(
                  commentaire.isHidden
                      ? 'Commentaire masqué'
                      : masquee
                      ? 'Vous ne lisez plus les commentaires de cette personne.'
                      : commentaire.body,
                  style: styles.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        if (_canManage)
          PopupMenuButton<String>(
            tooltip: 'Modérer',
            onSelected: (action) =>
                _moderer(feuille, news, commentaire, action),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'visibility',
                child: Text(commentaire.isHidden ? 'Afficher' : 'Masquer'),
              ),
              const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
            ],
          )
        else
          PopupMenuButton<String>(
            tooltip: 'Signaler ou masquer',
            onSelected: (action) =>
                _signaler(feuille, news, commentaire, action),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'signaler',
                child: Text('Signaler ce commentaire'),
              ),
              PopupMenuItem(
                value: 'masquer',
                child: Text(
                  masquee
                      ? 'Relire cette personne'
                      : 'Ne plus lire cette personne',
                ),
              ),
            ],
          ),
      ],
    );
  }

  /// Le signalement part vers l'assistance de la communauté (page Aide).
  Future<void> _signaler(
    BuildContext feuille,
    _NewsItem news,
    AnnouncementCommentDto commentaire,
    String action,
  ) async {
    Navigator.pop(feuille);
    if (action == 'signaler') {
      final message = Uri.encodeComponent(
        'Bonjour, je signale un commentaire sur l’annonce « ${news.title} » : '
        '${commentaire.displayName}, « ${commentaire.body} ».',
      );
      await ouvrirAdresse(context, 'https://wa.me/243824976743?text=$message');
      return;
    }
    await PersonnesMasquees.basculer(commentaire.displayName);
    if (mounted) await _openAnnouncementConversation(news);
  }

  Future<void> _moderer(
    BuildContext feuille,
    _NewsItem news,
    AnnouncementCommentDto commentaire,
    String action,
  ) async {
    if (action == 'delete') {
      final confirme = await showBomokoConfirmation(
        context,
        title: 'Supprimer ce commentaire ?',
        message: 'Le commentaire sera retiré définitivement de cette annonce.',
        confirmLabel: 'Supprimer',
        icon: Icons.delete_forever_outlined,
        destructive: true,
      );
      if (!confirme) return;
    }
    if (feuille.mounted) Navigator.pop(feuille);
    await _runAction(
      () => action == 'delete'
          ? widget.authRepository.deleteAnnouncementComment(
              announcementId: news.id,
              commentId: commentaire.id,
            )
          : widget.authRepository.setAnnouncementCommentVisibility(
              announcementId: news.id,
              commentId: commentaire.id,
              isHidden: !commentaire.isHidden,
            ),
      action == 'delete'
          ? 'Commentaire supprimé.'
          : 'Visibilité du commentaire mise à jour.',
    );
  }

  Widget _buildAdminSection(BuildContext context) {
    final expanded = switch (widget.kind) {
      BomokoModuleKind.formations => _showTrainingAdmin,
      BomokoModuleKind.cotisations => _showContributionAdmin,
      BomokoModuleKind.documents => _showDocumentAdmin,
      BomokoModuleKind.galerie => _showGalleryAdmin,
      BomokoModuleKind.sondages => _showPollAdmin,
      BomokoModuleKind.studioLabel => true,
      BomokoModuleKind.communication => _showCommunicationAdmin,
      BomokoModuleKind.executif => true,
    };

    return BmkCarte(
      marges: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: ExpansionTile(
        initiallyExpanded: expanded,
        onExpansionChanged: _setAdminExpanded,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text('Gérer', style: Theme.of(context).textTheme.titleMedium),
        children: [_buildAvailableAdminActions()],
      ),
    );
  }

  Widget _buildAvailableAdminActions() {
    final actions = switch (widget.kind) {
      BomokoModuleKind.formations => [
        FilledButton.icon(
          onPressed: _busy ? null : _openTrainingEditor,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Créer une formation'),
        ),
      ],
      BomokoModuleKind.cotisations => [
        FilledButton.icon(
          onPressed: _busy ? null : _openContributionPeriodEditor,
          icon: const Icon(Icons.event_available_outlined),
          label: const Text('Créer une période'),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _openFinancialOperationEditor,
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text('Enregistrer une dépense'),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _openPaymentMethodEditor,
          icon: const Icon(Icons.account_balance_wallet_outlined),
          label: const Text('Configurer paiement'),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _exportModule,
          icon: const Icon(Icons.download_outlined),
          label: const Text('Exporter'),
        ),
      ],
      BomokoModuleKind.documents => [
        FilledButton.icon(
          onPressed: _busy ? null : () => _openDocumentEditor(null),
          icon: const Icon(Icons.post_add_outlined),
          label: const Text('Publier un document'),
        ),
      ],
      BomokoModuleKind.galerie => [
        FilledButton.icon(
          onPressed: _busy ? null : _openAlbumEditor,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: const Text('Créer un album'),
        ),
        OutlinedButton.icon(
          onPressed: _busy || _albums.isEmpty ? null : _openGalleryMediaEditor,
          icon: const Icon(Icons.video_call_outlined),
          label: const Text('Ajouter un média'),
        ),
      ],
      BomokoModuleKind.sondages => [
        FilledButton.icon(
          onPressed: _busy ? null : _openPollEditor,
          icon: const Icon(Icons.add_chart_outlined),
          label: const Text('Créer un sondage'),
        ),
        for (final poll in _polls)
          PopupMenuButton<String>(
            enabled: !_busy,
            onSelected: (action) {
              if (action == 'edit') {
                _openPollEditor(poll);
              } else if (action == 'close') {
                _closePoll(poll);
              } else {
                _deletePoll(poll);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Modifier')),
              PopupMenuItem(value: 'close', child: Text('Clôturer')),
              PopupMenuItem(value: 'delete', child: Text('Supprimer')),
            ],
            child: Chip(
              avatar: const Icon(Icons.settings_outlined, size: 18),
              label: Text(poll.title),
            ),
          ),
      ],
      BomokoModuleKind.studioLabel => [
        const Text(
          'Utilisez « Traiter » sous un projet pour changer son étape.',
        ),
      ],
      BomokoModuleKind.communication => [
        const Text(
          'Le formulaire et les boutons Modifier et Supprimer sont affichés dans la page.',
        ),
      ],
      BomokoModuleKind.executif => [
        FilledButton.icon(
          onPressed: _busy ? null : _exportModule,
          icon: const Icon(Icons.download_outlined),
          label: const Text('Exporter les indicateurs'),
        ),
      ],
    };

    return Wrap(spacing: 8, runSpacing: 8, children: actions);
  }

  void _setAdminExpanded(bool value) {
    setState(() {
      switch (widget.kind) {
        case BomokoModuleKind.formations:
          _showTrainingAdmin = value;
        case BomokoModuleKind.cotisations:
          _showContributionAdmin = value;
        case BomokoModuleKind.documents:
          _showDocumentAdmin = value;
        case BomokoModuleKind.galerie:
          _showGalleryAdmin = value;
        case BomokoModuleKind.sondages:
          _showPollAdmin = value;
        case BomokoModuleKind.studioLabel:
          break;
        case BomokoModuleKind.communication:
          _showCommunicationAdmin = value;
        case BomokoModuleKind.executif:
          break;
      }
    });
  }

  void _toast(String value) {
    if (mounted) annoncer(context, value);
  }

  Future<void> _loadModule() async {
    setState(() => _loading = true);
    try {
      switch (widget.kind) {
        case BomokoModuleKind.formations:
          final items = await widget.authRepository.getTrainingPaths();
          _trainings
            ..clear()
            ..addAll(
              items.map(
                (item) => _TrainingItem(
                  id: item.id,
                  title: _repare(item.title),
                  subtitle: _repare(item.description),
                  progress: item.progressPercentage,
                  level: _repare(item.difficultyLevel),
                  category: item.category.isEmpty ? 'Formation' : item.category,
                  trainer: item.trainer,
                  lessons: [
                    if (item.partCount > 0)
                      accorder('${item.partCount} partie(s)'),
                    if (item.chapterCount > 0)
                      accorder('${item.chapterCount} chapitre(s)'),
                    if (item.minutes > 0) '${item.minutes} min',
                  ].join(' · '),
                  url: '',
                  isPaid: item.isPaid,
                  price: item.price,
                  currency: item.currency,
                  paymentStatus: item.paymentStatus,
                  coverImageUrl: item.coverImageUrl,
                )..joined = item.memberStatus != 'Non commencée',
              ),
            );
          // Règle 3.1.1 de l'App Store : pas de contenu numérique payé hors
          // achats intégrés. Sur iPhone, une formation payante non réglée
          // n'est donc pas proposée, sauf à ceux qui gèrent les formations.
          if (Platform.isIOS && !_canManageTraining) {
            _trainings.removeWhere((item) => item.paymentRequired);
          }
        case BomokoModuleKind.cotisations:
          final results = await Future.wait([
            widget.authRepository.getContributions(),
            if (_canViewFinance) widget.authRepository.getFinanceDashboard(),
            if (_canViewFinance) widget.authRepository.getFinancialOperations(),
          ]);
          final module = results.first as ContributionModuleDto;
          _contributionModule = module;
          final finance = _canViewFinance && results.length > 1
              ? results[1] as FinanceDashboardDto
              : null;
          final operations = _canViewFinance && results.length > 2
              ? results[2] as List<FinancialOperationDto>
              : const <FinancialOperationDto>[];
          _paymentMethods
            ..clear()
            ..addAll(module.paymentMethods.where((method) => method.isEnabled));
          if (_paymentMethods.isNotEmpty &&
              !_paymentMethods.any((method) => method.id == _paymentMode)) {
            _paymentMode = _paymentMethods.first.id;
          }
          _payments
            ..clear()
            ..addAll(
              module.payments.map(
                (item) => _PaymentItem(
                  id: item.id,
                  year: item.title,
                  amount: '${item.amount.toStringAsFixed(0)} ${item.currency}',
                  status: item.status,
                  url: item.url,
                  date: dateCourte(item.createdAtUtc),
                ),
              ),
            );
          final active = module.periods.isEmpty
              ? null
              : module.periods.firstWhere(
                  (item) => item.status.toLowerCase().contains('active'),
                  orElse: () => module.periods.first,
                );
          _contributionPeriodId = active?.id ?? '';
          _contributionAmount = active?.amount ?? 0;
          _financeDashboard = finance;
          _financialOperations
            ..clear()
            ..addAll(operations);
        case BomokoModuleKind.documents:
          final items = await widget.authRepository.getCommunityItems(
            'documents',
          );
          _documents
            ..clear()
            ..addAll(
              items.map(
                (item) => _DocumentItem(
                  id: item.id,
                  title: item.title,
                  category: item.category,
                  date:
                      RegExp(r'20\d{2}').firstMatch(item.subtitle)?.group(0) ??
                      '',
                  size: item.subtitle,
                  url: item.url,
                ),
              ),
            );
        case BomokoModuleKind.galerie:
          final items = await widget.authRepository.getCommunityItems(
            'gallery',
          );
          _albums
            ..clear()
            ..addAll(items);
          unawaited(_chargerCouvertures());
        case BomokoModuleKind.sondages:
          final items = await widget.authRepository.getPolls();
          _polls
            ..clear()
            ..addAll(
              items.map((item) {
                final total = item.options.fold<int>(
                  0,
                  (sum, option) => sum + option.votes,
                );
                final best = item.options.isEmpty
                    ? 0
                    : item.options
                          .map((option) => option.votes)
                          .reduce((left, right) => left > right ? left : right);
                final poll = _PollItem(
                  id: item.id,
                  title: item.question,
                  endDate: item.isOpen ? 'Ouvert' : 'Clôturé',
                  percent: total == 0 ? 0 : ((best / total) * 100).round(),
                  options: item.options,
                  questions: item.questions.isNotEmpty
                      ? item.questions
                      : [
                          PollQuestionDto(
                            id: '',
                            text: item.question,
                            allowMultipleSelections: item.allowMultipleVotes,
                            displayOrder: 0,
                            options: item.options,
                            selectedOptionIds: const [],
                          ),
                        ],
                  isOpen: item.isOpen,
                  audience: item.audience,
                  cloture: item.closesAtUtc,
                  resultats: item.resultsVisible,
                );
                poll.voted = item.hasVoted;
                return poll;
              }),
            );
        case BomokoModuleKind.studioLabel:
          final items = await widget.authRepository.getCommunityItems('studio');
          _studioProjects
            ..clear()
            ..addAll(
              items.map(
                (item) => _StudioProject(
                  id: item.id,
                  title: item.title,
                  choirName: item.subtitle,
                  description: item.description,
                  submittedAt: item.createdAtUtc,
                  status: item.status,
                  statusColor: BomokoTokens.indigo800,
                  liturgicalDecision: item.liturgicalDecision,
                  plannedAt: item.plannedAtUtc,
                  projectUrl: item.url,
                  contractUrl: item.contractFileUrl,
                  publishedUrl: item.publishedUrl,
                ),
              ),
            );
        case BomokoModuleKind.communication:
          final items = await widget.authRepository.getCommunityItems(
            'announcements',
          );
          _news
            ..clear()
            ..addAll(
              items.map(
                (item) => _NewsItem(
                  id: item.id,
                  title: item.title,
                  body: item.description,
                  theme: item.category,
                  audience: item.audience,
                  date: item.createdAtUtc,
                  epinglee: item.isPinned,
                  comments: item.comments,
                  expiresAt:
                      item.expiresAtUtc ??
                      DateTime.now().add(const Duration(days: 365)),
                ),
              ),
            );
        case BomokoModuleKind.executif:
          _overview = await widget.authRepository.getCommunityOverview();
      }
      if (mounted) setState(() => _echec = false);
    } catch (error) {
      if (mounted) {
        setState(() => _echec = true);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _submitContributionProof() async {
    if (_contributionPeriodId.isEmpty) {
      _toast('Aucune période de cotisation active.');
      return;
    }

    final picked = await FilePicker.platform.pickFiles(withData: true);
    if (picked == null || picked.files.isEmpty) {
      _toast('Aucun fichier sélectionné.');
      return;
    }
    final file = picked.files.single;
    final bytes = file.bytes;
    if (bytes == null) {
      _toast('Aucun fichier sélectionné.');
      return;
    }

    try {
      await widget.authRepository.uploadContributionProof(
        periodId: _contributionPeriodId,
        amount: _contributionAmount <= 0 ? 1 : _contributionAmount,
        paymentMethod: _selectedPaymentMethod.displayName,
        bytes: bytes,
        fileName: file.name,
      );
      await _loadModule();
      _toast('Preuve envoyée, en attente de validation.');
    } catch (error) {
      _toast(_friendlyActionError(error));
    }
  }

  Future<void> _initiateContributionPayment() async {
    if (_contributionPeriodId.isEmpty) {
      _toast('Aucune période de cotisation active.');
      return;
    }

    setState(() => _busy = true);
    try {
      final response = await widget.authRepository.initiateContributionPayment(
        InitiateContributionPaymentPayload(
          periodId: _contributionPeriodId,
          amount: _contributionAmount <= 0 ? 1 : _contributionAmount,
          method: _selectedPaymentMethod.id,
          returnUrl: widget.authRepository.currentApiBaseUrl,
        ),
      );

      if (response.checkoutUrl.isNotEmpty) {
        await _openExternalUrl(response.checkoutUrl);
      }

      await _loadModule();
      _toast(response.message);
    } catch (error) {
      _toast(_friendlyActionError(error));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _saveAnnouncement() async {
    if (_titreAnnonce.text.trim().isEmpty ||
        _texteAnnonce.text.trim().isEmpty) {
      _toast('Le titre et le message sont obligatoires.');
      return;
    }

    final ancienne = _news
        .where((item) => item.id == _editingAnnouncementId)
        .firstOrNull;
    final payload = UpsertAnnouncementPayload(
      title: _titreAnnonce.text.trim(),
      body: _texteAnnonce.text.trim(),
      category: ancienne?.theme ?? 'Communication',
      audience: _announcementAudience,
      isPinned: ancienne?.epinglee ?? false,
      isPublished: true,
      durationDays: int.tryParse(_dureeAnnonce.text) ?? 7,
    );

    try {
      if (_editingAnnouncementId.isEmpty) {
        await widget.authRepository.createAnnouncement(payload);
      } else {
        await widget.authRepository.updateAnnouncement(
          _editingAnnouncementId,
          payload,
        );
      }
      _titreAnnonce.clear();
      _texteAnnonce.clear();
      _editingAnnouncementId = '';
      await _loadModule();
      _toast("Annonce enregistrée.");
    } catch (error) {
      _toast(_friendlyActionError(error));
    }
  }

  Future<void> _deleteAnnouncement(_NewsItem news) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Supprimer cette annonce ?',
      message:
          'L’annonce et tous les commentaires associés seront définitivement supprimés.',
      confirmLabel: 'Supprimer',
      icon: Icons.campaign_outlined,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.authRepository.deleteAnnouncement(news.id);
      await _loadModule();
      _toast('Annonce supprimée.');
    } catch (error) {
      _toast(_friendlyActionError(error));
    }
  }

  Future<void> _runAction(
    Future<void> Function() action,
    String success,
  ) async {
    setState(() => _busy = true);
    try {
      await action();
      await _loadModule();
      _toast(success);
    } catch (error) {
      _toast(_friendlyActionError(error));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  String _friendlyActionError(Object error) {
    final text = error.toString();
    if (text.contains('FileUriExposedException')) {
      return "Le fichier a bien été généré, mais Android n'a pas pu l'ouvrir. Réessayez après la mise à jour de l'application.";
    }
    if (text.contains('SocketException') ||
        text.contains('TimeoutException') ||
        text.contains('Failed host lookup')) {
      return 'Connexion au service Bomoko impossible. Vérifiez votre connexion puis réessayez.';
    }
    final cleaned = text
        .replaceFirst(RegExp(r'^(Exception|ApiException):\s*'), '')
        .split(RegExp(r'\n|Stacktrace:', caseSensitive: false))
        .first
        .trim();
    if (cleaned.isNotEmpty && cleaned.length <= 220) {
      return 'Action impossible : $cleaned';
    }
    return "Nous n'avons pas pu terminer cette action. Réessayez dans quelques instants.";
  }

  Future<void> _openGeneratedFile(File file) async {
    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      throw Exception(
        result.message.trim().isEmpty
            ? "Aucune application compatible n'a été trouvée."
            : result.message,
      );
    }
  }

  Future<void> _openExternalUrl(String value) async {
    final absolute = widget.authRepository.toAbsoluteUrl(value);
    final uri = Uri.tryParse(absolute);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _toast('Ouverture du fichier impossible.');
    }
  }

  Future<void> _exportModule() async {
    await _runAction(() async {
      final bytes = widget.kind == BomokoModuleKind.cotisations
          ? await widget.authRepository.downloadContributionExport()
          : await widget.authRepository.downloadExecutiveExport();
      final directory = await getTemporaryDirectory();
      final name = widget.kind == BomokoModuleKind.cotisations
          ? nomDeFichier('Export', 'Cotisations', 'Bomoko na Mindule', 'csv')
          : nomDeFichier(
              'Export',
              'Vue d’ensemble',
              'Bomoko na Mindule',
              'csv',
            );
      final file = File('${directory.path}${Platform.pathSeparator}$name');
      await file.writeAsBytes(bytes, flush: true);
      await _openGeneratedFile(file);
    }, 'Export généré.');
  }

  Future<void> _enrollTraining(_TrainingItem training) async {
    await _runAction(() async {
      await widget.authRepository.enrollTraining(training.id);
      training.joined = true;
    }, 'Inscription enregistrée.');
  }

  Future<void> _openTrainingPath(_TrainingItem training) async {
    setState(() => _busy = true);
    try {
      final data = await widget.authRepository.getTrainingPath(training.id);
      if (!mounted) return;
      final parts = (data['parts'] as List<dynamic>? ?? const []);
      final allChapters = parts
          .expand(
            (rawPart) =>
                (Map<String, dynamic>.from(rawPart as Map)['chapters']
                    as List<dynamic>? ??
                const []),
          )
          .map((raw) => Map<String, dynamic>.from(raw as Map))
          .toList();
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          maxChildSize: 0.96,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              Text(
                training.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                data['objective'] as String? ?? training.subtitle,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              for (final rawPart in parts)
                Builder(
                  builder: (context) {
                    final part = Map<String, dynamic>.from(rawPart as Map);
                    final chapters =
                        part['chapters'] as List<dynamic>? ?? const [];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ExpansionTile(
                        initiallyExpanded: chapters.any(
                          (raw) =>
                              !(Map<String, dynamic>.from(
                                        raw as Map,
                                      )['isCompleted']
                                      as bool? ??
                                  false),
                        ),
                        title: Text(part['title'] as String? ?? 'Partie'),
                        subtitle: Text(
                          '${(part['progressPercentage'] as num?)?.round() ?? 0}% terminé',
                        ),
                        children: [
                          for (final rawChapter in chapters)
                            Builder(
                              builder: (context) {
                                final chapter = Map<String, dynamic>.from(
                                  rawChapter as Map,
                                );
                                final complete =
                                    chapter['isCompleted'] as bool? ?? false;
                                return ListTile(
                                  leading: Icon(
                                    complete
                                        ? Icons.check_circle
                                        : Icons.play_circle_outline,
                                    color: complete
                                        ? BomokoTokens.dore
                                        : BomokoTokens.indigo700,
                                  ),
                                  title: Text(
                                    chapter['title'] as String? ?? 'Chapitre',
                                  ),
                                  subtitle: Text(
                                    chapter['summary'] as String? ??
                                        chapter['introduction'] as String? ??
                                        '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  onTap: () => _reserveAuxMembres(
                                    () => _openTrainingChapter(
                                      allChapters,
                                      allChapters.indexWhere(
                                        (item) => item['id'] == chapter['id'],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    );
                  },
                ),
              for (final rawQuiz
                  in (data['quizzes'] as List<dynamic>? ?? const []))
                Builder(
                  builder: (context) {
                    final quiz = Map<String, dynamic>.from(rawQuiz as Map);
                    return ListTile(
                      leading: const Icon(Icons.timer_outlined),
                      title: Text(
                        quiz['title'] as String? ?? 'Test chronométré',
                      ),
                      subtitle: Text(
                        '${quiz['timeLimitMinutes'] ?? 0} min · réussite à ${quiz['passingScorePercentage'] ?? 0} %',
                      ),
                      trailing: const Icon(Icons.play_arrow_rounded),
                      onTap: () => _reserveAuxMembres(
                        () => _startTrainingQuiz(quiz['id'] as String),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      );
    } catch (error) {
      _toast(_friendlyActionError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startTrainingQuiz(String quizId) async {
    await _runAction(() async {
      final attempt = await widget.authRepository.startTrainingQuiz(quizId);
      if (!mounted) return;
      final questions = (attempt['questions'] as List<dynamic>? ?? const [])
          .map((raw) => Map<String, dynamic>.from(raw as Map))
          .toList();
      final answers = <String, Set<String>>{};
      final freeText = <String, TextEditingController>{};
      final submitted = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setQuizState) => AlertDialog(
            title: Text(attempt['title'] as String? ?? 'Test chronométré'),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Temps limité : ${attempt['timeLimitMinutes'] ?? 0} minutes',
                    ),
                    const SizedBox(height: 12),
                    for (var index = 0; index < questions.length; index++)
                      Builder(
                        builder: (context) {
                          final question = questions[index];
                          final id = question['id'] as String;
                          final options =
                              question['options'] as List<dynamic>? ?? const [];
                          final multiple =
                              question['questionType'] == 'MultipleChoice';
                          if (options.isEmpty) {
                            final controller = freeText.putIfAbsent(
                              id,
                              TextEditingController.new,
                            );
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: TextField(
                                controller: controller,
                                decoration: InputDecoration(
                                  labelText:
                                      '${index + 1}. ${question['questionText'] ?? ''}',
                                ),
                              ),
                            );
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${index + 1}. ${question['questionText'] ?? ''}',
                                ),
                                for (final rawOption in options)
                                  Builder(
                                    builder: (context) {
                                      final option = Map<String, dynamic>.from(
                                        rawOption as Map,
                                      );
                                      final optionId = option['id'] as String;
                                      final selected =
                                          answers[id]?.contains(optionId) ??
                                          false;
                                      return multiple
                                          ? CheckboxListTile(
                                              value: selected,
                                              contentPadding: EdgeInsets.zero,
                                              title: Text(
                                                option['answerText']
                                                        as String? ??
                                                    '',
                                              ),
                                              onChanged: (value) =>
                                                  setQuizState(() {
                                                    final selectedOptions =
                                                        answers.putIfAbsent(
                                                          id,
                                                          () => <String>{},
                                                        );
                                                    value == true
                                                        ? selectedOptions.add(
                                                            optionId,
                                                          )
                                                        : selectedOptions
                                                              .remove(optionId);
                                                  }),
                                            )
                                          : ListTile(
                                              contentPadding: EdgeInsets.zero,
                                              leading: Icon(
                                                selected
                                                    ? Icons.radio_button_checked
                                                    : Icons.radio_button_off,
                                                color: selected
                                                    ? Theme.of(
                                                        context,
                                                      ).colorScheme.primary
                                                    : null,
                                              ),
                                              title: Text(
                                                option['answerText']
                                                        as String? ??
                                                    '',
                                              ),
                                              onTap: () => setQuizState(
                                                () => answers[id] = {optionId},
                                              ),
                                            );
                                    },
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Valider mes réponses'),
              ),
            ],
          ),
        ),
      );
      if (submitted != true) return;
      final result = await widget.authRepository.submitTrainingQuiz(
        (attempt['attemptId'] ?? attempt['id']) as String,
        questions
            .map(
              (question) => {
                'questionId': question['id'],
                'selectedOptionIds':
                    answers[question['id']]?.toList() ?? const <String>[],
                'selectedAnswerOptionIds':
                    answers[question['id']]?.toList() ?? const <String>[],
                'freeTextAnswer': freeText[question['id']]?.text.trim() ?? '',
              },
            )
            .toList(),
      );
      for (final controller in freeText.values) {
        controller.dispose();
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(result['status'] as String? ?? 'Résultat'),
          content: Text(
            '${result['percentage'] ?? 0} % · ${result['correctAnswers'] ?? 0} bonnes réponses.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
      await _loadModule();
    }, 'Test corrigé automatiquement.');
  }

  Future<void> _openTrainingChapter(
    List<Map<String, dynamic>> chapters,
    int initialIndex,
  ) async {
    if (initialIndex < 0 || initialIndex >= chapters.length || !mounted) return;
    var index = initialIndex;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setChapterState) {
          final chapter = chapters[index];
          final completed = chapter['isCompleted'] as bool? ?? false;
          final resources = chapter['resources'] as List<dynamic>? ?? const [];
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${index + 1}/${chapters.length} · ${chapter['title'] as String? ?? 'Chapitre'}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 10),
                    if ((chapter['introduction'] as String? ?? '')
                        .trim()
                        .isNotEmpty)
                      Text(chapter['introduction'] as String),
                    const SizedBox(height: 16),
                    Text(
                      chapter['content'] as String? ?? '',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    if ((chapter['summary'] as String? ?? '')
                        .trim()
                        .isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _BomokoCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _SectionLabel('À retenir'),
                            Text(chapter['summary'] as String),
                          ],
                        ),
                      ),
                    ],
                    if ((chapter['exercises'] as String? ?? '')
                        .trim()
                        .isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _BomokoCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _SectionLabel('Exercice'),
                            Text(chapter['exercises'] as String),
                          ],
                        ),
                      ),
                    ],
                    if (resources.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      const _SectionLabel('Ressources du chapitre'),
                      for (final rawResource in resources)
                        Builder(
                          builder: (context) {
                            final resource = Map<String, dynamic>.from(
                              rawResource as Map,
                            );
                            final url = resource['fileUrl'] as String? ?? '';
                            return Card(
                              child: ListTile(
                                leading: Icon(
                                  _trainingResourceIcon(
                                    resource['resourceType'] as String? ?? '',
                                  ),
                                ),
                                title: Text(
                                  resource['title'] as String? ?? 'Ressource',
                                ),
                                subtitle: Text(
                                  resource['description'] as String? ??
                                      resource['resourceType'] as String? ??
                                      '',
                                ),
                                trailing: const Icon(Icons.open_in_new),
                                onTap: url.trim().isEmpty
                                    ? null
                                    : () async {
                                        final uri = Uri.tryParse(url);
                                        if (uri == null ||
                                            !await launchUrl(
                                              uri,
                                              mode: LaunchMode
                                                  .externalApplication,
                                            )) {
                                          _toast(
                                            'Impossible d’ouvrir cette ressource.',
                                          );
                                        }
                                      },
                              ),
                            );
                          },
                        ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      icon: Icon(
                        completed
                            ? Icons.check_circle
                            : Icons.check_circle_outline,
                      ),
                      label: Text(
                        completed
                            ? 'Chapitre terminé'
                            : 'Marquer comme terminé',
                      ),
                      onPressed: completed
                          ? null
                          : () async {
                              try {
                                await widget.authRepository
                                    .completeTrainingChapter(
                                      chapter['id'] as String,
                                    );
                                chapter['isCompleted'] = true;
                                if (context.mounted) {
                                  setChapterState(() {});
                                  _toast('Progression enregistrée.');
                                }
                                await _loadModule();
                              } catch (error) {
                                _toast(
                                  error.toString().replaceFirst(
                                    'Exception: ',
                                    '',
                                  ),
                                );
                              }
                            },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: index == 0
                                ? null
                                : () => setChapterState(() => index -= 1),
                            child: const Text('← Précédent'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: index == chapters.length - 1
                                ? null
                                : () => setChapterState(() => index += 1),
                            child: const Text('Suivant →'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _trainingResourceIcon(String value) {
    final type = value.toLowerCase();
    if (type.contains('vid')) return Icons.play_circle_outline;
    if (type.contains('image')) return Icons.image_outlined;
    if (type.contains('audio')) return Icons.headphones_outlined;
    if (type.contains('pdf')) return Icons.picture_as_pdf_outlined;
    return Icons.attach_file_outlined;
  }

  Future<void> _openTrainingEditor([_TrainingItem? training]) async {
    final title = TextEditingController(text: training?.title ?? '');
    final level = TextEditingController(text: 'Débutant');
    final summary = TextEditingController(text: training?.subtitle ?? '');
    final url = TextEditingController(text: training?.url ?? '');
    final price = TextEditingController(
      text: training?.isPaid == true ? training!.price.toStringAsFixed(0) : '',
    );
    var isPaid = training?.isPaid ?? false;
    var currency = training?.currency ?? 'CDF';
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            training == null ? 'Créer une formation' : 'Modifier la formation',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Titre'),
                ),
                TextField(
                  controller: level,
                  decoration: const InputDecoration(
                    labelText: 'Niveau de difficulté',
                  ),
                ),
                TextField(
                  controller: summary,
                  decoration: const InputDecoration(labelText: 'Résumé'),
                ),
                TextField(
                  controller: url,
                  decoration: const InputDecoration(
                    labelText: 'Lien du contenu',
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Formation payante'),
                  subtitle: const Text(
                    'L’accès sera autorisé après validation du paiement Mobile Money.',
                  ),
                  value: isPaid,
                  onChanged: (value) => setDialogState(() => isPaid = value),
                ),
                if (isPaid) ...[
                  TextField(
                    controller: price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Prix'),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: currency,
                    decoration: const InputDecoration(labelText: 'Devise'),
                    items: const [
                      DropdownMenuItem(value: 'CDF', child: Text('CDF')),
                      DropdownMenuItem(value: 'USD', child: Text('USD')),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => currency = value ?? 'CDF'),
                  ),
                ],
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
              child: const Text('Publier'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true || title.text.trim().isEmpty) return;
    final parsedPrice = double.tryParse(price.text.replaceAll(',', '.')) ?? 0;
    if (isPaid && parsedPrice <= 0) {
      _toast('Indiquez un prix supérieur à zéro.');
      return;
    }
    await _runAction(() {
      final payload = UpsertTrainingPayload(
        title: title.text.trim(),
        level: level.text.trim(),
        summary: summary.text.trim(),
        contentUrl: url.text.trim(),
        contentType: 'PDF',
        quizQuestion: '',
        quizAnswer: '',
        attestationEnabled: true,
        isPublished: true,
        isPaid: isPaid,
        price: isPaid ? parsedPrice : 0,
        currency: currency,
      );
      return training == null
          ? widget.authRepository.createTraining(payload)
          : widget.authRepository.updateTraining(training.id, payload);
    }, 'Formation publiée.');
  }

  Future<void> _archiveTraining(_TrainingItem training) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Archiver cette formation ?',
      message:
          'Elle ne sera plus proposée dans le catalogue, mais les progressions déjà enregistrées seront préservées.',
      confirmLabel: 'Archiver',
      icon: Icons.archive_outlined,
    );
    if (!confirmed || !mounted) return;
    await _runAction(
      () => widget.authRepository.updateTrainingPublication(
        training.id,
        UpdateTrainingPublicationPayload(isPublished: false, isArchived: true),
      ),
      'Formation archivée.',
    );
  }

  Future<void> _deleteTraining(_TrainingItem training) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Supprimer cette formation ?',
      message:
          'Cette action retire la formation et peut affecter les parcours associés. Vérifiez qu’elle ne doit pas plutôt être archivée.',
      confirmLabel: 'Supprimer',
      icon: Icons.delete_forever_outlined,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _runAction(
      () => widget.authRepository.deleteTraining(training.id),
      'Formation supprimée.',
    );
  }

  Future<void> _openContributionPeriodEditor() async {
    final label = TextEditingController();
    final amount = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouvelle période de cotisation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: label,
              decoration: const InputDecoration(labelText: 'Libellé'),
            ),
            TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Montant dû'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Créer'),
          ),
        ],
      ),
    );
    final value = num.tryParse(amount.text.trim());
    if (submitted != true || label.text.trim().isEmpty || value == null) return;
    final start = DateTime.now();
    await _runAction(
      () => widget.authRepository.createContributionPeriod(
        UpsertContributionPeriodPayload(
          label: label.text.trim(),
          amountDue: value,
          startsOn: start,
          endsOn: DateTime(start.year, start.month + 1, start.day),
          isActive: true,
        ),
      ),
      'Période créée.',
    );
  }

  Future<void> _openFinancialOperationEditor() async {
    final description = TextEditingController();
    final amount = TextEditingController();
    final beneficiary = TextEditingController();
    final reference = TextEditingController();
    final proofUrl = TextEditingController();
    var category = 'Frais de gestion';
    var currency = 'CDF';
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Enregistrer une dépense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Catégorie'),
                  items:
                      const [
                            'Frais de gestion',
                            'Secours / aides sociales',
                            'Frais de réception et d’organisation',
                            'Autres dépenses autorisées',
                          ]
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                  onChanged: (value) =>
                      setDialogState(() => category = value ?? category),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: description,
                  decoration: const InputDecoration(
                    labelText: 'Objet de la dépense',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Montant'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: currency,
                  decoration: const InputDecoration(labelText: 'Devise'),
                  items: const ['CDF', 'USD']
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => currency = value ?? currency),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: beneficiary,
                  decoration: const InputDecoration(
                    labelText: 'Bénéficiaire (facultatif)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reference,
                  decoration: const InputDecoration(
                    labelText: 'Référence Mobile Money / facture',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: proofUrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'URL du justificatif',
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
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    final parsedAmount = num.tryParse(amount.text.trim().replaceAll(',', '.'));
    if (submitted != true) return;
    if (description.text.trim().isEmpty ||
        parsedAmount == null ||
        parsedAmount <= 0) {
      _toast('L’objet et un montant supérieur à zéro sont obligatoires.');
      return;
    }
    await _runAction(
      () => widget.authRepository.createFinancialOperation(
        CreateFinancialOperationPayload(
          direction: 'Expense',
          category: category,
          description: description.text.trim(),
          amount: parsedAmount,
          currency: currency,
          beneficiary: beneficiary.text.trim(),
          reference: reference.text.trim(),
          proofUrl: proofUrl.text.trim(),
        ),
      ),
      'Dépense enregistrée et transmise pour validation.',
    );
  }

  Future<void> _setPaymentStatus(_PaymentItem payment, String status) async {
    await _runAction(
      () => widget.authRepository.updateContributionPaymentStatus(
        payment.id,
        UpdateContributionPaymentStatusPayload(
          status: status,
          note: 'Traitement mobile par le comité.',
        ),
      ),
      'Paiement $status.',
    );
  }

  Future<void> _setFinancialOperationStatus(
    FinancialOperationDto operation,
    String status,
  ) async {
    await _runAction(
      () => widget.authRepository.updateFinancialOperationStatus(
        operation.id,
        UpdateFinancialOperationStatusPayload(
          status: status,
          comment: 'Validation enregistrée depuis l’application Bomoko.',
        ),
      ),
      'Opération financière mise à jour.',
    );
  }

  Future<void> _openPaymentMethodEditor() async {
    final current = _selectedPaymentMethod;
    final displayName = TextEditingController(text: current.displayName);
    final checkoutBaseUrl = TextEditingController(
      text: current.checkoutBaseUrl,
    );
    final publicKey = TextEditingController(text: current.publicKey);
    final apiKey = TextEditingController();
    final webhookSecret = TextEditingController();
    final callbackUrl = TextEditingController(text: current.callbackUrl);
    final currency = TextEditingController(text: current.currency);
    final instructions = TextEditingController(text: current.instructions);
    var providerName = current.providerName;
    var enabled = current.isEnabled;
    var showApiKey = false;
    var isTestMode = current.isTestMode;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Configurer un moyen de paiement'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: displayName,
                  decoration: const InputDecoration(labelText: 'Nom affiché'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: providerName,
                  decoration: const InputDecoration(labelText: 'Fournisseur'),
                  items:
                      const [
                            'M-Pesa',
                            'Orange Money',
                            'Airtel Money',
                            'Portefeuille bancaire',
                            'Banque',
                            'Espèces',
                          ]
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                  onChanged: (value) => setDialogState(
                    () => providerName = value ?? providerName,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: checkoutBaseUrl,
                  decoration: const InputDecoration(
                    labelText: 'URL checkout / API',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: publicKey,
                  decoration: const InputDecoration(
                    labelText: 'Clé publique / marchand',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: apiKey,
                  obscureText: !showApiKey,
                  decoration:
                      const InputDecoration(
                        labelText: 'Clé API secrète',
                        helperText:
                            'Laisser vide pour conserver la clé existante.',
                      ).copyWith(
                        suffixIcon: BomokoPasswordEye(
                          visible: showApiKey,
                          onPressed: () =>
                              setDialogState(() => showApiKey = !showApiKey),
                        ),
                      ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: webhookSecret,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Secret de signature webhook',
                    helperText:
                        'Laisser vide pour conserver le secret existant.',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: callbackUrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'URL de retour / notification',
                    helperText:
                        'Adresse appelée après le paiement Mobile Money.',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: currency,
                  decoration: const InputDecoration(labelText: 'Devise'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: instructions,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Instructions membre',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Disponible aux membres'),
                  value: enabled,
                  onChanged: (value) => setDialogState(() => enabled = value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mode test'),
                  subtitle: const Text(
                    'À désactiver uniquement après la validation du prestataire Mobile Money.',
                  ),
                  value: isTestMode,
                  onChanged: (value) =>
                      setDialogState(() => isTestMode = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    if (submitted != true) {
      return;
    }

    final name = displayName.text.trim().isEmpty
        ? providerName
        : displayName.text.trim();
    final id = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');

    setState(() => _busy = true);
    try {
      final methods = await widget.authRepository
          .upsertContributionPaymentMethod(
            UpsertContributionPaymentMethodPayload(
              id: id.isEmpty ? 'mobile-money' : id,
              displayName: name,
              providerName: providerName,
              channel:
                  providerName == 'M-Pesa' ||
                      providerName == 'Orange Money' ||
                      providerName == 'Airtel Money'
                  ? 'Mobile money'
                  : providerName,
              currency: currency.text.trim().isEmpty
                  ? 'CDF'
                  : currency.text.trim(),
              checkoutBaseUrl: checkoutBaseUrl.text.trim(),
              publicKey: publicKey.text.trim(),
              apiKey: apiKey.text.trim(),
              webhookSecret: webhookSecret.text.trim(),
              callbackUrl: callbackUrl.text.trim(),
              isTestMode: isTestMode,
              isEnabled: enabled,
              instructions: instructions.text.trim(),
            ),
          );
      setState(() {
        _paymentMethods
          ..clear()
          ..addAll(methods.where((method) => method.isEnabled));
        _paymentMode = _paymentMethods.isNotEmpty
            ? _paymentMethods.first.id
            : _paymentMode;
      });
      _toast('Moyen de paiement configuré.');
    } catch (error) {
      _toast(_friendlyActionError(error));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openDocumentEditor([_DocumentItem? document]) async {
    final title = TextEditingController(text: document?.title ?? '');
    final category = TextEditingController(
      text: document?.category ?? 'Divers',
    );
    final year = TextEditingController(
      text: document?.date ?? '${DateTime.now().year}',
    );
    final version = TextEditingController(text: document?.size ?? '1.0');
    final url = TextEditingController(text: document?.url ?? '');
    var archived = false;
    PlatformFile? selectedFile;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text('Modifier le document'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Titre'),
                ),
                TextField(
                  controller: category,
                  decoration: const InputDecoration(labelText: 'Catégorie'),
                ),
                TextField(
                  controller: year,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Année'),
                ),
                TextField(
                  controller: version,
                  decoration: const InputDecoration(labelText: 'Version'),
                ),
                TextField(
                  controller: url,
                  decoration: const InputDecoration(
                    labelText: 'Lien du fichier (facultatif)',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await FilePicker.platform.pickFiles(
                      withData: true,
                      type: FileType.custom,
                      allowedExtensions: const [
                        'pdf',
                        'doc',
                        'docx',
                        'xls',
                        'xlsx',
                        'ppt',
                        'pptx',
                      ],
                    );
                    if (picked == null || picked.files.isEmpty) return;
                    setModalState(() => selectedFile = picked.files.single);
                  },
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text(
                    selectedFile == null
                        ? 'Joindre un document'
                        : selectedFile!.name,
                  ),
                ),
                SwitchListTile(
                  value: archived,
                  onChanged: (value) => setModalState(() => archived = value),
                  title: const Text('Archiver'),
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
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true ||
        title.text.trim().isEmpty ||
        (url.text.trim().isEmpty && selectedFile?.bytes == null)) {
      if (mounted && title.text.trim().isNotEmpty) {
        _toast('Ajoutez un fichier ou renseignez son lien.');
      }
      return;
    }
    final payload = UpsertDocumentPayload(
      title: title.text.trim(),
      category: category.text.trim(),
      year: int.tryParse(year.text.trim()) ?? DateTime.now().year,
      version: version.text.trim(),
      fileUrl: url.text.trim(),
      accessRole: '',
      isArchived: archived,
      isPublished: !archived,
    );
    await _runAction(() async {
      var documentId = document?.id ?? '';
      if (document == null) {
        final created = await widget.authRepository.createDocument(payload);
        documentId = created.id;
      } else {
        await widget.authRepository.updateDocument(document.id, payload);
      }
      if (selectedFile?.bytes case final bytes?) {
        await widget.authRepository.uploadDocumentFile(
          id: documentId,
          bytes: bytes,
          fileName: selectedFile!.name,
        );
      }
    }, 'Document enregistré.');
  }

  Future<void> _deleteDocument(_DocumentItem document) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Supprimer ce document ?',
      message:
          'Le document officiel sera retiré de la bibliothèque documentaire.',
      confirmLabel: 'Supprimer',
      icon: Icons.delete_forever_outlined,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _runAction(
      () => widget.authRepository.deleteDocument(document.id),
      'Document supprimé.',
    );
  }

  Future<void> _openAlbumEditor([CommunityItemDto? album]) async {
    final title = TextEditingController(text: album?.title ?? '');
    final event = TextEditingController(text: album?.subtitle ?? '');
    final cover = TextEditingController(text: album?.url ?? '');
    final description = TextEditingController(text: album?.description ?? '');
    PlatformFile? coverFile;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(album == null ? 'Créer un album' : 'Modifier l’album'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Titre'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: event,
                  decoration: const InputDecoration(labelText: 'Événement'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: description,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 10),
                if (album == null)
                  OutlinedButton.icon(
                    onPressed: () async {
                      final result = await FilePicker.platform.pickFiles(
                        type: FileType.image,
                        withData: false,
                      );
                      if (result != null) {
                        setModalState(() => coverFile = result.files.single);
                      }
                    },
                    icon: const Icon(Icons.image_outlined),
                    label: Text(
                      coverFile?.name ?? 'Choisir l’image de couverture',
                    ),
                  )
                else
                  TextField(
                    controller: cover,
                    decoration: const InputDecoration(
                      labelText: 'URL de couverture',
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
              onPressed: () {
                if (title.text.trim().isEmpty ||
                    (album == null && coverFile == null)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Renseignez le titre et choisissez une couverture.',
                      ),
                    ),
                  );
                  return;
                }
                Navigator.pop(context, true);
              },
              child: Text(album == null ? 'Créer' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true || title.text.trim().isEmpty) return;
    await _runAction(() {
      if (album == null) {
        final file = coverFile!;
        return widget.authRepository.createGalleryAlbumWithCover(
          title: title.text.trim(),
          eventName: event.text.trim(),
          description: description.text.trim(),
          fileName: file.name,
          filePath: file.path ?? '',
          bytes: file.bytes,
        );
      }
      final payload = UpsertGalleryAlbumPayload(
        title: title.text.trim(),
        eventName: event.text.trim(),
        coverUrl: cover.text.trim(),
        isFeatured: false,
        eventDateUtc: DateTime.now(),
      );
      return widget.authRepository.updateGalleryAlbum(album.id, payload);
    }, album == null ? 'Album créé.' : 'Album modifié.');
  }

  Future<void> _deleteAlbum(CommunityItemDto album) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Supprimer cet album ?',
      message:
          'L’album sera retiré de la médiathèque. Vérifiez les médias qui lui sont associés avant de continuer.',
      confirmLabel: 'Supprimer',
      icon: Icons.photo_album_outlined,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _runAction(
      () => widget.authRepository.deleteGalleryAlbum(album.id),
      'Album supprimé.',
    );
  }

  Future<void> _openGalleryMediaEditor([String? selectedAlbumId]) async {
    final title = TextEditingController();
    final url = TextEditingController();
    var albumId = selectedAlbumId ?? _albums.first.id;
    var selectedFiles = <File>[];
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: const Text('Ajouter un média'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: albumId,
                items: _albums
                    .map(
                      (album) => DropdownMenuItem(
                        value: album.id,
                        child: Text(album.title),
                      ),
                    )
                    .toList(),
                onChanged: (value) =>
                    setModalState(() => albumId = value ?? albumId),
                decoration: const InputDecoration(labelText: 'Album'),
              ),
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Titre'),
              ),
              TextField(
                controller: url,
                decoration: const InputDecoration(
                  labelText: 'URL du média (facultatif)',
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final result = await FilePicker.platform.pickFiles(
                    type: FileType.media,
                    allowMultiple: true,
                  );
                  final files =
                      result?.files
                          .where((item) => item.path != null)
                          .map((item) => File(item.path!))
                          .toList() ??
                      <File>[];
                  setModalState(() => selectedFiles = files);
                },
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(
                  selectedFiles.isEmpty
                      ? 'Choisir des photos ou vidéos'
                      : accorder(
                          '${selectedFiles.length} fichier(s) sélectionné(s)',
                        ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true ||
        (selectedFiles.isEmpty &&
            (title.text.trim().isEmpty || url.text.trim().isEmpty))) {
      return;
    }
    await _runAction(() {
      if (selectedFiles.isNotEmpty) {
        return widget.authRepository.uploadGalleryMediaBatch(
          albumId: albumId,
          files: selectedFiles,
        );
      }
      return widget.authRepository.createGalleryMedia(
        UpsertGalleryMediaPayload(
          albumId: albumId,
          title: title.text.trim(),
          mediaType: 'Image',
          mediaUrl: url.text.trim(),
          sortOrder: 0,
        ),
      );
    }, selectedFiles.isNotEmpty ? 'Médias ajoutés.' : 'Média ajouté.');
  }

  Future<void> _openPollEditor([_PollItem? poll]) async {
    final questions = poll == null
        ? [_PollQuestionDraft()]
        : poll.questions
              .map(
                (item) => _PollQuestionDraft(
                  text: item.text,
                  options: item.options
                      .map((option) => option.label ?? '')
                      .join('\n'),
                  multiple: item.allowMultipleSelections,
                ),
              )
              .toList();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            poll == null ? 'Créer un sondage' : 'Modifier le sondage',
          ),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var index = 0; index < questions.length; index++) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFFFF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFDFE2F0)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Question ${index + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (questions.length > 1)
                                IconButton(
                                  tooltip: 'Retirer la question',
                                  onPressed: () => setDialogState(() {
                                    questions.removeAt(index).dispose();
                                  }),
                                  icon: const Icon(Icons.close_rounded),
                                ),
                            ],
                          ),
                          TextField(
                            controller: questions[index].text,
                            decoration: const InputDecoration(
                              labelText: 'Intitulé de la question',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: questions[index].options,
                            minLines: 3,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              labelText: 'Réponses proposées',
                              helperText:
                                  'Une réponse par ligne, au minimum deux.',
                            ),
                          ),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Autoriser plusieurs réponses'),
                            value: questions[index].multiple,
                            onChanged: (value) => setDialogState(
                              () => questions[index].multiple = value == true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    onPressed: () => setDialogState(
                      () => questions.add(_PollQuestionDraft()),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Ajouter une question'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true) {
      for (final item in questions) {
        item.dispose();
      }
      return;
    }
    final payloadQuestions = questions
        .map(
          (item) => UpsertPollQuestionPayload(
            text: item.text.text.trim(),
            allowMultipleSelections: item.multiple,
            options: item.options.text
                .split(RegExp(r'[\r\n]+'))
                .map((value) => value.trim())
                .where((value) => value.isNotEmpty)
                .toList(),
          ),
        )
        .toList();
    final invalid = payloadQuestions.any(
      (item) => item.text.isEmpty || item.options.length < 2,
    );
    if (invalid) {
      _toast(
        'Chaque question doit contenir un intitulé et au moins deux réponses.',
      );
      for (final item in questions) {
        item.dispose();
      }
      return;
    }
    await _runAction(() {
      final firstQuestion = payloadQuestions.first;
      if (poll == null) {
        return widget.authRepository.createPoll(
          CreatePollPayload(
            question: firstQuestion.text,
            audience: 'Tous',
            resultsVisible: true,
            allowMultipleVotes: firstQuestion.allowMultipleSelections,
            closesAtUtc: DateTime.now().add(const Duration(days: 7)),
            options: firstQuestion.options,
            questions: payloadQuestions,
          ),
        );
      }
      return widget.authRepository.updatePoll(
        poll.id,
        UpdatePollPayload(
          question: firstQuestion.text,
          audience: 'Tous',
          isOpen: true,
          isArchived: false,
          allowMultipleVotes: firstQuestion.allowMultipleSelections,
          resultsVisible: true,
          options: firstQuestion.options,
          questions: payloadQuestions,
        ),
      );
    }, 'Sondage ouvert.');
    for (final item in questions) {
      item.dispose();
    }
  }

  Future<void> _closePoll(_PollItem poll) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Clôturer ce sondage ?',
      message:
          'Les membres ne pourront plus modifier leur vote après la clôture.',
      confirmLabel: 'Clôturer',
      icon: Icons.how_to_vote_outlined,
    );
    if (!confirmed || !mounted) return;
    await _runAction(
      () => widget.authRepository.updatePollStatus(
        poll.id,
        UpdatePollStatusPayload(isOpen: false, isArchived: false),
      ),
      'Sondage clôturé.',
    );
  }

  Future<void> _deletePoll(_PollItem poll) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Supprimer ce sondage ?',
      message:
          'Le sondage, ses questions et les votes associés seront définitivement supprimés.',
      confirmLabel: 'Supprimer',
      icon: Icons.delete_forever_outlined,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _runAction(
      () => widget.authRepository.deletePoll(poll.id),
      'Sondage supprimé.',
    );
  }

  Future<void> _voteInPoll(_PollItem poll) async {
    final selections = <String, Set<String>>{
      for (final question in poll.questions)
        question.id: question.selectedOptionIds.toSet(),
    };
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(sheetContext).viewInsets.bottom + 20,
            ),
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * .78,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    poll.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: BomokoTokens.indigo900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text('Répondez à chaque question puis validez.'),
                  const Divider(height: 28),
                  Expanded(
                    child: ListView.separated(
                      itemCount: poll.questions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (_, questionIndex) {
                        final question = poll.questions[questionIndex];
                        final selected = selections[question.id] ?? <String>{};
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFFFF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFDFE2F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${questionIndex + 1}. ${question.text}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              if (question.allowMultipleSelections)
                                const Padding(
                                  padding: EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Plusieurs réponses possibles',
                                    style: TextStyle(color: Color(0xFF5D587A)),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              for (final option in question.options)
                                if (question.allowMultipleSelections)
                                  CheckboxListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(option.label ?? ''),
                                    value: selected.contains(option.id),
                                    onChanged: (checked) => setSheetState(() {
                                      if (checked == true) {
                                        selected.add(option.id);
                                      } else {
                                        selected.remove(option.id);
                                      }
                                      selections[question.id] = selected;
                                    }),
                                  )
                                else
                                  CheckboxListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(option.label ?? ''),
                                    value: selected.contains(option.id),
                                    onChanged: (_) => setSheetState(() {
                                      selections[question.id] = <String>{
                                        option.id,
                                      };
                                    }),
                                  ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(sheetContext, true),
                      child: Text(
                        poll.voted
                            ? 'Mettre à jour mon vote'
                            : 'Valider mes réponses',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (submitted != true) return;
    if (poll.questions.any(
      (question) => (selections[question.id] ?? const <String>{}).isEmpty,
    )) {
      _toast('Répondez à toutes les questions avant de valider.');
      return;
    }
    await _runAction(() async {
      for (final question in poll.questions) {
        await widget.authRepository.votePoll(
          pollId: poll.id,
          questionId: question.id,
          optionIds: (selections[question.id] ?? const <String>{}).toList(),
        );
      }
      poll.voted = true;
    }, poll.voted ? 'Votre vote a été modifié.' : 'Vote enregistré.');
  }

  Future<void> _submitStudioProject() async {
    if (_studioTitle.trim().isEmpty || _studioDescription.trim().isEmpty) {
      _toast('Indiquez le titre et une présentation du projet.');
      return;
    }
    final profile = widget.profile ?? _emptyModuleProfile();
    final choirName = profile.choirName.trim().isNotEmpty
        ? profile.choirName.trim()
        : (profile.fullName.trim().isNotEmpty
              ? profile.fullName.trim()
              : 'Membre Bomoko');
    final files = _studioFiles
        .where((file) => file.bytes != null)
        .map((file) => MapEntry(file.name, file.bytes!))
        .toList();
    await _runAction(
      () async {
        final created = await widget.authRepository.submitStudioProject(
          UpsertStudioProjectPayload(
            title: _studioTitle.trim(),
            choirName: choirName,
            description: '$_studioType — ${_studioDescription.trim()}',
            projectFileUrl: _studioFileUrl.trim(),
          ),
        );
        if (files.isNotEmpty) {
          await widget.authRepository.uploadStudioProjectFiles(
            id: created.id,
            files: files,
          );
        }
      },
      files.isEmpty
          ? 'Projet studio soumis.'
          : 'Projet studio et pièces jointes transmis.',
    );
    if (mounted) {
      setState(() {
        _showStudioForm = false;
        _studioTitle = '';
        _studioDescription = '';
        _studioFileUrl = '';
        _studioFiles.clear();
      });
    }
  }

  Future<void> _downloadContributionStatement() async {
    await _runAction(() async {
      final bytes = await widget.authRepository.downloadContributionStatement();
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}${Platform.pathSeparator}${nomDeFichier('Relevé', 'Mes cotisations', widget.profile?.fullName ?? '', 'pdf')}',
      );
      await file.writeAsBytes(bytes, flush: true);
      await _openGeneratedFile(file);
    }, 'Relevé PDF généré.');
  }

  Future<void> _openStudioReview(_StudioProject project) async {
    final decision = TextEditingController();
    var status = project.status;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text('Traiter ${project.title}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: status,
                items:
                    const [
                          'Soumis',
                          'En analyse artistique',
                          'En validation liturgique',
                          'Accepté',
                          'Planifié',
                          'Enregistré',
                          'Mixage / mastering',
                          'Publié',
                          'Refusé',
                          'Archivé',
                        ]
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                onChanged: (value) =>
                    setModalState(() => status = value ?? status),
                decoration: const InputDecoration(labelText: 'Statut'),
              ),
              TextField(
                controller: decision,
                decoration: const InputDecoration(
                  labelText: 'Décision liturgique',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true) return;
    await _runAction(
      () => widget.authRepository.updateStudioProjectStatus(
        project.id,
        UpdateStudioProjectStatusPayload(
          status: status,
          liturgicalDecision: decision.text.trim(),
          contractFileUrl: '',
        ),
      ),
      'Projet studio mis à jour.',
    );
  }

  Future<void> _archiveStudioProject(_StudioProject project) async {
    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Archiver ce projet Studio ?',
      message:
          'Le projet quittera le suivi actif, mais ses fichiers, décisions et étapes resteront consultables dans l’historique.',
      confirmLabel: 'Archiver',
      icon: Icons.archive_outlined,
    );
    if (!confirmed || !mounted) return;
    await _runAction(
      () => widget.authRepository.archiveStudioProject(project.id),
      'Projet studio archivé.',
    );
  }
}

/// Mêmes intitulés que sur le site.
(String, String, String) _entete(BomokoModuleKind kind) => switch (kind) {
  BomokoModuleKind.formations => (
    'Formations et masterclasses',
    'Progressez à votre rythme',
    'Suivez les chapitres dans l’ordre, retrouvez votre progression, passez '
        'les tests et obtenez votre attestation.',
  ),
  BomokoModuleKind.cotisations => (
    'Cotisations',
    'Mes cotisations',
    'Consultez vos échéances, vos paiements en cours et votre historique, et '
        'téléchargez votre relevé.',
  ),
  BomokoModuleKind.documents => (
    'Documents officiels',
    'Documents de la communauté',
    'Consultez et téléchargez les documents publiés, ainsi que leurs versions '
        'précédentes.',
  ),
  BomokoModuleKind.galerie => (
    'Galerie',
    'Nos souvenirs en images',
    'Ouvrez un album pour voir ses photos et ses vidéos. Certains albums sont '
        'réservés aux membres.',
  ),
  BomokoModuleKind.sondages => (
    'Sondages et votes',
    'Donnez votre avis',
    'Répondez aux consultations en cours. Vous pouvez modifier votre vote '
        'jusqu’à la clôture et voir les résultats une fois publiés.',
  ),
  BomokoModuleKind.studioLabel => (
    'Studio et Label Bomoko',
    'Enregistrez vos œuvres',
    'Présentez votre projet et suivez chaque étape, de l’avis artistique et '
        'de la validation liturgique jusqu’à la publication.',
  ),
  BomokoModuleKind.communication => (
    'Communication',
    'Annonces de la communauté',
    'Lisez les annonces par thème et participez aux échanges lorsque les '
        'commentaires sont ouverts.',
  ),
  BomokoModuleKind.executif => (
    'Administration',
    'Vue d’ensemble',
    'Ce qui attend une décision et l’état de la plateforme.',
  ),
};

const _etapesStudio = [
  'Soumis',
  'En analyse artistique',
  'En validation liturgique',
  'Accepté',
  'Planifié',
  'Enregistré',
  'Mixage / mastering',
  'Publié',
];

/// Rétablit les accents perdus dans trois formations déjà enregistrées.
String _repare(String texte) =>
    const {
      'Avanc?': 'Avancé',
      'D?butant': 'Débutant',
      'Interm?diaire': 'Intermédiaire',
      'Direction chorale avanc?e': 'Direction chorale avancée',
      '?chauffement, placement vocal et hygi?ne de voix pour chorales.':
          'Échauffement, placement vocal et hygiène de la voix pour les chorales.',
      'Solf?ge pratique, lecture de partitions et rep?res pour r?p?tition.':
          'Solfège pratique, lecture de partitions et repères pour la répétition.',
      'Techniques de direction, respiration collective et conduite des entr?es.':
          'Techniques de direction, respiration collective et conduite des entrées.',
    }[texte] ??
    texte;

/// Extension du fichier désigné par une adresse, sans ses paramètres.
String _extension(String adresse) {
  final nom = Uri.tryParse(adresse)?.path.split('/').last ?? '';
  final point = nom.lastIndexOf('.');
  final extension = point < 0 ? '' : nom.substring(point + 1);
  return extension.isEmpty || extension.length > 5
      ? 'PDF'
      : extension.toUpperCase();
}

class _BomokoCard extends StatelessWidget {
  const _BomokoCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BomokoTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: BomokoTokens.neutral200.withValues(alpha: .55),
        ),
      ),
      child: child,
    );
  }
}

/// Image d'une formation, ou voûte violette quand elle n'en a pas.
class _TrainingCover extends StatelessWidget {
  const _TrainingCover({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    const defaut = CustomPaint(
      painter: VoutePainter(),
      child: Center(
        child: BmkIcon(
          BmkIcone.formation,
          taille: 44,
          couleur: BomokoTokens.gold500,
        ),
      ),
    );
    return SizedBox(
      height: 150,
      width: double.infinity,
      child: imageUrl.isEmpty
          ? defaut
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              cacheWidth: 900,
              errorBuilder: (_, _, _) => defaut,
            ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall!.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _TinyChip extends StatelessWidget {
  const _TinyChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: BomokoTokens.surfaceStrong,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall!.copyWith(
        color: BomokoTokens.textSecondary,
        fontWeight: FontWeight.w800,
        letterSpacing: .6,
      ),
    );
  }
}

/// Couverture d'album : photo, titre et nombre de médias sur aplat violet.
class _AlbumCard extends StatelessWidget {
  const _AlbumCard({
    required this.titre,
    required this.medias,
    required this.couverture,
    required this.onTap,
    this.menu,
  });

  final String titre;
  final int medias;
  final String couverture;
  final VoidCallback onTap;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Material(
      color: BomokoTokens.indigo800,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 170,
              child: couverture.isEmpty
                  ? const CustomPaint(painter: VoutePainter())
                  : Image.network(
                      couverture,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -.6),
                      cacheWidth: 900,
                      errorBuilder: (_, _, _) =>
                          const CustomPaint(painter: VoutePainter()),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titre,
                          style: styles.titleMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          accorder('$medias média(s)'),
                          style: styles.bodySmall?.copyWith(
                            color: BomokoTokens.clairSurViolet,
                          ),
                        ),
                      ],
                    ),
                  ),
                  menu ??
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: BmkIcon(
                          BmkIcone.chevron,
                          couleur: BomokoTokens.gold500,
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

/// Photos en plein écran, que l'on fait défiler du doigt.
class _Visionneuse extends StatefulWidget {
  const _Visionneuse({
    required this.medias,
    required this.depart,
    required this.adresse,
    required this.onVue,
    required this.onLire,
    required this.onAimer,
    required this.onTelecharger,
  });

  final List<GalleryMediaDto> medias;
  final int depart;
  final String Function(String) adresse;
  final ValueChanged<int> onVue;
  final ValueChanged<GalleryMediaDto> onLire;
  final Future<void> Function(int) onAimer;
  final void Function(BuildContext, GalleryMediaDto) onTelecharger;

  @override
  State<_Visionneuse> createState() => _VisionneuseState();
}

class _VisionneuseState extends State<_Visionneuse> {
  late final PageController _pages = PageController(initialPage: widget.depart);
  late int _rang = widget.depart;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final media = widget.medias[_rang];
    return Scaffold(
      backgroundColor: BomokoTokens.encre,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    '${_rang + 1} / ${widget.medias.length}',
                    style: styles.labelLarge?.copyWith(color: Colors.white),
                  ),
                ),
                IconButton(
                  tooltip: 'Fermer',
                  onPressed: () => Navigator.pop(context),
                  icon: const BmkIcon(
                    BmkIcone.fermer,
                    taille: 26,
                    couleur: Colors.white,
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: widget.medias.length,
                onPageChanged: (rang) {
                  setState(() => _rang = rang);
                  widget.onVue(rang);
                },
                itemBuilder: (_, rang) => _contenu(widget.medias[rang]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                children: [
                  Text(
                    media.albumTitle,
                    textAlign: TextAlign.center,
                    style: styles.bodyMedium?.copyWith(
                      color: BomokoTokens.clairSurViolet,
                    ),
                  ),
                  if (media.description.isNotEmpty)
                    Text(
                      media.description,
                      textAlign: TextAlign.center,
                      style: styles.bodySmall?.copyWith(color: Colors.white),
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (media.allowLike)
                        _bouton(
                          BmkIcone.coeur,
                          media.likeCount == 0
                              ? 'Aimer'
                              : 'Aimer · ${media.likeCount}',
                          () async {
                            await widget.onAimer(_rang);
                            if (mounted) setState(() {});
                          },
                        ),
                      if (media.allowShare)
                        _bouton(
                          BmkIcone.whatsapp,
                          'WhatsApp',
                          () => envoyerWhatsApp(
                            context,
                            '*${media.albumTitle}*\n'
                            'https://bomokonamindule.com/galerie/?media=${media.id}',
                          ),
                        ),
                      if (media.allowDownload)
                        _bouton(
                          BmkIcone.telecharger,
                          'Télécharger',
                          () => widget.onTelecharger(context, media),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contenu(GalleryMediaDto media) {
    if (_BomokoModuleScreenState._estVideo(media)) {
      return Center(
        child: BmkBoutonOrange(
          texte: 'Lire la vidéo',
          onPressed: () => widget.onLire(media),
        ),
      );
    }
    return InteractiveViewer(
      maxScale: 5,
      child: Image.network(
        widget.adresse(media.mediaUrl),
        fit: BoxFit.contain,
        loadingBuilder: (_, image, etat) => etat == null
            ? image
            : const Center(
                child: CircularProgressIndicator(color: BomokoTokens.gold500),
              ),
        errorBuilder: (_, _, _) => const Center(
          child: Text(
            'Photo indisponible.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _bouton(BmkIcone icone, String texte, VoidCallback onPressed) =>
      TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.white.withValues(alpha: .14),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        onPressed: onPressed,
        icon: BmkIcon(icone, taille: 18, couleur: Colors.white),
        label: Text(texte),
      );
}

class _FinanceStat extends StatelessWidget {
  const _FinanceStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: BomokoTokens.neutral050,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    ),
  );
}

class _TrainingItem {
  _TrainingItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.level,
    required this.lessons,
    required this.url,
    this.isPaid = false,
    this.price = 0,
    this.currency = 'CDF',
    this.paymentStatus = 'Non requis',
    this.coverImageUrl = '',
    this.category = '',
    this.trainer = '',
  });

  final String id;
  final String title;
  final String subtitle;
  final int progress;
  final String level;
  final String lessons;
  final String url;
  final bool isPaid;
  final double price;
  final String currency;
  final String coverImageUrl;
  final String category;
  final String trainer;
  String paymentStatus;
  bool joined = false;

  bool get paymentRequired =>
      isPaid &&
      !RegExp(r'payé|paid', caseSensitive: false).hasMatch(paymentStatus);
}

class _PaymentItem {
  const _PaymentItem({
    required this.id,
    required this.year,
    required this.amount,
    required this.status,
    required this.date,
    required this.url,
  });

  final String id;
  final String year;
  final String amount;
  final String status;
  final String date;
  final String url;
}

class _DocumentItem {
  const _DocumentItem({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.size,
    required this.url,
  });

  final String id;
  final String title;
  final String category;
  final String date;
  final String size;
  final String url;
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({
    required this.document,
    this.onPreview,
    this.onDownload,
    this.onEdit,
    this.onDelete,
  });

  final _DocumentItem document;
  final VoidCallback? onPreview;
  final VoidCallback? onDownload;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return BmkCarte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: BomokoTokens.indigo800,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  document.url.isEmpty ? 'DOC' : _extension(document.url),
                  style: styles.labelSmall?.copyWith(color: Colors.white),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (document.category.isNotEmpty)
                      Text(
                        document.category,
                        style: styles.labelMedium?.copyWith(
                          color: BomokoTokens.brun,
                        ),
                      ),
                    Text(document.title, style: styles.titleMedium),
                    if (document.size.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(document.size, style: styles.bodySmall),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (onPreview == null)
            Text('Fichier non disponible.', style: styles.bodySmall)
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton(
                  onPressed: onPreview,
                  child: const Text('Lire le document'),
                ),
                OutlinedButton(
                  onPressed: onDownload,
                  child: const Text('Télécharger'),
                ),
              ],
            ),
          if (onEdit != null) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                TextButton(onPressed: onEdit, child: const Text('Modifier')),
                TextButton(onPressed: onDelete, child: const Text('Supprimer')),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PollItem {
  _PollItem({
    required this.id,
    required this.title,
    required this.endDate,
    required this.percent,
    required this.options,
    required this.questions,
    required this.isOpen,
    this.audience = '',
    this.cloture,
    this.resultats = false,
  });

  final String id;
  final String title;
  final String endDate;
  final int percent;
  final List<PollOptionDto> options;
  final List<PollQuestionDto> questions;
  final bool isOpen;
  final String audience;
  final DateTime? cloture;
  final bool resultats;
  bool voted = false;
}

class _PollQuestionDraft {
  _PollQuestionDraft({
    String text = '',
    String options = '',
    this.multiple = false,
  }) : text = TextEditingController(text: text),
       options = TextEditingController(text: options);

  final TextEditingController text;
  final TextEditingController options;
  bool multiple;

  void dispose() {
    text.dispose();
    options.dispose();
  }
}

class _PollCard extends StatelessWidget {
  const _PollCard({
    required this.poll,
    required this.busy,
    required this.onVote,
  });

  final _PollItem poll;
  final bool busy;
  final VoidCallback onVote;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final questions = poll.questions.length;
    return BmkCarte(
      marges: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: BomokoTokens.indigo800,
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    poll.title,
                    style: styles.titleMedium?.copyWith(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    poll.isOpen ? 'Ouvert' : 'Clôturé',
                    style: styles.labelMedium,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    if (poll.audience.isNotEmpty) poll.audience,
                    questions > 1 ? '$questions questions' : '1 question',
                    if (poll.cloture != null)
                      'clôture le ${dateCourte(poll.cloture!)}',
                  ].join(' · '),
                  style: styles.bodySmall,
                ),
                if (poll.resultats)
                  for (final question in poll.questions) ...[
                    const SizedBox(height: 14),
                    Text(question.text, style: styles.titleSmall),
                    for (final option in question.options) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.label ?? '',
                              style: styles.bodyMedium,
                            ),
                          ),
                          Text('${option.votes}', style: styles.labelLarge),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: _part(question.options, option.votes),
                        minHeight: 7,
                        color: BomokoTokens.gold500,
                        backgroundColor: BomokoTokens.neutral050,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  ]
                else if (poll.voted) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Votre vote est enregistré. Les résultats apparaîtront '
                    'une fois publiés.',
                    style: styles.bodyMedium,
                  ),
                ],
                if (poll.isOpen) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : onVote,
                    child: Text(poll.voted ? 'Modifier mon vote' : 'Voter'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  double _part(List<PollOptionDto> options, int votes) {
    final total = options.fold<int>(0, (somme, item) => somme + item.votes);
    return total == 0 ? 0 : votes / total;
  }
}

class _StudioProjectCard extends StatelessWidget {
  const _StudioProjectCard({
    required this.project,
    this.onOuvrir,
    this.onTraiter,
    this.onArchiver,
  });

  final _StudioProject project;
  final VoidCallback? onOuvrir;
  final VoidCallback? onTraiter;
  final VoidCallback? onArchiver;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final etape = _etapesStudio.indexOf(project.status) + 1;
    return BmkCarte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            project.status,
            style: styles.labelMedium?.copyWith(color: BomokoTokens.brun),
          ),
          const SizedBox(height: 2),
          Text(project.title, style: styles.titleMedium),
          Text(
            [
              if (project.choirName.isNotEmpty) project.choirName,
              'déposé le ${dateCourte(project.submittedAt)}',
            ].join(' · '),
            style: styles.bodySmall,
          ),
          if (project.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(project.description, style: styles.bodyMedium),
          ],
          if (etape > 0) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: etape / _etapesStudio.length,
              minHeight: 7,
              color: BomokoTokens.gold500,
              backgroundColor: BomokoTokens.neutral050,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 6),
            Text(
              'Étape $etape sur ${_etapesStudio.length}',
              style: styles.labelMedium,
            ),
          ],
          if (project.plannedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'Prévu le ${dateCourte(project.plannedAt!)}',
              style: styles.bodyMedium,
            ),
          ],
          if (project.liturgicalDecision.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Avis liturgique : ${project.liturgicalDecision}',
              style: styles.bodyMedium,
            ),
          ],
          if (onOuvrir != null || onTraiter != null) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (onOuvrir != null)
                  FilledButton(
                    onPressed: onOuvrir,
                    child: const Text('Voir la publication'),
                  ),
                if (onTraiter != null) ...[
                  OutlinedButton(
                    onPressed: onTraiter,
                    child: const Text('Traiter'),
                  ),
                  TextButton(
                    onPressed: onArchiver,
                    child: const Text('Archiver'),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StudioProject {
  const _StudioProject({
    required this.id,
    required this.title,
    required this.choirName,
    required this.description,
    required this.submittedAt,
    required this.status,
    required this.statusColor,
    this.liturgicalDecision = '',
    this.plannedAt,
    this.projectUrl = '',
    this.contractUrl = '',
    this.publishedUrl = '',
  });

  final String id;
  final String title;
  final String choirName;
  final String description;
  final DateTime submittedAt;
  final String status;
  final Color statusColor;
  final String liturgicalDecision;
  final DateTime? plannedAt;
  final String projectUrl;
  final String contractUrl;
  final String publishedUrl;
}

class _NewsItem {
  const _NewsItem({
    required this.id,
    required this.title,
    required this.body,
    required this.audience,
    required this.comments,
    required this.expiresAt,
    required this.date,
    this.theme = '',
    this.epinglee = false,
  });

  final String id;
  final String title;
  final String body;
  final String audience;
  final List<AnnouncementCommentDto> comments;
  final DateTime expiresAt;
  final DateTime date;
  final String theme;
  final bool epinglee;
}

/// Annonce présentée comme dans un fil d'actualité.
class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.news,
    required this.onConversation,
    this.onEdit,
    this.onDelete,
  });

  final _NewsItem news;
  final VoidCallback onConversation;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  String get _message =>
      '*${news.title}*\n\n${news.body}\n\n'
      'https://bomokonamindule.com/communication/?annonce=${news.id}';

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return BmkCarte(
      marges: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: BomokoTokens.indigo800,
                  shape: BoxShape.circle,
                ),
                child: Image.asset('assets/branding/logo-arc-blanc.png'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bomoko na Mindule', style: styles.titleSmall),
                    Text(
                      [
                        dateCourte(news.date),
                        if (news.audience.isNotEmpty) news.audience,
                        if (news.theme.isNotEmpty) news.theme,
                      ].join(' · '),
                      style: styles.bodySmall,
                    ),
                  ],
                ),
              ),
              if (news.epinglee) ...[
                const SizedBox(width: 8),
                const BmkIcon(
                  BmkIcone.epingle,
                  taille: 17,
                  couleur: BomokoTokens.brun,
                ),
                const SizedBox(width: 3),
                Text(
                  'Épinglée',
                  style: styles.labelMedium?.copyWith(color: BomokoTokens.brun),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text(news.title, style: styles.titleMedium),
          const SizedBox(height: 6),
          SelectableText(news.body, style: styles.bodyLarge),
          const SizedBox(height: 12),
          const Divider(height: 1),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                onPressed: onConversation,
                icon: const BmkIcon(BmkIcone.annonce, taille: 19),
                label: Text(
                  news.comments.isEmpty
                      ? 'Commenter'
                      : 'Commenter · ${news.comments.length}',
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  foregroundColor: const Color(0xFF1C7C45),
                ),
                onPressed: () => envoyerWhatsApp(context, _message),
                icon: const BmkIcon(
                  BmkIcone.whatsapp,
                  taille: 19,
                  couleur: Color(0xFF1C7C45),
                ),
                label: const Text('WhatsApp'),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                onPressed: () => copier(context, _message, 'Annonce copiée.'),
                icon: const BmkIcon(BmkIcone.partage, taille: 19),
                label: const Text('Copier'),
              ),
              if (onEdit != null) ...[
                TextButton(onPressed: onEdit, child: const Text('Modifier')),
                TextButton(onPressed: onDelete, child: const Text('Supprimer')),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
