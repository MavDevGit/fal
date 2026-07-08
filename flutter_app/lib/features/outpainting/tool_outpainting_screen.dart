import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_saver/file_saver.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import '../../core/controllers/app_controller.dart';
import '../../core/services/fal_api_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/sleek_widgets.dart';
import '../../core/models/history_item.dart';

class ToolOutpaintingScreen extends StatefulWidget {
  const ToolOutpaintingScreen({super.key});

  @override
  State<ToolOutpaintingScreen> createState() => _ToolOutpaintingScreenState();
}

class _ToolOutpaintingScreenState extends State<ToolOutpaintingScreen> {
  XFile? _file;
  Uint8List? _bytes;
  int _origW = 0;
  int _origH = 0;

  String _modelType = 'max'; // 'max' o 'fill'
  final TextEditingController _promptCtrl = TextEditingController();

  // Márgenes porcentuales
  double _leftMargin = 0;
  double _rightMargin = 0;
  double _topMargin = 0;
  double _bottomMargin = 0;

  String _aspectRatio = 'custom';
  String _outputFormat = 'png';

  bool _isProcessing = false;
  String _statusMsg = '';
  Uint8List? _resultBytes;
  bool _isDragging = false;

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleXFile(XFile f) async {
    final ext = f.name.split('.').last.toLowerCase();
    if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) return;

    final bytes = await f.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (mounted) {
      setState(() {
        _file = f;
        _bytes = bytes;
        _origW = decoded?.width ?? 0;
        _origH = decoded?.height ?? 0;
        _resultBytes = null;
        _statusMsg = '';
      });
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final f = await picker.pickImage(source: ImageSource.gallery);
    if (f != null) {
      await _handleXFile(f);
    }
  }

  void _onDragDone(DropDoneDetails details) async {
    setState(() => _isDragging = false);
    if (details.files.isNotEmpty) {
      await _handleXFile(details.files.first);
    }
  }

  void _applyAspectRatio(String ratio) {
    setState(() {
      _aspectRatio = ratio;
      if (ratio == '1:1') {
        _leftMargin = 20; _rightMargin = 20; _topMargin = 20; _bottomMargin = 20;
      } else if (ratio == '16:9') {
        _leftMargin = 40; _rightMargin = 40; _topMargin = 10; _bottomMargin = 10;
      } else if (ratio == '9:16') {
        _leftMargin = 10; _rightMargin = 10; _topMargin = 40; _bottomMargin = 40;
      }
    });
  }

  Future<void> _startOutpainting() async {
    if (_bytes == null || _file == null) return;

    final apiKey = context.read<AppController>().falApiKey;
    if (apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Configura tu API Key de Fal.ai primero.')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _statusMsg = 'Subiendo imagen base...';
      _resultBytes = null;
    });

    try {
      final base64Str = base64Encode(_bytes!);
      final ext = _file!.name.split('.').last.toLowerCase();
      final mime = ext == 'jpg' || ext == 'jpeg' ? 'image/jpeg' : (ext == 'webp' ? 'image/webp' : 'image/png');
      final dataUrl = 'data:$mime;base64,$base64Str';

      final endpoint = _modelType == 'max'
          ? 'fal-ai/flux/dev/image-to-image/outpaint'
          : 'fal-ai/flux-general/image-to-image/outpaint';

      final inputParams = <String, dynamic>{
        'image_url': dataUrl,
        'output_format': _outputFormat,
        if (_promptCtrl.text.trim().isNotEmpty) 'prompt': _promptCtrl.text.trim(),
      };

      if (_leftMargin > 0 || _rightMargin > 0 || _topMargin > 0 || _bottomMargin > 0) {
        inputParams['left'] = _leftMargin.toInt();
        inputParams['right'] = _rightMargin.toInt();
        inputParams['top'] = _topMargin.toInt();
        inputParams['bottom'] = _bottomMargin.toInt();
      }

      setState(() => _statusMsg = 'Ejecutando Kontext Outpainting...');

      final result = await FalApiService.subscribe(
        apiKey: apiKey,
        modelId: endpoint,
        input: inputParams,
        onQueueUpdate: (status, logs) {
          if (mounted && status == 'IN_PROGRESS') {
            setState(() => _statusMsg = logs.isNotEmpty ? logs.last : 'Generando expansión...');
          }
        },
      );

      final imageUrl = FalApiService.extractImageUrl(result);
      if (imageUrl.isEmpty) throw Exception('No se recibió la URL de la imagen expandida. Respuesta de Fal.ai: ${jsonEncode(result)}');

      setState(() => _statusMsg = 'Descargando resultado...');
      final imgRes = await http.get(Uri.parse(imageUrl));
      if (imgRes.statusCode != 200) throw Exception('Error al descargar la imagen.');

      String thumbBase64 = '';
      try {
        final decoded = img.decodeImage(imgRes.bodyBytes);
        if (decoded != null) {
          final resized = img.copyResize(decoded, width: 150);
          thumbBase64 = base64Encode(img.encodeJpg(resized, quality: 60));
        }
      } catch (_) {}

      if (mounted) {
        setState(() {
          _resultBytes = imgRes.bodyBytes;
          _isProcessing = false;
        });
        context.read<AppController>().addHistoryItem(
          HistoryItem(
            id: '${DateTime.now().millisecondsSinceEpoch}_${_file?.name ?? 'outpaint.png'}',
            toolName: 'Kontext Outpaint',
            fileName: _file?.name ?? 'outpaint.png',
            timestamp: DateTime.now().millisecondsSinceEpoch,
            resultUrl: imageUrl,
            thumbnailBase64: thumbBase64,
            details: 'Lienzo Expandido (Flux Dev)',
            resultBytes: imgRes.bodyBytes,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _statusMsg = 'Error: ${e.toString().replaceAll('Exception: ', '')}';
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_statusMsg)));
      }
    }
  }

  Future<void> _downloadResult() async {
    if (_resultBytes == null || _file == null) return;
    try {
      final origName = _file!.name.replaceAll(RegExp(r'\.[^/.]+$'), '');
      await FileSaver.instance.saveFile(
        name: 'outpainted_$origName',
        bytes: _resultBytes!,
        fileExtension: _outputFormat,
        mimeType: _outputFormat == 'png' ? MimeType.png : (_outputFormat == 'jpeg' ? MimeType.jpeg : MimeType.webp),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Imagen descargada con éxito!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al descargar: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        if (isDesktop) {
          return _buildDesktopLayout(context, isDark);
        } else {
          return _buildMobileLayout(context, isDark, constraints);
        }
      },
    );
  }

  /// 🖥️ FASE 2: Diseño de Escritorio (Dual-Pane / Split Studio para Outpainting)
  Widget _buildDesktopLayout(BuildContext context, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Panel Izquierdo: Configuración & Sliders (440 px)
        Container(
          width: 440,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkPaper : Colors.white,
            border: Border(
              right: BorderSide(color: isDark ? Colors.white10 : AppColors.lightDivider, width: 1),
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: _buildControlsPanel(context, isDark),
          ),
        ),

        // Panel Derecho: Workspace + DropTarget para soltar imagen o ver resultado
        Expanded(
          child: DropTarget(
            onDragDone: _onDragDone,
            onDragEntered: (detail) => setState(() => _isDragging = true),
            onDragExited: (detail) => setState(() => _isDragging = false),
            child: Container(
              color: isDark ? AppColors.darkBg : AppColors.lightBg,
              padding: const EdgeInsets.all(32),
              child: _buildWorkspacePanel(context, isDark),
            ),
          ),
        ),
      ],
    );
  }

  /// 📱 FASE 1 & Móvil/Estrecho: Diseño en Columna Centrado con soporte Drag & Drop
  Widget _buildMobileLayout(BuildContext context, bool isDark, BoxConstraints constraints) {
    return DropTarget(
      onDragDone: _onDragDone,
      onDragEntered: (detail) => setState(() => _isDragging = true),
      onDragExited: (detail) => setState(() => _isDragging = false),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: constraints.maxWidth >= 750 ? 36 : 20, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_bytes == null)
                  ModernUploadArea(
                    onTap: _pickImage,
                    title: _isDragging ? '⚡ Suelta aquí la imagen a expandir' : 'Cargar imagen base para Outpainting',
                    subtitle: 'Arrastra desde Windows o toca para seleccionar',
                    formatsText: 'Kontext Outpainting IA • JPG, PNG, WebP',
                  )
                else
                  _buildWorkspacePanel(context, isDark),

                const SizedBox(height: 28),
                ModernCard(
                  padding: const EdgeInsets.all(24),
                  child: _buildControlsPanel(context, isDark),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlsPanel(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.zoom_out_map_rounded, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Parámetros de Expansión',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.lightTextPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        Text(
          'MOTOR IA DE GENERACIÓN',
          style: TextStyle(fontSize: 11, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
        const SizedBox(height: 10),
        ModernSegmentedControl<String>(
          options: const [
            ModernSegmentOption(value: 'max', label: 'Kontext Max (Mejor Calidad)', icon: Icons.auto_awesome),
            ModernSegmentOption(value: 'fill', label: 'Kontext Fill (Ultra Rápido)', icon: Icons.flash_on),
          ],
          selected: _modelType,
          onChanged: (val) => setState(() => _modelType = val),
        ),
        const SizedBox(height: 24),

        Text(
          'PROMPT GUÍA (OPCIONAL)',
          style: TextStyle(fontSize: 11, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _promptCtrl,
          maxLines: 2,
          style: TextStyle(fontSize: 14, color: isDark ? Colors.white : AppColors.lightTextPrimary),
          decoration: InputDecoration(
            hintText: 'Ej: Un bosque místico con neblina dorada y luz suave, sin costuras...',
            prefixIcon: const Icon(Icons.lightbulb_outline, size: 20, color: AppColors.primary),
            filled: true,
            fillColor: isDark ? AppColors.darkInputFill : AppColors.lightInputFill,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 24),

        Text(
          'PRESETS O RELACIÓN DE ASPECTO',
          style: TextStyle(fontSize: 11, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
        const SizedBox(height: 10),
        ModernSegmentedControl<String>(
          options: const [
            ModernSegmentOption(value: 'custom', label: 'Manual'),
            ModernSegmentOption(value: '1:1', label: '1:1'),
            ModernSegmentOption(value: '16:9', label: '16:9'),
            ModernSegmentOption(value: '9:16', label: '9:16'),
          ],
          selected: _aspectRatio,
          onChanged: _applyAspectRatio,
        ),
        const SizedBox(height: 24),

        if (_aspectRatio == 'custom') ...[
          Text(
            'MARGEN DE EXPANSIÓN POR LADO (%)',
            style: TextStyle(fontSize: 11, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, fontWeight: FontWeight.w800, letterSpacing: 1),
          ),
          const SizedBox(height: 12),
          ModernSlider(
            title: 'Margen Izquierdo',
            valueText: '${_leftMargin.toInt()}%',
            description: 'Expansión hacia la izquierda del lienzo.',
            value: _leftMargin,
            min: 0,
            max: 100,
            onChanged: (v) => setState(() => _leftMargin = v),
          ),
          ModernSlider(
            title: 'Margen Superior',
            valueText: '${_topMargin.toInt()}%',
            description: 'Expansión hacia la parte superior del lienzo.',
            value: _topMargin,
            min: 0,
            max: 100,
            onChanged: (v) => setState(() => _topMargin = v),
          ),
          ModernSlider(
            title: 'Margen Derecho',
            valueText: '${_rightMargin.toInt()}%',
            description: 'Expansión hacia la derecha del lienzo.',
            value: _rightMargin,
            min: 0,
            max: 100,
            onChanged: (v) => setState(() => _rightMargin = v),
          ),
          ModernSlider(
            title: 'Margen Inferior',
            valueText: '${_bottomMargin.toInt()}%',
            description: 'Expansión hacia la parte inferior del lienzo.',
            value: _bottomMargin,
            min: 0,
            max: 100,
            onChanged: (v) => setState(() => _bottomMargin = v),
          ),
          const SizedBox(height: 12),
        ],

        Text(
          'FORMATO DE DESCARGA',
          style: TextStyle(fontSize: 11, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary, fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
        const SizedBox(height: 10),
        ModernSegmentedControl<String>(
          options: const [
            ModernSegmentOption(value: 'png', label: 'PNG'),
            ModernSegmentOption(value: 'jpeg', label: 'JPEG'),
            ModernSegmentOption(value: 'webp', label: 'WebP'),
          ],
          selected: _outputFormat,
          onChanged: (val) => setState(() => _outputFormat = val),
        ),
        const SizedBox(height: 32),

        PrimaryButton(
          label: _isProcessing ? _statusMsg : '✨ Generar Outpainting IA',
          isLoading: _isProcessing,
          onPressed: _bytes == null || _isProcessing ? null : _startOutpainting,
        ),

        if (_resultBytes != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            icon: const Icon(Icons.download_rounded, size: 20),
            label: const Text('Descargar Resultado', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            onPressed: _downloadResult,
          ),
        ],
      ],
    );
  }

  Widget _buildWorkspacePanel(BuildContext context, bool isDark) {
    if (_bytes == null) {
      return Center(
        child: InkWell(
          onTap: _pickImage,
          borderRadius: BorderRadius.circular(28),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 680),
            padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
            decoration: BoxDecoration(
              color: _isDragging ? AppColors.primary.withValues(alpha: 0.1) : (isDark ? AppColors.darkPaper : Colors.white),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: _isDragging ? AppColors.primary : AppColors.primary.withValues(alpha: 0.35),
                width: _isDragging ? 2.5 : 1.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(alpha: _isDragging ? 0.25 : 0.12),
                  ),
                  child: Icon(
                    _isDragging ? Icons.file_download : Icons.add_photo_alternate_outlined,
                    size: 56,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  _isDragging ? '¡Suelta la imagen para expandir!' : 'Arrastra una imagen o foto desde Windows',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'O haz clic para explorar • Kontext IA generará los bordes automáticamente',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _resultBytes != null ? 'Resultado Generado vs Original' : 'Imagen Base Seleccionada',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.lightTextPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  _file?.name ?? '',
                  style: TextStyle(fontSize: 13, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                ),
              ],
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                side: BorderSide(color: isDark ? Colors.white24 : AppColors.lightDivider),
              ),
              onPressed: _isProcessing ? null : _pickImage,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Cambiar imagen'),
            ),
          ],
        ),
        const SizedBox(height: 20),

        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkPaper : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: isDark ? Colors.white12 : AppColors.lightDivider),
              boxShadow: isDark ? null : [AppShadows.modernCardLight],
            ),
            padding: const EdgeInsets.all(20),
            child: _resultBytes != null
                ? Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Text('ORIGINAL (${_origW}x$_origH px)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                            const SizedBox(height: 12),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.memory(_bytes!, fit: BoxFit.contain),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, color: isDark ? Colors.white12 : AppColors.lightDivider, margin: const EdgeInsets.symmetric(horizontal: 16)),
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.auto_awesome, color: AppColors.primary, size: 16),
                                const SizedBox(width: 6),
                                Text('EXPANDIDA CON KONTEXT IA (${_modelType.toUpperCase()})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.memory(_resultBytes!, fit: BoxFit.contain),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.memory(_bytes!, fit: BoxFit.contain),
                        ),
                      ),
                      if (_isProcessing)
                        Container(
                          color: Colors.black.withValues(alpha: 0.75),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(color: AppColors.primary, strokeWidth: 3),
                              const SizedBox(height: 16),
                              Text(_statusMsg, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              const Text('El motor de Outpainting de Fal.ai está pintando los bordes...', style: TextStyle(color: Colors.white70, fontSize: 13)),
                            ],
                          ),
                        ),
                      if (_isDragging)
                        Container(
                          color: AppColors.primary.withValues(alpha: 0.85),
                          alignment: Alignment.center,
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.file_download, color: Colors.white, size: 48),
                              SizedBox(height: 14),
                              Text('Suelta la nueva imagen para reemplazar', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
