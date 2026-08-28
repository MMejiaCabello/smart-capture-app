/// Servicio centralizado de sesión: login, validación de
/// `/mobile/config` y confirmación del local asignado por ITSE.
///
/// Ningún widget debe llamar directamente a `/auth/login` o
/// `/mobile/config`; todo pasa por [AuthService] para mantener en un único
/// lugar el manejo de 401/403/404/422/5xx y el guardado en
/// SharedPreferences.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/local.dart';
import '../models/mobile_config.dart';
import '../utils/constants.dart';

/// Error de autenticación (credenciales, validación, red, HTTP inesperado).
class AuthException implements Exception {
  final String message;
  final int? statusCode;

  const AuthException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

enum ConfigStatus { unchanged, changed, sessionExpired, noLocalAssigned, error }

/// Resultado de validar `/mobile/config` en un arranque posterior al login.
class ConfigCheckResult {
  final ConfigStatus status;
  final MobileConfig? config;
  final String? message;

  const ConfigCheckResult({required this.status, this.config, this.message});
}

class AuthService {
  final http.Client _client;

  AuthService({http.Client? client}) : _client = client ?? http.Client();

  static const _kToken = 'auth_token';
  static const _kUserEmail = 'auth_user_email';
  static const _kUserId = 'auth_user_id';
  static const _kUserRole = 'auth_user_role';
  static const _kLocal = 'local_configurado';
  static const _kLocalSignature = 'local_configurado_signature';

  Uri _uri(String endpoint) {
    final base = FpsActasConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final normalized = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    return Uri.parse('$base$normalized');
  }

  /// `POST /auth/login`. Devuelve el `access_token` ya validado.
  ///
  /// No persiste nada: quien llama decide cuándo guardar el token (ver
  /// [loginAndFetchConfig]).
  Future<String> login(
      {required String email, required String password}) async {
    http.Response response;
    try {
      response = await _client
          .post(
            _uri(FpsActasConfig.loginEndpoint),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 20));
    } on SocketException {
      throw const AuthException(
        'Sin conexión. Verifica tu red y la URL configurada.',
      );
    } on TimeoutException {
      throw const AuthException(
        'El servidor tardó demasiado en responder. Inténtalo de nuevo.',
      );
    }

    if (response.statusCode == 401) {
      throw const AuthException(
        'Correo o contraseña incorrectos.',
        statusCode: 401,
      );
    }
    if (response.statusCode == 422) {
      throw const AuthException(
        'Datos de acceso inválidos.',
        statusCode: 422,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException(
        'No se pudo iniciar sesión (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      body = decoded;
    } catch (_) {
      throw const AuthException(
          'El servidor no devolvió una respuesta válida.');
    }

    final token = body['access_token'];
    if (token is! String || token.isEmpty) {
      throw const AuthException(
        'La respuesta de inicio de sesión no incluyó un token.',
      );
    }
    return token;
  }

  /// `GET /mobile/config` con `Authorization: Bearer <token>`.
  Future<MobileConfig> fetchMobileConfig(String token) async {
    http.Response response;
    try {
      response = await _client.get(
        _uri(FpsActasConfig.mobileConfigEndpoint),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 20));
    } on SocketException {
      throw const AuthException(
        'Sin conexión al validar la configuración de ITSE.',
      );
    } on TimeoutException {
      throw const AuthException(
        'ITSE tardó demasiado en responder la configuración.',
      );
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const SessionExpiredException();
    }
    if (response.statusCode == 404) {
      throw const AuthException(
        'El servicio de configuración no está disponible (404).',
        statusCode: 404,
      );
    }
    if (response.statusCode == 422) {
      throw const AuthException(
        'ITSE rechazó la solicitud de configuración (422).',
        statusCode: 422,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException(
        'Error al obtener la configuración (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      body = decoded;
    } catch (_) {
      throw const MalformedConfigException(
        'ITSE no devolvió un JSON válido en /mobile/config.',
      );
    }

    return MobileConfig.fromJson(body);
  }

  /// Login + validación de `/mobile/config` en un solo paso, para la
  /// pantalla de login. Si cualquiera de los dos pasos falla, no deja una
  /// sesión a medias: limpia lo que se haya guardado.
  Future<MobileConfig> loginAndFetchConfig({
    required String email,
    required String password,
  }) async {
    final token = await login(email: email, password: password);
    await _saveToken(token);
    try {
      return await fetchMobileConfig(token);
    } catch (_) {
      await _clearSession();
      rethrow;
    }
  }

  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
  }

  /// Guarda como confirmada la configuración mostrada en la pantalla de
  /// confirmación de solo lectura. A partir de aquí `hasConfirmedLocal()` es
  /// `true` y `checkSession()` puede comparar contra esta huella.
  Future<void> confirmLocal(MobileConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLocal, jsonEncode(config.local.toJson()));
    await prefs.setString(_kLocalSignature, config.local.signature);
    if (config.userEmail != null) {
      await prefs.setString(_kUserEmail, config.userEmail!);
    }
    if (config.userId != null) {
      await prefs.setString(_kUserId, config.userId!);
    }
    if (config.userRole != null) {
      await prefs.setString(_kUserRole, config.userRole!);
    }
  }

  Future<bool> hasConfirmedLocal() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_kLocal) && prefs.containsKey(_kLocalSignature);
  }

  Future<Local?> currentLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_kLocal);
    if (json == null) return null;
    return Local.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  /// Token vigente de la sesión (o `null` si no hay sesión). Usado por
  /// [FpsActasService] para el header `Authorization: Bearer` al enviar el
  /// acta a `/smart-capture/upload`.
  Future<String?> currentToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kToken);
  }

  /// Identificador del usuario tal como lo devolvió `/mobile/config`, si lo
  /// entregó (ver [MobileConfig.userId]).
  Future<String?> currentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kUserId);
  }

  /// Se llama en cada arranque cuando ya existe una sesión guardada.
  ///
  /// - Si el local no cambió: [ConfigStatus.unchanged] (entra directo a
  ///   Home).
  /// - Si ITSE reasignó el local: [ConfigStatus.changed] (pide confirmar de
  ///   nuevo).
  /// - Si el token expiró/es inválido: [ConfigStatus.sessionExpired] (limpia
  ///   la sesión y vuelve al login).
  /// - Si ITSE indica que ya no hay local asignado:
  ///   [ConfigStatus.noLocalAssigned] (limpia la sesión y bloquea el acceso).
  /// - Cualquier otro error (red, formato, 5xx) es transitorio:
  ///   [ConfigStatus.error]. No borra la sesión ni bloquea la experiencia
  ///   rápida; quien llama decide si reintenta o entra con los datos ya
  ///   confirmados localmente.
  Future<ConfigCheckResult> checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kToken);
    if (token == null || token.isEmpty) {
      return const ConfigCheckResult(status: ConfigStatus.sessionExpired);
    }

    try {
      final config = await fetchMobileConfig(token);
      final storedSignature = prefs.getString(_kLocalSignature);
      if (storedSignature != null &&
          storedSignature == config.local.signature) {
        return ConfigCheckResult(
            status: ConfigStatus.unchanged, config: config);
      }
      return ConfigCheckResult(status: ConfigStatus.changed, config: config);
    } on SessionExpiredException catch (e) {
      await _clearSession();
      return ConfigCheckResult(
        status: ConfigStatus.sessionExpired,
        message: e.message,
      );
    } on NoLocalAssignedException catch (e) {
      await _clearSession();
      return ConfigCheckResult(
        status: ConfigStatus.noLocalAssigned,
        message: e.message,
      );
    } catch (e) {
      return ConfigCheckResult(status: ConfigStatus.error, message: '$e');
    }
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_kToken),
      prefs.remove(_kUserEmail),
      prefs.remove(_kUserId),
      prefs.remove(_kUserRole),
      prefs.remove(_kLocal),
      prefs.remove(_kLocalSignature),
    ]);
  }

  /// Elimina token, usuario, configuración y confirmación por completo.
  Future<void> logout() => _clearSession();

  void dispose() => _client.close();
}
