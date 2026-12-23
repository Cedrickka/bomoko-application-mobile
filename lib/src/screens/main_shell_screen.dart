import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/screens/accueil_screen.dart';
import 'package:bomoko_mobile/src/screens/assistant_tab_screen.dart';
import 'package:bomoko_mobile/src/screens/bibliotheque_tab.dart';
import 'package:bomoko_mobile/src/screens/espace_tab.dart';
import 'package:bomoko_mobile/src/screens/profil_tab.dart';
import 'package:bomoko_mobile/src/services/auth_repository.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/mini_lecteur.dart';
import 'package:flutter/material.dart';

/// Coque de l'application, pour les membres et les visiteurs : en-tête du site,
/// onglets du bas et lecteur commun.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, required this.authRepository});

  static const String routeName = '/app';

  final AuthRepository authRepository;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  bool _assistantOuvert = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([BmkSession.onglet, BmkSession.profil]),
    builder: (context, _) {
      final profil = BmkSession.profil.value;
      final membre = BmkSession.connecte;
      final assistant = membre && (profil?.assistantAccessEnabled ?? true);
      final biblio = profil?.musicLibraryAccessEnabled ?? true;
      final demande = BmkSession.onglet.value;
      final ouvert = switch (demande) {
        1 => biblio,
        2 => assistant,
        3 || 4 => membre,
        _ => true,
      };
      final onglet = ouvert ? demande : 0;

      if (!assistant) {
        _assistantOuvert = false;
      } else if (onglet == 2) {
        _assistantOuvert = true;
      }

      final destinations = <(int, String, BmkIcone)>[
        (0, 'Accueil', BmkIcone.accueil),
        if (biblio) (1, 'Bibliothèque', BmkIcone.chant),
        if (assistant || !membre) (2, 'Messe', BmkIcone.messe),
        (3, membre ? 'Mon espace' : 'Connexion', BmkIcone.profil),
      ];
      final choisi = destinations.indexWhere(
        (d) => d.$1 == (onglet == 4 ? 3 : onglet),
      );

      return PopScope(
        canPop: onglet == 0,
        onPopInvokedWithResult: (parti, _) {
          if (!parti) BmkSession.onglet.value = onglet == 4 ? 3 : 0;
        },
        child: Scaffold(
          appBar: const BmkAppBar(),
          body: Stack(
            children: [
              // L'assistant garde la saisie en cours quand on change d'onglet.
              if (_assistantOuvert)
                Offstage(
                  offstage: onglet != 2,
                  child: TickerMode(
                    enabled: onglet == 2,
                    child: BomokoAssistantTab(
                      key: ValueKey(profil?.userId),
                      authRepository: widget.authRepository,
                    ),
                  ),
                ),
              if (onglet != 2)
                switch (onglet) {
                  1 => BibliothequeTab(
                    key: ValueKey('biblio-${BmkSession.rechercheAOuvrir}'),
                    authRepository: widget.authRepository,
                    profile: profil ?? BmkNavigation.visiteur(),
                  ),
                  3 => const EspaceTab(),
                  4 => ProfilTab(
                    authRepository: widget.authRepository,
                    onProfileChanged: (nouveau) =>
                        BmkSession.profil.value = nouveau,
                  ),
                  _ => const AccueilScreen(),
                },
            ],
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MiniLecteur(),
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: BomokoTokens.neutral200),
                  ),
                ),
                child: NavigationBar(
                  selectedIndex: choisi < 0 ? 0 : choisi,
                  onDestinationSelected: (rang) {
                    final cible = destinations[rang].$1;
                    if (cible >= 2 && !membre) {
                      BmkNavigation.ouvrir(context, BmkPage.connexion);
                    } else {
                      BmkSession.onglet.value = cible;
                    }
                  },
                  destinations: [
                    for (final (_, titre, icone) in destinations)
                      NavigationDestination(
                        icon: BmkIcon(
                          icone,
                          taille: 24,
                          couleur: BomokoTokens.textSecondary,
                        ),
                        selectedIcon: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            BmkIcon(icone, taille: 24),
                            const SizedBox(height: 3),
                            Container(
                              width: 26,
                              height: 3,
                              color: BomokoTokens.gold500,
                            ),
                          ],
                        ),
                        label: titre,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
