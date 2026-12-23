import 'package:bomoko_mobile/src/models/ajouts_models.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:flutter/material.dart';

/// Rencontres de la communauté, avec inscription en un geste.
class EvenementsScreen extends StatefulWidget {
  const EvenementsScreen({super.key});

  @override
  State<EvenementsScreen> createState() => _EvenementsScreenState();
}

class _EvenementsScreenState extends State<EvenementsScreen> {
  bool _passes = false;
  String? _occupe;
  late Future<List<EvenementDto>> _evenements = _charger();

  bool get _organise => BmkSession.aRole(const ['Administrator', 'Committee']);

  Future<List<EvenementDto>> _charger() async => [
    for (final item
        in (await BmkSession.depot.lire(
                  'community/events',
                  parametres: {'past': '$_passes'},
                )
                as List? ??
            const []))
      EvenementDto.fromJson(item as Map),
  ];

  Future<void> _rafraichir() async {
    final futur = _charger();
    setState(() => _evenements = futur);
    await futur.catchError((_) => const <EvenementDto>[]);
  }

  Future<void> _inscrire(EvenementDto evenement) async {
    setState(() => _occupe = evenement.id);
    try {
      await BmkSession.depot.envoyer(
        evenement.inscrit ? 'DELETE' : 'POST',
        'community/events/${evenement.id}/registration',
      );
      if (mounted) {
        annoncer(
          context,
          evenement.inscrit
              ? 'Votre inscription est annulée.'
              : 'Votre participation est enregistrée.',
        );
      }
      await _rafraichir();
    } catch (erreur) {
      if (mounted) annoncer(context, messageErreur(erreur));
    } finally {
      if (mounted) setState(() => _occupe = null);
    }
  }

  Future<void> _modifier([EvenementDto? evenement]) async {
    final change = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FormulaireEvenement(evenement: evenement),
    );
    if (change == true) await _rafraichir();
  }

  Future<void> _annuler(EvenementDto evenement) async {
    final accord = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: const Text('Annuler cet événement ?'),
        content: Text(
          '« ${evenement.titre} » sera marqué comme annulé pour tous les membres.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogue, false),
            child: const Text('Retour'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogue, true),
            child: const Text('Annuler l’événement'),
          ),
        ],
      ),
    );
    if (accord != true) return;
    try {
      await BmkSession.depot.envoyer(
        'POST',
        'community/events/${evenement.id}/cancel',
      );
      await _rafraichir();
    } catch (erreur) {
      if (mounted) annoncer(context, messageErreur(erreur));
    }
  }

  Future<void> _inscrits(EvenementDto evenement) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Inscrits à « ${evenement.titre} »',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          BmkChargement(
            futur: BmkSession.depot.lire(
              'community/events/${evenement.id}/registrations',
            ),
            builder: (context, donnees) {
              final liste = donnees as List? ?? const [];
              if (liste.isEmpty) {
                return const BmkVide(
                  titre: 'Personne n’est encore inscrit',
                  icone: BmkIcone.membres,
                );
              }
              return BmkListe(
                lignes: [
                  for (final inscrit in liste.cast<Map>())
                    BmkLigne(
                      icone: BmkIcone.profil,
                      titre:
                          (inscrit['displayName'] ?? inscrit['fullName'] ?? '')
                              as String,
                      detail: [
                        inscrit['choirName'],
                        inscrit['parish'],
                      ].whereType<String>().join(' · '),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => BmkEcran(
    onRefresh: _rafraichir,
    children: [
      BmkEntete(
        titre: 'Événements',
        intro:
            'Les rencontres de la communauté. Inscrivez-vous en un geste ; vous pouvez annuler tant que les inscriptions sont ouvertes.',
        actions: [
          if (_organise)
            FilledButton(
              onPressed: _modifier,
              child: const Text('Créer un événement'),
            ),
        ],
      ),
      const SizedBox(height: 16),
      BmkOnglets(
        titres: const ['À venir', 'Passés'],
        actif: _passes ? 1 : 0,
        onChange: (rang) {
          _passes = rang == 1;
          _rafraichir();
        },
      ),
      const SizedBox(height: 16),
      BmkChargement(
        futur: _evenements,
        reessayer: _rafraichir,
        builder: (context, liste) => liste.isEmpty
            ? BmkVide(
                titre: _passes
                    ? 'Aucun événement passé'
                    : 'Aucun événement annoncé pour le moment',
                texte: _passes
                    ? ''
                    : 'Vous serez prévenu dès qu’une rencontre est publiée.',
                icone: BmkIcone.date,
              )
            : Column(
                children: [
                  for (final evenement in liste) ...[
                    _carte(evenement),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
      ),
    ],
  );

  Widget _carte(EvenementDto evenement) {
    final styles = Theme.of(context).textTheme;
    final debut = evenement.debut;
    final lieu = evenement.lieu.isEmpty ? 'Lieu à préciser' : evenement.lieu;
    return BmkCarte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(evenement.titre, style: styles.titleLarge),
          const SizedBox(height: 8),
          Text(
            '${debut == null ? 'Date à préciser' : dateEtHeure(debut)} · $lieu',
            style: styles.labelLarge!.copyWith(
              color: BomokoTokens.brun,
              height: 1.4,
            ),
          ),
          if (evenement.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(evenement.description, style: styles.bodyLarge),
          ],
          const SizedBox(height: 10),
          Text(
            [
              '${evenement.inscrits} inscrit${evenement.inscrits > 1 ? 's' : ''}',
              if (evenement.places != null)
                '${evenement.places} place${evenement.places! > 1 ? 's' : ''} restante${evenement.places! > 1 ? 's' : ''}',
              if (!evenement.publie) 'brouillon, non visible des membres',
            ].join(' · '),
            style: styles.bodyMedium,
          ),
          if (evenement.annule) ...[
            const SizedBox(height: 10),
            Text(
              'Événement annulé',
              style: styles.labelLarge!.copyWith(
                color: BomokoTokens.stateError,
              ),
            ),
          ] else ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (evenement.inscrit)
                  OutlinedButton(
                    onPressed: _occupe == null
                        ? () => _inscrire(evenement)
                        : null,
                    child: const Text('Annuler ma participation'),
                  )
                else if (evenement.ouvert)
                  FilledButton(
                    onPressed: _occupe == null
                        ? () => _inscrire(evenement)
                        : null,
                    child: const Text('Je participe'),
                  ),
                BmkBoutonWhatsApp(
                  onPressed: () => envoyerWhatsApp(
                    context,
                    '📅 *${evenement.titre}*\n${debut == null ? 'Date à préciser' : majuscule(dateEtHeure(debut))}\n$lieu\n\nhttps://bomokonamindule.com/evenements/',
                  ),
                ),
                if (_organise) ...[
                  OutlinedButton(
                    onPressed: () => _inscrits(evenement),
                    child: const Text('Voir les inscrits'),
                  ),
                  OutlinedButton(
                    onPressed: () => _modifier(evenement),
                    child: const Text('Modifier'),
                  ),
                  TextButton(
                    onPressed: () => _annuler(evenement),
                    child: const Text('Annuler l’événement'),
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

class _FormulaireEvenement extends StatefulWidget {
  const _FormulaireEvenement({this.evenement});

  final EvenementDto? evenement;

  @override
  State<_FormulaireEvenement> createState() => _FormulaireEvenementState();
}

class _FormulaireEvenementState extends State<_FormulaireEvenement> {
  final _cle = GlobalKey<FormState>();
  late final _titre = TextEditingController(text: widget.evenement?.titre);
  late final _lieu = TextEditingController(text: widget.evenement?.lieu);
  late final _texte = TextEditingController(
    text: widget.evenement?.description,
  );
  late final _places = TextEditingController(
    text: widget.evenement?.capacite?.toString() ?? '',
  );
  late DateTime? _debut = widget.evenement?.debut?.toLocal();
  late bool _publie = widget.evenement?.publie ?? true;
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    for (final champ in [_titre, _lieu, _texte, _places]) {
      champ.dispose();
    }
    super.dispose();
  }

  Future<void> _choisirDate() async {
    final base = _debut ?? DateTime.now().add(const Duration(days: 7));
    final jour = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (jour == null || !mounted) return;
    final heure = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (heure == null) return;
    setState(
      () => _debut = DateTime(
        jour.year,
        jour.month,
        jour.day,
        heure.hour,
        heure.minute,
      ),
    );
  }

  Future<void> _enregistrer() async {
    if (!_cle.currentState!.validate()) return;
    if (_debut == null) {
      setState(() => _erreur = 'Choisissez la date et l’heure.');
      return;
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    final existant = widget.evenement;
    try {
      await BmkSession.depot.envoyer(
        existant == null ? 'POST' : 'PUT',
        existant == null
            ? 'community/events'
            : 'community/events/${existant.id}',
        {
          'title': _titre.text.trim(),
          'startsAtUtc': _debut!.toUtc().toIso8601String(),
          'endsAtUtc': existant?.fin?.toUtc().toIso8601String(),
          'location': _lieu.text.trim(),
          'description': _texte.text.trim(),
          'capacity': int.tryParse(_places.text.trim()),
          'registrationClosesAtUtc': existant?.cloture
              ?.toUtc()
              .toIso8601String(),
          'isPublished': _publie,
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (erreur) {
      if (mounted) {
        setState(() {
          _envoi = false;
          _erreur = messageErreur(erreur);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      16,
      0,
      16,
      24 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Form(
      key: _cle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.evenement == null
                ? 'Créer un événement'
                : 'Modifier l’événement',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _titre,
            decoration: const InputDecoration(labelText: 'Titre'),
            validator: (valeur) => (valeur ?? '').trim().isEmpty
                ? 'Le titre est obligatoire.'
                : null,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _choisirDate,
            child: Text(
              _debut == null
                  ? 'Choisir la date et l’heure'
                  : majuscule(dateEtHeure(_debut!)),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _lieu,
            decoration: const InputDecoration(labelText: 'Lieu'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _texte,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _places,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Nombre de places (facultatif)',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _publie,
            onChanged: (valeur) => setState(() => _publie = valeur),
            title: const Text('Visible des membres'),
          ),
          if (_erreur != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _erreur!,
                style: const TextStyle(color: BomokoTokens.stateError),
              ),
            ),
          FilledButton(
            onPressed: _envoi ? null : _enregistrer,
            child: Text(_envoi ? 'Enregistrement…' : 'Enregistrer'),
          ),
        ],
      ),
    ),
  );
}
