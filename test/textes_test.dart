import 'package:bomoko_mobile/src/navigation/bmk_navigation.dart';
import 'package:bomoko_mobile/src/utils/textes.dart';
import 'package:bomoko_mobile/src/widgets/chant_actions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accorde les mots avec le nombre', () {
    expect(accorder('1 chant(s) publié(s)'), '1 chant publié');
    expect(accorder('0 album(s)'), '0 album');
    expect(accorder('12 chant(s) publié(s)'), '12 chants publiés');
    expect(
      accorder('2 création(s), 1 mise(s) à jour.'),
      '2 créations, 1 mise à jour.',
    );
  });

  test('retire les repères de saisie des paroles', () {
    expect(
      parolesLisibles(
        '[BNM-LYRICS:1]\n[REFRAIN]\nAlléluia\n\n\n[COUPLET_2]\nA',
      ),
      'Refrain\nAlléluia\n\nCouplet 2\nA',
    );
  });

  test('nomme les fichiers selon la règle', () {
    expect(
      nomDeFichier(
        'Programme',
        'Sainte/Famille',
        ' Chorale  Exemple ',
        'pdf',
        date: DateTime(2026, 12, 27),
      ),
      'Programme - Sainte Famille - Chorale Exemple - 2026-12-27.pdf',
    );
  });

  test('relie les adresses du site aux écrans', () {
    expect(
      BmkNavigation.pourLien('https://bomokonamindule.com/evenements/'),
      BmkPage.evenements,
    );
    expect(
      BmkNavigation.pourLien('/communication/?annonce=1'),
      BmkPage.communication,
    );
    expect(BmkNavigation.pourLien(null), isNull);
  });

  test('traduit les états', () {
    expect(statutLisible('Draft'), 'Brouillon');
    expect(riteLisible('Zairois'), 'Rite zaïrois');
  });
}
