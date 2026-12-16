import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.dark;

  void toggle() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }

  void setMode(ThemeMode mode) {
    state = mode;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class TimeFormatNotifier extends Notifier<bool> {
  @override
  bool build() => true; // true = 24h, false = 12h

  void set24Hour(bool val) => state = val;
}

final use24HourFormatProvider = NotifierProvider<TimeFormatNotifier, bool>(
  TimeFormatNotifier.new,
);
