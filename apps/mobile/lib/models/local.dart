import 'dart:convert';
import 'package:flutter/services.dart';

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

  factory Local.fromJson(Map<String, dynamic> json) {
    return Local(
      ruc: json['RUC'] ?? '',
      codigoLocal: json['CODIGO LOCAL'] ?? '',
      nombreLocal: json['LOCALES'] ?? '',
      responsable: json['RESPONSABLE'] ?? '',
      provincia: json['PROVINCIA'] ?? '',
      departamento: json['DEPARTAMENTO'] ?? '',
      distrito: json['DISTRITO'] ?? '',
      formato: json['FORMATO'] ?? '',
      fechaVencimientoItse: json['FECHA DE VENCIMIENTO ITSE'] ?? '',
    );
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

  static Future<List<Local>> cargarDesdeAssets() async {
    final String data = await rootBundle.loadString('assets/data/locales.json');
    final List<dynamic> lista = jsonDecode(data);
    return lista.map((e) => Local.fromJson(e)).toList();
  }
}
