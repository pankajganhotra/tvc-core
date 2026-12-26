import 'package:tvc_core/tvc_core.dart';
import 'package:material_ui/material_ui.dart';

/// OpenPace colours, taken from the website: warm paper, near-black ink, course magenta as the
/// route/brand colour and contour brown as the accent. Contrast of text pairs is AA or better.
const openPaceLight = TvcPalette(
  brightness: Brightness.light,
  primary: Color(0xFFA3106F),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFFAD9EC),
  onPrimaryContainer: Color(0xFF4A0632),
  secondary: Color(0xFF8F5220),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFFBEFC8),
  onSecondaryContainer: Color(0xFF3F2308),
  surface: Color(0xFFFCFCF8),
  surfaceContainerLow: Color(0xFFFFFFFF),
  surfaceContainerHigh: Color(0xFFEFEDE4),
  onSurface: Color(0xFF1D1B1A),
  onSurfaceVariant: Color(0xFF5A5650),
  outline: Color(0xFFC9C4B8),
  outlineVariant: Color(0xFFD9D5CC),
  error: Color(0xFFB3261E),
  onError: Color(0xFFFFFFFF),
  positive: Color(0xFF2F6B2F),
  info: Color(0xFF2563A8),
);

const openPaceDark = TvcPalette(
  brightness: Brightness.dark,
  primary: Color(0xFFF29BD2),
  onPrimary: Color(0xFF4A0632),
  primaryContainer: Color(0xFF7E0C56),
  onPrimaryContainer: Color(0xFFFAD9EC),
  secondary: Color(0xFFE6B07A),
  onSecondary: Color(0xFF3F2308),
  secondaryContainer: Color(0xFF5B3A12),
  onSecondaryContainer: Color(0xFFFBEFC8),
  surface: Color(0xFF111412),
  surfaceContainerLow: Color(0xFF181C19),
  surfaceContainerHigh: Color(0xFF232823),
  onSurface: Color(0xFFECEAE3),
  onSurfaceVariant: Color(0xFFB0ADA4),
  outline: Color(0xFF4A4F49),
  outlineVariant: Color(0xFF353A35),
  error: Color(0xFFF2B8B5),
  onError: Color(0xFF601410),
  positive: Color(0xFF9BD19B),
  info: Color(0xFF8DB8F0),
);
