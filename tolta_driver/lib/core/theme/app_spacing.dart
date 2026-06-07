import 'package:flutter/material.dart';

class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double xxxxl = 48;

  static const EdgeInsets screenPadding = EdgeInsets.all(lg);
}

class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double pill = 100;

  static final BorderRadius smBr = BorderRadius.circular(sm);
  static final BorderRadius mdBr = BorderRadius.circular(md);
  static final BorderRadius lgBr = BorderRadius.circular(lg);
  static final BorderRadius xlBr = BorderRadius.circular(xl);
  static final BorderRadius xxlBr = BorderRadius.circular(xxl);
  static final BorderRadius pillBr = BorderRadius.circular(pill);
}
