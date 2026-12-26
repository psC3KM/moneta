class CurrencyConstants {
  CurrencyConstants._();

  static const int defaultFractionDigits = 2;

  static const Set<String> zeroFractionCurrencies = {
    'BIF',
    'CLP',
    'DJF',
    'GNF',
    'ISK',
    'JPY',
    'KMF',
    'KRW',
    'PYG',
    'RWF',
    'UGX',
    'UYI',
    'VND',
    'VUV',
    'XAF',
    'XOF',
    'XPF',
  };

  static const Set<String> threeFractionCurrencies = {
    'BHD',
    'IQD',
    'JOD',
    'KWD',
    'LYD',
    'OMR',
    'TND',
  };

  static int fractionDigitsFor(String currencyCode) {
    final code = currencyCode.toUpperCase();

    if (zeroFractionCurrencies.contains(code)) {
      return 0;
    }

    if (threeFractionCurrencies.contains(code)) {
      return 3;
    }

    return defaultFractionDigits;
  }

  static bool isValidCurrencyCode(String value) {
    return RegExp(r'^[A-Z]{3}$').hasMatch(value.toUpperCase());
  }
}
