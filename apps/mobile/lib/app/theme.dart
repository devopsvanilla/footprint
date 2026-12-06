// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:footprint_render/footprint_render.dart';

/// Cor-semente da marca FootPrint (verde-azulado).
const Color brandSeed = Color(0xFF00796B);

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: brandSeed,
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );
}

/// Estilo da planta derivado do tema atual.
FloorplanStyle floorplanStyleOf(BuildContext context) {
  final s = Theme.of(context).colorScheme;
  return FloorplanStyle(
    floor: s.primaryContainer.withValues(alpha: 0.35),
    wall: s.onSurface,
    dimension: s.secondary,
    label: s.onSurface,
  );
}
