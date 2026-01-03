import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:device_info_plus/device_info_plus.dart';

class ApiConfig {
  static Future<String> getBaseUrl() async {
    // 1. If running on web
    if (kIsWeb) {
      return dotenv.env['BASE_URL_LAPTOP']!;
    }

    // 2. Check platform (Android, Windows, Linux, iOS)
    final deviceInfo = DeviceInfoPlugin();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidInfo = await deviceInfo.androidInfo;

      // If it's an emulator → use LAPTOP URL
      if (androidInfo.isPhysicalDevice == false) {
        return dotenv.env['BASE_URL_LAPTOP']!;
      }

      // Real phone → use PHONE URL (hotspot / LAN)
      return dotenv.env['BASE_URL_PHONE']!;
    }

    // 3. Desktop (Windows / Mac / Linux) → Laptop server
    return dotenv.env['BASE_URL_LAPTOP']!;
  }
}
