import '../constants/currency_constants.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static int? parseToMinorUnits(String input, String currencyCode) {
    final normalized = input
        .trim()
        .replaceAll(RegExp(r'[\s\u00A0\u202F]'), '')
        .replaceAll(',', '.');

    if (normalized.isEmpty) return null;

    final digits = CurrencyConstants.fractionDigitsFor(
      currencyCode.toUpperCase(),
    );

    final pattern = digits == 0
        ? RegExp(r'^\d+$')
        : RegExp('^\\d+(?:\\.\\d{1,$digits})?\$');

    if (!pattern.hasMatch(normalized)) return null;

    final parts = normalized.split('.');
    final whole = int.tryParse(parts.first);

    if (whole == null) return null;

    final multiplier = _multiplier(digits);
    const maxAmount = 9000000000000000;

    if (whole > maxAmount ~/ multiplier) return null;

    final fraction = parts.length > 1
        ? int.tryParse(parts[1].padRight(digits, '0')) ?? 0
        : 0;

    final result = whole * multiplier + fraction;

    if (result <= 0 || result > maxAmount) return null;

    return result;
  }

  static String formatForInput(int amountMinor, String currencyCode) {
    final digits = CurrencyConstants.fractionDigitsFor(
      currencyCode.toUpperCase(),
    );
    final multiplier = _multiplier(digits);

    final whole = amountMinor.abs() ~/ multiplier;

    if (digits == 0) {
      return whole.toString();
    }

    final fraction = (amountMinor.abs() % multiplier).toString().padLeft(
      digits,
      '0',
    );

    return '$whole.$fraction';
  }

  static String formatMinorUnits(
    int amountMinor,
    String currencyCode, {
    bool showCurrency = true,
  }) {
    final digits = CurrencyConstants.fractionDigitsFor(
      currencyCode.toUpperCase(),
    );
    final multiplier = _multiplier(digits);

    final absoluteAmount = amountMinor.abs();
    final whole = absoluteAmount ~/ multiplier;

    final groupedWhole = whole.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ' ',
    );

    final fraction = digits == 0
        ? ''
        : ',${(absoluteAmount % multiplier).toString().padLeft(digits, '0')}';

    final sign = amountMinor < 0 ? '−' : '';
    final value = '$sign$groupedWhole$fraction';

    return showCurrency ? '$value ${currencyCode.toUpperCase()}' : value;
  }

  static int _multiplier(int digits) {
    switch (digits) {
      case 0:
        return 1;
      case 2:
        return 100;
      case 3:
        return 1000;
      default:
        throw ArgumentError.value(
          digits,
          'digits',
          'Неподдерживаемое количество знаков после запятой',
        );
    }
  }
}
