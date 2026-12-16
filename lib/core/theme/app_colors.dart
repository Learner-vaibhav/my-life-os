import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primaryLight = Color(0xFF1E3A5F);
  static const Color primaryDark = Color(0xFF60A5FA);

  static const Color secondaryLight = Color(0xFF0F766E);
  static const Color secondaryDark = Color(0xFF2DD4BF);

  static const Color bgLight = Color(0xFFF6F7F9);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFD8DEE6);

  static const Color bgDark = Color(0xFF0D1117);
  static const Color surfaceDark = Color(0xFF161B22);
  static const Color borderDark = Color(0xFF30363D);

  static const Color tradingProfit = Color(0xFF16A34A);
  static const Color tradingLoss = Color(0xFFDC2626);
  static const Color tradingNeutral = Color(0xFF64748B);
  static const Color civilStudy = Color(0xFF2563EB);
  static const Color govExam = Color(0xFF7C3AED);
  static const Color collegeWork = Color(0xFFD97706);
  static const Color fitnessWellness = Color(0xFF059669);
  static const Color leisureBalance = Color(0xFF0891B2);

  static const Color warningBgLight = Color(0xFFFEF3C7);
  static const Color warningBorderLight = Color(0xFFF59E0B);
  static const Color warningTextLight = Color(0xFF92400E);

  static const Color warningBgDark = Color(0xFF2D210B);
  static const Color warningBorderDark = Color(0xFFD97706);
  static const Color warningTextDark = Color(0xFFFCD34D);

  static Color categoryColor(String category) {
    switch (category) {
      case 'trading':
        return tradingProfit;
      case 'study':
      case 'revision':
        return civilStudy;
      case 'exam':
        return govExam;
      case 'college':
        return collegeWork;
      case 'fitness':
        return fitnessWellness;
      case 'leisure':
      case 'rest':
        return leisureBalance;
      default:
        return tradingNeutral;
    }
  }
}
