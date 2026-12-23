import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/screens/register_screen.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/bomoko_text_encoding.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_password_eye.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authRepository});

  static const String routeName = '/';

  final AuthRepository authRepository;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
            children: [
              const EnseigneCompte(),
              const SizedBox(height: 26),
              const BmkEntete(surtitre: 'Accès membre', titre: 'Se connecter'),
              const SizedBox(height: 22),
              Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null) ...[
                        BmkCarte(
                          fond: BomokoTokens.gold100,
                          marges: const EdgeInsets.all(14),
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: BomokoTokens.stateError,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _identifierController,
                        decoration: const InputDecoration(
                          labelText: 'E-mail ou téléphone',
                        ),
                        autofillHints: const [AutofillHints.username],
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Écrivez votre e-mail ou votre téléphone.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: !_showPassword,
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _loading ? null : _onLogin(),
                        decoration: InputDecoration(
                          labelText: 'Mot de passe',
                          suffixIcon: BomokoPasswordEye(
                            visible: _showPassword,
                            onPressed: () =>
                                setState(() => _showPassword = !_showPassword),
                          ),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Écrivez votre mot de passe.'
                            : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _loading
                              ? null
                              : _openForgotPasswordDialog,
                          child: const Text('Mot de passe oublié ?'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: _loading ? null : _onLogin,
                        child: Text(_loading ? 'Connexion…' : 'Se connecter'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _loading
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => RegisterScreen(
                                    authRepository: widget.authRepository,
                                  ),
                                ),
                              ),
                        child: const Text('Créer un compte'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst),
                        child: const Text('Continuer comme visiteur'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> _onLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await widget.authRepository.login(
        identifier: _identifierController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) {
        return;
      }

      TextInput.finishAutofillContext();
      await BmkSession.charger();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      BmkSession.onglet.value = 3;
    } catch (e) {
      setState(() => _error = _friendlyAuthenticationError(e));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openForgotPasswordDialog() async {
    final identifierController = TextEditingController(
      text: _identifierController.text.trim(),
    );
    ForgotPasswordResponseDto? response;
    String? localError;
    var sending = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> send() async {
              if (identifierController.text.trim().isEmpty) {
                setDialogState(
                  () => localError =
                      'Veuillez renseigner votre e-mail ou votre téléphone.',
                );
                return;
              }

              setDialogState(() {
                sending = true;
                localError = null;
              });

              try {
                response = await widget.authRepository.forgotPassword(
                  identifierController.text.trim(),
                );
              } catch (e) {
                localError = _friendlyAuthenticationError(e);
              } finally {
                if (dialogContext.mounted) {
                  setDialogState(() => sending = false);
                }
              }
            }

            return AlertDialog(
              title: const Text('Réinitialiser le mot de passe'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: identifierController,
                      decoration: const InputDecoration(
                        labelText: 'E-mail ou téléphone',
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (localError != null) ...[
                      Text(
                        localError!,
                        style: const TextStyle(color: BomokoTokens.stateError),
                      ),
                    ],
                    if (response != null) ...[
                      Text(
                        response!.message,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Consultez votre boîte e-mail puis saisissez le code à six chiffres.',
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: sending
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Fermer'),
                ),
                TextButton(
                  onPressed: sending || response == null
                      ? null
                      : () {
                          Navigator.of(dialogContext).pop();
                          _openResetPasswordDialog(
                            identifier: identifierController.text.trim(),
                          );
                        },
                  child: const Text('Saisir le code'),
                ),
                FilledButton(
                  onPressed: sending ? null : send,
                  child: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Envoyer'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openResetPasswordDialog({String? identifier}) async {
    final identifierController = TextEditingController(
      text: identifier ?? _identifierController.text.trim(),
    );
    final tokenController = TextEditingController();
    final passwordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    String? localError;
    var submitting = false;
    var showNewPassword = false;
    var showConfirmPassword = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> submit() async {
              if (identifierController.text.trim().isEmpty ||
                  tokenController.text.trim().isEmpty ||
                  passwordController.text.isEmpty ||
                  confirmPasswordController.text.isEmpty) {
                setDialogState(
                  () => localError = 'Tous les champs sont requis.',
                );
                return;
              }

              setDialogState(() {
                submitting = true;
                localError = null;
              });

              try {
                await widget.authRepository.resetPassword(
                  ResetPasswordPayload(
                    identifier: identifierController.text.trim(),
                    code: tokenController.text.trim(),
                    newPassword: passwordController.text,
                    confirmPassword: confirmPasswordController.text,
                  ),
                );

                if (!dialogContext.mounted) {
                  return;
                }

                Navigator.of(dialogContext).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Le mot de passe a été réinitialisé. Vous pouvez vous connecter.',
                      ),
                    ),
                  );
                }
              } catch (e) {
                setDialogState(
                  () => localError = _friendlyAuthenticationError(e),
                );
              } finally {
                if (dialogContext.mounted) {
                  setDialogState(() => submitting = false);
                }
              }
            }

            return AlertDialog(
              title: const Text('Saisir le code de réinitialisation'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: identifierController,
                      decoration: const InputDecoration(
                        labelText: 'E-mail ou téléphone',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: tokenController,
                      decoration: const InputDecoration(
                        labelText: 'Code de réinitialisation',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: passwordController,
                      obscureText: !showNewPassword,
                      decoration: InputDecoration(
                        labelText: 'Nouveau mot de passe',
                        suffixIcon: BomokoPasswordEye(
                          visible: showNewPassword,
                          onPressed: () => setDialogState(
                            () => showNewPassword = !showNewPassword,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: confirmPasswordController,
                      obscureText: !showConfirmPassword,
                      decoration: InputDecoration(
                        labelText: 'Confirmer le mot de passe',
                        suffixIcon: BomokoPasswordEye(
                          visible: showConfirmPassword,
                          onPressed: () => setDialogState(
                            () => showConfirmPassword = !showConfirmPassword,
                          ),
                        ),
                      ),
                    ),
                    if (localError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        localError!,
                        style: const TextStyle(color: BomokoTokens.stateError),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: submitting
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Annuler'),
                ),
                FilledButton(
                  onPressed: submitting ? null : submit,
                  child: submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Réinitialiser'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Logo en arc et nom de la communauté, en haut des écrans de compte.
class EnseigneCompte extends StatelessWidget {
  const EnseigneCompte({super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Image.asset(
        'assets/branding/logo-arc-couleur.png',
        height: 58,
        excludeFromSemantics: true,
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'BOMOKO NA MINDULE',
              style: Theme.of(
                context,
              ).textTheme.titleSmall!.copyWith(color: BomokoTokens.textPrimary),
            ),
            Text(
              'Communauté des chefs de chœur',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      if (Navigator.of(context).canPop())
        IconButton(
          tooltip: 'Fermer',
          onPressed: () => Navigator.of(context).pop(),
          icon: const BmkIcon(BmkIcone.fermer),
        ),
    ],
  );
}

String _friendlyAuthenticationError(Object error) {
  final message = BomokoTextEncoding.text(messageErreur(error)).trim();
  if (message.isEmpty ||
      message.contains('not a subtype of type') ||
      message.contains('type cast')) {
    return 'La connexion n’a pas pu être terminée. Fermez puis rouvrez '
        'l’application et réessayez.';
  }
  return message;
}
