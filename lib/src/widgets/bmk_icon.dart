import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Icônes au trait du site, avec les mêmes tracés.
enum BmkIcone {
  messe('<path d="M12 3v7M8.5 6.5h7M5 21v-7a7 7 0 0 1 14 0v7M3 21h18"/>'),
  programme('<path d="M6 3h9l4 4v14H6zM15 3v4h4M9 12h7M9 16h7"/>'),
  livre(
    '<path d="M12 6c-2-1.6-5-2-8-2v14c3 0 6 .4 8 2 2-1.6 5-2 8-2V4c-3 0-6 .4-8 2zM12 6v14"/>',
  ),
  image(
    '<path d="M3 5h18v14H3zM3 16l5-5 4 4 3-3 6 5"/><circle cx="16" cy="9" r="1.4"/>',
  ),
  annonce('<path d="M4 5h16v11H11l-5 4v-4H4z"/>'),
  coeur(
    '<path d="M12 20S4 15 4 9.5A4.3 4.3 0 0 1 12 7a4.3 4.3 0 0 1 8 2.5C20 15 12 20 12 20z"/>',
  ),
  argent(
    '<path d="M3 6h18v12H3z"/><circle cx="12" cy="12" r="2.6"/><path d="M6.5 12h.01M17.5 12h.01"/>',
  ),
  dossier('<path d="M3 6h6l2 2h10v11H3z"/>'),
  sondage('<path d="M5 20V11M12 20V4M19 20v-6"/>'),
  micro(
    '<path d="M9 5a3 3 0 0 1 6 0v6a3 3 0 0 1-6 0zM5 11a7 7 0 0 0 14 0M12 18v3"/>',
  ),
  tableau('<path d="M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z"/>'),
  profil('<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>'),
  date('<path d="M4 6h16v14H4zM4 10h16M8 3v4M16 3v4"/>'),
  horsConnexion('<path d="M12 3v10M8 9.5l4 4 4-4M5 14v6h14v-6"/>'),
  aide(
    '<circle cx="12" cy="12" r="8.5"/><path d="M9.5 9.5a2.5 2.5 0 1 1 3.600 2.200c-.8.4-1.100.9-1.100 1.800M12 16.800h.01"/>',
  ),
  membres(
    '<circle cx="9" cy="8" r="3.500"/><path d="M2.500 20a6.500 6.500 0 0 1 13 0M16 4.800a3.500 3.500 0 0 1 0 6.400M18 14.200a6.500 6.500 0 0 1 3.500 5.800"/>',
  ),
  reglages(
    '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/>',
  ),
  recherche(
    '<circle cx="11" cy="11" r="6.500"/><path d="m16 16 4.500 4.500"/>',
  ),
  ajout(
    '<circle cx="10" cy="8" r="3.500"/><path d="M3.500 20a6.500 6.500 0 0 1 13 0M19 7v6M16 10h6"/>',
  ),
  chant(
    '<path d="M9 18V5l11-2v13"/><circle cx="6.500" cy="18" r="2.500"/><circle cx="17.500" cy="16" r="2.500"/>',
  ),
  etat('<path d="M3 12h4l3-7 4 14 3-7h4"/>'),
  corbeille('<path d="M4 7h16M9 7V4h6v3M6.500 7l1 13h9l1-13"/>'),
  cloche('<path d="M6 16V10a6 6 0 0 1 12 0v6l1.500 2h-15zM10 21h4"/>'),
  journal('<circle cx="12" cy="12" r="8.500"/><path d="M12 7v5l3.500 2"/>'),
  partage('<path d="M12 15V3M7.500 7 12 3l4.500 4M5 12v8h14v-8"/>'),
  photo(
    '<path d="M3 8h4l2-3h6l2 3h4v11H3z"/><circle cx="12" cy="13" r="3.500"/>',
  ),
  points('<path d="M5 12h.01M12 12h.01M19 12h.01"/>'),
  epingle('<path d="M9 3h6l-1 6 3 4H7l3-4zM12 13v8"/>'),
  whatsapp(
    '<path fill="currentColor" stroke="none" d="M12 2a10 10 0 0 0-8.600 15L2 22l5.200-1.400A10 10 0 1 0 12 2Zm0 18.200a8.200 8.200 0 0 1-4.200-1.200l-.3-.2-3 .8.8-3-.2-.3A8.200 8.200 0 1 1 12 20.200Zm4.500-6.100c-.2-.1-1.500-.7-1.700-.8s-.4-.1-.6.1-.6.8-.8 1-.3.2-.5.1a6.700 6.700 0 0 1-3.400-2.900c-.2-.4.2-.4.6-1.300.1-.2 0-.3 0-.4l-.8-1.800c-.2-.5-.4-.4-.6-.4h-.5a1 1 0 0 0-.7.3 2.900 2.900 0 0 0-.9 2.200 5 5 0 0 0 1.100 2.700 11.600 11.600 0 0 0 4.400 3.900c1.600.7 2.300.8 3.100.6.500-.1 1.500-.6 1.700-1.200s.2-1.100.1-1.200-.2-.2-.5-.3Z"/>',
  ),
  accueil('<path d="M4 11.5 12 4l8 7.5M6 10v10h12V10M10 20v-6h4v6"/>'),
  formation(
    '<path d="M2 9l10-5 10 5-10 5zM6 11.5V17c3.500 2.500 8.500 2.500 12 0v-5.500M22 9v6"/>',
  ),
  telecharger('<path d="M12 4v11M7.500 11l4.500 4.500 4.500-4.500M5 20h14"/>'),
  infos('<circle cx="12" cy="12" r="8.500"/><path d="M12 11v5M12 8h.01"/>'),
  plus('<path d="M12 5v14M5 12h14"/>'),
  coche('<path d="m5.500 12.500 4.200 4.200L18.800 7.500"/>'),
  lien(
    '<path d="M9.500 14.500 14.500 9.500M8 12l-2.500 2.500a3.500 3.500 0 0 0 5 5L13 17M16 12l2.500-2.500a3.500 3.500 0 0 0-5-5L11 7"/>',
  ),
  chevron('<path d="m9 5 7 7-7 7"/>'),
  retour('<path d="M19 12H5M11 6l-6 6 6 6"/>'),
  menu('<path d="M4 7h16M4 12h16M4 17h16"/>'),
  fermer('<path d="M6 6l12 12M18 6 6 18"/>'),
  coeurPlein(
    '<path fill="currentColor" d="M12 20S4 15 4 9.500A4.300 4.300 0 0 1 12 7a4.300 4.300 0 0 1 8 2.500C20 15 12 20 12 20z"/>',
  ),
  telephone(
    '<path d="M5 4h4l1.500 5-2.300 1.600a12 12 0 0 0 5.200 5.200L15 13.500l5 1.500v4a1.500 1.500 0 0 1-1.600 1.500C10.500 20 4 13.500 3.500 5.600A1.500 1.500 0 0 1 5 4z"/>',
  ),
  filtres(
    '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/>',
  ),
  video('<path d="M3 6h12v12H3zM15 10.500l6-3.500v10l-6-3.500"/>'),
  partition(
    '<path d="M6 3h9l4 4v14H6zM15 3v4h4M10 17v-6l5-1v5.500"/><circle cx="8.800" cy="17" r="1.300"/><circle cx="13.800" cy="15.700" r="1.300"/>',
  );

  const BmkIcone(this.trace);

  final String trace;
}

class BmkIcon extends StatelessWidget {
  const BmkIcon(
    this.icone, {
    super.key,
    this.taille = 22,
    this.couleur = BomokoTokens.indigo800,
  });

  final BmkIcone icone;
  final double taille;
  final Color couleur;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" '
    'stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">'
    '${icone.trace}</svg>',
    width: taille,
    height: taille,
    theme: SvgTheme(currentColor: couleur),
  );
}
