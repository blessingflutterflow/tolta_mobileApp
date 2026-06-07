import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTypography {
  AppTypography._();

  // --- Display (PlayfairDisplay) ---

  static TextStyle get displayLarge => GoogleFonts.playfairDisplay(
        fontSize: 36, fontWeight: FontWeight.w700, color: AppColors.dark, height: 1.15,
      );

  static TextStyle get displayMedium => GoogleFonts.playfairDisplay(
        fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.dark, height: 1.2,
      );

  static TextStyle get headingLarge => GoogleFonts.playfairDisplay(
        fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.dark, height: 1.25,
      );

  static TextStyle get headingMedium => GoogleFonts.playfairDisplay(
        fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.dark, height: 1.3,
      );

  static TextStyle get headingSmall => GoogleFonts.playfairDisplay(
        fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.dark, height: 1.3,
      );

  static TextStyle get sectionTitle => GoogleFonts.playfairDisplay(
        fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.dark, height: 1.3,
      );

  static TextStyle get priceText => GoogleFonts.playfairDisplay(
        fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.dark,
      );

  static TextStyle get priceLarge => GoogleFonts.playfairDisplay(
        fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.dark,
      );

  static TextStyle get navLogo => GoogleFonts.playfairDisplay(
        fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.primary, letterSpacing: -0.5,
      );

  // --- Body (Outfit) ---

  static TextStyle get bodyLarge => GoogleFonts.outfit(
        fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.dark, height: 1.5,
      );

  static TextStyle get bodyMedium => GoogleFonts.outfit(
        fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.dark, height: 1.5,
      );

  static TextStyle get bodySmall => GoogleFonts.outfit(
        fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.muted, height: 1.5,
      );

  static TextStyle get labelLarge => GoogleFonts.outfit(
        fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.dark,
      );

  static TextStyle get labelMedium => GoogleFonts.outfit(
        fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.dark,
      );

  static TextStyle get labelSmall => GoogleFonts.outfit(
        fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.muted,
      );

  static TextStyle get buttonText => GoogleFonts.outfit(
        fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.dark, letterSpacing: -0.2,
      );

  static TextStyle get eyebrow => GoogleFonts.outfit(
        fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.muted, letterSpacing: 1.8,
      );

  static TextStyle get chipLabel => GoogleFonts.outfit(
        fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.dark,
      );

  static TextStyle get caption => GoogleFonts.outfit(
        fontSize: 11, fontWeight: FontWeight.w400, color: AppColors.muted, height: 1.4,
      );
}
