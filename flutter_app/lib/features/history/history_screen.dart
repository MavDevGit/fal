import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_saver/file_saver.dart';
import 'package:provider/provider.dart';
import '../../core/controllers/app_controller.dart';
import '../../core/models/history_item.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/sleek_widgets.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final Map<String, bool> _downloading = {};

  Future<void> _downloadItem(HistoryItem item) async {
    setState(() => _downloading[item.id] = true);
    try {
      Uint8List bytes;
      if (item.resultBytes != null) {
        bytes = item.resultBytes!;
      } else {
        if (item.resultUrl.isEmpty) {
          throw Exception('URL de imagen no disponible o expirada.');
        }
        final res = await http.get(Uri.parse(item.resultUrl));
        if (res.statusCode != 200) {
          throw Exception('No se pudo descargar el archivo del servidor remota.');
        }
        bytes = res.bodyBytes;
      }

      final ext = item.fileName.split('.').last.toLowerCase();
      final mime = ext == 'jpg' || ext == 'jpeg'
          ? MimeType.jpeg
          : (ext == 'webp' ? MimeType.webp : MimeType.png);

      await FileSaver.instance.saveFile(
        name: 'fal_${item.toolName.toLowerCase().replaceAll(' ', '_')}_${item.fileName.replaceAll(RegExp(r'\.[^/.]+$'), '')}',
        bytes: bytes,
        fileExtension: ext,
        mimeType: mime,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Imagen descargada y guardada con éxito!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al descargar: ${e.toString().replaceAll('Exception: ', '')}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _downloading[item.id] = false);
      }
    }
  }

  String _formatDate(int timestamp) {
    if (timestamp == 0) return 'Fecha desconocida';
    final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hour:$min';
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final history = controller.history;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;
        final maxExtent = isDesktop ? 340.0 : 420.0;

        return Column(
          children: [
            // Header Adaptable
            Container(
              padding: EdgeInsets.symmetric(horizontal: isDesktop ? 36 : 20, vertical: 24),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkPaper : Colors.white,
                border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : AppColors.lightDivider)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.history_rounded, color: AppColors.primary, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Historial de Creaciones IA',
                              style: TextStyle(
                                fontSize: isDesktop ? 24 : 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : AppColors.lightTextPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Revisa, gestiona y vuelve a descargar tus imágenes procesadas con Fal.ai en HD',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (history.isNotEmpty)
                    ElevatedButton.icon(
                      onPressed: () => _showClearConfirmation(context, controller, isDark),
                      icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                      label: const Text('Limpiar Todo'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? AppColors.darkCard : AppColors.primaryLight,
                        foregroundColor: AppColors.error,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                ],
              ),
            ),

            // Contenido
            Expanded(
              child: Container(
                color: isDark ? AppColors.darkBg : AppColors.lightBg,
                child: history.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(32),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 580),
                            child: ModernCard(
                              padding: const EdgeInsets.all(40),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.history_toggle_off, size: 64, color: AppColors.primary),
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                    'Aún no hay creaciones guardadas',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : AppColors.lightTextPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Cuando proceses imágenes en Upscaler, Eliminador de Fondo o Outpainting,\naparecerán aquí automáticamente en alta calidad para descargarlas cuando desees.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1.5,
                                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    : GridView.builder(
                        padding: EdgeInsets.all(isDesktop ? 32 : 20),
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: maxExtent,
                          mainAxisExtent: 330,
                          crossAxisSpacing: isDesktop ? 24 : 16,
                          mainAxisSpacing: isDesktop ? 24 : 16,
                        ),
                        itemCount: history.length,
                        itemBuilder: (context, index) {
                          final item = history[index];
                          final isDownloading = _downloading[item.id] == true;

                          Uint8List? thumbBytes;
                          if (item.thumbnailBase64.isNotEmpty) {
                            try {
                              thumbBytes = base64Decode(item.thumbnailBase64);
                            } catch (_) {}
                          }

                          return Container(
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkPaper : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isDark ? Colors.white12 : AppColors.lightDivider),
                              boxShadow: isDark ? null : [AppShadows.modernCardLight],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Miniatura del historial
                                Expanded(
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      if (thumbBytes != null)
                                        Image.memory(thumbBytes, fit: BoxFit.cover)
                                      else
                                        Container(
                                          color: isDark ? AppColors.darkInputFill : AppColors.lightInputFill,
                                          child: Center(
                                            child: Icon(Icons.image_not_supported_outlined, size: 40, color: isDark ? Colors.white38 : Colors.black26),
                                          ),
                                        ),
                                      Positioned(
                                        top: 12,
                                        left: 12,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius: BorderRadius.circular(20),
                                            boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 8)],
                                          ),
                                          child: Text(
                                            item.toolName,
                                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 10,
                                        right: 10,
                                        child: Material(
                                          color: Colors.black.withValues(alpha: 0.6),
                                          shape: const CircleBorder(),
                                          child: IconButton(
                                            icon: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                            padding: EdgeInsets.zero,
                                            onPressed: () => controller.removeHistoryItem(item.id),
                                            tooltip: 'Eliminar del historial',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Detalles y botón
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.fileName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? Colors.white : AppColors.lightTextPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            _formatDate(item.timestamp),
                                            style: TextStyle(fontSize: 12, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                                          ),
                                          if (item.details.isNotEmpty)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: isDark ? AppColors.primary.withValues(alpha: 0.15) : AppColors.primaryLight,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                item.details,
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: isDownloading ? null : () => _downloadItem(item),
                                          icon: isDownloading
                                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                              : const Icon(Icons.download_rounded, size: 16),
                                          label: Text(isDownloading ? 'Descargando...' : 'Volver a Descargar', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showClearConfirmation(BuildContext context, AppController controller, bool isDark) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDark ? AppColors.darkPaper : Colors.white,
        title: Row(
          children: [
            const Icon(Icons.delete_sweep_rounded, color: AppColors.error),
            const SizedBox(width: 10),
            Text('¿Limpiar historial?', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.lightTextPrimary)),
          ],
        ),
        content: Text(
          'Esta acción eliminará el registro y miniaturas de todas las creaciones pasadas. Los archivos que ya hayas descargado a tu disco duro o celular no se borrarán.',
          style: TextStyle(color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancelar', style: TextStyle(color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              controller.clearHistory();
              Navigator.pop(ctx);
            },
            child: const Text('Sí, limpiar todo', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
