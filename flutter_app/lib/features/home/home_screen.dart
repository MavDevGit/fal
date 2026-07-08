import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/controllers/app_controller.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/sleek_widgets.dart';
import '../upscaler/tool_upscaler_screen.dart';
import '../bg_remover/tool_background_remover_screen.dart';
import '../outpainting/tool_outpainting_screen.dart';
import '../history/history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _activeTabIndex = 0;
  late TextEditingController _falKeyCtrl;
  late TextEditingController _geminiKeyCtrl;

  @override
  void initState() {
    super.initState();
    final ctrl = context.read<AppController>();
    _falKeyCtrl = TextEditingController(text: ctrl.falApiKey);
    _geminiKeyCtrl = TextEditingController(text: ctrl.geminiApiKey);
  }

  @override
  void dispose() {
    _falKeyCtrl.dispose();
    _geminiKeyCtrl.dispose();
    super.dispose();
  }

  void _saveKeys() {
    context.read<AppController>().saveApiKeys(_falKeyCtrl.text, _geminiKeyCtrl.text);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('API Keys guardadas correctamente en el almacenamiento seguro.'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showApiKeysDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadii.radiusXl),
        title: const Row(
          children: [
            Icon(Icons.vpn_key, color: AppColors.primary),
            SizedBox(width: 10),
            Text('Configurar API Keys', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _falKeyCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Fal.ai API Key',
                prefixIcon: Icon(Icons.key),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _geminiKeyCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Gemini API Key',
                prefixIcon: Icon(Icons.auto_fix_high),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              _saveKeys();
              Navigator.pop(ctx);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  String _getTitle() {
    switch (_activeTabIndex) {
      case 0:
        return 'SeedVR2 Upscaler';
      case 1:
        return 'Bria Background Remover';
      case 2:
        return 'Kontext Image Outpainting';
      case 3:
        return 'Historial de Creaciones';
      default:
        return 'Fal.ai Studio';
    }
  }

  Widget _buildCurrentScreen() {
    switch (_activeTabIndex) {
      case 0:
        return const ToolUpscalerScreen(key: ValueKey(0));
      case 1:
        return const ToolBackgroundRemoverScreen(key: ValueKey(1));
      case 2:
        return const ToolOutpaintingScreen(key: ValueKey(2));
      case 3:
        return const HistoryScreen(key: ValueKey(3));
      default:
        return const ToolUpscalerScreen(key: ValueKey(0));
    }
  }

  Widget _buildDrawerItem({
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
    required String badge,
  }) {
    final isSelected = _activeTabIndex == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: () {
        setState(() => _activeTabIndex = index);
        if (MediaQuery.of(context).size.width < 900) {
          Navigator.of(context).pop();
        }
      },
      borderRadius: AppRadii.radiusLg,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 14),
        decoration: BoxDecoration(
          gradient: isSelected ? AppColors.emeraldGradient : null,
          color: isSelected
              ? null
              : (isDark ? Colors.transparent : Colors.transparent),
          borderRadius: AppRadii.radiusLg,
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05)),
          ),
          boxShadow: isSelected ? [AppShadows.glowPrimary] : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 24,
              color: isSelected ? Colors.white : (isDark ? Colors.grey[300] : Colors.grey[800]),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? Colors.white : (isDark ? Colors.white : Colors.black87),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected ? Colors.white70 : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.black.withValues(alpha: 0.25)
                    : (isDark ? AppColors.darkDivider : Colors.grey[200]),
                borderRadius: AppRadii.radiusSm,
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar(BuildContext context, bool isDark) {
    return Container(
      color: isDark ? AppColors.darkSidebar : AppColors.lightSidebar,
      child: SafeArea(
        child: Column(
          children: [
            // Logo / Brand Header
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      gradient: AppColors.brandGradient,
                      borderRadius: AppRadii.radiusLg,
                      boxShadow: [AppShadows.glowPrimary],
                    ),
                    child: const Icon(Icons.auto_awesome_mosaic, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('FAL STUDIO', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1.2)),
                        SizedBox(height: 2),
                        Text('AI Multimedia Suite', style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // Navigation List
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 12, bottom: 10),
                    child: Text('HERRAMIENTAS IA', style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                  ),
                  _buildDrawerItem(
                    index: 0,
                    icon: Icons.auto_fix_high,
                    title: 'SeedVR2 Upscaler',
                    subtitle: 'Escalado 4K/8K',
                    badge: '2x-10x',
                  ),
                  const SizedBox(height: 10),
                  _buildDrawerItem(
                    index: 1,
                    icon: Icons.wallpaper,
                    title: 'Bria BG Remover',
                    subtitle: 'Fondo transparente',
                    badge: 'RMBG 2',
                  ),
                  const SizedBox(height: 10),
                  _buildDrawerItem(
                    index: 2,
                    icon: Icons.auto_awesome,
                    title: 'Kontext Outpaint',
                    subtitle: 'Expansión de lienzo',
                    badge: 'Flux Dev',
                  ),
                  const SizedBox(height: 10),
                  _buildDrawerItem(
                    index: 3,
                    icon: Icons.history,
                    title: 'Historial',
                    subtitle: 'Archivos procesados',
                    badge: '${context.watch<AppController>().history.length}',
                  ),
                ],
              ),
            ),

            // Footer / Settings Section
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.03),
                border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
              ),
              child: Column(
                children: [
                  // API Key Status Box
                  InkWell(
                    onTap: _showApiKeysDialog,
                    borderRadius: AppRadii.radiusMd,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkDivider : Colors.white,
                        borderRadius: AppRadii.radiusMd,
                        border: Border.all(
                          color: context.watch<AppController>().falApiKey.isNotEmpty
                              ? AppColors.primary.withValues(alpha: 0.5)
                              : AppColors.error.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.vpn_key,
                            size: 18,
                            color: context.watch<AppController>().falApiKey.isNotEmpty
                                ? AppColors.primary
                                : AppColors.error,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('API Keys Fal & Gemini', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                Text(
                                  context.watch<AppController>().falApiKey.isNotEmpty ? 'Conectado / Configurado' : 'Falta configurar clave',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: context.watch<AppController>().falApiKey.isNotEmpty ? AppColors.primary : AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.settings, size: 16, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Theme Switch Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.dark_mode_outlined, size: 18, color: Colors.grey),
                          SizedBox(width: 8),
                          Text('Modo Oscuro Cyber', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      Switch(
                        value: isDark,
                        activeTrackColor: const Color(0xFF00C880),
                        onChanged: (_) => context.read<AppController>().toggleTheme(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appCtrl = context.watch<AppController>();
    final isDark = appCtrl.isDarkMode;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 900;

          return Scaffold(
            drawer: isDesktop ? null : Drawer(child: _buildSidebar(context, isDark)),
            body: AmbientGlowBackground(
              child: Row(
                children: [
                  if (isDesktop) ...[
                    SizedBox(
                      width: 280,
                      child: _buildSidebar(context, isDark),
                    ),
                    Container(width: 1, color: isDark ? Colors.white10 : Colors.black12),
                  ],
                  Expanded(
                    child: Column(
                      children: [
                        // Clean Top Header Bar for Content Area with SafeArea
                        SafeArea(
                          bottom: false,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isDesktop ? 24 : 24,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: isDesktop ? null : (isDark ? AppColors.darkBg : AppColors.lightBg),
                              border: isDesktop
                                  ? Border(bottom: BorderSide(color: isDark ? Colors.white10 : AppColors.lightDivider))
                                  : null, // Sin línea negra inferior en móvil
                            ),
                            child: Row(
                              children: [
                                if (!isDesktop)
                                  Builder(
                                    builder: (ctx) => IconButton(
                                      icon: Icon(Icons.menu, color: isDark ? Colors.white : AppColors.lightTextPrimary),
                                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                                    ),
                                  ),
                                if (!isDesktop) const SizedBox(width: 8),
                                Text(
                                  _getTitle(),
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600, // Semibold
                                    color: isDark ? Colors.white : AppColors.lightTextPrimary,
                                  ),
                                ),
                                const Spacer(),
                                if (isDesktop) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: AppRadii.radiusXl,
                                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.bolt, size: 14, color: AppColors.primary),
                                        SizedBox(width: 6),
                                        Text('Acelerado por GPU Fal.ai', style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                                ] else ...[
                                  IconButton(
                                    icon: Icon(
                                      isDark ? Icons.light_mode_outlined : Icons.nightlight_round_outlined,
                                      color: isDark ? Colors.white : AppColors.lightTextPrimary,
                                    ),
                                    onPressed: () => appCtrl.toggleTheme(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        // Tool Screen Area - Sin animaciones de transición para máxima velocidad
                        Expanded(
                          child: _buildCurrentScreen(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

