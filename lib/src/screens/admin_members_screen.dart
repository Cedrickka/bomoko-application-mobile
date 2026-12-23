import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/country_phone.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_password_eye.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminMembersScreen extends StatefulWidget {
  const AdminMembersScreen({
    super.key,
    required this.authRepository,
    required this.profile,
  });

  final AuthRepository authRepository;
  final ProfileDto profile;

  @override
  State<AdminMembersScreen> createState() => _AdminMembersScreenState();
}

class _AdminMembersScreenState extends State<AdminMembersScreen> {
  static const _filterPrefix = 'admin_members_filter_';
  static const _allRoles = [
    'Member',
    'Committee',
    'Administrator',
    'LiturgicalReferent',
    'StudioTechnicalManager',
    'SocialCommission',
    'Treasurer',
    'LibraryModerator',
    'ReadOnlyAudit',
    'Trainer',
  ];

  static const _phoneCountryCodes = [
    '+243',
    '+242',
    '+244',
    '+250',
    '+255',
    '+256',
    '+257',
    '+33',
    '+32',
    '+1',
  ];
  static const _choirRoles = [
    'Maestro',
    'Président de chorale',
    'Vice-président',
    'Secrétaire',
    'Trésorier',
    'Chargé de discipline',
    'Chantre',
    'Organiste',
    'Instrumentiste',
    'Choriste',
    'Compositeur',
    'Arrangeur',
    'Responsable liturgique',
    'Administrateur',
    'Membre simple',
    'Autre',
  ];

  final _searchController = TextEditingController();
  final _parishController = TextEditingController();
  final _choirController = TextEditingController();
  final _choirRoleController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _editParishController = TextEditingController();
  final _editChoirController = TextEditingController();
  final _editChoirRoleController = TextEditingController();
  final _competenciesController = TextEditingController();
  final _resetPasswordController = TextEditingController(
    text: 'BomokoTemp123!',
  );

  List<UserRolesDto> _users = [];
  UserRolesDto? _selected;
  List<UserConnectionLogDto> _connectionLogs = const [];
  Set<String> _selectedRoles = {'Member'};
  bool _assistantAccess = true;
  bool _libraryAccess = true;
  bool _socialAidAccess = true;
  bool _onlyIncomplete = false;
  bool _onlyInactive = false;
  String _accountStatus = 'PendingApproval';
  bool _loading = true;
  bool _saving = false;
  bool _loadingLogs = false;
  bool _showResetPassword = false;
  String? _message;
  String _editPhoneCountryCode = '+243';

  bool get _isAdmin => _hasRole('Administrator');
  bool get _canRead => _isAdmin || _hasRole('Committee');

  @override
  void initState() {
    super.initState();
    _restoreFiltersAndLoad();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _parishController.dispose();
    _choirController.dispose();
    _choirRoleController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _editParishController.dispose();
    _editChoirController.dispose();
    _editChoirRoleController.dispose();
    _competenciesController.dispose();
    _resetPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BmkAppBar(),
      body: Container(
        color: Colors.white,
        child: !_canRead
            ? const Center(
                child: Text('Accès réservé au comité et aux admins.'),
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
                    BmkEntete(
                      surtitre: 'Administration',
                      titre: 'Membres et accès',
                      intro: _isAdmin
                          ? 'Validez les inscriptions et gérez les profils, les rôles et les accès.'
                          : 'Consultez les profils incomplets ou inactifs.',
                      actions: [
                        if (_isAdmin)
                          FilledButton(
                            onPressed: _openCreateDialog,
                            child: const Text('Créer un compte'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildFilters(),
                    const SizedBox(height: 14),
                    if (_loading) const LinearProgressIndicator(),
                    if (_message != null) ...[
                      const SizedBox(height: 12),
                      _MessageBanner(message: _message!),
                    ],
                    const SizedBox(height: 12),
                    for (final user in _users) ...[
                      _UserCard(
                        user: user,
                        authRepository: widget.authRepository,
                        selected: _selected?.userId == user.userId,
                        onTap: () => _select(user),
                      ),
                      const SizedBox(height: 10),
                      if (_selected?.userId == user.userId) ...[
                        _buildSelectedPanel(),
                        const SizedBox(height: 10),
                      ],
                    ],
                    if (!_loading && _users.isEmpty)
                      const _EmptyState(
                        icon: Icons.people_outline,
                        title: 'Aucun membre',
                        subtitle: 'Aucun profil ne correspond aux filtres.',
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildFilters() {
    return _AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filtres', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              labelText: 'Nom, e-mail ou téléphone',
            ),
            onSubmitted: (_) => _load(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _parishController,
                  decoration: const InputDecoration(labelText: 'Paroisse'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _choirController,
                  decoration: const InputDecoration(labelText: 'Chorale'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _choirRoleController,
            decoration: const InputDecoration(labelText: 'Fonction chorale'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey(_accountStatus),
            initialValue: _accountStatus,
            decoration: const InputDecoration(
              labelText: 'Statut du compte',
              prefixIcon: Icon(Icons.verified_user_outlined),
            ),
            items: const [
              DropdownMenuItem(value: '', child: Text('Tous les statuts')),
              DropdownMenuItem(
                value: 'PendingApproval',
                child: Text('En attente de validation'),
              ),
              DropdownMenuItem(value: 'Approved', child: Text('Validés')),
              DropdownMenuItem(value: 'Rejected', child: Text('Refusés')),
              DropdownMenuItem(
                value: 'DeletionRequested',
                child: Text('Suppression demandée'),
              ),
              DropdownMenuItem(value: 'Disabled', child: Text('Désactivés')),
              DropdownMenuItem(value: 'Deleted', child: Text('Supprimés')),
            ],
            onChanged: (value) =>
                setState(() => _accountStatus = value ?? 'PendingApproval'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: const Text('Incomplets'),
                selected: _onlyIncomplete,
                onSelected: (value) => setState(() => _onlyIncomplete = value),
              ),
              FilterChip(
                label: const Text('Inactifs'),
                selected: _onlyInactive,
                onSelected: (value) => setState(() => _onlyInactive = value),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.filter_alt_outlined),
                  label: const Text('Appliquer'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.outlined(
                tooltip: 'Reinitialiser',
                onPressed: _resetFilters,
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedPanel() {
    final selected = _selected;
    if (selected == null) {
      return const _AdminCard(
        child: Text('Sélectionnez un membre pour afficher les actions.'),
      );
    }

    return _AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  selected.resolvedName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              _StatusPill(
                label: selected.isAccountDisabled
                    ? 'Désactivé'
                    : selected.isLocked
                    ? 'Verrouillé'
                    : 'Actif',
                color: selected.isAccountDisabled || selected.isLocked
                    ? Colors.red.shade700
                    : Colors.green.shade700,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildTextFields(enabled: _isAdmin),
          const SizedBox(height: 12),
          if (_isAdmin) ...[
            Text('Roles', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final role in _allRoles)
                  FilterChip(
                    label: Text(_roleLabel(role)),
                    selected: _selectedRoles.contains(role),
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          _selectedRoles.add(role);
                        } else {
                          _selectedRoles.remove(role);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Accès', style: Theme.of(context).textTheme.titleSmall),
            SwitchListTile(
              value: _assistantAccess,
              onChanged: (value) => setState(() => _assistantAccess = value),
              title: const Text('Assistant liturgique'),
            ),
            SwitchListTile(
              value: _libraryAccess,
              onChanged: (value) => setState(() => _libraryAccess = value),
              title: const Text('Bibliothèque musicale'),
            ),
            SwitchListTile(
              value: _socialAidAccess,
              onChanged: (value) => setState(() => _socialAidAccess = value),
              title: const Text('Aide sociale'),
            ),
            const SizedBox(height: 8),
            _buildAdminActions(selected),
          ] else
            const Text(
              'Mode consultation comité : les modifications de compte sont réservées aux administrateurs.',
            ),
        ],
      ),
    );
  }

  Widget _buildTextFields({required bool enabled}) {
    final editChoirRoles = _optionsWith(
      _choirRoles,
      _editChoirRoleController.text,
    );

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _firstNameController,
                enabled: enabled,
                decoration: const InputDecoration(labelText: 'Prénom'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _lastNameController,
                enabled: enabled,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _emailController,
          enabled: enabled,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            SizedBox(
              width: 118,
              child: DropdownButtonFormField<String>(
                initialValue: _dropdownValue(
                  _editPhoneCountryCode,
                  _phoneCountryCodes,
                ),
                decoration: const InputDecoration(labelText: 'Indicatif'),
                items: [
                  for (final code in _phoneCountryCodes)
                    DropdownMenuItem(
                      value: code,
                      child: Text(countryPhoneCompactLabel(code)),
                    ),
                ],
                onChanged: enabled
                    ? (value) {
                        if (value == null) return;
                        setState(() => _editPhoneCountryCode = value);
                      }
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _phoneController,
                enabled: enabled,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Téléphone'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _editParishController,
          enabled: enabled,
          decoration: const InputDecoration(labelText: 'Paroisse'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _editChoirController,
          enabled: enabled,
          decoration: const InputDecoration(labelText: 'Chorale'),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _dropdownValue(
            _editChoirRoleController.text,
            editChoirRoles,
          ),
          decoration: const InputDecoration(labelText: 'Fonction chorale'),
          items: [
            for (final role in editChoirRoles)
              DropdownMenuItem(value: role, child: Text(role)),
          ],
          onChanged: enabled
              ? (value) {
                  if (value == null) return;
                  setState(() => _editChoirRoleController.text = value);
                }
              : null,
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _competenciesController,
          enabled: enabled,
          minLines: 2,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Compétences'),
        ),
      ],
    );
  }

  Widget _buildAdminActions(UserRolesDto selected) {
    return Column(
      children: [
        if (selected.accountStatus != 'Approved' &&
            selected.accountStatus != 'Deleted' &&
            selected.accountStatus != 'DeletionRequested') ...[
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _saving
                      ? null
                      : () => _updateAccountStatus('Approved'),
                  icon: const Icon(Icons.verified_user_outlined),
                  label: const Text('Approuver'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving
                      ? null
                      : () => _updateAccountStatus('Rejected'),
                  icon: const Icon(Icons.person_off_outlined),
                  label: const Text('Refuser'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _saving ? null : _saveProfileRolesAndAccess,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Enregistrer'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _saving ? null : _toggleAccountState,
                icon: Icon(
                  selected.isAccountDisabled
                      ? Icons.lock_open_outlined
                      : Icons.block_outlined,
                ),
                label: Text(
                  selected.isAccountDisabled ? 'Réactiver' : 'Désactiver',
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
                onPressed: _saving ? null : _toggleSuspension,
                icon: const Icon(Icons.lock_clock_outlined),
                label: Text(
                  selected.isLocked ? 'Déverrouiller' : 'Verrouiller',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _resetPasswordController,
                obscureText: !_showResetPassword,
                decoration: InputDecoration(
                  labelText: 'Mot de passe',
                  suffixIcon: BomokoPasswordEye(
                    visible: _showResetPassword,
                    onPressed: () => setState(
                      () => _showResetPassword = !_showResetPassword,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _saving ? null : _resetAccess,
            icon: const Icon(Icons.settings_backup_restore_outlined),
            label: const Text('Réinitialiser les accès'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _saving ? null : _resetPassword,
            icon: const Icon(Icons.password_outlined),
            label: const Text('Réinitialiser le mot de passe'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _loadingLogs ? null : _loadConnectionLogs,
            icon: _loadingLogs
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.history_rounded),
            label: const Text('Voir le journal de connexion'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _saving ? null : _deleteSelectedAccount,
            icon: const Icon(Icons.delete_forever_outlined),
            label: Text(
              selected.accountStatus == 'DeletionRequested' ||
                      selected.deletionRequestedAtUtc != null
                  ? 'Confirmer la suppression du compte'
                  : 'Supprimer le compte',
            ),
          ),
        ),
        if (_connectionLogs.isNotEmpty) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Dernières connexions',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: 6),
          ..._connectionLogs
              .take(8)
              .map(
                (log) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    log.isSuccess
                        ? Icons.check_circle_outline_rounded
                        : Icons.error_outline_rounded,
                    color: log.isSuccess
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                  ),
                  title: Text(_connectionEventLabel(log.eventType)),
                  subtitle: Text(
                    '${DateFormat('dd/MM/yyyy HH:mm').format(log.occurredAtUtc.toLocal())} · ${log.ipAddress}',
                  ),
                ),
              ),
        ],
      ],
    );
  }

  Future<void> _openCreateDialog() async {
    final firstName = TextEditingController();
    final lastName = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    final parish = TextEditingController();
    final choir = TextEditingController();
    final competencies = TextEditingController();
    final password = TextEditingController(text: 'BomokoTemp123!');
    final roles = <String>{'Member'};
    var phoneCountryCode = '+243';
    var choirRole = 'Membre simple';
    var showTemporaryPassword = false;

    String optional(String value) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? '' : trimmed;
    }

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setSheetState) {
              return Padding(
                padding: EdgeInsets.only(
                  left: 18,
                  right: 18,
                  top: 18,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 18,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Créer un compte',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: firstName,
                        decoration: const InputDecoration(labelText: 'Prénom'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: lastName,
                        decoration: const InputDecoration(labelText: 'Nom'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: email,
                        decoration: const InputDecoration(labelText: 'Email'),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          SizedBox(
                            width: 118,
                            child: DropdownButtonFormField<String>(
                              initialValue: phoneCountryCode,
                              decoration: const InputDecoration(
                                labelText: 'Indicatif',
                              ),
                              items: [
                                for (final code in _phoneCountryCodes)
                                  DropdownMenuItem(
                                    value: code,
                                    child: Text(countryPhoneCompactLabel(code)),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value == null) return;
                                setSheetState(() => phoneCountryCode = value);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: phone,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Téléphone',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: parish,
                        decoration: const InputDecoration(
                          labelText: 'Paroisse',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: choir,
                        decoration: const InputDecoration(labelText: 'Chorale'),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: choirRole,
                        decoration: const InputDecoration(
                          labelText: 'Fonction chorale',
                        ),
                        items: [
                          for (final role in _choirRoles)
                            DropdownMenuItem(value: role, child: Text(role)),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setSheetState(() => choirRole = value);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: competencies,
                        decoration: const InputDecoration(
                          labelText: 'Compétences',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: password,
                        obscureText: !showTemporaryPassword,
                        decoration:
                            const InputDecoration(
                              labelText: 'Mot de passe temporaire',
                            ).copyWith(
                              suffixIcon: BomokoPasswordEye(
                                visible: showTemporaryPassword,
                                onPressed: () => setSheetState(
                                  () => showTemporaryPassword =
                                      !showTemporaryPassword,
                                ),
                              ),
                            ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final role in _allRoles)
                            FilterChip(
                              label: Text(_roleLabel(role)),
                              selected: roles.contains(role),
                              onSelected: (value) {
                                setSheetState(() {
                                  if (value) {
                                    roles.add(role);
                                  } else {
                                    roles.remove(role);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () async {
                            try {
                              final created = await widget.authRepository
                                  .createAdminUser(
                                    CreateUserAccountPayload(
                                      firstName: firstName.text.trim(),
                                      lastName: lastName.text.trim(),
                                      email: optional(email.text),
                                      phoneNumber: optional(
                                        _composePhoneNumber(
                                          phoneCountryCode,
                                          phone.text,
                                        ),
                                      ),
                                      parish: optional(parish.text),
                                      choirName: optional(choir.text),
                                      choirRole: optional(choirRole),
                                      competencies: optional(competencies.text),
                                      password: password.text.trim(),
                                      roles: roles.isEmpty
                                          ? ['Member']
                                          : roles.toList(),
                                    ),
                                  );
                              if (!mounted || !context.mounted) return;
                              Navigator.of(context).pop();
                              setState(() {
                                _users.insert(0, created);
                                _message =
                                    'Compte créé. Les identifiants ont été envoyés par e-mail.';
                              });
                              _select(created);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Compte créé et identifiants envoyés par e-mail.',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            } catch (error) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text('Création impossible : $error'),
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: Theme.of(
                                    this.context,
                                  ).colorScheme.error,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.person_add_alt_1_outlined),
                          label: const Text('Créer'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
    } catch (error) {
      if (mounted) {
        setState(() => _message = 'Création impossible : $error');
      }
    } finally {
      firstName.dispose();
      lastName.dispose();
      email.dispose();
      phone.dispose();
      parish.dispose();
      choir.dispose();
      competencies.dispose();
      password.dispose();
    }
  }

  Future<void> _load() async {
    if (!_canRead) {
      setState(() => _loading = false);
      return;
    }

    setState(() {
      _loading = true;
      _message = null;
    });

    try {
      await _persistFilters();
      final users = await widget.authRepository.getAdminUsers(
        search: _searchController.text,
        parish: _parishController.text,
        choirName: _choirController.text,
        choirRole: _choirRoleController.text,
        accountStatus: _accountStatus,
        onlyIncomplete: _onlyIncomplete,
        onlyInactive: _onlyInactive,
      );
      if (!mounted) return;
      setState(() {
        _users = users;
        UserRolesDto? refreshed;
        for (final user in users) {
          if (user.userId == _selected?.userId) {
            refreshed = user;
            break;
          }
        }
        if (refreshed != null) {
          _select(refreshed);
        }
      });
    } catch (error) {
      setState(() => _message = 'Chargement impossible : $error');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _select(UserRolesDto user) {
    _selected = user;
    _connectionLogs = const [];
    _selectedRoles = user.roles.toSet();
    _assistantAccess = user.assistantAccessEnabled;
    _libraryAccess = user.musicLibraryAccessEnabled;
    _socialAidAccess = user.socialAidAccessEnabled;
    final phoneParts = _splitPhoneNumber(user.phoneNumber);
    _firstNameController.text = user.firstName;
    _lastNameController.text = user.lastName;
    _emailController.text = user.email;
    _editPhoneCountryCode = phoneParts.$1;
    _phoneController.text = phoneParts.$2;
    _editParishController.text = user.parish;
    _editChoirController.text = user.choirName;
    _editChoirRoleController.text = user.choirRole;
    _competenciesController.text = user.competencies;
    setState(() {});
  }

  Future<void> _loadConnectionLogs() async {
    final selected = _selected;
    if (selected == null) return;

    setState(() => _loadingLogs = true);
    try {
      final logs = await widget.authRepository.getAdminUserConnectionLogs(
        selected.userId,
      );
      if (!mounted) return;
      setState(() => _connectionLogs = logs);
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = 'Journal de connexion indisponible : $error');
    } finally {
      if (mounted) {
        setState(() => _loadingLogs = false);
      }
    }
  }

  Future<void> _saveProfileRolesAndAccess() async {
    final selected = _selected;
    if (selected == null) return;

    await _runAdminAction(() async {
      var updated = await widget.authRepository.updateAdminUserAccount(
        selected.userId,
        _accountPayload(selected.isAccountDisabled),
      );
      updated = await widget.authRepository.updateAdminUserRoles(
        selected.userId,
        _selectedRoles.isEmpty ? ['Member'] : _selectedRoles.toList(),
      );
      updated = await widget.authRepository.updateAdminUserAccess(
        selected.userId,
        UpdateUserAccessPayload(
          assistantAccessEnabled: _assistantAccess,
          musicLibraryAccessEnabled: _libraryAccess,
          socialAidAccessEnabled: _socialAidAccess,
        ),
      );
      _replace(updated);
      return 'Compte mis à jour.';
    });
  }

  Future<void> _toggleAccountState() async {
    final selected = _selected;
    if (selected == null) return;

    final confirmed = await showBomokoConfirmation(
      context,
      title: selected.isAccountDisabled
          ? 'Réactiver ce compte ?'
          : 'Désactiver ce compte ?',
      message: selected.isAccountDisabled
          ? 'Le membre retrouvera les accès autorisés par ses rôles.'
          : 'Le membre ne pourra plus utiliser les fonctions protégées. Il sera informé par e-mail.',
      confirmLabel: selected.isAccountDisabled ? 'Réactiver' : 'Désactiver',
      icon: selected.isAccountDisabled
          ? Icons.lock_open_rounded
          : Icons.block_rounded,
      destructive: !selected.isAccountDisabled,
    );
    if (!confirmed || !mounted) return;

    await _runAdminAction(() async {
      final updated = await widget.authRepository.updateAdminUserAccount(
        selected.userId,
        _accountPayload(!selected.isAccountDisabled),
      );
      _replace(updated);
      return updated.isAccountDisabled
          ? 'Compte désactivé.'
          : 'Compte réactivé.';
    });
  }

  Future<void> _updateAccountStatus(String accountStatus) async {
    final selected = _selected;
    if (selected == null) return;

    final approving = accountStatus == 'Approved';
    final confirmed = await showBomokoConfirmation(
      context,
      title: approving
          ? 'Approuver ce membre ?'
          : 'Refuser cette inscription ?',
      message: approving
          ? 'Le rôle Membre et les accès validés deviendront actifs. Une notification sera envoyée par e-mail.'
          : 'La demande d’accès sera refusée et le demandeur sera informé par e-mail.',
      confirmLabel: approving ? 'Approuver' : 'Refuser',
      icon: approving
          ? Icons.verified_user_outlined
          : Icons.person_off_outlined,
      destructive: !approving,
    );
    if (!confirmed || !mounted) return;

    await _runAdminAction(() async {
      final updated = await widget.authRepository.updateAdminUserAccountStatus(
        selected.userId,
        accountStatus: accountStatus,
        reason: accountStatus == 'Approved'
            ? 'Validation depuis l’application mobile.'
            : 'Inscription refusée depuis l’application mobile.',
      );
      _replace(updated);
      return accountStatus == 'Approved'
          ? 'Compte approuvé. Le membre recevra un courriel de confirmation.'
          : 'Demande d’inscription refusée.';
    });
  }

  Future<void> _toggleSuspension() async {
    final selected = _selected;
    if (selected == null) return;

    final confirmed = await showBomokoConfirmation(
      context,
      title: selected.isLocked
          ? 'Déverrouiller ce compte ?'
          : 'Verrouiller ce compte ?',
      message: selected.isLocked
          ? 'Le membre pourra de nouveau se connecter normalement.'
          : 'Le compte sera verrouillé pendant 7 jours et le membre sera notifié.',
      confirmLabel: selected.isLocked ? 'Déverrouiller' : 'Verrouiller',
      icon: Icons.lock_clock_outlined,
      destructive: !selected.isLocked,
    );
    if (!confirmed || !mounted) return;

    await _runAdminAction(() async {
      final updated = await widget.authRepository.updateAdminUserSuspension(
        selected.userId,
        isSuspended: !selected.isLocked,
        durationDays: selected.isLocked ? null : 7,
      );
      _replace(updated);
      return updated.isLocked ? 'Compte verrouillé.' : 'Compte déverrouillé.';
    });
  }

  Future<void> _resetPassword() async {
    final selected = _selected;
    if (selected == null) return;
    final password = _resetPasswordController.text.trim();
    if (password.isEmpty) return;

    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Réinitialiser le mot de passe ?',
      message:
          'Le mot de passe actuel sera remplacé. Le nouveau mot de passe temporaire sera envoyé au membre par e-mail.',
      confirmLabel: 'Réinitialiser',
      icon: Icons.password_rounded,
    );
    if (!confirmed || !mounted) return;

    await _runAdminAction(() async {
      await widget.authRepository.resetAdminUserPassword(
        selected.userId,
        password,
      );
      return 'Mot de passe réinitialisé.';
    });
  }

  Future<void> _resetAccess() async {
    final selected = _selected;
    if (selected == null) return;

    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Réinitialiser les accès ?',
      message:
          'Les accès standards seront restaurés et le compte sera déverrouillé. Le membre recevra un e-mail.',
      confirmLabel: 'Réinitialiser',
      icon: Icons.settings_backup_restore_rounded,
    );
    if (!confirmed || !mounted) return;

    await _runAdminAction(() async {
      final updated = await widget.authRepository.resetAdminUserAccess(
        selected.userId,
      );
      _replace(updated);
      return 'Accès standards réinitialisés. Le membre a été notifié par e-mail.';
    });
  }

  Future<void> _deleteSelectedAccount() async {
    final selected = _selected;
    if (selected == null) return;

    final confirmed = await showBomokoConfirmation(
      context,
      title: 'Supprimer ce compte ?',
      message:
          'Le membre sera notifié par e-mail. Son identité sera anonymisée, tandis que les historiques métier nécessaires seront conservés.',
      confirmLabel: 'Supprimer',
      icon: Icons.delete_forever_outlined,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;

    await _runAdminAction(() async {
      await widget.authRepository.deleteAdminUser(selected.userId);
      _users.removeWhere((user) => user.userId == selected.userId);
      _selected = _users.isEmpty ? null : _users.first;
      if (_selected != null) {
        _select(_selected!);
      }
      return 'Compte supprimé.';
    });
  }

  Future<void> _runAdminAction(Future<String> Function() action) async {
    setState(() {
      _saving = true;
      _message = null;
    });

    try {
      final message = await action();
      if (!mounted) return;
      setState(() => _message = message);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
        );
    } catch (error) {
      if (!mounted) return;
      final errorMessage = 'Action impossible : $error';
      setState(() => _message = errorMessage);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  UpdateUserAccountPayload _accountPayload(bool isDisabled) {
    String optional(String value) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? '' : trimmed;
    }

    return UpdateUserAccountPayload(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: optional(_emailController.text),
      phoneNumber: optional(
        _composePhoneNumber(_editPhoneCountryCode, _phoneController.text),
      ),
      parish: optional(_editParishController.text),
      choirName: optional(_editChoirController.text),
      choirRole: optional(_editChoirRoleController.text),
      competencies: optional(_competenciesController.text),
      isAccountDisabled: isDisabled,
    );
  }

  void _replace(UserRolesDto updated) {
    final index = _users.indexWhere((user) => user.userId == updated.userId);
    if (index >= 0) {
      _users[index] = updated;
    }
    _select(updated);
  }

  void _resetFilters() {
    _searchController.clear();
    _parishController.clear();
    _choirController.clear();
    _choirRoleController.clear();
    setState(() {
      _onlyIncomplete = false;
      _onlyInactive = false;
      _accountStatus = 'PendingApproval';
    });
    _load();
  }

  Future<void> _restoreFiltersAndLoad() async {
    final prefs = await SharedPreferences.getInstance();
    _searchController.text = prefs.getString('${_filterPrefix}search') ?? '';
    _parishController.text = prefs.getString('${_filterPrefix}parish') ?? '';
    _choirController.text = prefs.getString('${_filterPrefix}choir') ?? '';
    _choirRoleController.text =
        prefs.getString('${_filterPrefix}choir_role') ?? '';
    _accountStatus =
        prefs.getString('${_filterPrefix}account_status') ?? 'PendingApproval';
    _onlyIncomplete = prefs.getBool('${_filterPrefix}only_incomplete') ?? false;
    _onlyInactive = prefs.getBool('${_filterPrefix}only_inactive') ?? false;
    if (mounted) setState(() {});
    await _load();
  }

  Future<void> _persistFilters() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setString('${_filterPrefix}search', _searchController.text),
      prefs.setString('${_filterPrefix}parish', _parishController.text),
      prefs.setString('${_filterPrefix}choir', _choirController.text),
      prefs.setString('${_filterPrefix}choir_role', _choirRoleController.text),
      prefs.setString('${_filterPrefix}account_status', _accountStatus),
      prefs.setBool('${_filterPrefix}only_incomplete', _onlyIncomplete),
      prefs.setBool('${_filterPrefix}only_inactive', _onlyInactive),
    ]);
  }

  bool _hasRole(String role) => widget.profile.roles.any(
    (value) => value.toLowerCase() == role.toLowerCase(),
  );

  String _roleLabel(String role) {
    return switch (role) {
      'Member' => 'Membre',
      'Committee' => 'Comité',
      'Administrator' => 'Administrateur',
      'LiturgicalReferent' => 'Référent liturgique',
      'StudioTechnicalManager' => 'Responsable technique studio',
      'SocialCommission' => 'Commission sociale',
      'Treasurer' => 'Trésorier',
      'LibraryModerator' => 'Modérateur de bibliothèque',
      'ReadOnlyAudit' => 'Lecture seule / audit',
      'Trainer' => 'Formateur',
      _ => role,
    };
  }

  String _connectionEventLabel(String eventType) {
    return switch (eventType.trim().toLowerCase()) {
      'login.success' => 'Connexion réussie',
      'login.failure' => 'Connexion refusée',
      'register.pending_approval' => 'Compte créé en attente',
      'logout' => 'Déconnexion',
      _ => eventType.isEmpty ? 'Événement de compte' : eventType,
    };
  }

  String _composePhoneNumber(String countryCode, String localNumber) {
    final local = localNumber.trim();
    if (local.isEmpty) return '';
    if (local.startsWith('+')) return local;
    final compactLocal = local.replaceFirst(RegExp(r'^0+'), '');
    return '$countryCode $compactLocal';
  }

  (String, String) _splitPhoneNumber(String phoneNumber) {
    final value = phoneNumber.trim();
    if (value.isEmpty) return ('+243', '');

    for (final code in _phoneCountryCodes) {
      if (value == code) return (code, '');
      if (value.startsWith('$code ')) {
        return (code, value.substring(code.length).trim());
      }
    }

    return ('+243', value);
  }

  List<String> _optionsWith(List<String> options, String current) {
    final trimmed = current.trim();
    if (trimmed.isEmpty || options.contains(trimmed)) return options;
    return [...options, trimmed];
  }

  String? _dropdownValue(String current, List<String> options) {
    final trimmed = current.trim();
    if (trimmed.isEmpty) return options.isEmpty ? null : options.first;
    return options.contains(trimmed) ? trimmed : options.last;
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.authRepository,
    required this.selected,
    required this.onTap,
  });

  final UserRolesDto user;
  final AuthRepository authRepository;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final lastLogin = user.lastLoginAtUtc == null
        ? 'Jamais connecté'
        : DateFormat('dd/MM/yyyy HH:mm').format(user.lastLoginAtUtc!.toLocal());

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: _AdminCard(
        selected: selected,
        child: Row(
          children: [
            _Avatar(user: user, authRepository: authRepository),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.resolvedName,
                    style: Theme.of(context).textTheme.titleMedium!.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      user.email,
                      user.phoneNumber,
                    ].where((item) => item.trim().isNotEmpty).join(' - '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      user.parish,
                      user.choirName,
                      user.choirRole,
                    ].where((item) => item.trim().isNotEmpty).join(' - '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (!user.isProfileComplete)
                        _StatusPill(
                          label: 'Incomplet',
                          color: Colors.orange.shade800,
                        ),
                      if (user.isInactive)
                        _StatusPill(
                          label: 'Inactif',
                          color: Colors.grey.shade700,
                        ),
                      if (user.isAccountDisabled)
                        _StatusPill(
                          label: 'Desactive',
                          color: Colors.red.shade700,
                        ),
                      if (user.isLocked)
                        _StatusPill(
                          label: 'Verrouille',
                          color: Colors.red.shade700,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Dernière connexion : $lastLogin',
                    style: Theme.of(context).textTheme.labelSmall,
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

class _Avatar extends StatelessWidget {
  const _Avatar({required this.user, required this.authRepository});

  final UserRolesDto user;
  final AuthRepository authRepository;

  @override
  Widget build(BuildContext context) {
    final photoUrl = user.photoUrl.trim();
    final initials = user.resolvedName
        .split(' ')
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0])
        .join()
        .toUpperCase();

    return CircleAvatar(
      radius: 25,
      backgroundColor: BomokoTokens.indigo800,
      backgroundImage: photoUrl.isEmpty
          ? null
          : NetworkImage(authRepository.toAbsoluteUrl(photoUrl)),
      child: photoUrl.isEmpty
          ? Text(
              initials.isEmpty ? 'BM' : initials,
              style: const TextStyle(color: Colors.white),
            )
          : null,
    );
  }
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({required this.child, this.selected = false});

  final Widget child;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BomokoTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected
              ? BomokoTokens.indigo800
              : BomokoTokens.neutral200.withValues(alpha: .6),
        ),
      ),
      child: child,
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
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

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BomokoTokens.indigo800.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _AdminCard(
      child: Column(
        children: [
          Icon(icon, color: BomokoTokens.indigo800, size: 34),
          const SizedBox(height: 10),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(subtitle, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
