import 'package:bomoko_mobile/src/services/lecteur.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bmk_icon.dart';
import 'package:flutter/material.dart';

/// Barre de lecture du bas d'écran, présente tant qu'un chant est chargé.
class MiniLecteur extends StatelessWidget {
  const MiniLecteur({super.key, this.margeBasse = false});

  final bool margeBasse;

  @override
  Widget build(BuildContext context) {
    final lecteur = Lecteur.instance;
    return ListenableBuilder(
      listenable: lecteur,
      builder: (context, _) {
        final chant = lecteur.chant;
        if (chant == null) return const SizedBox.shrink();
        final styles = Theme.of(context).textTheme;
        return Material(
          color: BomokoTokens.indigo900,
          child: SafeArea(
            top: false,
            bottom: margeBasse,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                  value: lecteur.charge ? null : lecteur.avancement,
                  minHeight: 3,
                  backgroundColor: const Color(0x33FFFFFF),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lecteur.voix.isEmpty
                                  ? chant.title
                                  : '${chant.title} (${lecteur.voix})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: styles.titleSmall!.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              lecteur.erreur ??
                                  '${dureeLisible(lecteur.position)} / ${dureeLisible(lecteur.duree)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: styles.labelSmall!.copyWith(
                                color: BomokoTokens.clairSurViolet,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Chant précédent',
                        onPressed: lecteur.aPrecedent
                            ? lecteur.precedent
                            : null,
                        icon: Icon(
                          Icons.skip_previous_rounded,
                          color: Colors.white.withValues(
                            alpha: lecteur.aPrecedent ? 1 : .35,
                          ),
                        ),
                      ),
                      BoutonLecture(
                        joue: lecteur.joue,
                        onPressed: () => lecteur.basculer(
                          chant,
                          partie: chant.voices
                              .where((v) => v.label == lecteur.voix)
                              .firstOrNull,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Chant suivant',
                        onPressed: lecteur.aSuivant ? lecteur.suivant : null,
                        icon: Icon(
                          Icons.skip_next_rounded,
                          color: Colors.white.withValues(
                            alpha: lecteur.aSuivant ? 1 : .35,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fermer le lecteur',
                        onPressed: lecteur.fermer,
                        icon: const BmkIcon(
                          BmkIcone.fermer,
                          taille: 20,
                          couleur: Colors.white,
                        ),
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
}

class BoutonLecture extends StatelessWidget {
  const BoutonLecture({
    super.key,
    required this.joue,
    required this.onPressed,
    this.taille = 44,
  });

  final bool joue;
  final VoidCallback onPressed;
  final double taille;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: taille,
    child: IconButton(
      tooltip: joue ? 'Mettre en pause' : 'Écouter',
      style: IconButton.styleFrom(
        backgroundColor: BomokoTokens.gold500,
        padding: EdgeInsets.zero,
      ),
      onPressed: onPressed,
      icon: Icon(
        joue ? Icons.pause_rounded : Icons.play_arrow_rounded,
        color: BomokoTokens.indigo900,
        size: taille * .6,
      ),
    ),
  );
}
