import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_saver/file_saver.dart';
import 'package:archive/archive.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import '../../core/controllers/app_controller.dart';
import '../../core/services/fal_api_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/sleek_widgets.dart';
import '../../core/models/history_item.dart';

class BgRemoveItem {
  final XFile file;
  final Uint8List bytes;
  String status; // 'idle', 'loading', 'done', 'error'
  String statusMsg;
  Uint8List? resultBytes;

  BgRemoveItem({
    required this.file,
    required this.bytes,
    this.status = 'idle',
    this.statusMsg = '',
    this.resultBytes,
  });
}

class CheckerboardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const double squareSize = 12.0;
    final paint1 = Paint()..color = AppColors.darkDivider;
    final paint2 = Paint()..color = AppColors.darkInputFill;

    for (double y = 0; y < size.height; y += squareSize) {
      for (double x = 0; x < size.width; x += squareSize) {
        final bool isEven = ((x / squareSize).floor() + (y / squareSize).floor()) % 2 == 0;
        canvas.drawRect(
          Rect.fromLTWH(x, y, squareSize, squareSize),
          isEven ? paint1 : paint2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ToolBackgroundRemoverScreen extends StatefulWidget {
  const ToolBackgroundRemoverScreen({super.key});

  @override
  State<ToolBackgroundRemoverScreen> createState() => _ToolBackgroundRemoverScreenState();
}

class _ToolBackgroundRemoverScreenState extends State<ToolBackgroundRemoverScreen> {
  final List<BgRemoveItem> _files = [];
  bool _isProcessing = false;
  bool _isZipping = false;
  bool _isDragging = false;

  Future<void> _handleXFiles(List<XFile> files) async {
    if (files.isEmpty) return;
    for (final file in files) {
      final ext = file.name.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) continue;

      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() {
          _files.add(BgRemoveItem(
            file: file,
            bytes: bytes,
          ));
        });
      }
    }
  }

  Future<void> _pickFiles() async {
    final picker = ImagePicker();
    final result = await picker.pickMultiImage();
    if (result.isNotEmpty) {
      await _handleXFiles(result);
    }
  }

  void _onDragDone(DropDoneDetails details) async {
    setState(() => _isDragging = false);
    if (details.files.isNotEmpty) {
      await _handleXFiles(details.files);
    }
  }

  void _removeFile(int index) {
    setState(() => _files.removeAt(index));
  }

  Future<void> _processImage(BgRemoveItem item, int index) async {
    setState(() {
      item.status = 'loading';
      item.statusMsg = 'Preparando...';
    });

    final apiKey = context.read<AppController>().falApiKey;
    if (apiKey.isEmpty) {
      setState(() {
        item.status = 'error';
        item.statusMsg = 'API Key no configurada.';
      });
      return;
    }

    try {
      final base64Str = base64Encode(item.bytes);
      final ext = item.file.name.split('.').last.toLowerCase();
      final mime = ext == 'jpg' || ext == 'jpeg' ? 'image/jpeg' : (ext == 'webp' ? 'image/webp' : 'image/png');
      final dataUrl = 'data:$mime;base64,$base64Str';

      setState(() => item.statusMsg = 'Iniciando Bria RMBG...');

      final result = await FalApiService.subscribe(
        apiKey: apiKey,
        modelId: 'fal-ai/bria/background/remove',
        input: {'image_url': dataUrl},
        onQueueUpdate: (status, logs) {
          if (mounted && status == 'IN_PROGRESS') {
            setState(() => item.statusMsg = logs.isNotEmpty ? logs.last : 'Recortando Fondo...');
          }
        },
      );

      final imageUrl = FalApiService.extractImageUrl(result);
      if (imageUrl.isEmpty) throw Exception('No se recibió la URL de la imagen. Respuesta de Fal.ai: ${jsonEncode(result)}');

      setState(() => item.statusMsg = 'Descargando...');
      final imgRes = await http.get(Uri.parse(imageUrl));
      if (imgRes.statusCode != 200) throw Exception('Error descargando imagen resultante.');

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
          item.status = 'done';
          item.statusMsg = 'Completado';
          item.resultBytes = imgRes.bodyBytes;
        });
        context.read<AppController>().addHistoryItem(
          HistoryItem(
            id: '${DateTime.now().millisecondsSinceEpoch}_${item.file.name}',
            toolName: 'Bria BG Remover',
            fileName: item.file.name,
            timestamp: DateTime.now().millisecondsSinceEpoch,
            resultUrl: imageUrl,
            thumbnailBase64: thumbBase64,
            details: 'Fondo Transparente (RMBG 2.0)',
            resultBytes: imgRes.bodyBytes,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          item.status = 'error';
          item.statusMsg = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  Future<void> _startBatch() async {
    if (_files.isEmpty) return;
    setState(() => _isProcessing = true);

    final pending = _files.asMap().entries.where((e) => e.value.status != 'done');
    await Future.wait(pending.map((e) => _processImage(e.value, e.key)));

    if (mounted) {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _downloadItem(BgRemoveItem item) async {
    if (item.resultBytes == null) return;
    try {
      final origName = item.file.name.replaceAll(RegExp(r'\.[^/.]+$'), '');
      await FileSaver.instance.saveFile(
        name: 'nobg_$origName',
        bytes: item.resultBytes!,
        fileExtension: 'png',
        mimeType: MimeType.png,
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

  Future<void> _downloadAllZip() async {
    final completed = _files.where((f) => f.status == 'done' && f.resultBytes != null).toList();
    if (completed.isEmpty) return;

    setState(() => _isZipping = true);
    try {
      final archive = Archive();
      for (int i = 0; i < completed.length; i++) {
        final item = completed[i];
        final origName = item.file.name.replaceAll(RegExp(r'\.[^/.]+$'), '');
        final filename = 'nobg_${origName}_${i + 1}.png';
        archive.addFile(ArchiveFile(filename, item.resultBytes!.length, item.resultBytes!));
      }

      final zipBytes = ZipEncoder().encode(archive);
      await FileSaver.instance.saveFile(
        name: 'nobg_batch_${DateTime.now().millisecondsSinceEpoch}',
        bytes: Uint8List.fromList(zipBytes),
        fileExtension: 'zip',
        mimeType: MimeType.zip,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Archivo ZIP descargado con éxito!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error creando/descargando ZIP: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isZipping = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = _files.where((f) => f.status == 'done').length;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        if (isDesktop) {
          return _buildDesktopLayout(context, isDark, completedCount);
        } else {
          return _buildMobileLayout(context, isDark, completedCount, constraints);
        }
      },
    );
  }

  /// 🖥️ FASE 2: Diseño de Escritorio (Dual-Pane / Split Studio)
  Widget _buildDesktopLayout(BuildContext context, bool isDark, int completedCount) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Panel Izquierdo: Configuración & Acciones (420 px)
        Container(
          width: 420,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkPaper : Colors.white,
            border: Border(
              right: BorderSide(color: isDark ? Colors.white10 : AppColors.lightDivider, width: 1),
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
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
                      child: const Icon(Icons.layers_clear_outlined, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Recorte de Fondo IA',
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

                ModernCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified_outlined, size: 18, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Modelo de Precisión',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : AppColors.lightTextPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.primary.withValues(alpha: 0.15) : AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.auto_awesome, size: 16, color: AppColors.primary),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text('Bria RMBG 2.0 (Recortes de cabello y bordes complejos en 4K)', style: TextStyle(fontSize: 13, color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                ModernCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Formato de resultado',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : AppColors.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Las imágenes con fondo eliminado se exportan en formato PNG con transparencia alfa nativa para garantizar máxima versatilidad.',
                        style: TextStyle(fontSize: 13, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                PrimaryButton(
                  label: '⚡ Quitar Fondo en Lote',
                  isLoading: _isProcessing,
                  onPressed: _files.isEmpty || _isProcessing ? null : _startBatch,
                ),

                if (completedCount > 0) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary, width: 1.5),
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: _isZipping
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                        : const Icon(Icons.download_rounded, size: 20),
                    label: Text(
                      _isZipping ? 'Comprimiendo ZIP...' : 'Descargar Todas ($completedCount en ZIP)',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    onPressed: _isZipping || _isProcessing ? null : _downloadAllZip,
                  ),
                ],

                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shield_outlined, size: 14, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                    const SizedBox(width: 6),
                    Text(
                      'Privacidad 100% garantizada',
                      style: TextStyle(fontSize: 12, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Panel Derecho: Workspace + DropTarget
        Expanded(
          child: DropTarget(
            onDragDone: _onDragDone,
            onDragEntered: (detail) => setState(() => _isDragging = true),
            onDragExited: (detail) => setState(() => _isDragging = false),
            child: Container(
              color: isDark ? AppColors.darkBg : AppColors.lightBg,
              padding: const EdgeInsets.all(32),
              child: Stack(
                children: [
                  if (_files.isEmpty)
                    Center(
                      child: InkWell(
                        onTap: _pickFiles,
                        borderRadius: BorderRadius.circular(28),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: double.infinity,
                          constraints: const BoxConstraints(maxWidth: 680),
                          padding: const EdgeInsets.symmetric(vertical: 70, horizontal: 40),
                          decoration: BoxDecoration(
                            color: _isDragging
                                ? AppColors.primary.withValues(alpha: 0.1)
                                : (isDark ? AppColors.darkPaper : Colors.white),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: _isDragging ? AppColors.primary : AppColors.primary.withValues(alpha: 0.35),
                              width: _isDragging ? 2.5 : 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: _isDragging ? 0.15 : 0.04),
                                blurRadius: _isDragging ? 30 : 20,
                                offset: const Offset(0, 8),
                              )
                            ],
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
                                  _isDragging ? Icons.file_download : Icons.cloud_upload_outlined,
                                  size: 56,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                _isDragging ? '¡Suelta las imágenes aquí!' : 'Arrastra imágenes o fotos desde Windows aquí',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : AppColors.lightTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'O haz clic para explorar • Lotes ilimitados con modelo Bria RMBG 2.0',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 15, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cola de recortes (${_files.length})',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : AppColors.lightTextPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _isDragging
                                      ? '⚡ Suelta ahora para añadir a la cola'
                                      : '$completedCount recortados • Arrastra más archivos para añadir al lote',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _isDragging ? AppColors.primary : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                                    fontWeight: _isDragging ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryLight,
                                    foregroundColor: AppColors.primaryDark,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                                  label: const Text('Añadir más', style: TextStyle(fontWeight: FontWeight.w600)),
                                  onPressed: _pickFiles,
                                ),
                                const SizedBox(width: 12),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                  ),
                                  icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                                  label: const Text('Limpiar cola'),
                                  onPressed: () => setState(() => _files.clear()),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        Expanded(
                          child: GridView.builder(
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 280,
                              mainAxisSpacing: 20,
                              crossAxisSpacing: 20,
                              childAspectRatio: 0.85,
                            ),
                            itemCount: _files.length,
                            itemBuilder: (context, index) {
                              final item = _files[index];
                              return Container(
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.darkPaper : Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: isDark ? Colors.white12 : AppColors.lightDivider),
                                  boxShadow: isDark ? null : [AppShadows.modernCardLight],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            CustomPaint(
                                              painter: CheckerboardPainter(),
                                              child: Padding(
                                                padding: const EdgeInsets.all(8.0),
                                                child: Image.memory(
                                                  item.resultBytes ?? item.bytes,
                                                  fit: BoxFit.contain,
                                                ),
                                              ),
                                            ),
                                            if (item.status == 'loading')
                                              Container(
                                                color: Colors.black.withValues(alpha: 0.75),
                                                alignment: Alignment.center,
                                                child: Column(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    const CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5),
                                                    const SizedBox(height: 10),
                                                    Text(item.statusMsg, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                                  ],
                                                ),
                                              ),
                                            Positioned(
                                              top: 8,
                                              right: 8,
                                              child: InkWell(
                                                onTap: () => _removeFile(index),
                                                child: Container(
                                                  padding: const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), shape: BoxShape.circle),
                                                  child: const Icon(Icons.close, size: 14, color: Colors.white),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(item.file.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              _buildStatusBadge(item),
                                            ],
                                          ),
                                          if (item.status == 'done') ...[
                                            const SizedBox(height: 10),
                                            SizedBox(
                                              width: double.infinity,
                                              child: ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: AppColors.primary,
                                                  foregroundColor: Colors.white,
                                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                  elevation: 0,
                                                ),
                                                icon: const Icon(Icons.download_rounded, size: 16),
                                                label: const Text('Descargar PNG', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                                onPressed: () => _downloadItem(item),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                  if (_isDragging && _files.isNotEmpty)
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.primary, width: 3),
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 20)],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.cloud_upload, color: Colors.white, size: 28),
                            SizedBox(width: 12),
                            Text('⚡ Suelta las imágenes para recortar el fondo', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 📱 FASE 1 & Móvil/Estrecho: Diseño Centrado en Columna con soporte de DropTarget
  Widget _buildMobileLayout(BuildContext context, bool isDark, int completedCount, BoxConstraints constraints) {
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
                ModernUploadArea(
                  onTap: _pickFiles,
                  title: _isDragging ? '⚡ Suelta para quitar fondo' : 'Subir imagen para recorte',
                  subtitle: 'Arrastra o toca para cargar',
                  formatsText: 'JPG, PNG, WebP • Lotes ilimitados',
                ),

                if (_files.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildFilesQueueList(isDark),
                ],

                const SizedBox(height: 24),

                ModernCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified_outlined, size: 20, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Modelo Bria RMBG 2.0',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : AppColors.lightTextPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Elimina fondos al instante conservando cabellos, transiciones y bordes con transparencia PNG nítida.',
                        style: TextStyle(fontSize: 14, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                PrimaryButton(
                  label: '⚡ Quitar Fondo en Lote',
                  isLoading: _isProcessing,
                  onPressed: _files.isEmpty || _isProcessing ? null : _startBatch,
                ),

                if (completedCount > 0) ...[
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary, width: 1.5),
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: _isZipping
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                        : const Icon(Icons.download_rounded, size: 20),
                    label: Text(
                      _isZipping ? 'Comprimiendo ZIP...' : 'Descargar Todas ($completedCount en ZIP)',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    onPressed: _isZipping || _isProcessing ? null : _downloadAllZip,
                  ),
                ],

                const SizedBox(height: 18),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shield_outlined, size: 16, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                    const SizedBox(width: 6),
                    Text(
                      'Tus imágenes se procesan de forma segura y privada.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilesQueueList(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Cola de procesamiento (${_files.length})',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : AppColors.lightTextPrimary,
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() => _files.clear()),
              icon: const Icon(Icons.delete_sweep_outlined, size: 18, color: AppColors.error),
              label: const Text('Limpiar todo', style: TextStyle(color: AppColors.error, fontSize: 13, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _files.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = _files[index];
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkPaper : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: isDark ? Colors.white12 : AppColors.lightDivider),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 54,
                      height: 54,
                      child: CustomPaint(
                        painter: CheckerboardPainter(),
                        child: Image.memory(item.resultBytes ?? item.bytes, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: isDark ? Colors.white : AppColors.lightTextPrimary),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            _buildStatusBadge(item),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (item.status == 'done') ...[
                    IconButton(
                      icon: const Icon(Icons.download_rounded, color: AppColors.primary),
                      tooltip: 'Descargar resultado',
                      onPressed: () => _downloadItem(item),
                    ),
                  ],
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: isDark ? Colors.white54 : Colors.black45, size: 20),
                    onPressed: () => _removeFile(index),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildStatusBadge(BgRemoveItem item) {
    if (item.status == 'loading') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
          const SizedBox(width: 6),
          Text(item.statusMsg.isNotEmpty ? item.statusMsg : 'Procesando...', style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.bold)),
        ],
      );
    } else if (item.status == 'done') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(6)),
        child: const Text('Recorte completado', style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.bold)),
      );
    } else if (item.status == 'error') {
      return Flexible(
        child: Text('Error: ${item.statusMsg}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.w600)),
      );
    }
    return const Text('Listo para recorte', style: TextStyle(fontSize: 11, color: Colors.grey));
  }
}
