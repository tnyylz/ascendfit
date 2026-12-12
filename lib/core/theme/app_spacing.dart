import 'package:material_ui/material_ui.dart';

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double screen = 20; // ekran kenar boşluğu
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 40;
  static const double touch = 48; // en az dokunma alanı
  static const double buttonHeight = 52;
}

class AppRadius {
  static const double sm = 8;
  static const double input = 12;
  static const double button = 14;
  static const double card = 16;
  static const double full = 9999;
}

class AppMotion {
  static const Duration stateChange = Duration(milliseconds: 120);
  static const Duration surfaceEnter = Duration(milliseconds: 240);
  static const Duration progressFill = Duration(milliseconds: 360);

  static const Curve easeOut = Curves.easeOut;
  static const Curve emphasized = Cubic(0.2, 0, 0, 1);
}
