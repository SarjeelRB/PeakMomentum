class CountryOption {
  final String code; // ISO 3166-1 alpha-2 uppercase, e.g. 'IN'
  final String name;

  const CountryOption({required this.code, required this.name});

  String get flag => countryFlag(code);
}

/// Converts a 2-letter uppercase ISO country code (e.g. 'IN') to its flag emoji.
String countryFlag(String? code) {
  if (code == null || code.length != 2) return '🌍';
  final upper = code.toUpperCase();
  final a = upper.codeUnitAt(0);
  final b = upper.codeUnitAt(1);
  if (a < 0x41 || a > 0x5A || b < 0x41 || b > 0x5A) return '🌍';
  return String.fromCharCode(0x1F1E6 + (a - 0x41)) +
      String.fromCharCode(0x1F1E6 + (b - 0x41));
}

String? normalizeCountryCode(String? raw) {
  if (raw == null) return null;
  final cleaned = raw.trim().toUpperCase();
  if (cleaned.length != 2) return null;
  final a = cleaned.codeUnitAt(0);
  final b = cleaned.codeUnitAt(1);
  if (a < 0x41 || a > 0x5A || b < 0x41 || b > 0x5A) return null;
  return cleaned;
}

CountryOption? findCountry(String? code) {
  final normalized = normalizeCountryCode(code);
  if (normalized == null) return null;
  for (final c in countryOptions) {
    if (c.code == normalized) return c;
  }
  return CountryOption(code: normalized, name: normalized);
}

const List<CountryOption> countryOptions = [
  CountryOption(code: 'IN', name: 'India'),
  CountryOption(code: 'US', name: 'United States'),
  CountryOption(code: 'GB', name: 'United Kingdom'),
  CountryOption(code: 'CA', name: 'Canada'),
  CountryOption(code: 'AU', name: 'Australia'),
  CountryOption(code: 'AE', name: 'United Arab Emirates'),
  CountryOption(code: 'SA', name: 'Saudi Arabia'),
  CountryOption(code: 'SG', name: 'Singapore'),
  CountryOption(code: 'MY', name: 'Malaysia'),
  CountryOption(code: 'DE', name: 'Germany'),
  CountryOption(code: 'FR', name: 'France'),
  CountryOption(code: 'IT', name: 'Italy'),
  CountryOption(code: 'ES', name: 'Spain'),
  CountryOption(code: 'NL', name: 'Netherlands'),
  CountryOption(code: 'SE', name: 'Sweden'),
  CountryOption(code: 'CH', name: 'Switzerland'),
  CountryOption(code: 'JP', name: 'Japan'),
  CountryOption(code: 'KR', name: 'South Korea'),
  CountryOption(code: 'ID', name: 'Indonesia'),
  CountryOption(code: 'PH', name: 'Philippines'),
  CountryOption(code: 'PK', name: 'Pakistan'),
  CountryOption(code: 'BD', name: 'Bangladesh'),
  CountryOption(code: 'LK', name: 'Sri Lanka'),
  CountryOption(code: 'NP', name: 'Nepal'),
  CountryOption(code: 'BR', name: 'Brazil'),
  CountryOption(code: 'MX', name: 'Mexico'),
  CountryOption(code: 'AR', name: 'Argentina'),
  CountryOption(code: 'ZA', name: 'South Africa'),
  CountryOption(code: 'NG', name: 'Nigeria'),
  CountryOption(code: 'KE', name: 'Kenya'),
  CountryOption(code: 'EG', name: 'Egypt'),
  CountryOption(code: 'TR', name: 'Turkey'),
  CountryOption(code: 'NZ', name: 'New Zealand'),
  CountryOption(code: 'IE', name: 'Ireland'),
  CountryOption(code: 'PL', name: 'Poland'),
  CountryOption(code: 'PT', name: 'Portugal'),
  CountryOption(code: 'TH', name: 'Thailand'),
  CountryOption(code: 'VN', name: 'Vietnam'),
  CountryOption(code: 'QA', name: 'Qatar'),
  CountryOption(code: 'KW', name: 'Kuwait'),
];
