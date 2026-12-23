import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'dart:io';
import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/screens/admin_liturgical_calendar_screen.dart';
import 'package:bomoko_mobile/src/screens/admin_settings_screen.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/country_phone.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';

ProfileDto _emptyProfile() => ProfileDto(
  userId: '',
  fullName: '',
  isAccountDisabled: false,
  assistantAccessEnabled: true,
  musicLibraryAccessEnabled: true,
  socialAidAccessEnabled: true,
  roles: const [],
);

MemberSpaceDto _emptyMemberSpace() => MemberSpaceDto(
  recentPrograms: const [],
  socialAidRequests: const [],
  favoriteSongs: const [],
  songSubmissions: const [],
  contributions: MemberSpaceContributionDto(status: '', message: ''),
);

class ProfilTab extends StatefulWidget {
  const ProfilTab({
    super.key,
    required this.authRepository,
    required this.onProfileChanged,
  });

  final AuthRepository authRepository;
  final ValueChanged<ProfileDto> onProfileChanged;

  @override
  State<ProfilTab> createState() => _ProfilTabState();
}

class _ProfilTabState extends State<ProfilTab> {
  static const List<String> _phoneCountryCodes = [
    '+243',
    '+242',
    '+244',
    '+250',
    '+257',
    '+256',
    '+255',
    '+33',
    '+32',
    '+1',
  ];
  static const List<String> _choirRoles = [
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
  static const List<String> _competencyOptions = [
    'Direction chorale',
    'Arrangement',
    'Formation vocale',
    'Animation liturgique',
    'Technique son',
    'Autre',
  ];
  static const List<String> _instrumentOptions = [
    'Orgue',
    'Piano',
    'Guitare',
    'Basse',
    'Batterie',
    'Percussions',
    'Violon',
    'Cuivres',
    'Bois',
  ];

  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _parishController = TextEditingController();
  final _choirNameController = TextEditingController();
  final _choirRoleController = TextEditingController();
  final _competenciesController = TextEditingController();
  final _otherCompetencyController = TextEditingController();
  final _instrumentsController = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _showPhoneInDirectory = true;
  bool _playsInstrument = false;
  String _phoneCountryCode = '+243';
  String? _error;
  ProfileDto _profile = _emptyProfile();
  MemberSpaceDto _memberSpace = _emptyMemberSpace();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _parishController.dispose();
    _choirNameController.dispose();
    _choirRoleController.dispose();
    _competenciesController.dispose();
    _otherCompetencyController.dispose();
    _instrumentsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        BomokoTokens.pagePadding,
        BomokoTokens.pagePadding,
        BomokoTokens.pagePadding,
        MediaQuery.paddingOf(context).bottom + 112,
      ),
      children: [
        _buildCarteMembre(),
        const SizedBox(height: 12),
        BmkOnglets(
          titres: const ['Informations', 'Activité', 'Sécurité'],
          actif: _onglet,
          onChange: (rang) => setState(() => _onglet = rang),
        ),
        const SizedBox(height: 16),
        if (_onglet == 0)
          _SectionCard(
            title: 'Modifier mon profil',
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null && _error!.trim().isNotEmpty) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3F0),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF2B8AC)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(
                              Icons.info_outline_rounded,
                              color: BomokoTokens.stateError,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _error ?? '',
                              style: Theme.of(context).textTheme.bodyMedium!
                                  .copyWith(
                                    color: BomokoTokens.stateError,
                                    height: 1.45,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _firstNameController,
                          decoration: const InputDecoration(
                            labelText: 'Prénom',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Champ requis'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _lastNameController,
                          decoration: const InputDecoration(labelText: 'Nom'),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Champ requis'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'E-mail'),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      SizedBox(
                        width: 110,
                        child: DropdownButtonFormField<String>(
                          initialValue: _phoneCountryCode,
                          decoration: const InputDecoration(
                            labelText: 'Indicatif',
                          ),
                          items: _phoneCountryCodes
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(countryPhoneCompactLabel(value)),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setState(
                            () => _phoneCountryCode = value ?? '+243',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _phoneController,
                          decoration: const InputDecoration(
                            labelText: 'Téléphone',
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Afficher mon numéro dans l’annuaire'),
                    subtitle: const Text(
                      'Si vous le masquez, seuls les responsables le voient.',
                    ),
                    value: _showPhoneInDirectory,
                    onChanged: (value) =>
                        setState(() => _showPhoneInDirectory = value),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _parishController,
                    decoration: const InputDecoration(labelText: 'Paroisse'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _choirNameController,
                    decoration: const InputDecoration(labelText: 'Chorale'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _choirRoleController.text.isEmpty
                        ? null
                        : (_choirRoles.contains(_choirRoleController.text)
                              ? _choirRoleController.text
                              : 'Autre'),
                    decoration: const InputDecoration(
                      labelText: 'Fonction chorale',
                    ),
                    items: _choirRoles
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _choirRoleController.text = value ?? ''),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _competenciesController.text.isEmpty
                        ? null
                        : (_competencyOptions.contains(
                                _competenciesController.text,
                              )
                              ? _competenciesController.text
                              : 'Autre'),
                    decoration: const InputDecoration(
                      labelText: 'Compétence principale',
                    ),
                    items: _competencyOptions
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() {
                      _competenciesController.text = value ?? '';
                      if (value != 'Autre') {
                        _otherCompetencyController.clear();
                      }
                    }),
                  ),
                  if (_competenciesController.text == 'Autre') ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _otherCompetencyController,
                      decoration: const InputDecoration(
                        labelText: 'Autre compétence',
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: BomokoTokens.indigo50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: BomokoTokens.borderSoft),
                    ),
                    child: SwitchListTile.adaptive(
                      value: _playsInstrument,
                      onChanged: (value) => setState(() {
                        _playsInstrument = value;
                        if (!value) _instrumentsController.clear();
                      }),
                      secondary: const Icon(Icons.piano_rounded),
                      title: const Text('Je joue d’un instrument'),
                      subtitle: Text(
                        _playsInstrument &&
                                _instrumentsController.text.trim().isNotEmpty
                            ? _instrumentsController.text
                            : 'Cette information sera visible dans l’annuaire.',
                      ),
                    ),
                  ),
                  if (_playsInstrument) ...[
                    const SizedBox(height: 10),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Instrument(s)',
                        alignLabelWithHint: true,
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _instrumentOptions.map((instrument) {
                          final selected = _selectedInstruments.contains(
                            instrument,
                          );
                          return FilterChip(
                            label: Text(instrument),
                            selected: selected,
                            onSelected: (value) =>
                                _toggleProfileInstrument(instrument, value),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _instrumentsController,
                      decoration: const InputDecoration(
                        labelText: 'Autre instrument ou précision',
                        helperText:
                            'Séparez plusieurs instruments par une virgule.',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                  if (_canManageAdminSettings) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _openAdminSettings,
                      icon: const Icon(Icons.settings_suggest_rounded),
                      label: const Text('Paramètres admin'),
                    ),
                  ],
                  if (_canManageLiturgicalCalendar) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _openAdminLiturgicalCalendar,
                      icon: const Icon(Icons.event_note_rounded),
                      label: const Text('Calendrier liturgique'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Enregistrer'),
                  ),
                ],
              ),
            ),
          ),
        if (_onglet == 1)
          _SectionCard(
            title: 'Mon activité',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _MiniProfileMetric(
                      label: 'Programmes récents',
                      value: '${_memberSpace.recentPrograms.length}',
                    ),
                    _MiniProfileMetric(
                      label: 'Demandes sociales',
                      value: '${_memberSpace.socialAidRequests.length}',
                    ),
                    _MiniProfileMetric(
                      label: 'Favoris musicaux',
                      value: '${_memberSpace.favoriteSongs.length}',
                    ),
                    _MiniProfileMetric(
                      label: 'Propositions de chants',
                      value: '${_memberSpace.songSubmissions.length}',
                    ),
                    _MiniProfileMetric(
                      label: 'Cotisations',
                      value: _memberSpace.contributions.status,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _ProfileSectionList(
                  title: 'Programmes récents',
                  emptyText: 'Aucun programme récent pour le moment.',
                  children: _memberSpace.recentPrograms
                      .map(
                        (program) => _ProfileInfoRow(
                          title: program.title,
                          subtitle: _formatProgramSummary(program),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 14),
                _ProfileSectionList(
                  title: 'Demandes sociales',
                  emptyText: 'Aucune demande sociale enregistrée.',
                  children: _memberSpace.socialAidRequests
                      .map(
                        (request) => _ProfileInfoRow(
                          title: request.subject,
                          subtitle: _formatSocialAidSummary(request),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 14),
                _ProfileSectionList(
                  title: 'Mes propositions de chants',
                  emptyText: 'Aucune proposition de chant pour le moment.',
                  children: _memberSpace.songSubmissions
                      .map(
                        (song) => _ProfileInfoRow(
                          title: song.title,
                          subtitle:
                              '${_normalizeStatus(song.validationStatus)} · ${DateFormat('dd/MM/yyyy').format(song.updatedAtUtc.toLocal())}',
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 14),
                _ProfileSectionList(
                  title: 'Favoris musicaux',
                  emptyText: 'Aucun favori musical pour le moment.',
                  children: _memberSpace.favoriteSongs
                      .map(
                        (song) => _ProfileInfoRow(
                          title: song.title,
                          subtitle: song.composer.trim().isNotEmpty == true
                              ? song.composer
                              : 'Compositeur non renseigné',
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        if (_onglet == 2) ...[
          _SectionCard(
            title: 'Mot de passe',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vous recevrez un code par e-mail pour confirmer le changement.',
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _saving ? null : _changePassword,
                  child: const Text('Changer mon mot de passe'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Suppression du compte',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Un administrateur traite votre demande, puis efface votre compte et vos données personnelles.',
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: _saving ? null : _requestAccountDeletion,
                  child: const Text('Demander la suppression du compte'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  int _onglet = 0;

  Widget _buildCarteMembre() {
    final styles = Theme.of(context).textTheme;
    final acces = [
      if (_profile.assistantAccessEnabled) 'Assistant actif',
      if (_profile.musicLibraryAccessEnabled) 'Bibliothèque active',
      if (_profile.socialAidAccessEnabled) 'Aide sociale active',
    ];
    return BmkCarte(
      marges: EdgeInsets.zero,
      child: Column(
        children: [
          SizedBox(
            height: 150,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 96,
                  child: CustomPaint(painter: VoutePainter()),
                ),
                GestureDetector(
                  onTap: _saving ? null : _pickAndUploadPhoto,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: BmkAvatar(
                      nom: _profile.fullName,
                      photoUrl: _profile.photoUrl,
                      taille: 104,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: MediaQuery.sizeOf(context).width / 2 + 6,
                  child: IconButton(
                    tooltip: 'Changer la photo',
                    style: IconButton.styleFrom(
                      backgroundColor: BomokoTokens.gold500,
                    ),
                    onPressed: _saving ? null : _pickAndUploadPhoto,
                    icon: const BmkIcon(BmkIcone.photo, taille: 20),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Column(
              children: [
                Text(
                  _profile.fullName,
                  textAlign: TextAlign.center,
                  style: styles.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  _profile.roles.map(roleLisible).join(', '),
                  textAlign: TextAlign.center,
                  style: styles.labelLarge!.copyWith(color: BomokoTokens.brun),
                ),
                if (acces.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    acces.join(' · '),
                    textAlign: TextAlign.center,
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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      _profile = await widget.authRepository.getProfile();
      _firstNameController.text = _profile.firstName;
      _lastNameController.text = _profile.lastName;
      _emailController.text = _profile.email;
      final phoneParts = _splitPhoneNumber(_profile.phoneNumber);
      _phoneCountryCode = phoneParts.$1;
      _phoneController.text = phoneParts.$2;
      _parishController.text = _profile.parish;
      _choirNameController.text = _profile.choirName;
      _choirRoleController.text = _profile.choirRole;
      _showPhoneInDirectory = _profile.showPhoneInDirectory;
      _playsInstrument = _profile.playsInstrument;
      _instrumentsController.text = _profile.instruments;
      final competencies = _profile.competencies;
      if (competencies.isNotEmpty &&
          !_competencyOptions.contains(competencies)) {
        _competenciesController.text = 'Autre';
        _otherCompetencyController.text = competencies;
      } else {
        _competenciesController.text = competencies;
        _otherCompetencyController.clear();
      }
      widget.onProfileChanged(_profile);
      try {
        _memberSpace = await widget.authRepository.getMemberSpace();
      } catch (_) {
        // Le profil reste utilisable même si les résumés communautaires sont
        // temporairement indisponibles.
      }
    } catch (e) {
      _error = _formatProfileErrorMessage(e);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  bool get _canManageAdminSettings =>
      _profile.roles.any((role) => role == 'Administrator');

  bool get _canManageLiturgicalCalendar => _profile.roles.any(
    (role) => role == 'Administrator' || role == 'LiturgicalReferent',
  );

  String _resolveCompetencies() {
    final selected = _competenciesController.text.trim();
    final other = _otherCompetencyController.text.trim();
    if (selected == 'Autre') {
      return other.isEmpty ? '' : other;
    }

    return selected.isEmpty ? '' : selected;
  }

  Set<String> get _selectedInstruments => _instrumentsController.text
      .split(',')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet();

  void _toggleProfileInstrument(String instrument, bool selected) {
    final values = _selectedInstruments;
    if (selected) {
      values.add(instrument);
    } else {
      values.remove(instrument);
    }
    setState(() => _instrumentsController.text = values.join(', '));
  }

  String _formatProgramSummary(MemberSpaceProgramDto program) {
    final updatedAt = DateFormat(
      'dd/MM/yyyy HH:mm',
    ).format(program.updatedAtUtc.toLocal());
    return '$updatedAt · ${_normalizeStatus(program.status)}';
  }

  String _formatSocialAidSummary(MemberSpaceSocialAidDto request) {
    final updatedAt = DateFormat(
      'dd/MM/yyyy HH:mm',
    ).format(request.updatedAtUtc.toLocal());
    return '${_normalizeStatus(request.status)} · $updatedAt';
  }

  String _normalizeStatus(String status) {
    switch (status.trim().toLowerCase()) {
      case 'draft':
        return 'Brouillon';
      case 'completed':
        return 'Terminé';
      case 'generated':
        return 'Généré';
      case 'archived':
        return 'Archivé';
      case 'submitted':
        return 'Soumise';
      case 'inreview':
      case 'in_review':
        return 'En analyse';
      case 'approved':
        return 'Approuvée';
      case 'rejected':
        return 'Refusée';
      case 'closed':
        return 'Clôturée';
      default:
        return status;
    }
  }

  (String, String) _splitPhoneNumber(String phoneNumber) {
    final value = phoneNumber.trim();
    if (value.isEmpty || !value.startsWith('+')) {
      return ('+243', value);
    }

    final parts = value.split(RegExp(r'\s+'));
    if (parts.length <= 1) {
      return (value, '');
    }

    return (parts.first, parts.skip(1).join(' '));
  }

  String _composePhoneNumber() {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      return '';
    }

    if (phone.startsWith('+') || phone.startsWith('00')) {
      return phone;
    }

    return '$_phoneCountryCode ${phone.replaceFirst(RegExp(r'^0+'), '')}';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      _profile = await widget.authRepository.updateProfile(
        UpdateProfilePayload(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          email: _emailController.text.trim().isEmpty
              ? ''
              : _emailController.text.trim(),
          phoneNumber: _composePhoneNumber(),
          parish: _parishController.text.trim().isEmpty
              ? ''
              : _parishController.text.trim(),
          choirName: _choirNameController.text.trim().isEmpty
              ? ''
              : _choirNameController.text.trim(),
          choirRole: _choirRoleController.text.trim().isEmpty
              ? ''
              : _choirRoleController.text.trim(),
          competencies: _resolveCompetencies(),
          showPhoneInDirectory: _showPhoneInDirectory,
          playsInstrument: _playsInstrument,
          instruments: _playsInstrument
              ? _instrumentsController.text.trim()
              : '',
        ),
      );
      try {
        _memberSpace = await widget.authRepository.getMemberSpace();
      } catch (_) {
        // Une panne du résumé membre ne doit pas annuler la mise à jour du profil.
      }
      widget.onProfileChanged(_profile);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profil mis à jour.')));
      }
    } catch (e) {
      _error = _formatProfileErrorMessage(e);
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _requestAccountDeletion() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Demande de suppression'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Votre compte peut être lié à des programmes, chants ou responsabilités. La demande sera donc transmise à l’administration.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Motif de la demande',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Envoyer'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      controller.dispose();
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      _profile = await widget.authRepository.requestAccountDeletion(
        controller.text.trim(),
      );
      widget.onProfileChanged(_profile);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Demande de suppression transmise.')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      controller.dispose();
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final code = TextEditingController();
    final next = TextEditingController();
    final confirmation = TextEditingController();
    try {
      final shouldSend = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Changer mon mot de passe'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Saisissez votre mot de passe actuel. Un code de confirmation sera envoyé à votre adresse e-mail.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: current,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mot de passe actuel',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Recevoir le code'),
            ),
          ],
        ),
      );
      if (shouldSend != true || current.text.isEmpty) return;

      setState(() => _saving = true);
      final sent = await widget.authRepository.requestChangePasswordCode(
        current.text,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(sent.message)));

      final shouldConfirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirmer le nouveau mot de passe'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: code,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: 'Code reçu par e-mail',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: next,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Nouveau mot de passe',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: confirmation,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirmer le mot de passe',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirmer'),
            ),
          ],
        ),
      );
      if (shouldConfirm != true) return;
      if (code.text.trim().length != 6 || next.text.length < 8) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Saisissez le code à 6 chiffres et un mot de passe d’au moins 8 caractères.',
              ),
            ),
          );
        }
        return;
      }

      if (mounted) setState(() => _saving = true);
      await widget.authRepository.confirmChangePassword(
        currentPassword: current.text,
        code: code.text.trim(),
        newPassword: next.text,
        confirmPassword: confirmation.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Mot de passe modifié. Connectez-vous de nouveau avec votre nouveau mot de passe.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = _formatProfileErrorMessage(error));
      }
    } finally {
      current.dispose();
      code.dispose();
      next.dispose();
      confirmation.dispose();
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: false,
      );
      if (result == null || result.files.isEmpty) {
        return;
      }
      final path = result.files.single.path;
      if (path == null || path.trim().isEmpty) {
        return;
      }

      setState(() {
        _saving = true;
        _error = null;
      });

      _profile = await widget.authRepository.uploadProfilePhoto(File(path));
      widget.onProfileChanged(_profile);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo de profil mise à jour.')),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = _formatProfileErrorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _openAdminSettings() async {
    final profile = _profile;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminSettingsScreen(
          authRepository: widget.authRepository,
          profile: profile,
        ),
      ),
    );
  }

  Future<void> _openAdminLiturgicalCalendar() async {
    final profile = _profile;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminLiturgicalCalendarScreen(
          authRepository: widget.authRepository,
          profile: profile,
        ),
      ),
    );
  }
}

String _formatProfileErrorMessage(Object error) {
  final raw = error
      .toString()
      .replaceFirst(RegExp(r'^Exception:\s*'), '')
      .trim();

  if (raw.contains('Seules les images sont autorisées')) {
    return 'Impossible de mettre à jour la photo : seules les images sont autorisées.';
  }

  if (raw.contains('Connexion impossible à l\'API BOMOKO')) {
    return raw;
  }

  if (raw.contains('validation errors occurred')) {
    return 'Impossible de mettre à jour la photo. Vérifiez que le fichier choisi est bien une image.';
  }

  return raw;
}

class _MiniProfileMetric extends StatelessWidget {
  const _MiniProfileMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BomokoTokens.surfaceStrong,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: BomokoTokens.neutral200.withValues(alpha: 0.72),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
              color: BomokoTokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _ProfileSectionList extends StatelessWidget {
  const _ProfileSectionList({
    required this.title,
    required this.emptyText,
    required this.children,
  });

  final String title;
  final String emptyText;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (children.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: BomokoTokens.surfaceStrong,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: BomokoTokens.neutral200.withValues(alpha: 0.72),
              ),
            ),
            child: Text(
              emptyText,
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                color: BomokoTokens.textSecondary,
              ),
            ),
          )
        else
          Column(children: children),
      ],
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BomokoTokens.surfaceStrong,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: BomokoTokens.neutral200.withValues(alpha: 0.72),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium!.copyWith(color: BomokoTokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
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
          Container(
            width: 48,
            height: 4,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: BomokoTokens.gold500,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall!.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.02,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
