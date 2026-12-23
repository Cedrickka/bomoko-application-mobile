import 'package:bomoko_mobile/src/screens/document_pdf_screen.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:flutter/material.dart';

/// Vidéos, manuel, questions fréquentes et contact, comme sur la page Aide.
class AideScreen extends StatelessWidget {
  const AideScreen({super.key});

  static const _base = 'https://bomokonamindule.com/wp-content/uploads/bmk/';

  static const _tutos = [
    (
      '0-Decouvrir-la-plateforme',
      'Découvrir la plateforme',
      'Ce que vous pouvez faire avec votre téléphone.',
    ),
    (
      '1-Creer-son-compte',
      'Tuto 1 · Créer son compte',
      'De l’inscription à la première connexion.',
    ),
    (
      '2-Trouver-un-chant',
      'Tuto 2 · Trouver un chant',
      'Chercher, écouter, télécharger la partition.',
    ),
    (
      '3-Preparer-sa-messe',
      'Tuto 3 · Préparer sa messe',
      'Choisir les chants, partie par partie.',
    ),
    (
      '4-Partager-son-programme',
      'Tuto 4 · Partager son programme',
      'Envoyer le programme à la chorale sur WhatsApp.',
    ),
    (
      '5-Proposer-un-chant',
      'Tuto 5 · Proposer un chant',
      'Déposer une partition pour toute la communauté.',
    ),
    (
      '6-Suivre-une-formation',
      'Tuto 6 · Suivre une formation',
      'S’inscrire, lire les chapitres, passer le test.',
    ),
    (
      '7-Galerie-livres-documents',
      'Tuto 7 · Galerie, livres et documents',
      'Voir les photos, ouvrir un livre, lire un document.',
    ),
    (
      '8-Vivre-la-communaute',
      'Tuto 8 · Vivre la communauté',
      'Annonces, événements, sondages et annuaire.',
    ),
    (
      '9-Profil-cotisations-aide',
      'Tuto 9 · Mon espace',
      'Profil, cotisations et aide sociale.',
    ),
  ];

  static const _questions = [
    (
      'Je me suis inscrit, mais je ne peux pas entrer.',
      'Un administrateur doit d’abord valider votre compte. Attendez sa validation, puis revenez sur la page Connexion.',
    ),
    (
      'J’ai oublié mon mot de passe.',
      'Sur la page Connexion, touchez « Mot de passe oublié ? ». Vous recevez par e-mail un code à 6 chiffres, valable 15 minutes. Regardez aussi dans les courriers indésirables.',
    ),
    (
      'Un chant n’a pas de son.',
      'Aucun enregistrement n’a encore été déposé pour ce chant. Vous pouvez tout de même ouvrir la partition.',
    ),
    (
      'Mon carnet de chants est presque vide.',
      'Les paroles des chants choisis ne sont pas encore saisies dans la bibliothèque.',
    ),
    (
      'Je n’ai pas toujours de réseau.',
      'Sur la fiche ou la carte d’un chant, touchez « Hors connexion ». La partition reste sur votre téléphone, dans « Mes partitions hors connexion ».',
    ),
    (
      'Ma chorale doit-elle créer un compte pour voir le programme ?',
      'Non. Vos choristes ouvrent le lien que vous leur envoyez, pendant 90 jours, sans compte.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return BmkEcran(
      children: [
        BmkEntete(
          titre: 'Aide et tutos',
          intro:
              'Regardez une vidéo, puis faites la même chose sur votre téléphone. Vous pouvez mettre en pause et revenir en arrière autant de fois que nécessaire.',
          actions: [
            BmkBoutonOrange(
              texte: 'Ouvrir le manuel en PDF',
              onPressed: () => ouvrirDocument(
                context,
                titre: 'Manuel du maestro',
                source: () => BmkSession.depot.telechargerPublic(
                  '${_base}Manuel-du-maestro.pdf',
                ),
                nom: 'Manuel du maestro - Bomoko na Mindule.pdf',
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        for (final (fichier, titre, resume) in _tutos) ...[
          BmkCarte(
            marges: EdgeInsets.zero,
            onTap: () => ouvrirAdresse(context, '$_base$fichier.mp4'),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  height: 104,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        '$_base$fichier.jpg',
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        cacheWidth: 300,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: BomokoTokens.indigo800),
                      ),
                      const Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: BomokoTokens.gold500,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              Icons.play_arrow_rounded,
                              color: BomokoTokens.indigo900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titre, style: styles.titleSmall),
                        const SizedBox(height: 3),
                        Text(resume, style: styles.bodySmall),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 26),
        Text('Questions fréquentes', style: styles.headlineSmall),
        const SizedBox(height: 12),
        BmkListe(
          lignes: [
            for (final (question, reponse) in _questions)
              ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                iconColor: BomokoTokens.indigo800,
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                title: Text(question, style: styles.titleSmall),
                children: [Text(reponse, style: styles.bodyLarge)],
              ),
          ],
        ),
        const SizedBox(height: 26),
        BmkCarte(
          fond: BomokoTokens.neutral050,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Besoin d’un coup de main ?', style: styles.titleLarge),
              const SizedBox(height: 8),
              Text(
                'Appelez le maestro Cedrick Kankolongo ou écrivez-lui sur WhatsApp. Vous pouvez aussi écrire dans le groupe WhatsApp « Maestro Archikin ». Dites sur quelle page vous êtes et joignez, si possible, une capture de l’écran.',
                style: styles.bodyLarge,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: () =>
                        ouvrirAdresse(context, 'tel:+243824976743'),
                    child: const Text('Appeler le 082 497 67 43'),
                  ),
                  BmkBoutonWhatsApp(
                    texte: 'Écrire sur WhatsApp',
                    onPressed: () =>
                        ouvrirAdresse(context, 'https://wa.me/243824976743'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Siège : Centre de Pastoral Lidonge, Kinshasa.',
                style: styles.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
