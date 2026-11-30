import 'package:flutter/material.dart';

class AppSettings {
  static final ValueNotifier<ThemeMode> themeMode =
  ValueNotifier<ThemeMode>(ThemeMode.light);

  static final ValueNotifier<String> garmentsName =
  ValueNotifier<String>('AL-Selim Garments');

  static final ValueNotifier<String> quantityUnit =
  ValueNotifier<String>('Dozen'); // 'Dozen' or 'Pieces'

  static final ValueNotifier<String> batchPrefix =
  ValueNotifier<String>('B-');

  static final ValueNotifier<String> currencySymbol =
  ValueNotifier<String>('৳');

  static final ValueNotifier<bool> autoArchiveCompleted =
  ValueNotifier<bool>(false);

  static final ValueNotifier<bool> overdueAlerts =
  ValueNotifier<bool>(true);

  /// Helper to format quantities according to the selected unit
  static String formatQuantity(num dozenValue) {
    if (quantityUnit.value == 'Pieces') {
      final pieces = (dozenValue * 12).round();
      return '$pieces Pcs';
    }
    final formatted = dozenValue % 1 == 0
        ? dozenValue.toInt().toString()
        : dozenValue.toStringAsFixed(1);
    return '$formatted Dozen';
  }
}