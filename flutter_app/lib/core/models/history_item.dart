import 'dart:convert';
import 'dart:typed_data';

class HistoryItem {
  final String id;
  final String toolName;
  final String fileName;
  final int timestamp;
  final String resultUrl;
  final String thumbnailBase64;
  final String details;
  Uint8List? resultBytes; // Opcional temporal en memoria para descarga rápida si acabamos de procesar

  HistoryItem({
    required this.id,
    required this.toolName,
    required this.fileName,
    required this.timestamp,
    required this.resultUrl,
    required this.thumbnailBase64,
    required this.details,
    this.resultBytes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'toolName': toolName,
      'fileName': fileName,
      'timestamp': timestamp,
      'resultUrl': resultUrl,
      'thumbnailBase64': thumbnailBase64,
      'details': details,
    };
  }

  factory HistoryItem.fromMap(Map<String, dynamic> map) {
    return HistoryItem(
      id: map['id']?.toString() ?? '',
      toolName: map['toolName']?.toString() ?? '',
      fileName: map['fileName']?.toString() ?? '',
      timestamp: map['timestamp'] is int ? map['timestamp'] as int : int.tryParse(map['timestamp']?.toString() ?? '0') ?? 0,
      resultUrl: map['resultUrl']?.toString() ?? '',
      thumbnailBase64: map['thumbnailBase64']?.toString() ?? '',
      details: map['details']?.toString() ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory HistoryItem.fromJson(String source) => HistoryItem.fromMap(json.decode(source) as Map<String, dynamic>);
}
