import 'package:intl/intl.dart';

/// Majuscule sur la première lettre.
String majuscule(String texte) =>
    texte.isEmpty ? texte : texte[0].toUpperCase() + texte.substring(1);

String dateLongue(DateTime date) =>
    DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(date.toLocal());

String dateCourte(DateTime date) =>
    DateFormat('d MMMM yyyy', 'fr_FR').format(date.toLocal());

String dateEtHeure(DateTime date) =>
    DateFormat("EEEE d MMMM yyyy 'à' HH:mm", 'fr_FR').format(date.toLocal());

/// Libellés français des états renvoyés par l'API.
String statutLisible(String statut) => switch (statut.trim().toLowerCase()) {
  '' => 'À préciser',
  'draft' => 'Brouillon',
  'ready' || 'validated' || 'generated' || 'finalized' => 'Prêt',
  'archived' => 'Archivé',
  'approved' => 'Validé',
  'published' => 'Publié',
  'pending' || 'pendingvalidation' || 'submitted' => 'En attente',
  'correctionrequested' => 'Correction demandée',
  'rejected' => 'Refusé',
  'underreview' || 'inreview' => 'À l’étude',
  'closed' => 'Clos',
  'open' => 'Ouvert',
  _ => statut,
};

String riteLisible(String rite) =>
    rite.toLowerCase().startsWith('za') ? 'Rite zaïrois' : 'Rite romain';

/// Paroles prêtes à lire, sans les repères techniques de saisie.
String parolesLisibles(String paroles) => paroles
    .replaceAll(RegExp(r'\[BNM-LYRICS:[^\]]*\]\s*'), '')
    .replaceAll('[REFRAIN]', 'Refrain')
    .replaceAllMapped(
      RegExp(r'\[COUPLET_(\d+)\]'),
      (repere) => 'Couplet ${repere[1]}',
    )
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();

String roleLisible(String role) => switch (role) {
  'Administrator' => 'Administrateur',
  'Member' => 'Membre',
  'Committee' => 'Comité exécutif',
  'LiturgicalReferent' => 'Référent liturgique',
  'SocialCommission' => 'Commission sociale',
  'Treasurer' => 'Trésorier',
  'LibraryModerator' => 'Modérateur de la bibliothèque',
  _ => role,
};

/// Accorde les mots notés « chant(s) » avec le nombre qui les précède.
String accorder(String texte) => texte.replaceAllMapped(
  RegExp(r'(\d+)((?: [^\d\s]+\(s\)| [^\d\s()]+)+)'),
  (groupe) {
    final marque = int.parse(groupe[1]!) > 1 ? 's' : '';
    return '${groupe[1]}${groupe[2]!.replaceAll('(s)', marque)}';
  },
);

/// Catégories d'aide sociale enregistrées sans leurs accents.
String categorieLisible(String categorie) => switch (categorie) {
  'Sante' => 'Santé',
  'Soutien ministere' => 'Soutien au ministère',
  _ => categorie,
};
