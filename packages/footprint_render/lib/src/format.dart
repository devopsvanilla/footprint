/// Formata número em pt-BR com [decimals] casas: `1234.5` → `1.234,50`.
String formatDecimalPtBr(double value, {int decimals = 2}) {
  final negative = value < 0;
  final fixed = value.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) buffer.write('.');
    buffer.write(intPart[i]);
  }
  final isZero = double.parse(fixed) == 0;
  final sign = negative && !isZero ? '-' : '';
  return parts.length > 1 ? '$sign$buffer,${parts[1]}' : '$sign$buffer';
}

/// Comprimento em metros, 2 casas, sem unidade (padrão de cota): `3,45`.
String formatMeters(double meters) => formatDecimalPtBr(meters);

/// Área com unidade: `18,40 m²`.
String formatArea(double squareMeters) =>
    '${formatDecimalPtBr(squareMeters)} m²';
