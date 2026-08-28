import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:smart_capture/models/document.dart';
import 'package:smart_capture/models/local.dart';
import 'package:smart_capture/screens/summary_submit_screen.dart';
import 'package:smart_capture/services/fps_actas_service.dart';
import 'package:smart_capture/utils/constants.dart';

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

/// Genera el PDF con E/S real de archivos (lectura de fotos, escritura del
/// PDF temporal), que no puede avanzar dentro del reloj falso que usa
/// `tester.pump()`. `runAsync` deja correr el event loop real; entre cada
/// espera se llama `tester.pump()` para reconstruir el árbol de widgets con
/// el estado más reciente.
Future<void> _waitFor(WidgetTester tester, Finder target) async {
  await tester.runAsync(() async {
    for (var i = 0; i < 150; i++) {
      if (target.evaluate().isNotEmpty) return;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await tester.pump();
    }
  });
}

Future<void> _tapSubmitAndWaitFor(WidgetTester tester, Finder target) async {
  await tester.runAsync(() async {
    await tester.tap(find.text(AppStrings.btnSubmit));
    await tester.pump();
    for (var i = 0; i < 150; i++) {
      if (target.evaluate().isNotEmpty) return;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await tester.pump();
    }
  });
}

void main() {
  PathProviderPlatform.instance = _FakePathProviderPlatform();

  late Directory tempDirectory;
  late Document document;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'summary_submit_widget_test_',
    );
    final pages = <CapturedPage>[];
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
    document = Document(
      id: 'mobile-doc-widget-test',
      storeId: 'BOT-245',
      storeName: 'Inkafarma Miraflores',
      municipality: 'Miraflores',
      pages: pages,
      status: DocumentStatus.readyToSubmit,
      createdAt: DateTime.utc(2026, 8, 17, 10),
      updatedAt: DateTime.utc(2026, 8, 17, 10),
    );
  });

  tearDown(() async {
    await tempDirectory.delete(recursive: true);
  });

  testWidgets('muestra progreso por etapas mientras envía el acta', (
    tester,
  ) async {
    final responseCompleter = Completer<http.Response>();
    final service = FpsActasService(
      client: MockClient((_) async => responseCompleter.future),
      tokenProvider: () async => 'token-abc',
      localProvider: () async => _testLocal,
      userIdProvider: () async => 'usr-001',
      deviceIdProvider: () async => 'device-xyz',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SummarySubmitScreen(document: document, fpsService: service),
      ),
    );

    // Deja avanzar la validación y la construcción real del PDF hasta
    // quedar bloqueado en la petición HTTP pendiente (el completer no se
    // resuelve todavía).
    await _tapSubmitAndWaitFor(
      tester,
      find.textContaining('Enviando a ITSE'),
    );

    expect(find.textContaining('Enviando a ITSE'), findsOneWidget);

    responseCompleter.complete(
      http.Response(
        jsonEncode({
          'id': 'AUD-001',
          'resultado_final': 'CUMPLE',
          'establecimiento': 'Inkafarma',
          'extraction_confidence': 0.9,
        }),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    await _waitFor(tester, find.text(AppStrings.successTitle));

    expect(find.text(AppStrings.successTitle), findsOneWidget);
  });

  testWidgets('navega a la pantalla de éxito con el ID de auditoría', (
    tester,
  ) async {
    final service = FpsActasService(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'id': 'AUD-777',
            'resultado_final': 'CUMPLE',
            'establecimiento': 'Inkafarma',
            'extraction_confidence': 0.95,
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
      tokenProvider: () async => 'token-abc',
      localProvider: () async => _testLocal,
      userIdProvider: () async => 'usr-001',
      deviceIdProvider: () async => 'device-xyz',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SummarySubmitScreen(document: document, fpsService: service),
      ),
    );

    await _tapSubmitAndWaitFor(tester, find.text(AppStrings.successTitle));

    expect(find.text(AppStrings.successTitle), findsOneWidget);
    expect(find.textContaining('AUD-777'), findsOneWidget);
  });

  testWidgets('navega a la pantalla de error con un mensaje accionable', (
    tester,
  ) async {
    final service = FpsActasService(
      client: MockClient((_) async => http.Response('{}', 401)),
      tokenProvider: () async => 'token-abc',
      localProvider: () async => _testLocal,
      userIdProvider: () async => 'usr-001',
      deviceIdProvider: () async => 'device-xyz',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SummarySubmitScreen(document: document, fpsService: service),
      ),
    );

    await _tapSubmitAndWaitFor(tester, find.text(AppStrings.errorTitle));

    expect(find.text(AppStrings.errorTitle), findsOneWidget);
    expect(find.textContaining('sesión'), findsOneWidget);
  });
}
