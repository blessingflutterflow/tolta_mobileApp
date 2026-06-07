import 'package:flutter/material.dart';

class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
  static const double huge = 48.0;
  static const double massive = 64.0;

  static const double screenH = 20.0;
  static const double screenV = 20.0;
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: screenH, vertical: screenV);
  static const EdgeInsets screenPaddingH = EdgeInsets.symmetric(horizontal: screenH);
}

class AppRadius {
  AppRadius._();

  static const double xs = 6.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double pill = 100.0;

  static BorderRadius get xsBr => BorderRadius.circular(xs);
  static BorderRadius get smBr => BorderRadius.circular(sm);
  static BorderRadius get mdBr => BorderRadius.circular(md);
  static BorderRadius get lgBr => BorderRadius.circular(lg);
  static BorderRadius get xlBr => BorderRadius.circular(xl);
  static BorderRadius get pillBr => BorderRadius.circular(pill);
}

class AppShadows {
  AppShadows._();

  static List<BoxShadow> get sm => [
        const BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, 2)),
      ];

  static List<BoxShadow> get md => [
        const BoxShadow(color: Color(0x12000000), blurRadius: 14, offset: Offset(0, 4)),
      ];

  static List<BoxShadow> get lg => [
        const BoxShadow(color: Color(0x14000000), blurRadius: 28, offset: Offset(0, 8)),
      ];

  static List<BoxShadow> get primary => [
        const BoxShadow(color: Color(0x33FFD230), blurRadius: 20, offset: Offset(0, 6)),
      ];

  static List<BoxShadow> get card => [
        const BoxShadow(color: Color(0x08000000), blurRadius: 12, offset: Offset(0, 2)),
        const BoxShadow(color: Color(0x05000000), blurRadius: 4, offset: Offset(0, 1)),
      ];
}
