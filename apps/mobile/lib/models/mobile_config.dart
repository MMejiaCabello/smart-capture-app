/// Modelo de la respuesta de `GET /mobile/config`.
///
/// El OpenAPI DEV de ITSE (`/openapi.json`) documenta este endpoint sin
/// esquema de respuesta (`200: {}`), así que el contrato exacto no está
/// declarado formalmente. Este archivo asume, a partir del código cliente
/// existente en el proyecto (ver `login_screen.dart` antes de este cambio,
/// que ya esperaba `access_token` y un objeto `user` con `role` /
/// `assigned_local` en `/auth/login`), que `/mobile/config` sigue el mismo
/// estilo: un objeto `user` y el local asignado bajo una de las claves
/// `assigned_local`, `local`, `store` o `tienda`. Ver el fixture explícito en
/// `test/auth_service_test.dart` para el JSON exacto que este parser espera.
///
/// Si ITSE confirma un contrato distinto, ajustar únicamente `fromJson` en
/// este archivo; el resto de la app consume el tipo [MobileConfig].
library;

import 'local.dart';

/// Claves donde puede venir el objeto del local asignado dentro de la
/// respuesta de `/mobile/config`.
const _localContainerKeys = ['assigned_local', 'local', 'store', 'tienda'];

/// Flags booleanos explícitos que ITSE podría usar para indicar que el
/// operador no tiene local asignado.
const _noLocalFlagKeys = ['has_assigned_local', 'has_local', 'local_asignado'];

class MobileConfig {
  final Local local;
  final String? userId;
  final String? userEmail;
  final String? userRole;

  const MobileConfig({
    required this.local,
    this.userId,
    this.userEmail,
    this.userRole,
  });

  factory MobileConfig.fromJson(Map<String, dynamic> json) {
    for (final key in _noLocalFlagKeys) {
      if (json.containsKey(key) && json[key] == false) {
        throw const NoLocalAssignedException();
      }
    }

    Object? container;
    var containerKeyFound = false;
    for (final key in _localContainerKeys) {
      if (json.containsKey(key)) {
        containerKeyFound = true;
        container = json[key];
        break;
      }
    }

    if (containerKeyFound &&
        (container == null || (container is Map && container.isEmpty))) {
      throw const NoLocalAssignedException();
    }

    final Map<String, dynamic> localJson = switch (container) {
      final Map<String, dynamic> m => m,
      final Map m => Map<String, dynamic>.from(m),
      _ => json,
    };

    final local = Local.fromJson(localJson);
    if (local.codigoLocal.isEmpty || local.nombreLocal.isEmpty) {
      throw const MalformedConfigException(
        'La respuesta de /mobile/config no tiene la estructura esperada '
        '(falta codigo_local o local_nombre).',
      );
    }

    final userJson = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : json;

    return MobileConfig(
      local: local,
      userId: _pickString(userJson, const ['id', 'user_id', 'sub']),
      userEmail: _pickString(userJson, const ['email', 'correo']),
      userRole: _pickString(userJson, const ['role', 'rol']),
    );
  }

  static String? _pickString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.isNotEmpty) return value;
    }
    return null;
  }
}

/// El token dejó de ser válido (401/403 al validar `/mobile/config`) o no
/// existe: hay que volver al login.
class SessionExpiredException implements Exception {
  final String message;

  const SessionExpiredException([
    this.message = 'Tu sesión expiró. Vuelve a iniciar sesión.',
  ]);

  @override
  String toString() => message;
}

/// ITSE respondió correctamente pero indicó que el operador no tiene un
/// local asignado.
class NoLocalAssignedException implements Exception {
  final String message;

  const NoLocalAssignedException([
    this.message =
        'Tu cuenta no tiene un local asignado. Contacta al administrador de ITSE.',
  ]);

  @override
  String toString() => message;
}

/// La respuesta de `/mobile/config` no siguió ninguna de las estructuras
/// esperadas (ver aliases en [Local.fromJson] y en [MobileConfig.fromJson]).
class MalformedConfigException implements Exception {
  final String message;

  const MalformedConfigException(this.message);

  @override
  String toString() => message;
}
