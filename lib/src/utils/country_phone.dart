const Map<String, ({String flag, String country})> countryPhoneDetails = {
  '+243': (flag: '🇨🇩', country: 'RDC'),
  '+242': (flag: '🇨🇬', country: 'Congo'),
  '+244': (flag: '🇦🇴', country: 'Angola'),
  '+250': (flag: '🇷🇼', country: 'Rwanda'),
  '+255': (flag: '🇹🇿', country: 'Tanzanie'),
  '+256': (flag: '🇺🇬', country: 'Ouganda'),
  '+257': (flag: '🇧🇮', country: 'Burundi'),
  '+33': (flag: '🇫🇷', country: 'France'),
  '+32': (flag: '🇧🇪', country: 'Belgique'),
  '+1': (flag: '🇨🇦', country: 'Canada / USA'),
};

String countryPhoneLabel(String code) {
  final detail = countryPhoneDetails[code];
  if (detail == null) return '🌐 International · $code';
  return '${detail.flag} ${detail.country} · $code';
}

String countryPhoneCompactLabel(String code) {
  final detail = countryPhoneDetails[code];
  return '${detail?.flag ?? '🌐'} $code';
}
