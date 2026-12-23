import 'package:bomoko_mobile/src/models/auth_models.dart';
import 'package:bomoko_mobile/src/utils/bomoko_text_encoding.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps real letters and repairs double encodings', () {
    const cases = <String, String>{
      'Âme du Christ': 'Âme du Christ',
      'GRÂCE À DIEU': 'GRÂCE À DIEU',
      '\u00c2\u00ab Bonjour \u00c2\u00bb': '« Bonjour »',
      '12\u00c2\u00b0': '12°',
      'Entr\u00c3\u00a9e': 'Entrée',
      '\u00c3\u0192\u00c2\u00a9t\u00c3\u0192\u00c2\u00a9': 'été',
    };
    cases.forEach((source, expected) {
      expect(BomokoTextEncoding.text(source), expected);
    });
  });

  group('BomokoTextEncoding.decodeJson', () {
    test('returns string-keyed maps at every nesting level', () {
      final decoded = BomokoTextEncoding.decodeJson(
        '{"message":"ValidÃ©","profile":{"name":"CÃ©dric"}}',
      );

      expect(decoded, isA<Map<String, dynamic>>());
      final root = decoded as Map<String, dynamic>;
      expect(root['message'], 'Validé');
      expect(root['profile'], isA<Map<String, dynamic>>());
      expect((root['profile'] as Map<String, dynamic>)['name'], 'Cédric');
    });

    test('can feed an authentication response directly to its DTO', () {
      final decoded = BomokoTextEncoding.decodeJson('''
        {
          "userId": "member-1",
          "accessToken": "access-token",
          "accessTokenExpiresAtUtc": "2026-08-02T22:00:00Z",
          "refreshToken": "refresh-token",
          "refreshTokenExpiresAtUtc": "2026-08-09T22:00:00Z",
          "roles": ["Member", "Administrator"],
          "accountStatus": "Active",
          "accountStatusLabel": "ValidÃ©"
        }
      ''');

      final tokens = AuthTokens.fromJson(decoded as Map<String, dynamic>);

      expect(tokens.userId, 'member-1');
      expect(tokens.roles, containsAll(<String>['Member', 'Administrator']));
      expect(tokens.accountStatusLabel, 'Validé');
    });
  });
}
