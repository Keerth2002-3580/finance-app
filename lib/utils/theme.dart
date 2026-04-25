import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class AppTheme {
  // 🌿 Organic Earthy Palette (Matching Login/Register)
  static const primaryColor    = Color(0xFF458F49); // Moss/Forest Green
  static const secondaryColor  = Color(0xFF386641); // Deep Hunter Green
  static const accentColor     = Color(0xFF5CB85C); // Vivid Leaf
  
  static const errorColor       = Color(0xFFE53935);
  static const successColor     = Color(0xFF458F49);
  static const infoColor        = Color(0xFF1976D2);
  static const warningColor     = Color(0xFFFFA000);

  // Surface Colors for NF Plantation Aesthetic
  static const lightBg         = Color(0xFFFFFFFF);
  static const surfaceLight    = Color(0xFFF3F5F3); // Warm Gray/Green
  static const borderColor     = Color(0xFFE5E7EB);
  static const textPrimary     = Color(0xFF1F2937); // Rich Charcoal
  static const textSecondary   = Color(0xFF6B7280); 
  static const scaffoldBg      = Color(0xFFF9FDF9); // NF Plantation Theme BG

  // Legacy compatibility
  static const textPrimaryLight   = textPrimary;
  static const textSecondaryLight = textSecondary;
  static const cardColorDark      = Color(0xFF1F2937); 

  // --- Currency Helper ---
  static String formatCurrency(dynamic amount) {
    double value = 0.0;
    if (amount != null) {
      if (amount is int) value = amount.toDouble();
      else if (amount is double) value = amount;
      else if (amount is String) value = double.tryParse(amount) ?? 0.0;
      else if (amount is num) value = amount.toDouble();
    }
    
    final format = NumberFormat.currency(
      locale: 'en_LK', 
      symbol: 'Rs.', 
      decimalDigits: 2
    );
    return format.format(value).replaceAll('Rs.', 'Rs. ');
  }

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: scaffoldBg,
    primaryColor: primaryColor,
    
    colorScheme: ColorScheme.light(
      primary: primaryColor,
      secondary: secondaryColor,
      surface: Colors.white,
      onSurface: textPrimary,
      error: errorColor,
    ),

    // Unified Design: Refined Shadows
    shadowColor: Colors.black.withOpacity(0.04),
    
    textTheme: GoogleFonts.outfitTextTheme().copyWith(
      displayLarge: GoogleFonts.outfit(color: textPrimary, fontWeight: FontWeight.w800),
      displayMedium: GoogleFonts.outfit(color: textPrimary, fontWeight: FontWeight.w700),
      titleLarge: GoogleFonts.outfit(color: textPrimary, fontWeight: FontWeight.bold),
      bodyLarge: GoogleFonts.outfit(color: textPrimary, fontSize: 16),
      bodyMedium: GoogleFonts.outfit(color: textSecondary, fontSize: 14),
    ),

    appBarTheme: AppBarTheme(
      backgroundColor: scaffoldBg,
      elevation: 0,
      centerTitle: false,
      scrolledUnderElevation: 0,
      iconTheme: const IconThemeData(color: textPrimary, size: 22),
      titleTextStyle: GoogleFonts.outfit(color: textPrimary, fontSize: 22, fontWeight: FontWeight.w700),
    ),

    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFFF3F4F6), width: 1),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 2,
        shadowColor: primaryColor.withOpacity(0.3),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 16, letterSpacing: 0.5),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
      ),
      contentPadding: const EdgeInsets.all(20),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF0F172A),
    primaryColor: primaryColor,
    colorScheme: const ColorScheme.dark(
      primary: primaryColor,
      secondary: accentColor,
      surface: Color(0xFF1E293B),
      onSurface: Colors.white,
      error: errorColor,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: const Color(0xFF1E293B),
      elevation: 0,
      iconTheme: const IconThemeData(color: Colors.white),
      titleTextStyle: GoogleFonts.outfit(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: const Color(0xFF1E293B),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFF334155), width: 1),
      ),
    ),
  );

  // --- Localization Helper ---
  static final Map<String, Map<String, String>> translations = {
    'en': {
      'settings': 'Settings',
      'dark_mode': 'Dark Mode',
      'notifications': 'Notifications',
      'language': 'Language',
      'push_notif': 'Push Notifications',
      'privacy_policy': 'Privacy Policy',
      'terms_of_service': 'Terms of Service',
      'save': 'Save',
      'back': 'Back',
    },
    'ta': {
      'settings': 'அமைப்புகள்',
      'dark_mode': 'இருண்ட பயன்முறை',
      'notifications': 'அறிவிப்புகள்',
      'language': 'மொழி',
      'push_notif': 'புஷ் அறிவிப்புகள்',
      'privacy_policy': 'தனியுரிமைக் கொள்கை',
      'terms_of_service': 'சேவை விதிமுறைகள்',
      'save': 'சேமி',
      'back': 'பின்னால்',
    },
    'si': {
      'settings': 'සැකසුම්',
      'dark_mode': 'අඳුරු ප්‍රකාරය',
      'notifications': 'දැනුම්දීම්',
      'language': 'භාෂාව',
      'push_notif': 'තල්ලු දැනුම්දීම්',
      'privacy_policy': 'රහස්‍යතා ප්‍රතිපත්තිය',
      'terms_of_service': 'සේවා කොන්දේසි',
      'save': 'සුරකින්න',
      'back': 'ආපසු',
    },
  };

  static String t(String code, String key) => translations[code]?[key] ?? key;
}
