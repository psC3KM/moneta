
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppIconService {
  AppIconService._();

  static const String defaultIconId = '07';

  static const String _selectedIconKey = 'selected_app_icon';

  static const MethodChannel _channel = MethodChannel(
    'com.personal.moneta/app_icon',
  );

  static const List<String> iconIds = [
    '01',
    '02',
    '03',
    '04',
    '05',
    '06',
    '07',
    '08',
  ];

  static Future<String> loadSelectedIcon() async {
    final preferences = await SharedPreferences.getInstance();

    final savedIconId = preferences.getString(_selectedIconKey);

    final selectedIconId = iconIds.contains(savedIconId)
        ? savedIconId!
        : defaultIconId;

    if (Platform.isAndroid) {
      await _applyNativeIcon(selectedIconId);
    }

    return selectedIconId;
  }

  static Future<void> changeAppIcon(String iconId) async {
    if (!iconIds.contains(iconId)) {
      throw ArgumentError.value(iconId, 'iconId', 'Unknown icon');
    }

    if (Platform.isAndroid) {
      await _applyNativeIcon(iconId);
    }

    final preferences = await SharedPreferences.getInstance();

    await preferences.setString(_selectedIconKey, iconId);
  }

  static Future<void> _applyNativeIcon(String iconId) async {
    await _channel.invokeMethod<void>(
      'setAppIcon',
      {'iconId': iconId},
    );
  }
}
