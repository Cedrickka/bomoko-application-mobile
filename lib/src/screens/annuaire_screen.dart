import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:flutter/material.dart';

/// Annuaire des membres, avec appel et message en un geste.
class AnnuaireScreen extends StatefulWidget {
  const AnnuaireScreen({super.key});

  @override
  State<AnnuaireScreen> createState() => _AnnuaireScreenState();
}

class _AnnuaireScreenState extends State<AnnuaireScreen> {
  final _nom = TextEditingController();
  final _paroisse = TextEditingController();
  final _chorale = TextEditingController();
  final _instrument = TextEditingController();
  final _competence = TextEditingController();
  bool _avancee = false;
  late Future<List<MemberDirectoryDto>> _membres = _charger();

  Future<List<MemberDirectoryDto>> _charger() => BmkSession.depot.searchMembers(
    search: _nom.text,
    parish: _paroisse.text,
    choirName: _chorale.text,
    instrument: _instrument.text,
    competency: _competence.text,
  );

  void _chercher() {
    FocusScope.of(context).unfocus();
    setState(() => _membres = _charger());
  }

  @override
  void dispose() {
    for (final champ in [_nom, _paroisse, _chorale, _instrument, _competence]) {
      champ.dispose();
    }
    super.dispose();
  }

  Widget _champ(TextEditingController champ, String libelle) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextField(
      controller: champ,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _chercher(),
      decoration: InputDecoration(labelText: libelle),
    ),
  );

  @override
  Widget build(BuildContext context) => BmkEcran(
    onRefresh: () async => _chercher(),
    children: [
      const BmkEntete(
        surtitre: 'Annuaire communautaire',
        titre: 'Retrouver un membre',
        intro:
            'Cherchez un maestro par son nom, sa paroisse, sa chorale ou son instrument.',
      ),
      const SizedBox(height: 18),
      BmkRecherche(
        controleur: _nom,
        indication: 'Nom du membre',
        onChercher: _chercher,
      ),
      BmkRechercheAvancee(
        ouverte: _avancee,
        onChange: () => setState(() => _avancee = !_avancee),
      ),
      if (_avancee) ...[
        _champ(_paroisse, 'Paroisse'),
        _champ(_chorale, 'Chorale'),
        _champ(_instrument, 'Instrument'),
        _champ(_competence, 'Compétence'),
        const SizedBox(height: 12),
        FilledButton(onPressed: _chercher, child: const Text('Rechercher')),
      ],
      const SizedBox(height: 14),
      BmkChargement(
        futur: _membres,
        reessayer: _chercher,
        builder: (context, membres) => membres.isEmpty
            ? const BmkVide(
                titre: 'Aucun membre trouvé',
                texte: 'Essayez avec un autre nom ou moins de critères.',
                icone: BmkIcone.membres,
              )
            : Column(
                children: [
                  for (final membre in membres) ...[
                    _carte(membre),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
      ),
    ],
  );

  Widget _carte(MemberDirectoryDto membre) {
    final styles = Theme.of(context).textTheme;
    final numero = membre.phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final lignes = [
      [
        membre.choirRole,
        membre.choirName,
      ].where((t) => t.trim().isNotEmpty).join(', '),
      membre.parish,
      membre.competencies,
      if (membre.instruments.trim().isNotEmpty)
        'Instruments : ${membre.instruments}',
    ].where((t) => t.trim().isNotEmpty);
    return BmkCarte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BmkAvatar(
                nom: membre.displayName,
                photoUrl: membre.photoUrl,
                taille: 52,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(membre.displayName, style: styles.titleMedium),
                    for (final ligne in lignes)
                      Text(ligne, style: styles.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          if (numero.length > 7) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () => ouvrirAdresse(context, 'tel:$numero'),
                  child: const Text('Appeler'),
                ),
                BmkBoutonWhatsApp(
                  onPressed: () => ouvrirAdresse(
                    context,
                    'https://wa.me/${numero.replaceAll('+', '')}',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
