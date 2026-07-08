import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiApiService {
  static Future<String> generatePrompt({
    required String apiKey,
    required Uint8List imageBytes,
    required String mimeType,
  }) async {
    if (apiKey.isEmpty) {
      throw Exception('Por favor, ingresa tu API Key de Gemini en la barra superior primero.');
    }

    try {
      final model = GenerativeModel(
        model: 'gemini-2.5-flash',
        apiKey: apiKey,
      );
      
      const promptText = 'Describe the visual elements of this image in extreme detail. Focus on the art style, environment, lighting, character details, and textures. Return only a comma-separated descriptive prompt. Do not include introductory text.';
      
      final response = await model.generateContent([
        Content.multi([
          TextPart(promptText),
          DataPart(mimeType, imageBytes),
        ])
      ]);

      return response.text?.trim() ?? '';
    } catch (e) {
      throw Exception('Error al generar el prompt con Gemini: $e');
    }
  }
}
