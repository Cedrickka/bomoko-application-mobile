import 'dart:math' as math;

import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:bomoko_mobile/src/widgets/bmk_icon.dart';
import 'package:bomoko_mobile/src/widgets/mini_lecteur.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:flutter/material.dart';

export 'package:bomoko_mobile/src/widgets/bmk_icon.dart';

/// En-tête du site : logo, pastille du membre et bouton du menu.
class BmkAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BmkAppBar({
    super.key,
    this.actions = const [],
    this.menuOuvert = false,
  });

  final List<Widget> actions;
  final bool menuOuvert;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final retour = !menuOuvert && Navigator.of(context).canPop();
    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: retour ? 4 : 16,
      title: Row(
        children: [
          if (retour)
            IconButton(
              tooltip: 'Retour',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const BmkIcon(BmkIcone.retour),
            ),
          Flexible(
            child: Semantics(
              button: true,
              label: 'Bomoko na Mindule, accueil',
              child: GestureDetector(
                onTap: () => BmkNavigation.ouvrir(context, BmkPage.accueil),
                child: Image.asset(
                  'assets/branding/logo-horizontal.png',
                  height: 42,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        ...actions,
        if (!menuOuvert) const BmkPastilleMembre(),
        Padding(
          padding: const EdgeInsets.only(left: 10, right: 16),
          child: Center(
            child: SizedBox.square(
              dimension: 44,
              child: IconButton(
                tooltip: menuOuvert ? 'Fermer le menu' : 'Menu',
                style: IconButton.styleFrom(
                  backgroundColor: BomokoTokens.indigo800,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => menuOuvert
                    ? Navigator.of(context).pop()
                    : BmkNavigation.menu(context),
                icon: BmkIcon(
                  menuOuvert ? BmkIcone.fermer : BmkIcone.menu,
                  couleur: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Initiales ou photo du membre, avec le nombre de notifications non lues.
class BmkPastilleMembre extends StatelessWidget {
  const BmkPastilleMembre({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([BmkSession.profil, BmkSession.nonLues]),
      builder: (context, _) {
        final profil = BmkSession.profil.value;
        if (profil == null) return const SizedBox.shrink();
        final nonLues = BmkSession.nonLues.value;
        return Center(
          child: Semantics(
            button: true,
            label: nonLues == 0
                ? 'Mon profil'
                : accorder('Mon profil, $nonLues notification(s) non lue(s)'),
            child: GestureDetector(
              onTap: () => BmkNavigation.ouvrir(
                context,
                nonLues > 0 ? BmkPage.notifications : BmkPage.profil,
              ),
              child: Badge(
                isLabelVisible: nonLues > 0,
                backgroundColor: BomokoTokens.corail,
                label: Text('$nonLues'),
                child: BmkAvatar(
                  nom: profil.fullName,
                  photoUrl: profil.photoUrl,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class BmkAvatar extends StatelessWidget {
  const BmkAvatar({
    super.key,
    required this.nom,
    this.photoUrl = '',
    this.taille = 44,
  });

  final String nom;
  final String photoUrl;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final initiales = nom
        .trim()
        .split(RegExp(r'\s+'))
        .where((mot) => mot.isNotEmpty)
        .take(2)
        .map((mot) => mot.characters.first.toUpperCase())
        .join();
    final texte = Center(
      child: Text(
        initiales.isEmpty ? 'BM' : initiales,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: taille * .3,
        ),
      ),
    );
    return Container(
      width: taille,
      height: taille,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: BomokoTokens.indigo800,
        shape: BoxShape.circle,
      ),
      child: photoUrl.trim().isEmpty
          ? texte
          : Image.network(
              BmkSession.depot.toAbsoluteUrl(photoUrl),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => texte,
            ),
    );
  }
}

/// Page standard : en-tête du site, contenu défilant, lecteur en bas.
class BmkEcran extends StatelessWidget {
  const BmkEcran({
    super.key,
    required this.children,
    this.onRefresh,
    this.marges = const EdgeInsets.fromLTRB(16, 24, 16, 32),
    this.flottant,
  });

  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final EdgeInsets marges;
  final Widget? flottant;

  @override
  Widget build(BuildContext context) {
    final liste = ListView(
      padding: marges.copyWith(
        bottom: marges.bottom + MediaQuery.paddingOf(context).bottom,
      ),
      physics: const AlwaysScrollableScrollPhysics(),
      children: children,
    );
    return Scaffold(
      appBar: const BmkAppBar(),
      body: onRefresh == null
          ? liste
          : RefreshIndicator(onRefresh: onRefresh!, child: liste),
      floatingActionButton: flottant,
      bottomNavigationBar: const MiniLecteur(margeBasse: true),
    );
  }
}

/// Titre de page du site : surtitre brun, titre Andes, introduction grise.
class BmkEntete extends StatelessWidget {
  const BmkEntete({
    super.key,
    this.surtitre = '',
    required this.titre,
    this.intro = '',
    this.actions = const [],
  });

  final String surtitre;
  final String titre;
  final String intro;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (surtitre.isNotEmpty) ...[
          Text(
            surtitre,
            style: styles.labelLarge!.copyWith(color: BomokoTokens.brun),
          ),
          const SizedBox(height: 6),
        ],
        Semantics(
          header: true,
          child: Text(titre, style: styles.headlineMedium),
        ),
        if (intro.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            intro,
            style: styles.bodyLarge!.copyWith(
              color: BomokoTokens.textSecondary,
            ),
          ),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: actions),
        ],
      ],
    );
  }
}

/// Carte violette avec les filets dorés de la voûte.
class BmkHero extends StatelessWidget {
  const BmkHero({
    super.key,
    this.surtitre = '',
    required this.titre,
    this.intro = '',
    this.actions = const [],
    this.bas,
  });

  final String surtitre;
  final String titre;
  final String intro;
  final List<Widget> actions;
  final Widget? bas;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: CustomPaint(
        painter: const VoutePainter(),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (surtitre.isNotEmpty) ...[
                Text(
                  surtitre,
                  style: styles.labelLarge!.copyWith(
                    color: BomokoTokens.gold500,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Semantics(
                header: true,
                child: Text(
                  titre,
                  style: styles.headlineMedium!.copyWith(color: Colors.white),
                ),
              ),
              if (intro.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  intro,
                  style: styles.bodyLarge!.copyWith(
                    color: BomokoTokens.clairSurViolet,
                  ),
                ),
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 18),
                Wrap(spacing: 10, runSpacing: 10, children: actions),
              ],
              if (bas != null) ...[const SizedBox(height: 18), bas!],
            ],
          ),
        ),
      ),
    );
  }
}

class VoutePainter extends CustomPainter {
  const VoutePainter({this.fond = BomokoTokens.indigo800});

  final Color fond;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = fond);
    final centre = Offset(size.width * .94, size.height * 1.08);
    final trait = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = BomokoTokens.dore.withValues(alpha: .5);
    for (final rayon in const [70.0, 112.0, 160.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: rayon),
        math.pi,
        math.pi,
        false,
        trait,
      );
    }
  }

  @override
  bool shouldRepaint(covariant VoutePainter ancien) => ancien.fond != fond;
}

/// Bouton orange, action principale sur fond violet.
class BmkBoutonOrange extends StatelessWidget {
  const BmkBoutonOrange({
    super.key,
    required this.texte,
    required this.onPressed,
    this.icone,
  });

  final String texte;
  final VoidCallback? onPressed;
  final BmkIcone? icone;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: BomokoTokens.gold500,
      foregroundColor: BomokoTokens.indigo900,
    ),
    onPressed: onPressed,
    child: icone == null
        ? Text(texte, textAlign: TextAlign.center)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BmkIcon(icone!, taille: 20, couleur: BomokoTokens.indigo900),
              const SizedBox(width: 8),
              Flexible(child: Text(texte)),
            ],
          ),
  );
}

/// Bouton au contour clair, posé sur un fond violet.
class BmkBoutonClair extends StatelessWidget {
  const BmkBoutonClair({
    super.key,
    required this.texte,
    required this.onPressed,
  });

  final String texte;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      side: const BorderSide(color: Color(0x99FFFFFF), width: 1.4),
    ),
    onPressed: onPressed,
    child: Text(texte, textAlign: TextAlign.center),
  );
}

class BmkBoutonWhatsApp extends StatelessWidget {
  const BmkBoutonWhatsApp({
    super.key,
    required this.onPressed,
    this.texte = 'WhatsApp',
  });

  final VoidCallback? onPressed;
  final String texte;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(backgroundColor: BomokoTokens.stateSuccess),
    onPressed: onPressed,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BmkIcon(BmkIcone.whatsapp, taille: 19, couleur: Colors.white),
        const SizedBox(width: 8),
        Flexible(child: Text(texte)),
      ],
    ),
  );
}

class BmkCarte extends StatelessWidget {
  const BmkCarte({
    super.key,
    required this.child,
    this.marges = const EdgeInsets.all(18),
    this.fond = Colors.white,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets marges;
  final Color fond;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: fond,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: BomokoTokens.neutral200),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        width: double.infinity,
        child: Padding(padding: marges, child: child),
      ),
    ),
  );
}

/// Icône dans un carré bleuté, comme sur le tableau de bord du site.
class BmkCarreIcone extends StatelessWidget {
  const BmkCarreIcone(this.icone, {super.key, this.accent = false});

  final BmkIcone icone;
  final bool accent;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: accent ? BomokoTokens.gold500 : BomokoTokens.neutral050,
      borderRadius: BorderRadius.circular(10),
    ),
    child: BmkIcon(icone),
  );
}

/// Ligne d'action : icône, titre, précision, chevron.
class BmkLigne extends StatelessWidget {
  const BmkLigne({
    super.key,
    required this.icone,
    required this.titre,
    this.detail = '',
    this.onTap,
    this.accent = false,
  });

  final BmkIcone icone;
  final String titre;
  final String detail;
  final VoidCallback? onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            BmkCarreIcone(icone, accent: accent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titre, style: styles.titleMedium),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(detail, style: styles.bodySmall),
                  ],
                ],
              ),
            ),
            if (onTap != null)
              const BmkIcon(
                BmkIcone.chevron,
                taille: 18,
                couleur: BomokoTokens.textSecondary,
              ),
          ],
        ),
      ),
    );
  }
}

/// Lignes réunies dans une carte, séparées par un filet.
class BmkListe extends StatelessWidget {
  const BmkListe({super.key, required this.lignes});

  final List<Widget> lignes;

  @override
  Widget build(BuildContext context) => BmkCarte(
    marges: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (rang, ligne) in lignes.indexed) ...[
          if (rang > 0) const Divider(),
          ligne,
        ],
      ],
    ),
  );
}

/// Onglets du site : texte et trait orange sous l'onglet actif.
class BmkOnglets extends StatelessWidget {
  const BmkOnglets({
    super.key,
    required this.titres,
    required this.actif,
    required this.onChange,
  });

  final List<String> titres;
  final int actif;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: BomokoTokens.neutral200)),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (rang, titre) in titres.indexed)
            Semantics(
              selected: rang == actif,
              button: true,
              child: InkWell(
                onTap: () => onChange(rang),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 3,
                        color: rang == actif
                            ? BomokoTokens.gold500
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Text(
                    titre,
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      color: rang == actif
                          ? BomokoTokens.indigo800
                          : BomokoTokens.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Message quand une liste est vide ou qu'un chargement échoue.
class BmkVide extends StatelessWidget {
  const BmkVide({
    super.key,
    required this.titre,
    this.texte = '',
    this.icone = BmkIcone.infos,
    this.action,
    this.onAction,
  });

  /// Échec de chargement, avec un bouton pour réessayer.
  const BmkVide.erreur({super.key, VoidCallback? reessayer})
    : titre = 'Chargement impossible',
      texte = 'Vérifiez votre connexion Internet, puis réessayez.',
      icone = BmkIcone.infos,
      action = 'Réessayer',
      onAction = reessayer;

  final String titre;
  final String texte;
  final BmkIcone icone;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => BmkCarte(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BmkCarreIcone(icone),
        const SizedBox(height: 12),
        Text(titre, style: Theme.of(context).textTheme.titleMedium),
        if (texte.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(texte, style: Theme.of(context).textTheme.bodyMedium),
        ],
        if (action != null && onAction != null) ...[
          const SizedBox(height: 14),
          FilledButton(onPressed: onAction, child: Text(action!)),
        ],
      ],
    ),
  );
}

/// Attente, erreur et résultat d'un chargement.
class BmkChargement<T> extends StatelessWidget {
  const BmkChargement({
    super.key,
    required this.futur,
    required this.builder,
    this.reessayer,
  });

  final Future<T> futur;
  final Widget Function(BuildContext context, T donnees) builder;
  final VoidCallback? reessayer;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: futur,
    builder: (context, etat) {
      if (etat.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (etat.hasError) return BmkVide.erreur(reessayer: reessayer);
      return builder(context, etat.data as T);
    },
  );
}

void annoncer(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Retire le préfixe technique d'une erreur avant de l'afficher.
String messageErreur(Object erreur) => erreur.toString().replaceFirst(
  RegExp(r'^(Exception|ClientException|SocketException):\s*'),
  '',
);

/// Champ de recherche du site, suivi du bouton violet.
class BmkRecherche extends StatelessWidget {
  const BmkRecherche({
    super.key,
    required this.controleur,
    required this.indication,
    required this.onChercher,
  });

  final TextEditingController controleur;
  final String indication;
  final VoidCallback onChercher;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: TextField(
          controller: controleur,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onChercher(),
          decoration: InputDecoration(hintText: indication),
        ),
      ),
      const SizedBox(width: 10),
      SizedBox.square(
        dimension: 52,
        child: IconButton(
          tooltip: 'Rechercher',
          style: IconButton.styleFrom(
            backgroundColor: BomokoTokens.indigo800,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: onChercher,
          icon: const BmkIcon(BmkIcone.recherche, couleur: Colors.white),
        ),
      ),
    ],
  );
}

class BmkRechercheAvancee extends StatelessWidget {
  const BmkRechercheAvancee({
    super.key,
    required this.ouverte,
    required this.onChange,
  });

  final bool ouverte;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 12)),
      onPressed: onChange,
      icon: const BmkIcon(BmkIcone.filtres, taille: 20),
      label: Text(
        ouverte ? 'Fermer la recherche avancée' : 'Recherche avancée',
      ),
    ),
  );
}
