/// Servicio de integración con fps-web-ms-actas-itse.
///
/// Este servicio es el único punto de contacto con el backend OCR/IA externo.
/// Todos los parámetros configurables están en FpsActasConfig (constants.dart).
library;

import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/document.dart';
import '../models/ocr_result.dart';
import '../utils/constants.dart';

/// Cliente para fps-web-ms-actas-itse.
///
/// Uso:
///   final result = await FpsActasService().submitDocument(document);
///   if (result.success) { ... } else { showError(result.message); }
class FpsActasService {
  static final FpsActasService _instance = FpsActasService._internal();
  factory FpsActasService() => _instance;
  FpsActasService._internal();

  /// Envía todas las imágenes de un documento al servicio OCR.
  ///
  /// Construye un único request multipart/form-data con:
  /// - Campos del documento (store_id, store_name, municipality, notes)
  /// - Todas las imágenes válidas como archivos adjuntos
  ///
  /// TODO: Ajustar campos y estructura según el contrato real de fps-web-ms-actas-itse.
  Future<OcrResult> submitDocument(Document document) async {
    if (document.pages.isEmpty) {
      return OcrResult.error('El documento no tiene páginas capturadas.');
    }

    // Filtrar páginas con archivo válido
    final validPages = <CapturedPage>[];
    for (final page in document.pages) {
      final file = File(page.imagePath);
      if (await file.exists() && await file.length() > 0) {
        validPages.add(page);
      }
    }

    if (validPages.isEmpty) {
      return OcrResult.error(
        'No se encontraron archivos de imagen. '
        'Asegúrate de haber capturado al menos una página.',
      );
    }

    // Validar tamaño máximo por imagen
    for (final page in validPages) {
      final sizeBytes = await File(page.imagePath).length();
      if (sizeBytes > FpsActasConfig.maxImageSizeBytes) {
        final sizeMb = (sizeBytes / 1024 / 1024).toStringAsFixed(1);
        return OcrResult.error(
          'La imagen es demasiado grande (${sizeMb}MB). '
          'El límite es ${FpsActasConfig.maxImageSizeBytes ~/ 1024 ~/ 1024}MB.',
        );
      }
    }

    try {
      final url = Uri.parse(
        '${FpsActasConfig.baseUrl}${FpsActasConfig.uploadEndpoint}',
      );

      final request = http.MultipartRequest(
        FpsActasConfig.uploadMethod,
        url,
      );

      // Headers de autenticación y aceptación
      request.headers.addAll(FpsActasConfig.headers);

      // TODO: Confirmar nombres de campos con el equipo de fps-web-ms-actas-itse
      request.fields['store_id'] = document.storeId;
      request.fields['store_name'] = document.storeName;
      request.fields['municipality'] = document.municipality;
      if (document.notes.isNotEmpty) {
        request.fields['notes'] = document.notes;
      }

      // Adjuntar imágenes
      // TODO: Confirmar si el servicio acepta múltiples archivos en un solo request
      // o si requiere requests separados por imagen.
      for (final page in validPages) {
        request.files.add(
          await http.MultipartFile.fromPath(
            FpsActasConfig.imageFieldName,
            page.imagePath,
          ),
        );
      }

      final streamedResponse = await request
          .send()
          .timeout(Duration(seconds: FpsActasConfig.timeoutSeconds));

      final response = await http.Response.fromStream(streamedResponse);
      return _parseResponse(response);
    } on SocketException catch (e) {
      return OcrResult.error(
        'Sin conexión al servidor. '
        'Verifica que estás conectado a la red. ($e)',
      );
    } on TimeoutException {
      return OcrResult.error(
        'El servidor tardó demasiado en responder (>${FpsActasConfig.timeoutSeconds}s). '
        'Inténtalo de nuevo con mejor señal.',
      );
    } on HandshakeException {
      return OcrResult.error(
        'Error de certificado SSL. '
        'Si el servidor usa HTTP sin cifrar, consulta la guía de cleartext en Android.',
      );
    } catch (e) {
      return OcrResult.error('Error inesperado al enviar el documento: $e');
    }
  }

  /// Parsea la respuesta HTTP del servicio.
  OcrResult _parseResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) {
        return OcrResult(
          success: true,
          message: 'Documento enviado correctamente.',
        );
      }
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return OcrResult.fromJson(json);
      } catch (_) {
        // Respuesta no-JSON con 2xx → tratamos como éxito
        return OcrResult(success: true, message: response.body);
      }
    }

    // Errores HTTP con mensaje amigable
    switch (response.statusCode) {
      case 400:
        return OcrResult.error(
          'Solicitud inválida (400). '
          'Verifica que los campos requeridos sean correctos.',
        );
      case 401:
        return OcrResult.error(
          'No autorizado (401). '
          'Verifica el token o credenciales configuradas en FpsActasConfig.',
        );
      case 403:
        return OcrResult.error(
          'Acceso denegado (403). '
          'Esta cuenta no tiene permiso para usar el servicio.',
        );
      case 404:
        return OcrResult.error(
          'Endpoint no encontrado (404). '
          'Verifica FpsActasConfig.uploadEndpoint en constants.dart.',
        );
      case 413:
        return OcrResult.error(
          'Imagen demasiado grande (413). '
          'Reduce la resolución o el número de páginas.',
        );
      case 422:
        return OcrResult.error(
          'Datos inválidos (422). '
          'Verifica los campos requeridos por el servicio: ${response.body}',
        );
      default:
        if (response.statusCode >= 500) {
          return OcrResult.error(
            'Error interno del servidor OCR (${response.statusCode}). '
            'Inténtalo más tarde.',
          );
        }
        return OcrResult.error(
          'Error HTTP ${response.statusCode}: ${response.body}',
        );
    }
  }
}
