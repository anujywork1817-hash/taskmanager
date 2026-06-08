import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const String baseUrl = 'https://taskmanager-3bhv.onrender.com/api';


class AppColors {
  // ── Dark Theme (Purple/Deep Navy) ──────────────────────────────────
  static const darkBg            = Color(0xFF090912);
  static const darkSurface       = Color(0xFF10101F);
  static const darkCard          = Color(0xFF161629);
  static const darkCardElevated  = Color(0xFF1D1D35);
  static const darkCardBorder    = Color(0xFF252545);

  // ── Light Theme (Clean Premium White - aks2.png style) ───────────────
  static const lightBg           = Color(0xFFF1F4F9); // Very light blue-gray background
  static const lightSurface      = Color(0xFFFFFFFF);
  static const lightCard         = Color(0xFFFFFFFF);
  static const lightCardElevated = Color(0xFFF8FAFC);
  static const lightCardBorder   = Color(0xFFE2E8F0);

  // ── Common Semantic ─────────────────────────────────────────────
  static const primary       = Color(0xFF6366F1);   // Indigo-500
  static const primaryLight  = Color(0xFF818CF8);   // Indigo-400
  static const primaryDark   = Color(0xFF4F46E5);   // Indigo-600
  static const secondary     = Color(0xFF10B981);   // Emerald-500
  static const accent        = Color(0xFFF43F5E);   // Rose-500

  static const gold          = Color(0xFFF59E0B);
  static const silver        = Color(0xFF94A3B8);
  static const bronze        = Color(0xFFD97706);

  static const success       = Color(0xFF10B981);
  static const warning       = Color(0xFFF59E0B);
  static const error         = Color(0xFFEF4444);
  static const info          = Color(0xFF0EA5E9);

  // ── Priority ─────────────────────────────────────────────────────────────
  static const priorityUrgent = Color(0xFFEF4444);
  static const priorityHigh   = Color(0xFFF97316);
  static const priorityMedium = Color(0xFFF59E0B);
  static const priorityLow    = Color(0xFF10B981);

  // ── Status Colors ────────────────────────────────────────────────────────
  static const statusPending    = Color(0xFF64748B);
  static const statusInProgress = Color(0xFF0EA5E9);
  static const statusCompleted  = Color(0xFF10B981);
  static const statusOverdue    = Color(0xFFEF4444);

  // ── Dynamic Color Accessors ───────────────────────────────────────
  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static Color getBg(BuildContext context) => isDark(context) ? darkBg : lightBg;
  static Color getCard(BuildContext context) => isDark(context) ? darkCard : lightCard;
  static Color getBorder(BuildContext context) => isDark(context) ? darkCardBorder : lightCardBorder;
  
  static Color getTextPrimary(BuildContext context) => 
      isDark(context) ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  
  static Color getTextSecondary(BuildContext context) => 
      isDark(context) ? const Color(0xFF94A3B8) : const Color(0xFF475569);
  
  static Color getTextMuted(BuildContext context) => 
      isDark(context) ? const Color(0xFF475569) : const Color(0xFF94A3B8);

  // Legacy static access (STILL NEEDED for some build steps but should be avoided in screens)
  static const bg            = darkBg;
  static const surface       = darkSurface;
  static const card          = darkCard;
  static const cardElevated  = darkCardElevated;
  static const cardBorder    = darkCardBorder;
  static const textPrimary   = Color(0xFFF8FAFC);
  static const textSecondary = Color(0xFF94A3B8);
  static const textMuted     = Color(0xFF475569);
}

ThemeData buildDarkTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return _buildBaseTheme(base, true);
}

ThemeData buildLightTheme() {
  final base = ThemeData.light(useMaterial3: true);
  return _buildBaseTheme(base, false);
}

ThemeData _buildBaseTheme(ThemeData base, bool isDark) {
  final bg = isDark ? AppColors.darkBg : AppColors.lightBg;
  final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
  final card = isDark ? AppColors.darkCard : AppColors.lightCard;
  final border = isDark ? AppColors.darkCardBorder : AppColors.lightCardBorder;
  final text = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  final textSec = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

  return base.copyWith(
    scaffoldBackgroundColor: bg,
    colorScheme: isDark 
        ? ColorScheme.dark(primary: AppColors.primary, secondary: AppColors.secondary, surface: surface, error: AppColors.error)
        : ColorScheme.light(primary: AppColors.primary, secondary: AppColors.secondary, surface: surface, error: AppColors.error),
    cardColor: card,
    textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: text,
      displayColor: text,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      iconTheme: IconThemeData(color: textSec, size: 22),
      actionsIconTheme: IconThemeData(color: textSec, size: 22),
      titleTextStyle: TextStyle(
        color: text,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      shape: Border(bottom: BorderSide(color: border, width: 0.5)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
        shadowColor: Colors.transparent,
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 0.1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? AppColors.darkCard : const Color(0xFFFFFFFF),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      labelStyle: TextStyle(color: textSec, fontSize: 14),
      hintStyle: TextStyle(color: textSec, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    ),
    dividerColor: border,
  );
}

Color priorityColor(String priority) {
  switch (priority) {
    case 'urgent': return AppColors.priorityUrgent;
    case 'high':   return AppColors.priorityHigh;
    case 'low':    return AppColors.priorityLow;
    default:       return AppColors.priorityMedium;
  }
}

Color statusColor(String status) {
  switch (status) {
    case 'completed':   return AppColors.statusCompleted;
    case 'in_progress': return AppColors.statusInProgress;
    case 'overdue':     return AppColors.statusOverdue;
    default:            return AppColors.statusPending;
  }
}

IconData statusIcon(String status) {
  switch (status) {
    case 'completed':   return Icons.check_circle_rounded;
    case 'in_progress': return Icons.play_circle_rounded;
    case 'overdue':     return Icons.error_rounded;
    default:            return Icons.radio_button_unchecked_rounded;
  }
}

String formatPriority(String p) => p[0].toUpperCase() + p.substring(1);

String formatStatus(String s) =>
    s.replaceAll('_', ' ').split(' ')
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
