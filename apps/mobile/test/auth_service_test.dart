import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_capture/models/mobile_config.dart';
import 'package:smart_capture/services/auth_service.dart';

/// Fixture explícito del JSON que este proyecto asume para `/mobile/config`
/// (el OpenAPI DEV de ITSE no declara el esquema de respuesta; ver el
/// comentario en lib/models/mobile_config.dart). El local asignado viaja
/// bajo `assigned_local` en snake_case; `user` trae los identificadores del
/// operador.
Map<String, dynamic> _configJson({
  String codigoLocal = 'BOT-245',
  String nombreLocal = 'Inkafarma Miraflores',
}) =>
    {
      'user': {
        'id': 'usr-001',
        'email': 'operador@farmaciasperuanas.pe',
        'role': 'local_user',
      },
      'assigned_local': {
        'ruc': '20100047218',
        'codigo_local': codigoLocal,
        'local_nombre': nombreLocal,
        'responsable': 'Juan Perez',
        'provincia': 'Lima',
        'departamento': 'Lima',
        'distrito': 'Miraflores',
        'formato': 'Botica',
        'fecha_vencimiento_itse': '2026-12-31',
      },
    };

const _sinLocalJson = {
  'user': {
    'id': 'usr-002',
    'email': 'operador2@farmaciasperuanas.pe',
    'role': 'local_user',
  },
  'assigned_local': null,
};

const _malformadoJson = {'status': 'ok'};

http.Response _loginResponse({String token = 'token-abc'}) => http.Response(
      jsonEncode({
        'access_token': token,
        'user': {
          'email': 'operador@farmaciasperuanas.pe',
          'role': 'local_user'
        },
      }),
      200,
      headers: {'content-type': 'application/json'},
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('login correcto seguido de /mobile/config correcto', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/auth/login')) {
        return _loginResponse();
      }
      if (request.url.path.endsWith('/mobile/config')) {
        return http.Response(
          jsonEncode(_configJson()),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('Not found', 404);
    });
    final service = AuthService(client: client);

    final config = await service.loginAndFetchConfig(
      email: 'operador@farmaciasperuanas.pe',
      password: 'secreta',
    );

    expect(config.local.codigoLocal, 'BOT-245');
    expect(config.local.nombreLocal, 'Inkafarma Miraflores');
    expect(config.userEmail, 'operador@farmaciasperuanas.pe');
    expect(requests, hasLength(2));

    // El token del login se reenvía como Bearer en /mobile/config.
    final configRequest = requests.last;
    expect(configRequest.headers['Authorization'], 'Bearer token-abc');
  });

  test('local sin asignación bloquea el acceso y limpia la sesión', () async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/auth/login')) return _loginResponse();
      if (request.url.path.endsWith('/mobile/config')) {
        return http.Response(
          jsonEncode(_sinLocalJson),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('Not found', 404);
    });
    final service = AuthService(client: client);

    await expectLater(
      service.loginAndFetchConfig(email: 'a@b.pe', password: 'x'),
      throwsA(isA<NoLocalAssignedException>()),
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('auth_token'), isFalse);
  });

  test('token vencido en /mobile/config exige volver a iniciar sesión',
      () async {
    final client = MockClient((request) async {
      return http.Response('{"detail": "expired"}', 401);
    });
    final service = AuthService(client: client);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', 'token-viejo');
    await prefs.setString('local_configurado_signature', 'firma-anterior');

    final result = await service.checkSession();

    expect(result.status, ConfigStatus.sessionExpired);
    expect(prefs.containsKey('auth_token'), isFalse);
  });

  test('respuesta mal formada de /mobile/config falla con mensaje útil',
      () async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/auth/login')) return _loginResponse();
      return http.Response(
        jsonEncode(_malformadoJson),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final service = AuthService(client: client);

    await expectLater(
      service.loginAndFetchConfig(email: 'a@b.pe', password: 'x'),
      throwsA(
        isA<MalformedConfigException>().having(
          (e) => e.message,
          'message',
          contains('codigo_local'),
        ),
      ),
    );
  });

  test('primera confirmación guarda el local como confirmado', () async {
    final service =
        AuthService(client: MockClient((_) async => http.Response('', 500)));
    final config = MobileConfig.fromJson(_configJson());

    expect(await service.hasConfirmedLocal(), isFalse);

    await service.confirmLocal(config);

    expect(await service.hasConfirmedLocal(), isTrue);
    final local = await service.currentLocal();
    expect(local?.codigoLocal, 'BOT-245');
  });

  test('misma asignación reutiliza la confirmación existente', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode(_configJson()),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final service = AuthService(client: client);
    await service.confirmLocal(MobileConfig.fromJson(_configJson()));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', 'token-vigente');

    final result = await service.checkSession();

    expect(result.status, ConfigStatus.unchanged);
  });

  test('asignación cambiada solicita confirmación otra vez', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode(
            _configJson(codigoLocal: 'BOT-999', nombreLocal: 'Otro Local')),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final service = AuthService(client: client);
    await service.confirmLocal(MobileConfig.fromJson(_configJson()));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', 'token-vigente');

    final result = await service.checkSession();

    expect(result.status, ConfigStatus.changed);
    expect(result.config?.local.codigoLocal, 'BOT-999');
  });

  test('logout limpia token, usuario, configuración y confirmación', () async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/auth/login')) return _loginResponse();
      return http.Response(
        jsonEncode(_configJson()),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final service = AuthService(client: client);
    final config = await service.loginAndFetchConfig(
      email: 'a@b.pe',
      password: 'x',
    );
    await service.confirmLocal(config);

    final prefsAntes = await SharedPreferences.getInstance();
    expect(prefsAntes.containsKey('auth_token'), isTrue);
    expect(prefsAntes.containsKey('local_configurado'), isTrue);

    await service.logout();

    final prefsDespues = await SharedPreferences.getInstance();
    expect(prefsDespues.containsKey('auth_token'), isFalse);
    expect(prefsDespues.containsKey('auth_user_email'), isFalse);
    expect(prefsDespues.containsKey('local_configurado'), isFalse);
    expect(prefsDespues.containsKey('local_configurado_signature'), isFalse);
  });
}
