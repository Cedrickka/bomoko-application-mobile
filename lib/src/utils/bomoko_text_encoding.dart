import 'dart:convert';

/// Shared UTF-8 policy for the Flutter application.
///
/// All responses are decoded as UTF-8. The table below only repairs historical
/// Windows-1252/UTF-8 double conversions and uses Unicode escapes so it remains
/// safe regardless of the editor or deployment encoding.
final class BomokoTextEncoding {
  static const List<(String, String)> _repairs = <(String, String)>[
    ('\u00c3\u0192\u00c2\u00a9', '\u00e9'),
    ('\u00c3\u00a9', '\u00e9'),
    ('\u00c3\u0192\u00c2\u00a8', '\u00e8'),
    ('\u00c3\u00a8', '\u00e8'),
    ('\u00c3\u0192\u00c2\u00aa', '\u00ea'),
    ('\u00c3\u00aa', '\u00ea'),
    ('\u00c3\u0192\u00c2\u00ab', '\u00eb'),
    ('\u00c3\u00ab', '\u00eb'),
    ('\u00c3\u0192\u00c2\u00a0', '\u00e0'),
    ('\u00c3\u00a0', '\u00e0'),
    ('\u00c3\u0192\u00c2\u00a2', '\u00e2'),
    ('\u00c3\u00a2', '\u00e2'),
    ('\u00c3\u0192\u00c2\u00a7', '\u00e7'),
    ('\u00c3\u00a7', '\u00e7'),
    ('\u00c3\u0192\u00c2\u00b4', '\u00f4'),
    ('\u00c3\u00b4', '\u00f4'),
    ('\u00c3\u0192\u00c2\u00ae', '\u00ee'),
    ('\u00c3\u00ae', '\u00ee'),
    ('\u00c3\u0192\u00c2\u00af', '\u00ef'),
    ('\u00c3\u00af', '\u00ef'),
    ('\u00c3\u0192\u00c2\u00bb', '\u00fb'),
    ('\u00c3\u00bb', '\u00fb'),
    ('\u00c3\u0192\u00c2\u00b9', '\u00f9'),
    ('\u00c3\u00b9', '\u00f9'),
    ('\u00c3\u0192\u00e2\u20ac\u00b0', '\u00c9'),
    ('\u00c3\u2030', '\u00c9'),
    ('\u00c3\u0192\u00e2\u201a\u00ac', '\u00c0'),
    ('\u00c3\u20ac', '\u00c0'),
    ('\u00c3\u2026\u00e2\u20ac\u0153', '\u0153'),
    ('\u00c5\u201c', '\u0153'),
    ('\u00c3\u2026\u00e2\u20ac\u2122', '\u0152'),
    ('\u00c5\u2019', '\u0152'),
    ('\u00c3\u00a2\u00e2\u201a\u00ac\u00e2\u201e\u00a2', '\u2019'),
    ('\u00e2\u20ac\u2122', '\u2019'),
    ('\u00c3\u00a2\u00e2\u201a\u00ac\u0153', '\u201c'),
    ('\u00e2\u20ac\u0153', '\u201c'),
    ('\u00c3\u00a2\u00e2\u201a\u00ac\u009d', '\u201d'),
    ('\u00e2\u20ac\u009d', '\u201d'),
    ('\u00c3\u00a2\u00e2\u201a\u00ac\u201d', '\u2014'),
    ('\u00e2\u20ac\u201d', '\u2014'),
    ('\u00c3\u00a2\u00e2\u201a\u00ac\u201c', '\u2013'),
    ('\u00e2\u20ac\u201c', '\u2013'),
    ('\u00c3\u201a\u00c2\u00b7', '\u00b7'),
    ('\u00c2\u00b7', '\u00b7'),
    ('\u00c3\u00b7', '\u00b7'),
    ('\u00e2\u0153\u201c', '\u2713'),
    ('\u00e2\u2013\u00b6', '\u25b6'),
    ('\u00e2\u2021\u00a9', '\u21e9'),
  ];

  // « Â » suivi de U+00A0 à U+00BF est la trace d'un double encodage. Seul,
  // c'est une vraie lettre (« Âme du Christ ») : il ne faut pas y toucher.
  static final List<(String, String)> _orderedRepairs = <(String, String)>[
    ..._repairs,
    for (var code = 0xa0; code <= 0xbf; code += 1) ...[
      (
        '\u00c3\u201a\u00c2${String.fromCharCode(code)}',
        String.fromCharCode(code),
      ),
      ('\u00c2${String.fromCharCode(code)}', String.fromCharCode(code)),
    ],
  ]..sort((left, right) => right.$1.length.compareTo(left.$1.length));

  static String text(Object? value) {
    var result = value?.toString() ?? '';
    for (var pass = 0; pass < 4; pass += 1) {
      final before = result;
      for (final repair in _orderedRepairs) {
        result = result.replaceAll(repair.$1, repair.$2);
      }
      if (result == before) break;
    }
    return result;
  }

  static dynamic value(dynamic source) {
    if (source is String) return text(source);
    if (source is List) {
      return source.map<dynamic>(value).toList(growable: false);
    }
    if (source is Map) {
      // `jsonDecode` returns JSON objects whose keys are strings. Keeping the
      // map dynamically typed here makes otherwise valid API responses fail at
      // runtime when a DTO expects `Map<String, dynamic>` (notably at login).
      // Rebuild every JSON object with its proper Dart type while recursively
      // repairing text values.
      return <String, dynamic>{
        for (final entry in source.entries)
          entry.key.toString(): value(entry.value),
      };
    }
    return source;
  }

  static dynamic decodeJson(String source) => value(jsonDecode(source));
}
