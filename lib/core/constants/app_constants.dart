class AppConstants {
  AppConstants._();

  static const String appName = 'MY LIFE OS';
  static const String appVersion = '1.0.0';
  static const int databaseSchemaVersion = 1;

  // Sleep Health Thresholds (minutes)
  static const int recommendedMinOvernightSleepMinutes = 420; // 7.0 hrs
  static const int warningSleepThresholdMinutes = 390; // 6.5 hrs
  static const int criticalSleepThresholdMinutes = 330; // 5.5 hrs

  // Deterministic Template UUIDs
  static const String templateNormalId = '00000000-0000-4000-8000-000000000001';
  static const String templateCollegeId = '00000000-0000-4000-8000-000000000002';
  static const String templateHolidayId = '00000000-0000-4000-8000-000000000003';
  static const String templateVillageId = '00000000-0000-4000-8000-000000000004';
  static const String templateExamId = '00000000-0000-4000-8000-000000000005';
  static const String templateCustomId = '00000000-0000-4000-8000-000000000006';

  static const List<String> scheduleCategories = [
    'routine',
    'trading',
    'revision',
    'fitness',
    'rest',
    'study',
    'exam',
    'college',
    'leisure',
    'journal',
    'sleep',
  ];

  static const List<String> defaultTradingInstruments = [
    'XAUUSD',
    'EURUSD',
    'GBPUSD',
    'NAS100',
    'US30',
    'BTCUSD',
    'NIFTY50',
  ];

  static const List<String> defaultTradingSessions = [
    'London',
    'New York',
    'London-NY Overlap',
    'Asia',
  ];

  static const List<String> defaultSmcChecklistSteps = [
    'Higher timeframe analysis (Monthly / Weekly / Daily bias)',
    'Liquidity identification (BSL / SSL / Equal Highs-Lows)',
    'POI identification (Order Block / FVG / Breaker)',
    'Premium / Discount array alignment',
    'Displacement confirmation',
    'MSS / BOS structural shift on execution timeframe',
    'Entry confirmation & session timing',
    'Risk management verified (position size & SL buffer)',
    'Trade decision (Execute Setup or Valid No-Trade)',
  ];
}
