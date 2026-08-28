/// Identificador estable del dispositivo para `device_id` en
/// `POST /smart-capture/upload`.
///
/// Deliberadamente NO usa un identificador de hardware (IMEI, Android ID,
/// etc.): eso exigiría un plugin nativo nuevo (`device_info_plus` u
/// similar) con permisos adicionales, fuera del alcance de este cambio y
/// con implicancias de privacidad. En su lugar, genera un UUID v4 aleatorio
/// la primera vez y lo persiste en SharedPreferences: es "estable" (el
/// mismo valor en cada envío desde este teléfono) y "seguro" (no identifica
/// hardware real ni requiere permisos).
library;

import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

class DeviceIdProvider {
  DeviceIdProvider._();

  static const _prefsKey = 'device_id';

  static Future<String> getOrCreate() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_prefsKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final generated = _generateUuidV4();
    await prefs.setString(_prefsKey, generated);
    return generated;
  }

  static String _generateUuidV4() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0F) | 0x40; // versión 4
    bytes[8] = (bytes[8] & 0x3F) | 0x80; // variante RFC 4122
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
