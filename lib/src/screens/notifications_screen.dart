import 'package:bomoko_mobile/src/models/ajouts_models.dart';
import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/services/bmk_session.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/bomoko_ui.dart';
import 'package:flutter/material.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<NotificationDto>> _liste = _charger();

  Future<List<NotificationDto>> _charger() async {
    final reponse =
        await BmkSession.depot.lire(
              'me/notifications',
              parametres: {'page': '1', 'pageSize': '40'},
            )
            as Map;
    BmkSession.nonLues.value = (reponse['unread'] as num?)?.toInt() ?? 0;
    return [
      for (final item in reponse['items'] as List? ?? const [])
        NotificationDto.fromJson(item as Map),
    ];
  }

  Future<void> _rafraichir() async {
    final futur = _charger();
    setState(() => _liste = futur);
    await futur.catchError((_) => const <NotificationDto>[]);
  }

  Future<void> _toutLire() async {
    try {
      await BmkSession.depot.envoyer('POST', 'me/notifications/read-all');
      await _rafraichir();
      BmkSession.nonLues.value = 0;
    } catch (erreur) {
      if (mounted) annoncer(context, messageErreur(erreur));
    }
  }

  @override
  Widget build(BuildContext context) => BmkEcran(
    onRefresh: _rafraichir,
    children: [
      BmkEntete(
        surtitre: 'Mon espace',
        titre: 'Notifications',
        intro: 'Ce qui a changé pour vous : chants, annonces, événements.',
        actions: [
          OutlinedButton(
            onPressed: _toutLire,
            child: const Text('Tout marquer comme lu'),
          ),
        ],
      ),
      const SizedBox(height: 18),
      BmkChargement(
        futur: _liste,
        reessayer: _rafraichir,
        builder: (context, liste) => liste.isEmpty
            ? const BmkVide(
                titre: 'Aucune notification',
                icone: BmkIcone.cloche,
              )
            : BmkListe(
                lignes: [
                  for (final n in liste)
                    BmkLigne(
                      icone: BmkIcone.cloche,
                      accent: !n.lue,
                      titre: n.titre,
                      detail: [
                        if (n.message.isNotEmpty) n.message,
                        if (n.date != null) dateCourte(n.date!),
                      ].join('\n'),
                      onTap: BmkNavigation.pourLien(n.lien) == null
                          ? null
                          : () => BmkNavigation.ouvrir(
                              context,
                              BmkNavigation.pourLien(n.lien)!,
                            ),
                    ),
                ],
              ),
      ),
    ],
  );
}
