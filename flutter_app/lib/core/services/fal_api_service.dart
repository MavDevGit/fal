import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

typedef QueueUpdateCallback = void Function(String status, List<String> logs);

class FalApiService {
  static const String _queueBaseUrl = 'https://queue.fal.run';

  static Future<Map<String, dynamic>> subscribe({
    required String apiKey,
    required String modelId,
    required Map<String, dynamic> input,
    QueueUpdateCallback? onQueueUpdate,
  }) async {
    if (apiKey.isEmpty) {
      throw Exception('Por favor, configura tu API Key de Fal.ai en la barra superior primero.');
    }

    final headers = {
      'Authorization': 'Key $apiKey',
      'Content-Type': 'application/json',
    };

    // 1. Submit Request
    final submitUrl = Uri.parse('$_queueBaseUrl/$modelId');
    final submitRes = await http.post(
      submitUrl,
      headers: headers,
      body: jsonEncode(input),
    );

    if (submitRes.statusCode != 200 && submitRes.statusCode != 201 && submitRes.statusCode != 202) {
      throw Exception('Error al iniciar solicitud en Fal.ai (${submitRes.statusCode}): ${submitRes.body}');
    }

    final submitData = jsonDecode(submitRes.body) as Map<String, dynamic>;
    final requestId = submitData['request_id'] as String;
    final statusUrlStr = submitData['status_url'] as String? ?? '$_queueBaseUrl/$modelId/requests/$requestId/status';
    final responseUrlStr = submitData['response_url'] as String? ?? '$_queueBaseUrl/$modelId/requests/$requestId';

    // 2. Poll Status
    String status = 'IN_QUEUE';
    while (status == 'IN_QUEUE' || status == 'IN_PROGRESS') {
      await Future.delayed(const Duration(milliseconds: 1000));
      final statusUrl = Uri.parse('$statusUrlStr?logs=1');
      final statusRes = await http.get(statusUrl, headers: headers);

      if (statusRes.statusCode == 200) {
        final statusData = jsonDecode(statusRes.body) as Map<String, dynamic>;
        status = statusData['status'] as String? ?? status;

        if (onQueueUpdate != null && statusData['logs'] != null) {
          final logsList = (statusData['logs'] as List)
              .map((l) => (l as Map<String, dynamic>)['message']?.toString() ?? '')
              .where((m) => m.isNotEmpty)
              .toList();
          onQueueUpdate(status, logsList);
        }
      } else {
        // Obviar errores temporales de red durante el polling
      }
    }

    if (status != 'COMPLETED') {
      throw Exception('El processing falló o fue cancelado. Estado: $status');
    }

    // 3. Fetch Result
    final responseUrl = Uri.parse(responseUrlStr);
    final resultRes = await http.get(responseUrl, headers: headers);

    if (resultRes.statusCode != 200) {
      throw Exception('Error al obtener resultado final (${resultRes.statusCode}): ${resultRes.body}');
    }

    return jsonDecode(resultRes.body) as Map<String, dynamic>;
  }

  // Helper para restaurar canal Alfa en Upscaler
  static Future<Uint8List> preserveAlpha({
    required Uint8List originalBytes,
    required Uint8List upscaledBytes,
  }) async {
    final origImg = img.decodeImage(originalBytes);
    final upscaledImg = img.decodeImage(upscaledBytes);

    if (origImg == null || upscaledImg == null) return upscaledBytes;

    final resizedOrig = img.copyResize(
      origImg,
      width: upscaledImg.width,
      height: upscaledImg.height,
      interpolation: img.Interpolation.linear,
    );

    for (int y = 0; y < upscaledImg.height; y++) {
      for (int x = 0; x < upscaledImg.width; x++) {
        final origPixel = resizedOrig.getPixel(x, y);
        final upscaledPixel = upscaledImg.getPixel(x, y);
        upscaledImg.setPixelRgba(
          x,
          y,
          upscaledPixel.r,
          upscaledPixel.g,
          upscaledPixel.b,
          origPixel.a,
        );
      }
    }

    return Uint8List.fromList(img.encodePng(upscaledImg));
  }

  // Helper para crear máscara de Outpainting (Blanco para rellenar, Negro en la original)
  static Uint8List createOutpaintMask({
    required int canvasWidth,
    required int canvasHeight,
    required int imageX,
    required int imageY,
    required int imageWidth,
    required int imageHeight,
  }) {
    final mask = img.Image(width: canvasWidth, height: canvasHeight);
    // Rellenar de blanco
    img.fill(mask, color: img.ColorRgb8(255, 255, 255));

    // Dibujar rectángulo negro en la posición de la imagen original
    for (int y = imageY; y < imageY + imageHeight; y++) {
      for (int x = imageX; x < imageX + imageWidth; x++) {
        if (x >= 0 && x < canvasWidth && y >= 0 && y < canvasHeight) {
          mask.setPixelRgb(x, y, 0, 0, 0);
        }
      }
    }

    return Uint8List.fromList(img.encodePng(mask));
  }

  // Helper universal para extraer la URL de la imagen resultante de cualquier estructura JSON de Fal.ai
  static String extractImageUrl(Map<String, dynamic> result) {
    if (result['image'] is Map && result['image']['url'] != null) {
      return result['image']['url'].toString();
    }
    if (result['images'] is List && (result['images'] as List).isNotEmpty) {
      final first = (result['images'] as List).first;
      if (first is Map && first['url'] != null) {
        return first['url'].toString();
      }
    }
    if (result['data'] is Map) {
      final data = result['data'] as Map;
      if (data['image'] is Map && data['image']['url'] != null) {
        return data['image']['url'].toString();
      }
      if (data['images'] is List && (data['images'] as List).isNotEmpty) {
        final first = (data['images'] as List).first;
        if (first is Map && first['url'] != null) {
          return first['url'].toString();
        }
      }
    }
    if (result['output'] is Map) {
      final out = result['output'] as Map;
      if (out['image'] is Map && out['image']['url'] != null) {
        return out['image']['url'].toString();
      }
      if (out['images'] is List && (out['images'] as List).isNotEmpty) {
        final first = (out['images'] as List).first;
        if (first is Map && first['url'] != null) {
          return first['url'].toString();
        }
      }
    }
    if (result['url'] != null && result['url'] is String) {
      return result['url'].toString();
    }
    return '';
  }
}
