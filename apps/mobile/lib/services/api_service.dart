/// Servicio de API para comunicación con el backend.
///
/// Este servicio maneja todas las peticiones HTTP al servidor backend,
/// incluyendo la creación de documentos, subida de imágenes y consulta
/// de estado.
library;

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/http.dart';
import '../models/document.dart';
import '../utils/constants.dart';

/// Excepción personalizada para errores de API
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic body;

  ApiException(this.message, {this.statusCode, this.body});

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}

/// Servicio principal de API
class ApiService {
  // Singleton pattern
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  /// Cliente HTTP
  final Client _client = Client();

  /// Headers por defecto para las peticiones
  Map<String, String> get _headers => ApiConfig.defaultHeaders;

  /// URL base de la API
  String get _baseUrl => ApiConfig.baseUrl;

  /// Realiza una petición GET
  Future<dynamic> get(String endpoint) async {
    try {
      final url = Uri.parse('$_baseUrl$endpoint');
      final response = await _client
          .get(url, headers: _headers)
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      return _handleResponse(response);
    } on SocketException catch (e) {
      throw ApiException('Error de conexión: ${e.message}');
    } catch (e) {
      throw ApiException('Error en petición GET: $e');
    }
  }

  /// Realiza una petición POST con JSON
  Future<dynamic> post(String endpoint, {Map<String, dynamic>? body}) async {
    try {
      final url = Uri.parse('$_baseUrl$endpoint');
      final response = await _client
          .post(
            url,
            headers: _headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      return _handleResponse(response);
    } on SocketException catch (e) {
      throw ApiException('Error de conexión: ${e.message}');
    } catch (e) {
      throw ApiException('Error en petición POST: $e');
    }
  }

  /// Realiza una petición POST con multipart (para subida de archivos)
  Future<dynamic> postMultipart(
    String endpoint, {
    required Map<String, String> fields,
    required List<MultipartFile> files,
  }) async {
    try {
      final url = Uri.parse('$_baseUrl$endpoint');
      final request = http.MultipartRequest('POST', url);

      // Agregar campos
      request.fields.addAll(fields);

      // Agregar archivos
      request.files.addAll(files);

      // Enviar petición
      final streamedResponse = await request
          .send()
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      final response = await http.Response.fromStream(streamedResponse);

      return _handleResponse(response);
    } on SocketException catch (e) {
      throw ApiException('Error de conexión: ${e.message}');
    } catch (e) {
      throw ApiException('Error en petición multipart: $e');
    }
  }

  /// Maneja la respuesta HTTP
  dynamic _handleResponse(http.Response response) {
    final statusCode = response.statusCode;
    final body = response.body;

    if (statusCode >= 200 && statusCode < 300) {
      // Éxito
      if (body.isEmpty) return null;
      try {
        return jsonDecode(body);
      } catch (e) {
        return body;
      }
    } else if (statusCode == 401) {
      throw ApiException('No autorizado', statusCode: statusCode, body: body);
    } else if (statusCode == 403) {
      throw ApiException('Acceso denegado', statusCode: statusCode, body: body);
    } else if (statusCode == 404) {
      throw ApiException('Recurso no encontrado',
          statusCode: statusCode, body: body);
    } else if (statusCode >= 500) {
      throw ApiException('Error del servidor',
          statusCode: statusCode, body: body);
    } else {
      throw ApiException('Error desconocido',
          statusCode: statusCode, body: body);
    }
  }

  // ===========================================================================
  // MÉTODOS ESPECÍFICOS DE LA API
  // ===========================================================================

  /// Crea un nuevo documento en el servidor
  Future<Document> createDocument(Document document) async {
    final response = await post(
      ApiConfig.endpointDocuments,
      body: document.toJson(),
    );

    return Document.fromJson(response as Map<String, dynamic>);
  }

  /// Obtiene la lista de documentos
  Future<List<Document>> getDocuments() async {
    final response = await get(ApiConfig.endpointDocuments);

    if (response is List) {
      return response
          .map((json) => Document.fromJson(json as Map<String, dynamic>))
          .toList();
    }

    return [];
  }

  /// Obtiene un documento por ID
  Future<Document> getDocument(String id) async {
    final response = await get('${ApiConfig.endpointDocuments}/$id');
    return Document.fromJson(response as Map<String, dynamic>);
  }

  /// Sube un documento completo con sus imágenes
  Future<Document> submitDocument(Document document) async {
    // Preparar archivos
    final files = <MultipartFile>[];

    for (var i = 0; i < document.pages.length; i++) {
      final page = document.pages[i];
      final file = File(page.imagePath);

      if (await file.exists()) {
        files.add(await MultipartFile.fromPath(
          'page_$i',
          page.imagePath,
        ));
      }
    }

    // Preparar campos
    final fields = {
      'document': jsonEncode(document.toJson()),
      'store_id': document.storeId,
      'store_name': document.storeName,
      'municipality': document.municipality,
      'notes': document.notes,
    };

    final response = await postMultipart(
      ApiConfig.endpointUpload,
      fields: fields,
      files: files,
    );

    return Document.fromJson(response as Map<String, dynamic>);
  }

  /// Obtiene el estado de un documento
  Future<Map<String, dynamic>> getDocumentStatus(String documentId) async {
    final response = await get(
      '${ApiConfig.endpointStatus}/$documentId',
    );
    return response as Map<String, dynamic>;
  }

  /// Elimina un documento
  Future<void> deleteDocument(String id) async {
    final url = Uri.parse('$_baseUrl${ApiConfig.endpointDocuments}/$id');
    final response = await _client
        .delete(url, headers: _headers)
        .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw ApiException(
        'Error al eliminar documento',
        statusCode: response.statusCode,
      );
    }
  }

  /// Cierra el cliente HTTP
  void dispose() {
    _client.close();
  }
}

/// Mock del servicio API para desarrollo y pruebas
class MockApiService extends ApiService {
  static final MockApiService _instance = MockApiService._internal();
  factory MockApiService() => _instance;
  MockApiService._internal() : super._internal();

  /// Almacenamiento en memoria para mock
  final List<Document> _documents = [];

  @override
  Future<Document> createDocument(Document document) async {
    // Simular delay de red
    await Future.delayed(const Duration(milliseconds: 500));

    final newDocument = document.copyWith(
      id: 'doc_${DateTime.now().millisecondsSinceEpoch}',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _documents.add(newDocument);
    return newDocument;
  }

  @override
  Future<List<Document>> getDocuments() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.unmodifiable(_documents);
  }

  @override
  Future<Document> getDocument(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));

    final document = _documents.firstWhere(
      (d) => d.id == id,
      orElse: () => throw ApiException('Documento no encontrado'),
    );

    return document;
  }

  @override
  Future<Document> submitDocument(Document document) async {
    await Future.delayed(const Duration(seconds: 2));

    // Simular éxito 90% de las veces
    if (DateTime.now().millisecond % 10 != 0) {
      final submittedDoc = document.copyWith(
        status: DocumentStatus.submitted,
        updatedAt: DateTime.now(),
      );

      // Actualizar en la lista
      final index = _documents.indexWhere((d) => d.id == document.id);
      if (index >= 0) {
        _documents[index] = submittedDoc;
      }

      return submittedDoc;
    } else {
      // Simular error
      throw ApiException('Error de conexión con el servidor');
    }
  }

  @override
  Future<Map<String, dynamic>> getDocumentStatus(String documentId) async {
    await Future.delayed(const Duration(milliseconds: 200));

    return {
      'document_id': documentId,
      'status': 'processing',
      'progress': 0.75,
      'message': 'Procesando documento...',
    };
  }

  @override
  Future<void> deleteDocument(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _documents.removeWhere((d) => d.id == id);
  }
}
