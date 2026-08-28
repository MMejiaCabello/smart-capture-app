import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:smart_capture/models/document.dart';
import 'package:smart_capture/models/local.dart';
import 'package:smart_capture/services/fps_actas_service.dart';

/// Falsea el directorio temporal de `path_provider` sin depender de
/// platform channels (no disponibles en pruebas Dart puras).
class _FakePathProviderPlatform extends PathProviderPlatform {
  @override
  Future<String?> getTemporaryPath() async => Directory.systemTemp.path;
}

const _testLocal = Local(
  ruc: '20100047218',
  codigoLocal: 'BOT-245',
  nombreLocal: 'Inkafarma Miraflores',
  responsable: 'Juan Perez',
  provincia: 'Lima',
  departamento: 'Lima',
  distrito: 'Miraflores',
  formato: 'Botica',
  fechaVencimientoItse: '2026-12-31',
);

Map<String, dynamic> _informeJson({
  String id = 'AUD-001',
  String resultadoFinal = 'CUMPLE',
}) =>
    {
      'id': id,
      'establecimiento': 'Inkafarma',
      'resultado_final': resultadoFinal,
      'fecha_auditoria': '2026-08-18T10:00:00Z',
      'extraction_confidence': 0.92,
      'low_confidence_fields': [],
      'source': 'smart_capture_mobile',
      'capture_id': 'mobile-doc-123',
    };

/// Parte de un `multipart/form-data` ya separada (headers + cuerpo crudo).
class _MultipartPart {
  final Map<String, String> headers;
  final List<int> bytes;

  _MultipartPart(this.headers, this.bytes);

  String? get name {
    final disposition = headers['content-disposition'];
    if (disposition == null) return null;
    return RegExp('name="([^"]*)"').firstMatch(disposition)?.group(1);
  }

  String get text => latin1.decode(bytes);
}

/// Parser mínimo de multipart/form-data, suficiente para inspeccionar lo
/// que genera `http.MultipartRequest` en las pruebas (no es un parser MIME
/// general). Usa latin1 para no perder bytes binarios (el PDF) al separar
/// por boundary.
List<_MultipartPart> _parseMultipart(http.Request request) {
  final contentType =
      request.headers['content-type'] ?? request.headers['Content-Type'] ?? '';
  final boundary = RegExp(r'boundary=(.+)$').firstMatch(contentType)!.group(1)!;
  final bodyStr = latin1.decode(request.bodyBytes);
  final rawParts = bodyStr.split('--$boundary');
  final parts = <_MultipartPart>[];
  for (final raw in rawParts) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '--') continue;
    final headerEnd = raw.indexOf('\r\n\r\n');
    if (headerEnd == -1) continue;
    final headerBlock = raw.substring(0, headerEnd);
    var bodyBlock = raw.substring(headerEnd + 4);
    if (bodyBlock.endsWith('\r\n')) {
      bodyBlock = bodyBlock.substring(0, bodyBlock.length - 2);
    }
    final headers = <String, String>{};
    for (final line in headerBlock.split('\r\n')) {
      final idx = line.indexOf(':');
      if (idx == -1) continue;
      headers[line.substring(0, idx).trim().toLowerCase()] =
          line.substring(idx + 1).trim();
    }
    parts.add(_MultipartPart(headers, latin1.encode(bodyBlock)));
  }
  return parts;
}

void main() {
  PathProviderPlatform.instance = _FakePathProviderPlatform();

  late Directory tempDirectory;
  late List<CapturedPage> pages;

  Document buildDocument(List<CapturedPage> pages) => Document(
        id: 'mobile-doc-123',
        storeId: 'BOT-245',
        storeName: 'Inkafarma Miraflores',
        municipality: 'Miraflores',
        notes: 'Prueba móvil',
        pages: pages,
        status: DocumentStatus.readyToSubmit,
        createdAt: DateTime.utc(2026, 8, 17, 10),
        updatedAt: DateTime.utc(2026, 8, 17, 10),
      );

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'acta_upload_test_',
    );
    pages = [];
    for (var number = 1; number <= 4; number++) {
      final file = File('${tempDirectory.path}/pagina_$number.jpg');
      final image = img.Image(width: 20, height: 30);
      img.fill(image, color: img.ColorRgb8(number * 10, 0, 0));
      await file.writeAsBytes(img.encodeJpg(image));
      pages.add(
        CapturedPage(
          id: 'page-$number',
          imagePath: file.path,
          capturedAt: DateTime.utc(2026, 8, 17, 10, number),
          qualityScore: 0.9,
          isApproved: true,
          pageNumber: number,
        ),
      );
    }
  });

  tearDown(() async {
    await tempDirectory.delete(recursive: true);
  });

  // Todas las dependencias inyectables (token/local/usuario/dispositivo)
  // se fijan explícitamente para que ninguna prueba caiga en los valores
  // por defecto de FpsActasService, que usan AuthService/SharedPreferences
  // (requieren un binding de Flutter que estos tests `test()` puros no
  // inicializan).
  FpsActasService buildService({
    required http.Client client,
    String token = 'token',
    Duration? uploadTimeout,
  }) {
    return FpsActasService(
      client: client,
      tokenProvider: () async => token,
      localProvider: () async => _testLocal,
      userIdProvider: () async => 'usr-test',
      deviceIdProvider: () async => 'device-test',
      uploadTimeout: uploadTimeout,
    );
  }

  test('rechaza menos de cuatro páginas', () async {
    final service = buildService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );

    final result = await service.submitDocument(
      buildDocument(pages.take(3).toList()),
    );

    expect(result.success, isFalse);
    expect(result.message, contains('exactamente 4'));
  });

  test('rechaza más de cuatro páginas', () async {
    final extra = pages[0].copyWith(id: 'extra', pageNumber: 1);
    final service = buildService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );

    final result = await service.submitDocument(
      buildDocument([...pages, extra]),
    );

    expect(result.success, isFalse);
  });

  test('rechaza numeración duplicada', () async {
    final duplicated = [
      pages[0],
      pages[1],
      pages[2],
      pages[2].copyWith(id: 'dup', pageNumber: 3),
    ];
    final service = buildService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );

    final result = await service.submitDocument(buildDocument(duplicated));

    expect(result.success, isFalse);
    expect(result.message, contains('duplicados'));
  });

  test(
    'genera un PDF válido de 4 páginas, hace un solo POST con Bearer y metadatos, '
    'sin credenciales GCS',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(_informeJson()),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final service = FpsActasService(
        client: client,
        tokenProvider: () async => 'token-abc',
        userIdProvider: () async => 'usr-001',
        deviceIdProvider: () async => 'device-xyz',
        localProvider: () async => _testLocal,
      );
      final progressStages = <UploadStage>[];

      // Páginas en orden accidental: el servicio debe reordenarlas por
      // page_number antes de armar el PDF.
      final shuffled = [pages[2], pages[0], pages[3], pages[1]];

      final result = await service.submitDocument(
        buildDocument(shuffled),
        onProgress: (p) => progressStages.add(p.stage),
      );

      expect(result.success, isTrue);
      expect(requests, hasLength(1));
      expect(
        progressStages,
        containsAllInOrder([
          UploadStage.validating,
          UploadStage.buildingPdf,
          UploadStage.uploading,
          UploadStage.processing,
        ]),
      );

      final request = requests.single;
      expect(request.url.path, endsWith('/smart-capture/upload'));
      expect(request.headers['Authorization'], 'Bearer token-abc');

      final parts = _parseMultipart(request);
      final filePart = parts.firstWhere((p) => p.name == 'file');
      expect(filePart.headers['content-type'], 'application/pdf');
      expect(
        filePart.headers['content-disposition'],
        contains('acta_itse_BOT-245_mobile-doc-123.pdf'),
      );
      // Encabezado mágico de PDF.
      expect(filePart.bytes.take(5), [0x25, 0x50, 0x44, 0x46, 0x2D]);
      // Cuatro páginas embebidas (un objeto /Type /Page por hoja).
      final pdfText = latin1.decode(filePart.bytes);
      final pageObjectCount = RegExp(
        r'/Type\s*/Page(?!s)',
      ).allMatches(pdfText).length;
      expect(pageObjectCount, 4);

      String fieldValue(String name) =>
          parts.firstWhere((p) => p.name == name).text;
      expect(fieldValue('ruc'), _testLocal.ruc);
      expect(fieldValue('codigo_local'), _testLocal.codigoLocal);
      expect(fieldValue('local_nombre'), _testLocal.nombreLocal);
      expect(fieldValue('responsable'), _testLocal.responsable);
      expect(fieldValue('provincia'), _testLocal.provincia);
      expect(fieldValue('departamento'), _testLocal.departamento);
      expect(fieldValue('distrito'), _testLocal.distrito);
      expect(fieldValue('formato'), _testLocal.formato);
      expect(
        fieldValue('fecha_vencimiento_itse'),
        _testLocal.fechaVencimientoItse,
      );
      expect(fieldValue('capture_id'), 'mobile-doc-123');
      expect(fieldValue('captured_at'), '2026-08-17T10:00:00.000Z');
      expect(fieldValue('device_id'), 'device-xyz');
      expect(fieldValue('user_id'), 'usr-001');

      // Ninguna credencial ni referencia al flujo de URLs firmadas de GCS.
      final fieldNames = parts.map((p) => p.name).toSet();
      for (final forbidden in [
        'upload_url',
        'object_name',
        'upload_id',
        'access_key',
        'secret',
      ]) {
        expect(fieldNames, isNot(contains(forbidden)));
      }
      expect(pdfText, isNot(contains('storage.googleapis.com')));
    },
  );

  test('interpreta correctamente la respuesta InformeAnexo6a', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode(
          _informeJson(id: 'AUD-999', resultadoFinal: 'NO CUMPLE'),
        ),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    final service = buildService(client: client);

    final result = await service.submitDocument(buildDocument(pages));

    expect(result.success, isTrue);
    expect(result.taskId, 'AUD-999');
    expect(result.confidence, 0.92);
    expect(result.informe?.resultadoFinal, 'NO CUMPLE');
    expect(result.informe?.establecimiento, 'Inkafarma');
    expect(result.informe?.source, 'smart_capture_mobile');
  });

  test('401 produce un mensaje accionable', () async {
    final service = buildService(
      client: MockClient((_) async => http.Response('{}', 401)),
    );
    final result = await service.submitDocument(buildDocument(pages));
    expect(result.success, isFalse);
    expect(result.message, contains('sesión'));
  });

  test('403 produce un mensaje accionable', () async {
    final service = buildService(
      client: MockClient((_) async => http.Response('{}', 403)),
    );
    final result = await service.submitDocument(buildDocument(pages));
    expect(result.success, isFalse);
    expect(result.message, contains('permiso'));
  });

  test('413 produce un mensaje accionable', () async {
    final service = buildService(
      client: MockClient((_) async => http.Response('{}', 413)),
    );
    final result = await service.submitDocument(buildDocument(pages));
    expect(result.success, isFalse);
    expect(result.message, contains('grande'));
  });

  test('422 produce un mensaje accionable con el detalle de ITSE', () async {
    final service = buildService(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'detail': 'codigo_local inválido'}),
          422,
        ),
      ),
    );
    final result = await service.submitDocument(buildDocument(pages));
    expect(result.success, isFalse);
    expect(result.message, contains('codigo_local inválido'));
  });

  test('500 produce un mensaje accionable', () async {
    final service = buildService(
      client: MockClient((_) async => http.Response('{}', 500)),
    );
    final result = await service.submitDocument(buildDocument(pages));
    expect(result.success, isFalse);
    expect(result.message, contains('Error interno'));
  });

  test('timeout produce un mensaje accionable', () async {
    final service = buildService(
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response(jsonEncode(_informeJson()), 200);
      }),
      uploadTimeout: const Duration(milliseconds: 20),
    );
    final result = await service.submitDocument(buildDocument(pages));
    expect(result.success, isFalse);
    expect(result.message, contains('segundos'));
  });

  test('el retry conserva capture_id', () async {
    final captureIds = <String>[];
    var attempt = 0;
    final client = MockClient((request) async {
      final parts = _parseMultipart(request);
      captureIds.add(
        parts.firstWhere((p) => p.name == 'capture_id').text,
      );
      attempt++;
      if (attempt == 1) return http.Response('{}', 500);
      return http.Response(jsonEncode(_informeJson()), 200);
    });
    final service = buildService(client: client);
    final document = buildDocument(pages);

    final first = await service.submitDocument(document);
    final second = await service.submitDocument(document);

    expect(first.success, isFalse);
    expect(second.success, isTrue);
    expect(captureIds, ['mobile-doc-123', 'mobile-doc-123']);
  });

  test('las fotos no se borran al fallar y el PDF temporal sí', () async {
    final service = buildService(
      client: MockClient((_) async => http.Response('{}', 500)),
    );

    final result = await service.submitDocument(buildDocument(pages));

    expect(result.success, isFalse);
    for (final page in pages) {
      expect(File(page.imagePath).existsSync(), isTrue);
    }
    final leftoverPdf = File(
      '${Directory.systemTemp.path}/acta_itse_BOT-245_mobile-doc-123.pdf',
    );
    expect(leftoverPdf.existsSync(), isFalse);
  });
}
