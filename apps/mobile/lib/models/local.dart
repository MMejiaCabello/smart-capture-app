import 'dart:convert';
import 'package:flutter/services.dart';

/// Local (tienda) donde el operador realiza la captura del acta ITSE.
///
/// El origen autoritativo de estos datos es `GET /mobile/config` (ver
/// [../services/auth_service.dart]). `assets/data/locales.json` solamente
/// sigue existiendo para pantallas de demostración que no forman parte del
/// flujo de login.
class Local {
  final String ruc;
  final String codigoLocal;
  final String nombreLocal;
  final String responsable;
  final String provincia;
  final String departamento;
  final String distrito;
  final String formato;
  final String fechaVencimientoItse;

  const Local({
    required this.ruc,
    required this.codigoLocal,
    required this.nombreLocal,
    required this.responsable,
    required this.provincia,
    required this.departamento,
    required this.distrito,
    required this.formato,
    required this.fechaVencimientoItse,
  });

  /// Construye un [Local] a partir de JSON.
  ///
  /// Acepta tanto las claves en mayúsculas heredadas de
  /// `assets/data/locales.json` (por ejemplo `CODIGO LOCAL`) como las claves
  /// snake_case que documenta el flujo de `/mobile/config`
  /// (`codigo_local`). Nunca lanza: si un campo no aparece con ninguno de sus
  /// alias, queda como cadena vacía. La validación de campos obligatorios
  /// (`codigo_local`, `local_nombre`) la hace la capa que conoce el contexto
  /// (login vs. asset de demostración), no este modelo.
  factory Local.fromJson(Map<String, dynamic> json) {
    return Local(
      ruc: _pick(json, const ['RUC', 'ruc']),
      codigoLocal: _pick(json, const [
        'CODIGO LOCAL',
        'codigo_local',
        'codigoLocal',
      ]),
      nombreLocal: _pick(json, const [
        'LOCALES',
        'local_nombre',
        'nombre_local',
        'localNombre',
      ]),
      responsable: _pick(json, const ['RESPONSABLE', 'responsable']),
      provincia: _pick(json, const ['PROVINCIA', 'provincia']),
      departamento: _pick(json, const ['DEPARTAMENTO', 'departamento']),
      distrito: _pick(json, const ['DISTRITO', 'distrito']),
      formato: _pick(json, const ['FORMATO', 'formato']),
      fechaVencimientoItse: _pick(json, const [
        'FECHA DE VENCIMIENTO ITSE',
        'fecha_vencimiento_itse',
        'fechaVencimientoItse',
      ]),
    );
  }

  static String _pick(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;
      if (value is String) {
        if (value.trim().isNotEmpty) return value;
        continue;
      }
      return value.toString();
    }
    return '';
  }

  Map<String, dynamic> toJson() => {
        'RUC': ruc,
        'CODIGO LOCAL': codigoLocal,
        'LOCALES': nombreLocal,
        'RESPONSABLE': responsable,
        'PROVINCIA': provincia,
        'DEPARTAMENTO': departamento,
        'DISTRITO': distrito,
        'FORMATO': formato,
        'FECHA DE VENCIMIENTO ITSE': fechaVencimientoItse,
      };

  String get displayName => '$codigoLocal — $nombreLocal ($distrito)';

  /// Huella estable de la asignación, usada para detectar si ITSE cambió el
  /// local asignado al operador entre un arranque y otro de la app.
  String get signature => [
        ruc,
        codigoLocal,
        nombreLocal,
        responsable,
        provincia,
        departamento,
        distrito,
        formato,
        fechaVencimientoItse,
      ].join('|');

  static Future<List<Local>> cargarDesdeAssets() async {
    final String data = await rootBundle.loadString(
      'assets/data/locales.json',
    );
    final List<dynamic> lista = jsonDecode(data);
    return lista.map((e) => Local.fromJson(e)).toList();
  }
}
