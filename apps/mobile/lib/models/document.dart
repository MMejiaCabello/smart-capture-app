/// Modelo de datos para un documento en el sistema Smart Capture Platform.
/// 
/// Este modelo representa la información completa de un documento que está
/// siendo procesado, incluyendo metadatos, páginas capturadas y estado.
library;

/// Representa una página individual capturada del documento
class CapturedPage {
  /// Identificador único de la página
  final String id;

  /// Ruta al archivo de imagen capturado
  final String imagePath;

  /// Fecha y hora de captura
  final DateTime capturedAt;

  /// Calidad de la captura (0.0 - 1.0)
  final double qualityScore;

  /// Indica si la página ha sido aprobada
  final bool isApproved;

  /// Número de hoja del acta ITSE (1–4). 0 = sin asignar.
  final int pageNumber;

  CapturedPage({
    required this.id,
    required this.imagePath,
    required this.capturedAt,
    this.qualityScore = 0.0,
    this.isApproved = false,
    this.pageNumber = 0,
  });

  /// Crea una copia de la página con valores modificados
  CapturedPage copyWith({
    String? id,
    String? imagePath,
    DateTime? capturedAt,
    double? qualityScore,
    bool? isApproved,
    int? pageNumber,
  }) {
    return CapturedPage(
      id: id ?? this.id,
      imagePath: imagePath ?? this.imagePath,
      capturedAt: capturedAt ?? this.capturedAt,
      qualityScore: qualityScore ?? this.qualityScore,
      isApproved: isApproved ?? this.isApproved,
      pageNumber: pageNumber ?? this.pageNumber,
    );
  }

  /// Convierte la página a formato JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'imagePath': imagePath,
      'capturedAt': capturedAt.toIso8601String(),
      'qualityScore': qualityScore,
      'isApproved': isApproved,
      'pageNumber': pageNumber,
    };
  }

  /// Crea una página desde formato JSON
  factory CapturedPage.fromJson(Map<String, dynamic> json) {
    return CapturedPage(
      id: json['id'] as String,
      imagePath: json['imagePath'] as String,
      capturedAt: DateTime.parse(json['capturedAt'] as String),
      qualityScore: (json['qualityScore'] as num).toDouble(),
      isApproved: json['isApproved'] as bool,
      pageNumber: json['pageNumber'] as int? ?? 0,
    );
  }
}

/// Estados posibles de un documento
enum DocumentStatus {
  /// Documento en creación, aún no se han capturado páginas
  draft,
  
  /// Documento con páginas capturadas, pendiente de revisión
  pendingReview,
  
  /// Documento listo para envío
  readyToSubmit,
  
  /// Documento enviado exitosamente
  submitted,
  
  /// Error en el envío
  error,
}

/// Modelo principal de documento
class Document {
  /// Identificador único del documento
  final String id;
  
  /// ID de la tienda
  final String storeId;
  
  /// Nombre de la tienda
  final String storeName;
  
  /// Municipio donde se encuentra la tienda
  final String municipality;
  
  /// Notas adicionales sobre el documento
  final String notes;
  
  /// Lista de páginas capturadas
  final List<CapturedPage> pages;
  
  /// Estado actual del documento
  final DocumentStatus status;
  
  /// Fecha de creación del documento
  final DateTime createdAt;
  
  /// Fecha de última actualización
  final DateTime updatedAt;
  
  /// Mensaje de error (si aplica)
  final String? errorMessage;

  Document({
    required this.id,
    required this.storeId,
    required this.storeName,
    required this.municipality,
    this.notes = '',
    this.pages = const [],
    this.status = DocumentStatus.draft,
    required this.createdAt,
    required this.updatedAt,
    this.errorMessage,
  });

  /// Crea un documento vacío para inicialización
  factory Document.empty() {
    final now = DateTime.now();
    return Document(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      storeId: '',
      storeName: '',
      municipality: '',
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Crea una copia del documento con valores modificados
  Document copyWith({
    String? id,
    String? storeId,
    String? storeName,
    String? municipality,
    String? notes,
    List<CapturedPage>? pages,
    DocumentStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? errorMessage,
  }) {
    return Document(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      storeName: storeName ?? this.storeName,
      municipality: municipality ?? this.municipality,
      notes: notes ?? this.notes,
      pages: pages ?? this.pages,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  /// Agrega una nueva página al documento
  Document addPage(CapturedPage page) {
    final updatedPages = List<CapturedPage>.from(pages)..add(page);
    return copyWith(
      pages: updatedPages,
      updatedAt: DateTime.now(),
      status: DocumentStatus.pendingReview,
    );
  }

  /// Reemplaza una página existente
  Document replacePage(String pageId, CapturedPage newPage) {
    final updatedPages = pages.map((p) => 
      p.id == pageId ? newPage : p
    ).toList();
    return copyWith(
      pages: updatedPages,
      updatedAt: DateTime.now(),
    );
  }

  /// Elimina una página del documento
  Document removePage(String pageId) {
    final updatedPages = pages.where((p) => p.id != pageId).toList();
    final newStatus = updatedPages.isEmpty 
      ? DocumentStatus.draft 
      : DocumentStatus.pendingReview;
    return copyWith(
      pages: updatedPages,
      updatedAt: DateTime.now(),
      status: newStatus,
    );
  }

  /// Obtiene el número total de páginas
  int get pageCount => pages.length;

  /// Verifica si el documento tiene páginas
  bool get hasPages => pages.isNotEmpty;

  /// Verifica si todas las páginas están aprobadas
  bool get allPagesApproved => pages.every((p) => p.isApproved);

  /// Convierte el documento a formato JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'storeId': storeId,
      'storeName': storeName,
      'municipality': municipality,
      'notes': notes,
      'pages': pages.map((p) => p.toJson()).toList(),
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'errorMessage': errorMessage,
    };
  }

  /// Crea un documento desde formato JSON
  factory Document.fromJson(Map<String, dynamic> json) {
    return Document(
      id: json['id'] as String,
      storeId: json['storeId'] as String,
      storeName: json['storeName'] as String,
      municipality: json['municipality'] as String,
      notes: json['notes'] as String? ?? '',
      pages: (json['pages'] as List<dynamic>?)
          ?.map((p) => CapturedPage.fromJson(p as Map<String, dynamic>))
          .toList() ?? [],
      status: DocumentStatus.values.byName(json['status'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      errorMessage: json['errorMessage'] as String?,
    );
  }
}
