import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:flutter/material.dart';

class MentionsScreen extends StatelessWidget {
  const MentionsScreen({super.key});

  static const _parties = [
    (
      'Éditeur',
      'Bomoko na Mindule, association catholique à but non lucratif des chefs de chœur de l’Archidiocèse de Kinshasa. Siège : Centre de Pastoral Lidonge, Kinshasa, République démocratique du Congo.',
    ),
    (
      'Hébergement',
      'La plateforme est hébergée par Hostinger (hostinger.com).',
    ),
    (
      'Chants et partitions',
      'Les œuvres restent la propriété de leurs auteurs et compositeurs. Elles sont partagées pour le service de la liturgie. Un auteur qui souhaite corriger ou retirer une œuvre peut s’adresser à un administrateur.',
    ),
    (
      'Textes bibliques',
      'Les lectures du jour proviennent de l’Association épiscopale liturgique pour les pays francophones (aelf.org).',
    ),
    (
      'Données personnelles',
      'Vous pouvez demander la suppression de votre compte depuis votre profil.',
    ),
  ];

  @override
  Widget build(BuildContext context) => BmkEcran(
    children: [
      const BmkEntete(titre: 'Mentions légales'),
      for (final (titre, texte) in _parties) ...[
        const SizedBox(height: 22),
        Text(titre, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(texte, style: Theme.of(context).textTheme.bodyLarge),
      ],
      const SizedBox(height: 22),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton(
          onPressed: () => ouvrirAdresse(
            context,
            'https://bomokonamindule.com/politique-de-confidentialite/',
          ),
          child: const Text('Politique de confidentialité'),
        ),
      ),
    ],
  );
}
