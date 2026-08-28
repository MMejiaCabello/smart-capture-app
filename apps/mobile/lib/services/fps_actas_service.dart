/// Servicio de envío del acta ITSE: 4 fotos -> 1 PDF -> 1 POST multipart.
///
/// Las cuatro fotografías capturadas pertenecen a UNA sola acta. Este
/// servicio las ordena por `page_number`, las convierte en un único PDF y
/// hace una sola petición a `POST /smart-capture/upload` (contrato
/// confirmado en el OpenAPI DEV de ITSE: request multipart documentado en
/// `Body_smart_capture_upload_smart_capture_upload_post`, respuesta
/// `InformeAnexo6a`). ITSE es responsable de guardar el PDF en GCS y de
/// ejecutar el pipeline OCR/IA; el aplicativo no contiene credenciales GCS
/// ni sube nada directamente a un bucket.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/document.dart';
import '../models/informe_anexo6a.dart';
import '../models/local.dart';
import '../models/ocr_result.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../utils/device_id.dart';

typedef UploadProgressCallback = void Function(UploadProgress progress);

/// Etapas del envío, en el orden en que ocurren.
enum UploadStage { validating, buildingPdf, uploading, processing }

class UploadProgress {
  final UploadStage stage;
  final String message;

  const UploadProgress({required this.stage, required this.message});
}

class FpsActasService {
  final http.Client _client;
  final Future<String?> Function() _tokenProvider;
  final Future<String?> Function() _userIdProvider;
  final Future<String> Function() _deviceIdProvider;
  final Future<Local?> Function() _localProvider;
  final Duration _uploadTimeout;

  FpsActasService({
    http.Client? client,
    Future<String?> Function()? tokenProvider,
    Future<String?> Function()? userIdProvider,
    Future<String> Function()? deviceIdProvider,
    Future<Local?> Function()? localProvider,
    Duration? uploadTimeout,
  })  : _client = client ?? http.Client(),
        _tokenProvider = tokenProvider ?? (() => AuthService().currentToken()),
        _userIdProvider =
            userIdProvider ?? (() => AuthService().currentUserId()),
        _deviceIdProvider = deviceIdProvider ?? DeviceIdProvider.getOrCreate,
        _localProvider = localProvider ?? (() => AuthService().currentLocal()),
        _uploadTimeout = uploadTimeout ??
            const Duration(seconds: FpsActasConfig.uploadTimeoutSeconds);

  /// Envía el acta completa. `document.id` se usa como `capture_id`: es
  /// estable durante toda la vida del documento (se genera una sola vez al
  /// crearlo, ver `create_document_screen.dart`), así que reintentar tras un
  /// error o timeout reutiliza el mismo `capture_id` y nunca duplica la
  /// auditoría en ITSE. Las fotos originales nunca se tocan aquí: solo se
  /// leen para construir un PDF temporal, que se borra al terminar (con
  /// éxito o error).
  Future<OcrResult> submitDocument(
    Document document, {
    UploadProgressCallback? onProgress,
  }) async {
    File? pdfFile;
    try {
      onProgress?.call(
        const UploadProgress(
          stage: UploadStage.validating,
          message: 'Validando páginas...',
        ),
      );
      final pages = _validatePages(document);
      await _validateFiles(pages);

      final local = await _localProvider();
      if (local == null || local.codigoLocal.isEmpty) {
        throw const _UploadException(
          'No se encontró el local confirmado en esta sesión. '
          'Vuelve a iniciar sesión.',
        );
      }
      final token = (await _tokenProvider())?.trim();
      if (token == null || token.isEmpty) {
        throw const _UploadException(
          'No hay una sesión activa. Vuelve a iniciar sesión.',
        );
      }

      onProgress?.call(
        const UploadProgress(
          stage: UploadStage.buildingPdf,
          message: 'Creando PDF...',
        ),
      );
      pdfFile = await _buildPdf(document, pages, local);

      onProgress?.call(
        const UploadProgress(
          stage: UploadStage.uploading,
          message: 'Enviando a ITSE...',
        ),
      );
      final response = await _uploadPdf(
        pdfFile: pdfFile,
        document: document,
        local: local,
        token: token,
      );

      onProgress?.call(
        const UploadProgress(
          stage: UploadStage.processing,
          message: 'Procesando acta...',
        ),
      );
      final informe = _parseInforme(response);
      return OcrResult.fromInforme(informe);
    } on SocketException catch (e) {
      return OcrResult.error(
        'Sin conexión. Verifica la red del teléfono y la URL de ITSE. '
        'Tus fotos y el ID de captura se conservan para reintentar. ($e)',
      );
    } on TimeoutException {
      return OcrResult.error(
        'La auditoría superó ${_uploadTimeout.inSeconds} segundos sin '
        'responder. Tus fotos y el ID de captura se conservan para '
        'reintentar.',
      );
    } on HandshakeException {
      return OcrResult.error(
        'No se pudo validar el certificado HTTPS del servicio ITSE.',
      );
    } on _UploadException catch (e) {
      return OcrResult.error(e.message);
    } catch (e) {
      return OcrResult.error('No se pudo enviar el acta: $e');
    } finally {
      // El PDF es un archivo temporal: se elimina siempre, haya éxito o
      // error. Las 4 fotos originales (document.pages) nunca se borran
      // aquí, para poder reintentar el envío.
      if (pdfFile != null && await pdfFile.exists()) {
        try {
          await pdfFile.delete();
        } catch (_) {
          // No es crítico: es un archivo en el directorio temporal del SO.
        }
      }
    }
  }

  /// Exige exactamente 4 páginas aprobadas, numeradas 1..4 sin duplicados,
  /// y las devuelve ordenadas por `page_number` (nunca por el orden
  /// accidental en que quedaron en la lista).
  List<CapturedPage> _validatePages(Document document) {
    final approved = document.pages.where((p) => p.isApproved).toList();
    if (approved.length != ItseActaPages.totalPages) {
      throw _UploadException(
        'El acta debe tener exactamente ${ItseActaPages.totalPages} '
        'páginas aprobadas antes de enviarse (tiene ${approved.length}).',
      );
    }

    final sorted = [...approved]
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    final numbers = sorted.map((p) => p.pageNumber).toList();
    if (numbers.toSet().length != numbers.length) {
      throw const _UploadException(
        'Hay páginas con el mismo número de hoja; no puede haber '
        'duplicados.',
      );
    }
    if (!numbers.toSet().containsAll(const [1, 2, 3, 4])) {
      throw const _UploadException(
        'Las páginas deben estar numeradas del 1 al 4 sin duplicados.',
      );
    }
    return sorted;
  }

  Future<void> _validateFiles(List<CapturedPage> pages) async {
    for (final page in pages) {
      final file = File(page.imagePath);
      if (!await file.exists()) {
        throw _UploadException(
          'No se encontró la foto de la página ${page.pageNumber}.',
        );
      }
      final size = await file.length();
      if (size == 0) {
        throw _UploadException(
          'La foto de la página ${page.pageNumber} está vacía.',
        );
      }
      if (size > FpsActasConfig.maxImageSizeBytes) {
        final mb = (size / 1024 / 1024).toStringAsFixed(1);
        throw _UploadException(
          'La página ${page.pageNumber} pesa ${mb}MB; el límite es '
          '${FpsActasConfig.maxImageSizeBytes ~/ 1024 ~/ 1024}MB.',
        );
      }
    }
  }

  /// Genera un PDF de 4 páginas (una foto por página, en orden), sin
  /// recortar contenido: cada foto se centra en una página A4 respetando su
  /// proporción original (`BoxFit.contain`). Procesa una imagen a la vez
  /// para no mantener las 4 en memoria simultáneamente.
  Future<File> _buildPdf(
    Document document,
    List<CapturedPage> pages,
    Local local,
  ) async {
    final pdfDoc = pw.Document();
    for (final page in pages) {
      final bytes = await _preparePageImageBytes(page.imagePath);
      final image = pw.MemoryImage(bytes);
      pdfDoc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(12),
          build: (context) => pw.Center(
            child: pw.Image(image, fit: pw.BoxFit.contain),
          ),
        ),
      );
    }

    final bytes = await pdfDoc.save();
    final dir = await getTemporaryDirectory();
    final fileName = 'acta_itse_${_sanitizeForFileName(local.codigoLocal)}_'
        '${_sanitizeForFileName(document.id)}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Decodifica una foto, corrige su orientación EXIF (los celulares suelen
  /// guardar la rotación como metadato en vez de rotar los píxeles) y, si
  /// excede [FpsActasConfig.maxImageDimension] en su lado mayor, la reduce
  /// manteniendo la proporción. Nunca recorta contenido del acta.
  Future<Uint8List> _preparePageImageBytes(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const _UploadException(
        'No se pudo leer una de las fotos capturadas.',
      );
    }

    var oriented = img.bakeOrientation(decoded);

    final maxSide = FpsActasConfig.maxImageDimension;
    if (oriented.width > maxSide || oriented.height > maxSide) {
      oriented = oriented.width >= oriented.height
          ? img.copyResize(oriented, width: maxSide)
          : img.copyResize(oriented, height: maxSide);
    }

    return Uint8List.fromList(
      img.encodeJpg(oriented, quality: FpsActasConfig.pdfImageJpegQuality),
    );
  }

  String _sanitizeForFileName(String value) =>
      value.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  /// `POST /smart-capture/upload`: un solo archivo (`file`, `application/pdf`)
  /// más los campos autoritativos de `/mobile/config` (nunca editables por
  /// el usuario) y los metadatos de captura. No se fija `Content-Type`
  /// manualmente: `http.MultipartRequest` genera su propio boundary.
  Future<http.Response> _uploadPdf({
    required File pdfFile,
    required Document document,
    required Local local,
    required String token,
  }) async {
    final userId = await _userIdProvider();
    final deviceId = await _deviceIdProvider();

    final request = http.MultipartRequest(
      'POST',
      _apiUri(FpsActasConfig.smartCaptureUploadEndpoint),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    request.fields.addAll({
      if (local.ruc.isNotEmpty) 'ruc': local.ruc,
      'codigo_local': local.codigoLocal,
      'local_nombre': local.nombreLocal,
      if (local.responsable.isNotEmpty) 'responsable': local.responsable,
      if (local.provincia.isNotEmpty) 'provincia': local.provincia,
      if (local.departamento.isNotEmpty) 'departamento': local.departamento,
      if (local.distrito.isNotEmpty) 'distrito': local.distrito,
      if (local.formato.isNotEmpty) 'formato': local.formato,
      if (local.fechaVencimientoItse.isNotEmpty)
        'fecha_vencimiento_itse': local.fechaVencimientoItse,
      'capture_id': document.id,
      'captured_at': document.createdAt.toUtc().toIso8601String(),
      'device_id': deviceId,
      if (userId != null && userId.isNotEmpty) 'user_id': userId,
    });

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        pdfFile.path,
        filename: pdfFile.uri.pathSegments.last,
        contentType: MediaType('application', 'pdf'),
      ),
    );

    final streamedResponse =
        await _client.send(request).timeout(_uploadTimeout);
    return http.Response.fromStream(streamedResponse);
  }

  InformeAnexo6a _parseInforme(http.Response response) {
    if (response.statusCode == 401) {
      throw const _UploadException(
        'Tu sesión expiró o el token no es válido. Vuelve a iniciar sesión.',
      );
    }
    if (response.statusCode == 403) {
      throw const _UploadException(
        'No tienes permiso para enviar actas de este local.',
      );
    }
    if (response.statusCode == 413) {
      throw const _UploadException(
        'El PDF es demasiado grande para ITSE. Vuelve a capturar con mejor '
        'iluminación o menos detalle e inténtalo de nuevo.',
      );
    }
    if (response.statusCode == 422) {
      throw _UploadException(
        'ITSE rechazó los datos enviados (422). ${_extractDetail(response)}',
      );
    }
    if (response.statusCode >= 500) {
      throw _UploadException(
        'Error interno del servidor ITSE (${response.statusCode}). '
        'Inténtalo más tarde.',
      );
    }
    if (response.statusCode != 200) {
      throw _UploadException(
        'Respuesta inesperada de ITSE (HTTP ${response.statusCode}). '
        '${_extractDetail(response)}',
      );
    }

    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      body = decoded;
    } catch (_) {
      throw const _UploadException(
        'ITSE respondió 200 pero sin un informe válido.',
      );
    }
    return InformeAnexo6a.fromJson(body);
  }

  String _extractDetail(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'] ?? decoded['message'];
        if (detail != null) return '$detail';
      }
    } catch (_) {
      // Si no es JSON, se usa el cuerpo crudo abajo.
    }
    return response.body;
  }

  Uri _apiUri(String endpoint) {
    final base = FpsActasConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final normalized = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    return Uri.parse('$base$normalized');
  }

  void dispose() => _client.close();
}

class _UploadException implements Exception {
  final String message;

  const _UploadException(this.message);

  @override
  String toString() => message;
}
