import 'package:bomoko_mobile/src/models/ajouts_models.dart';
import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/services/hors_connexion.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:flutter/material.dart';

class _Donnees {
  _Donnees(this.espace, this.evenements, this.annonces, this.suivi);

  final MemberSpaceDto espace;
  final List<EvenementDto> evenements;
  final List<CommunityItemDto> annonces;
  final List<(BmkIcone, String, int, BmkPage)> suivi;
}

/// Tableau de bord du membre et des responsables.
class EspaceTab extends StatefulWidget {
  const EspaceTab({super.key});

  @override
  State<EspaceTab> createState() => _EspaceTabState();
}

class _EspaceTabState extends State<EspaceTab> {
  late Future<_Donnees> _donnees = _charger();

  Future<T?> _essayer<T>(Future<T> Function() lecture) async {
    try {
      return await lecture();
    } catch (_) {
      return null;
    }
  }

  Future<_Donnees> _charger() async {
    final depot = BmkSession.depot;
    final espace = depot.getMemberSpace();
    final evenements = _essayer(
      () async => [
        for (final item
            in await depot.lire(
                      'community/events',
                      parametres: {'past': 'false'},
                    )
                    as List? ??
                const [])
          EvenementDto.fromJson(item as Map),
      ],
    );
    final annonces = _essayer(() => depot.getCommunityItems('announcements'));
    final suivi = _chargerSuivi();
    return _Donnees(
      await espace,
      await evenements ?? const [],
      await annonces ?? const [],
      await suivi,
    );
  }

  /// Ce qui attend une décision des responsables.
  Future<List<(BmkIcone, String, int, BmkPage)>> _chargerSuivi() async {
    final comite = BmkSession.aRole(const ['Administrator', 'Committee']);
    final social = comite || BmkSession.aRole(const ['SocialCommission']);
    final tresor = comite || BmkSession.aRole(const ['Treasurer']);
    final chants =
        BmkSession.estAdmin || BmkSession.aRole(const ['LibraryModerator']);
    bool contient(String statut, List<String> mots) =>
        mots.any(statut.toLowerCase().contains);
    final depot = BmkSession.depot;
    final comptes = comite ? _essayer(depot.getAdminUsers) : null;
    final demandes = social ? _essayer(depot.getSocialAidRequests) : null;
    final paiements = tresor ? _essayer(depot.getContributions) : null;
    final biblio = chants ? _essayer(depot.getSongs) : null;
    final listeComptes = await comptes;
    final listeDemandes = await demandes;
    final listePaiements = await paiements;
    final listeChants = await biblio;
    return [
      if (listeComptes != null)
        (
          BmkIcone.ajout,
          'Comptes à valider',
          listeComptes
              .where(
                (u) => contient('${u.accountStatus} ${u.accountStatusLabel}', [
                  'pending',
                  'attente',
                ]),
              )
              .length,
          BmkPage.membres,
        ),
      if (listeDemandes != null)
        (
          BmkIcone.coeur,
          'Aides à étudier',
          listeDemandes.items
              .where(
                (d) => !contient(d.status, [
                  'closed',
                  'reject',
                  'approv',
                  'refus',
                  'clos',
                ]),
              )
              .length,
          BmkPage.aideSociale,
        ),
      if (listePaiements != null)
        (
          BmkIcone.argent,
          'Paiements à vérifier',
          listePaiements.payments
              .where(
                (p) => contient(p.status, ['pending', 'attente', 'soumis']),
              )
              .length,
          BmkPage.cotisations,
        ),
      if (listeChants != null)
        (
          BmkIcone.chant,
          'Chants à relire',
          listeChants.items
              .where((c) => c.validationStatus == 'PendingValidation')
              .length,
          BmkPage.bibliotheque,
        ),
    ];
  }

  Future<void> _rafraichir() async {
    final futur = _charger();
    setState(() => _donnees = futur);
    await Future.wait([
      futur.then<void>((_) {}, onError: (_) {}),
      BmkSession.rafraichirNotifications(),
    ]);
  }

  void _ouvrir(BmkPage page) => BmkNavigation.ouvrir(context, page);

  @override
  Widget build(BuildContext context) {
    final prenom = BmkSession.profil.value?.fullName.split(' ').first ?? '';
    return RefreshIndicator(
      onRefresh: _rafraichir,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          BmkHero(
            surtitre: prenom.isEmpty ? 'Mon espace' : 'Bonjour $prenom',
            titre: 'Tableau de bord',
            intro:
                'L’essentiel de votre service et de la vie de la communauté.',
            actions: [
              BmkBoutonOrange(
                texte: 'Créer un programme de messe',
                onPressed: () => _ouvrir(BmkPage.assistant),
              ),
            ],
          ),
          const SizedBox(height: 16),
          BmkChargement(
            futur: _donnees,
            reessayer: _rafraichir,
            builder: _contenu,
          ),
        ],
      ),
    );
  }

  Widget _contenu(BuildContext context, _Donnees d) {
    final styles = Theme.of(context).textTheme;
    final favoris = d.espace.favoriteSongs.length;
    final demandes = d.espace.socialAidRequests.length;
    final prochain = d.evenements.where((e) => !e.annule).firstOrNull;
    final cotisation = d.espace.contributions.status.trim();
    Widget titre(String texte) => Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 12),
      child: Text(texte, style: styles.headlineSmall),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BmkListe(
          lignes: [
            BmkLigne(
              icone: BmkIcone.programme,
              titre: 'Mes programmes',
              detail: d.espace.recentPrograms.isEmpty
                  ? 'Préparer les chants par partie liturgique'
                  : accorder(
                      '${d.espace.recentPrograms.length} programme(s) récent(s)',
                    ),
              onTap: () => _ouvrir(BmkPage.programmes),
            ),
            BmkLigne(
              icone: BmkIcone.chant,
              titre: 'Retrouver chants et partitions',
              detail: favoris == 0
                  ? 'Aucun favori enregistré'
                  : '$favoris favori${favoris > 1 ? 's' : ''} enregistré${favoris > 1 ? 's' : ''}',
              onTap: () => _ouvrir(BmkPage.bibliotheque),
            ),
            ListenableBuilder(
              listenable: HorsConnexion.instance,
              builder: (context, _) => BmkLigne(
                icone: BmkIcone.horsConnexion,
                titre: 'Mes partitions hors connexion',
                detail: accorder(
                  '${HorsConnexion.instance.partitions.length} gardée(s) sur ce téléphone',
                ),
                onTap: () => _ouvrir(BmkPage.horsConnexion),
              ),
            ),
            if (BmkSession.profil.value?.socialAidAccessEnabled ?? false)
              BmkLigne(
                icone: BmkIcone.coeur,
                titre: 'Accéder à l’aide sociale',
                detail: demandes == 0
                    ? 'Aucune demande en cours'
                    : '$demandes demande${demandes > 1 ? 's' : ''}',
                onTap: () => _ouvrir(BmkPage.aideSociale),
              ),
          ],
        ),
        const SizedBox(height: 16),
        BmkListe(
          lignes: [
            BmkLigne(
              icone: BmkIcone.date,
              accent: prochain != null,
              titre: prochain?.titre ?? 'Prochaine activité',
              detail: prochain == null
                  ? 'Aucun événement annoncé'
                  : prochain.debut == null
                  ? 'Date à préciser'
                  : majuscule(dateEtHeure(prochain.debut!)),
              onTap: () => _ouvrir(BmkPage.evenements),
            ),
            BmkLigne(
              icone: BmkIcone.argent,
              titre: 'Cotisations',
              detail: [
                cotisation.isEmpty ? 'À vérifier' : cotisation,
                d.espace.contributions.message.trim(),
              ].where((t) => t.isNotEmpty).join(' · '),
              onTap: () => _ouvrir(BmkPage.cotisations),
            ),
            ValueListenableBuilder(
              valueListenable: BmkSession.nonLues,
              builder: (context, nombre, _) => BmkLigne(
                icone: BmkIcone.cloche,
                accent: nombre > 0,
                titre: 'Notifications',
                detail: nombre == 0
                    ? 'Tout est lu'
                    : '$nombre non lue${nombre > 1 ? 's' : ''}',
                onTap: () => _ouvrir(BmkPage.notifications),
              ),
            ),
          ],
        ),
        if (d.suivi.isNotEmpty) ...[
          titre('À traiter'),
          BmkListe(
            lignes: [
              for (final (icone, libelle, nombre, page) in d.suivi)
                BmkLigne(
                  icone: icone,
                  accent: nombre > 0,
                  titre: libelle,
                  detail: nombre == 0
                      ? 'Rien en attente'
                      : '$nombre en attente',
                  onTap: () => _ouvrir(page),
                ),
            ],
          ),
          if (BmkSession.aRole(const ['Administrator', 'Committee'])) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => _ouvrir(BmkPage.pilotage),
              child: const Text('Ouvrir le pilotage exécutif'),
            ),
          ],
        ],
        if (d.espace.recentPrograms.isNotEmpty) ...[
          titre('Programmes récents'),
          BmkListe(
            lignes: [
              for (final programme in d.espace.recentPrograms.take(3))
                BmkLigne(
                  icone: BmkIcone.programme,
                  titre: programme.title,
                  detail:
                      '${statutLisible(programme.status)} · ${dateCourte(programme.updatedAtUtc)}',
                  onTap: () {
                    if (programme.status.toLowerCase() == 'draft') {
                      BmkSession.programmeAOuvrir = programme.id;
                      _ouvrir(BmkPage.assistant);
                    } else {
                      _ouvrir(BmkPage.programmes);
                    }
                  },
                ),
            ],
          ),
        ],
        if (d.espace.songSubmissions.isNotEmpty) ...[
          titre('Mes propositions de chants'),
          BmkListe(
            lignes: [
              for (final chant in d.espace.songSubmissions.take(4))
                BmkLigne(
                  icone: BmkIcone.chant,
                  accent: chant.validationStatus == 'CorrectionRequested',
                  titre: chant.title,
                  detail: statutLisible(chant.validationStatus),
                  onTap: () => _ouvrir(BmkPage.bibliotheque),
                ),
            ],
          ),
        ],
        if (d.annonces.isNotEmpty) ...[
          titre('Annonces'),
          BmkListe(
            lignes: [
              for (final annonce in d.annonces.take(3))
                InkWell(
                  onTap: () => _ouvrir(BmkPage.communication),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dateCourte(annonce.createdAtUtc),
                          style: styles.labelMedium!.copyWith(
                            color: BomokoTokens.brun,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(annonce.title, style: styles.titleMedium),
                        if (annonce.description.trim().isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            annonce.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: styles.bodyMedium,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
