import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/screens/auth_login_screen.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/country_phone.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_confirm_dialog.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_password_eye.dart';
import 'package:flutter/material.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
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
    'Formation',
    'Composition',
    'Arrangement',
    'Liturgie',
    'Instrument',
    'Technique studio',
    'Administration',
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
    'Autre',
  ];

  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _parishController = TextEditingController();
  final _choirNameController = TextEditingController();
  final _choirRoleController = TextEditingController();
  final Set<String> _selectedCompetencies = <String>{};
  final _otherCompetencyController = TextEditingController();
  final Set<String> _selectedInstruments = <String>{};
  final _otherInstrumentController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _loading = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _playsInstrument = false;
  String _phoneCountryCode = '+243';
  String? _error;
  String? _message;
  List<String> _availablePhoneCountryCodes = _phoneCountryCodes.toList();
  List<String> _availableChoirRoles = _choirRoles.toList();

  @override
  void initState() {
    super.initState();
    _loadReferenceData();
  }

  Future<void> _loadReferenceData() async {
    try {
      final taxonomies = await widget.authRepository.getPublicTaxonomies();
      if (!mounted) return;
      setState(() {
        if (taxonomies.phoneCountryCodes.isNotEmpty) {
          _availablePhoneCountryCodes = taxonomies.phoneCountryCodes;
          if (!_availablePhoneCountryCodes.contains(_phoneCountryCode)) {
            _phoneCountryCode = _availablePhoneCountryCodes.contains('+243')
                ? '+243'
                : _availablePhoneCountryCodes.first;
          }
        }
        if (taxonomies.choirRoles.isNotEmpty) {
          _availableChoirRoles = taxonomies.choirRoles;
        }
      });
    } catch (_) {
      // Les valeurs métier intégrées restent disponibles hors connexion.
    }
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
    _otherCompetencyController.dispose();
    _otherInstrumentController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
            children: [
              const EnseigneCompte(),
              const SizedBox(height: 26),
              const BmkEntete(
                surtitre: 'Nouveau membre',
                titre: 'Rejoignez la communauté',
                intro:
                    'Un administrateur validera votre compte avant de vous ouvrir l’espace membre.',
              ),
              const SizedBox(height: 22),
              _RegisterPanel(formKey: _formKey, state: this),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> onRegister() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _message = null;
    });

    try {
      final response = await widget.authRepository.register(
        RegisterPayload(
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
          playsInstrument: _playsInstrument,
          instruments: _resolveInstruments(),
          password: _passwordController.text,
          confirmPassword: _confirmPasswordController.text,
        ),
      );

      if (!mounted) {
        return;
      }

      await widget.authRepository.clearTokens();
      if (!mounted) return;
      await showBomokoMessage(
        context,
        title: 'Demande d’accès envoyée',
        message: response.message.trim().isNotEmpty
            ? response.message
            : 'Votre compte a été créé et reste en attente de validation par un administrateur. Vous recevrez un message dès son approbation.',
        buttonLabel: 'Revenir à la connexion',
        icon: Icons.mark_email_read_outlined,
      );
      if (!mounted) return;
      Navigator.of(context)
        ..popUntil((route) => route.isFirst)
        ..push(
          MaterialPageRoute<void>(
            builder: (_) => LoginScreen(authRepository: widget.authRepository),
          ),
        );
    } catch (e) {
      setState(() => _error = messageErreur(e));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String _resolveCompetencies() {
    final selected = _selectedCompetencies
        .where((value) => value != 'Autre')
        .toList();
    final other = _otherCompetencyController.text.trim();
    if (_selectedCompetencies.contains('Autre') && other.isNotEmpty) {
      selected.add(other);
    }
    return selected.join(', ');
  }

  String _resolveInstruments() {
    if (!_playsInstrument) return '';
    final selected = _selectedInstruments
        .where((value) => value != 'Autre')
        .toList();
    final other = _otherInstrumentController.text.trim();
    if (_selectedInstruments.contains('Autre') && other.isNotEmpty) {
      selected.add(other);
    }
    return selected.join(', ');
  }

  void toggleInstrument(String value, bool selected) {
    setState(() {
      if (selected) {
        _selectedInstruments.add(value);
      } else {
        _selectedInstruments.remove(value);
      }
      if (!_selectedInstruments.contains('Autre')) {
        _otherInstrumentController.clear();
      }
    });
  }

  void setPlaysInstrument(bool value) {
    setState(() {
      _playsInstrument = value;
      if (!value) {
        _selectedInstruments.clear();
        _otherInstrumentController.clear();
      }
    });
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

  void toggleCompetency(String value, bool selected) {
    setState(() {
      if (selected) {
        _selectedCompetencies.add(value);
      } else {
        _selectedCompetencies.remove(value);
      }
      if (!_selectedCompetencies.contains('Autre')) {
        _otherCompetencyController.clear();
      }
    });
  }

  void selectPhoneCountryCode(String value) {
    setState(() => _phoneCountryCode = value);
  }

  void selectChoirRole(String value) {
    setState(() => _choirRoleController.text = value);
  }

  void togglePasswordVisibility() {
    setState(() => _showPassword = !_showPassword);
  }

  void toggleConfirmPasswordVisibility() {
    setState(() => _showConfirmPassword = !_showConfirmPassword);
  }
}

class _RegisterPanel extends StatelessWidget {
  const _RegisterPanel({required this.formKey, required this.state});

  final GlobalKey<FormState> formKey;
  final _RegisterScreenState state;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state._error != null) ...[
            Text(
              state._error!,
              style: const TextStyle(color: BomokoTokens.stateError),
            ),
            const SizedBox(height: 8),
          ],
          if (state._message != null) ...[
            Text(
              state._message!,
              style: const TextStyle(color: BomokoTokens.stateSuccess),
            ),
            const SizedBox(height: 8),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 420;
              final fieldWidth = narrow
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: fieldWidth,
                    child: TextFormField(
                      controller: state._firstNameController,
                      decoration: const InputDecoration(labelText: 'Prénom'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Champ requis'
                          : null,
                    ),
                  ),
                  SizedBox(
                    width: fieldWidth,
                    child: TextFormField(
                      controller: state._lastNameController,
                      decoration: const InputDecoration(labelText: 'Nom'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Champ requis'
                          : null,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: state._emailController,
            decoration: const InputDecoration(labelText: 'E-mail'),
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              final email = value?.trim() ?? '';
              if (email.isEmpty) return 'L’e-mail est requis.';
              if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                return 'Saisissez une adresse e-mail valide.';
              }
              return null;
            },
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 360;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: narrow ? constraints.maxWidth : 110,
                    child: DropdownButtonFormField<String>(
                      initialValue: state._phoneCountryCode,
                      decoration: const InputDecoration(labelText: 'Indicatif'),
                      items: state._availablePhoneCountryCodes
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(countryPhoneCompactLabel(value)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          state.selectPhoneCountryCode(value ?? '+243'),
                    ),
                  ),
                  SizedBox(
                    width: narrow
                        ? constraints.maxWidth
                        : constraints.maxWidth - 120,
                    child: TextFormField(
                      controller: state._phoneController,
                      decoration: const InputDecoration(labelText: 'Téléphone'),
                      keyboardType: TextInputType.phone,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: state._parishController,
            decoration: const InputDecoration(labelText: 'Paroisse'),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: state._choirNameController,
            decoration: const InputDecoration(labelText: 'Chorale'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: state._choirRoleController.text.isEmpty
                ? null
                : state._choirRoleController.text,
            decoration: const InputDecoration(labelText: 'Fonction chorale'),
            items: state._availableChoirRoles
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) => state.selectChoirRole(value ?? ''),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: BomokoTokens.indigo50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BomokoTokens.borderSoft),
            ),
            child: SwitchListTile.adaptive(
              value: state._playsInstrument,
              onChanged: state.setPlaysInstrument,
              secondary: const Icon(Icons.piano_rounded),
              title: const Text('Je joue d’un instrument'),
              subtitle: const Text(
                'Indiquez un ou plusieurs instruments pour l’annuaire.',
              ),
            ),
          ),
          if (state._playsInstrument) ...[
            const SizedBox(height: 10),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Instrument(s)',
                alignLabelWithHint: true,
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in _RegisterScreenState._instrumentOptions)
                    FilterChip(
                      label: Text(value),
                      selected: state._selectedInstruments.contains(value),
                      onSelected: (selected) =>
                          state.toggleInstrument(value, selected),
                    ),
                ],
              ),
            ),
            if (state._selectedInstruments.contains('Autre')) ...[
              const SizedBox(height: 10),
              TextFormField(
                controller: state._otherInstrumentController,
                decoration: const InputDecoration(
                  labelText: 'Autre instrument',
                ),
              ),
            ],
          ],
          const SizedBox(height: 10),
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Compétences',
              helperText: 'Vous pouvez sélectionner plusieurs compétences.',
              alignLabelWithHint: true,
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in _RegisterScreenState._competencyOptions)
                  FilterChip(
                    label: Text(value),
                    selected: state._selectedCompetencies.contains(value),
                    onSelected: (selected) =>
                        state.toggleCompetency(value, selected),
                  ),
              ],
            ),
          ),
          if (state._selectedCompetencies.contains('Autre')) ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: state._otherCompetencyController,
              decoration: const InputDecoration(labelText: 'Autre compétence'),
            ),
          ],
          const SizedBox(height: 10),
          TextFormField(
            controller: state._passwordController,
            obscureText: !state._showPassword,
            decoration:
                const InputDecoration(
                  labelText: 'Mot de passe',
                  helperText:
                      'Minimum 8 caractères avec majuscule, minuscule et chiffre.',
                ).copyWith(
                  suffixIcon: BomokoPasswordEye(
                    visible: state._showPassword,
                    onPressed: state.togglePasswordVisibility,
                  ),
                ),
            validator: (value) {
              final password = value ?? '';
              if (password.trim().isEmpty) {
                return 'Champ requis';
              }
              if (password.length < 8) {
                return 'Le mot de passe doit contenir au moins 8 caractères.';
              }
              if (!RegExp(r'[A-Z]').hasMatch(password)) {
                return 'Ajoutez au moins une majuscule.';
              }
              if (!RegExp(r'[a-z]').hasMatch(password)) {
                return 'Ajoutez au moins une minuscule.';
              }
              if (!RegExp(r'\d').hasMatch(password)) {
                return 'Ajoutez au moins un chiffre.';
              }
              return null;
            },
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: state._confirmPasswordController,
            obscureText: !state._showConfirmPassword,
            decoration: InputDecoration(
              labelText: 'Confirmer le mot de passe',
              suffixIcon: BomokoPasswordEye(
                visible: state._showConfirmPassword,
                onPressed: state.toggleConfirmPasswordVisibility,
              ),
            ),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Champ requis' : null,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: state._loading ? null : state.onRegister,
            child: state._loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Envoyer ma demande'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: state._loading
                ? null
                : () => Navigator.of(context).pop(),
            child: const Text('J’ai déjà un compte'),
          ),
        ],
      ),
    );
  }
}
