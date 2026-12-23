/// Programme proposé pour le prochain dimanche.
class ProgrammePropose {
  ProgrammePropose({
    required this.titre,
    required this.date,
    required this.rite,
    required this.langue,
    required this.lectures,
    required this.parties,
    required this.ecartees,
  });

  final String titre;
  final String date;
  final String rite;
  final String langue;
  final List<String> lectures;
  final List<PartieProposee> parties;

  bool get aDesChants => parties.any((p) => p.chantId.isNotEmpty);

  /// Parties dont le chant proposé a été écarté.
  final List<String> ecartees;

  DateTime? get jour => DateTime.tryParse(date);

  factory ProgrammePropose.fromJson(Map<dynamic, dynamic> json) {
    final lectures = json['readings'] as Map? ?? const {};
    final psaume = lectures['psalm'] as String? ?? '';
    final parties = <PartieProposee>[];
    final ecartees = <String>[];
    for (final brut in json['sections'] as List? ?? const []) {
      final section = brut as Map;
      final chant = section['song'] as Map?;
      final attendue = section['isExpected'] as bool? ?? false;
      final vide = PartieProposee(
        cle: section['sectionKey'] as String? ?? '',
        libelle: section['sectionLabel'] as String? ?? '',
      );
      if (chant == null) {
        if (attendue) parties.add(vide);
        continue;
      }
      final partie = PartieProposee(
        cle: section['sectionKey'] as String? ?? '',
        libelle: section['sectionLabel'] as String? ?? '',
        chantId: chant['songId'] as String? ?? '',
        titre: chant['title'] as String? ?? '',
        compositeur: chant['composer'] as String? ?? '',
      );
      if (chantBienPlace(partie, psaume)) {
        parties.add(partie);
      } else {
        ecartees.add(partie.cle);
        if (attendue) parties.add(vide);
      }
    }
    return ProgrammePropose(
      titre: json['title'] as String? ?? '',
      date: json['date'] as String? ?? '',
      rite: json['rite'] as String? ?? 'Roman',
      langue: json['language'] as String? ?? 'Français',
      lectures: [
        lectures['firstReading'] as String? ?? '',
        RegExp(r'^\d').hasMatch(psaume) ? 'Ps $psaume' : psaume,
        lectures['secondReading'] as String? ?? '',
        lectures['gospel'] as String? ?? '',
      ].where((texte) => texte.isNotEmpty).toList(),
      parties: parties,
      ecartees: ecartees,
    );
  }
}

class PartieProposee {
  const PartieProposee({
    required this.cle,
    required this.libelle,
    this.chantId = '',
    this.titre = '',
    this.compositeur = '',
  });

  final String cle;
  final String libelle;
  final String chantId;
  final String titre;
  final String compositeur;
}

String sansAccents(String texte) {
  const avec = 'àâäáãçéèêëíîïìñóôöòõúûüùÿ';
  const sans = 'aaaaaceeeeiiiinooooouuuuy';
  return texte.toLowerCase().split('').map((lettre) {
    final rang = avec.indexOf(lettre);
    return rang < 0 ? lettre : sans[rang];
  }).join();
}

/// Écarte un chant rangé dans la mauvaise partie, et un psaume qui n'est pas
/// celui du jour. Même règle que sur le site.
bool chantBienPlace(PartieProposee proposee, String psaumeDuJour) {
  final titre = sansAccents(proposee.titre);
  final partie = sansAccents(proposee.libelle);
  final nombre = RegExp(r'\d+');
  if (partie == 'psaume') {
    final attendus = nombre
        .allMatches(psaumeDuJour.split(',').first)
        .map((m) => m[0]);
    return nombre.allMatches(titre).any((m) => attendus.contains(m[0]));
  }
  return const [
    'agneau de dieu|agnus',
    'kyrie',
    'gloria',
    'sanctus',
    'credo',
    'psaume',
  ].every((nom) {
    final motif = RegExp(nom);
    return !motif.hasMatch(titre) || motif.hasMatch(partie);
  });
}

class EvenementDto {
  EvenementDto.fromJson(Map<dynamic, dynamic> json)
    : id = json['id'] as String? ?? '',
      titre = json['title'] as String? ?? '',
      debut = DateTime.tryParse(json['startsAtUtc'] as String? ?? ''),
      fin = DateTime.tryParse(json['endsAtUtc'] as String? ?? ''),
      lieu = json['location'] as String? ?? '',
      description = json['description'] as String? ?? '',
      inscrits = (json['registeredCount'] as num?)?.toInt() ?? 0,
      capacite = (json['capacity'] as num?)?.toInt(),
      places = (json['remainingSeats'] as num?)?.toInt(),
      publie = json['isPublished'] as bool? ?? true,
      annule = json['isCancelled'] as bool? ?? false,
      ouvert = json['canRegister'] as bool? ?? false,
      inscrit = json['isRegistered'] as bool? ?? false,
      cloture = DateTime.tryParse(
        json['registrationClosesAtUtc'] as String? ?? '',
      );

  final String id;
  final String titre;
  final DateTime? debut;
  final DateTime? fin;
  final String lieu;
  final String description;
  final int inscrits;
  final int? capacite;
  final int? places;
  final bool publie;
  final bool annule;
  final bool ouvert;
  final bool inscrit;
  final DateTime? cloture;
}

class NotificationDto {
  NotificationDto.fromJson(Map<dynamic, dynamic> json)
    : id = json['id'] as String? ?? '',
      titre = json['title'] as String? ?? '',
      message = json['message'] as String? ?? '',
      lue = json['readAtUtc'] != null,
      lien = json['linkPath'] as String?,
      date = DateTime.tryParse(json['createdAtUtc'] as String? ?? '');

  final String id;
  final String titre;
  final String message;
  final bool lue;
  final String? lien;
  final DateTime? date;
}
