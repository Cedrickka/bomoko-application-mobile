import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:flutter/material.dart';

class ProgramTemplatesScreen extends StatefulWidget {
  const ProgramTemplatesScreen({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<ProgramTemplatesScreen> createState() => _ProgramTemplatesScreenState();
}

class _ProgramTemplatesScreenState extends State<ProgramTemplatesScreen> {
  List<ProgramTemplateDto> _templates = const [];
  bool _loading = true;
  String? _error;
  String? _creatingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.authRepository.getProgramTemplates();
      if (mounted) setState(() => _templates = result.items);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Les modèles ne peuvent pas être chargés pour le moment.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _useTemplate(ProgramTemplateDto template) async {
    final includeSongs = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Utiliser ${template.name}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Choisissez ce qui doit être repris dans le nouveau programme.',
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.library_music_outlined),
                label: const Text('Structure et chants'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, false),
                icon: const Icon(Icons.account_tree_outlined),
                label: const Text('Structure uniquement'),
              ),
            ],
          ),
        ),
      ),
    );
    if (includeSongs == null) return;
    setState(() => _creatingId = template.id);
    try {
      await widget.authRepository.createMassProgramFromTemplate(
        template.id,
        CreateProgramFromTemplatePayload(
          includeSongs: includeSongs,
          title: '${template.name} — reprise',
          choirName: '',
          celebrationDateUtc: DateTime.now(),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le programme a été créé à partir du modèle.'),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Création impossible. Vérifiez le modèle puis réessayez.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _creatingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BmkAppBar(),
      body: Container(
        color: Colors.white,
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              BomokoTokens.pagePadding,
              BomokoTokens.pagePadding,
              BomokoTokens.pagePadding,
              MediaQuery.paddingOf(context).bottom + 32,
            ),
            children: [
              const BmkEntete(
                surtitre: 'Programmes liturgiques',
                titre: 'Mes modèles',
                intro:
                    'Reprenez une messe déjà préparée, avec ou sans ses chants.',
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error != null)
                BmkVide.erreur(reessayer: _load)
              else if (_templates.isEmpty)
                BmkVide(
                  icone: BmkIcone.epingle,
                  titre: 'Aucun modèle pour le moment',
                  texte:
                      'Ouvrez un programme terminé dans l’assistant, puis '
                      'enregistrez-le comme modèle.',
                  action: 'Voir mes programmes',
                  onAction: () =>
                      BmkNavigation.ouvrir(context, BmkPage.programmes),
                )
              else
                BmkListe(
                  lignes: [
                    for (final modele in _templates)
                      BmkLigne(
                        icone: BmkIcone.epingle,
                        titre: modele.name,
                        detail: _creatingId == modele.id
                            ? 'Création en cours…'
                            : 'Toucher pour préparer une messe',
                        onTap: _creatingId == null
                            ? () => _useTemplate(modele)
                            : null,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
