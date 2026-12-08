import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// App-wide color tokens derived from the FinLab splash screen teal palette.
abstract final class FinLabColors {
  static const primary = Color(0xFF1E5658);
  static const primaryDark = Color(0xFF0D3334);
  static const secondary = Color(0xFF2A6B6D);
  static const primarySoft = Color(0xFFE3EFEF);

  static const splashGradient = [
    Color(0xFF1E5658),
    Color(0xFF0D3334),
    Color(0xFF2A6B6D),
  ];

  static const background = Color(0xFFF5F7F7);
  static const card = Color(0xFFFFFFFF);
  static const surfaceRaised = Color(0xFFEBF1F1);
  static const border = Color(0x291E5658);

  static const textPrimary = Color(0xFF0D3334);
  static const textSecondary = Color(0xFF4F6B6C);
  static const textTertiary = Color(0xFF8CA0A1);

  static const green = Color(0xFF16A34A);
  static const greenSoft = Color(0xFFDCFCE7);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEE2E2);
  static const warning = Color(0xFFD97706);
  static const white = Color(0xFFFFFFFF);
}

/// FinLab typography scale using Inter.
abstract final class FinLabText {
  static TextStyle regular(double size) =>
      GoogleFonts.inter(fontSize: size, fontWeight: FontWeight.w400);

  static TextStyle medium(double size) =>
      GoogleFonts.inter(fontSize: size, fontWeight: FontWeight.w500);

  static TextStyle semiBold(double size) =>
      GoogleFonts.inter(fontSize: size, fontWeight: FontWeight.w600);

  static TextStyle bold(double size) =>
      GoogleFonts.inter(fontSize: size, fontWeight: FontWeight.w700);

  static final regular11 = regular(11);
  static final regular12 = regular(12);
  static final regular13 = regular(13);
  static final regular14 = regular(14);

  static final medium12 = medium(12);
  static final medium13 = medium(13);
  static final medium14 = medium(14);

  static final semiBold11 = semiBold(11);
  static final semiBold12 = semiBold(12);
  static final semiBold13 = semiBold(13);
  static final semiBold14 = semiBold(14);

  static final bold14 = bold(14);
  static final bold15 = bold(15);
  static final bold20 = bold(20);
  static final bold24 = bold(24);
}
