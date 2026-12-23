import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:flutter/material.dart';

typedef _Tuile = (BmkPage page, String titre, BmkIcone icone);

/// Menu plein écran en tuiles, avec les rubriques du site.
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final membre = BmkSession.connecte;
    final profil = BmkSession.profil.value;
    final responsable = BmkSession.aRole(const ['Administrator', 'Committee']);
    final assistant = profil?.assistantAccessEnabled ?? true;
    final biblio = profil?.musicLibraryAccessEnabled ?? true;
    final social =
        profil == null ||
        profil.socialAidAccessEnabled ||
        responsable ||
        BmkSession.aRole(const ['SocialCommission']);

    return Scaffold(
      appBar: const BmkAppBar(menuOuvert: true),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (biblio)
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
              onPressed: () =>
                  BmkNavigation.ouvrir(context, BmkPage.bibliotheque),
              child: const Text('Bibliothèque des chants'),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (page, titre) in const [
                (BmkPage.accueil, 'Accueil'),
                (BmkPage.formations, 'Formations'),
              ]) ...[
                if (page == BmkPage.formations) const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 52),
                      backgroundColor: BomokoTokens.neutral050,
                      foregroundColor: BomokoTokens.indigo800,
                    ),
                    onPressed: () => BmkNavigation.ouvrir(context, page),
                    child: Text(titre),
                  ),
                ),
              ],
            ],
          ),
          _Rubrique('Préparer la messe', [
            if (assistant)
              (BmkPage.assistant, 'Assistant liturgique', BmkIcone.messe),
            (BmkPage.programmes, 'Programmes', BmkIcone.programme),
            (BmkPage.livres, 'Livres de chants', BmkIcone.livre),
            (BmkPage.horsConnexion, 'Hors connexion', BmkIcone.horsConnexion),
            if (membre) (BmkPage.modeles, 'Modèles', BmkIcone.epingle),
          ]),
          _Rubrique('Communauté', [
            (BmkPage.evenements, 'Événements', BmkIcone.date),
            (BmkPage.galerie, 'Galerie', BmkIcone.image),
            (BmkPage.communication, 'Communication', BmkIcone.annonce),
            if (social) (BmkPage.aideSociale, 'Aide sociale', BmkIcone.coeur),
            if (membre) (BmkPage.cotisations, 'Cotisations', BmkIcone.argent),
            (BmkPage.documents, 'Documents', BmkIcone.dossier),
            (BmkPage.sondages, 'Sondages et votes', BmkIcone.sondage),
            (BmkPage.studio, 'Studio & Label', BmkIcone.micro),
            if (membre) (BmkPage.annuaire, 'Annuaire', BmkIcone.membres),
          ]),
          _Rubrique('Mon espace', [
            if (membre) ...[
              (BmkPage.espace, 'Tableau de bord', BmkIcone.tableau),
              (BmkPage.profil, 'Profil', BmkIcone.profil),
              (BmkPage.notifications, 'Notifications', BmkIcone.cloche),
            ],
            (BmkPage.aide, 'Aide et tutos', BmkIcone.aide),
          ]),
          if (responsable || BmkSession.aRole(const ['LiturgicalReferent']))
            _Rubrique('Administration', [
              if (responsable) ...[
                (BmkPage.pilotage, 'Pilotage exécutif', BmkIcone.etat),
                (BmkPage.membres, 'Membres et accès', BmkIcone.ajout),
              ],
              if (BmkSession.estAdmin)
                (BmkPage.reglages, 'Paramètres', BmkIcone.reglages),
              if (BmkSession.aRole(const [
                'Administrator',
                'LiturgicalReferent',
              ]))
                (BmkPage.calendrier, 'Calendrier liturgique', BmkIcone.journal),
            ]),
          const SizedBox(height: 22),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 52)),
            onPressed: () => membre
                ? _deconnecter(context)
                : BmkNavigation.ouvrir(context, BmkPage.connexion),
            child: Text(membre ? 'Se déconnecter' : 'Connexion'),
          ),
          if (!membre) ...[
            const SizedBox(height: 10),
            BmkBoutonOrange(
              texte: 'Devenir membre',
              onPressed: () =>
                  BmkNavigation.ouvrir(context, BmkPage.inscription),
            ),
          ],
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => BmkNavigation.ouvrir(context, BmkPage.mentions),
            child: const Text('Mentions légales'),
          ),
        ],
      ),
    );
  }

  Future<void> _deconnecter(BuildContext context) async {
    final navigateur = Navigator.of(context);
    await BmkSession.fermer();
    navigateur.popUntil((route) => route.isFirst);
  }
}

class _Rubrique extends StatelessWidget {
  const _Rubrique(this.titre, this.tuiles);

  final String titre;
  final List<_Tuile> tuiles;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    Widget tuile(_Tuile t) => Expanded(
      child: BmkCarte(
        marges: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        onTap: () => BmkNavigation.ouvrir(context, t.$1),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Row(
            children: [
              BmkIcon(t.$3, couleur: BomokoTokens.dore),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  t.$2,
                  style: styles.labelLarge!.copyWith(
                    color: BomokoTokens.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
          child: Text(
            titre,
            style: styles.labelLarge!.copyWith(color: BomokoTokens.brun),
          ),
        ),
        for (var rang = 0; rang < tuiles.length; rang += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  tuile(tuiles[rang]),
                  const SizedBox(width: 10),
                  if (rang + 1 < tuiles.length)
                    tuile(tuiles[rang + 1])
                  else
                    const Expanded(child: SizedBox.shrink()),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
