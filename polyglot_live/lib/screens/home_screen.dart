import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../widgets/widgets.dart';

// Importación condicional para web
import 'url_launcher_stub.dart' if (dart.library.html) 'url_launcher_web.dart' as url_helper;

/// Pantalla principal de traducción
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _swapController;

  @override
  void initState() {
    super.initState();
    _swapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    // Inicializar el provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TranslationProvider>().initialize();
    });
  }

  @override
  void dispose() {
    _swapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TranslationProvider>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // App Bar personalizado
            _buildAppBar(context),
            
            // Contenido principal
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    
                    // Selector de idiomas con botón de intercambio
                    _buildLanguageSelector(context, provider),
                    
                    const SizedBox(height: 8),
                    
                    // Indicador de estado
                    _buildStatusIndicator(provider),
                    
                    const SizedBox(height: 8),
                    
                    // Tarjetas de idioma
                    Expanded(
                      child: _buildTranslationCards(context, provider),
                    ),
                    
                    const SizedBox(height: 8),
                    
                    // Botón de micrófono
                    _buildMicrophoneSection(provider),
                    
                    const SizedBox(height: 8),
                    
                    // Footer
                    _buildFooter(context),
                    
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Logo y título
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.secondary,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.translate_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'PolyGlot Live',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Botón de historial
          IconButton(
            onPressed: () => _showHistoryBottomSheet(context),
            icon: const Icon(Icons.history_rounded, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.all(8),
            ),
          ),
          const SizedBox(width: 8),
          // Botón de configuración
          IconButton(
            onPressed: () => _showSettingsBottomSheet(context),
            icon: const Icon(Icons.settings_rounded, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.all(8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageSelector(BuildContext context, TranslationProvider provider) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Idioma origen
          Expanded(
            child: LanguageChip(
              language: provider.sourceLanguage,
              onTap: () => _showLanguagePicker(context, true),
            ),
          ),
          
          // Botón de intercambio
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: RotationTransition(
              turns: Tween(begin: 0.0, end: 0.5).animate(_swapController),
              child: IconButton(
                onPressed: () {
                  _swapController.forward().then((_) {
                    provider.swapLanguages();
                    _swapController.reset();
                  });
                },
                icon: const Icon(Icons.swap_horiz_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          
          // Idioma destino
          Expanded(
            child: LanguageChip(
              language: provider.targetLanguage,
              onTap: () => _showLanguagePicker(context, false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(TranslationProvider provider) {
    if (provider.status == TranslationStatus.idle) {
      return const SizedBox(height: 36);
    }

    Widget indicator;
    
    switch (provider.status) {
      case TranslationStatus.listening:
        indicator = const ListeningIndicator();
        break;
      case TranslationStatus.processing:
      case TranslationStatus.translating:
        indicator = const TranslatingIndicator();
        break;
      case TranslationStatus.speaking:
        indicator = const SpeakingIndicator();
        break;
      case TranslationStatus.error:
        indicator = StatusIndicator(
          message: provider.errorMessage,
          icon: Icons.error_outline,
          color: Theme.of(context).colorScheme.error,
          animate: false,
        );
        break;
      default:
        indicator = const SizedBox.shrink();
    }

    return SizedBox(
      height: 36,
      child: Center(child: indicator),
    ).animate().fadeIn(duration: 200.ms);
  }

  Widget _buildTranslationCards(BuildContext context, TranslationProvider provider) {
    return Column(
      children: [
        // Tarjeta de origen
        Expanded(
          child: LanguageCard(
            language: provider.sourceLanguage,
            text: provider.recognizedText,
            hintText: 'Presiona el micrófono y habla...',
            isSource: true,
            isLoading: false,
            onLanguageTap: () => _showLanguagePicker(context, true),
            onSpeakTap: provider.recognizedText.isNotEmpty
                ? () => provider.speakOriginal()
                : null,
            onCopyTap: provider.recognizedText.isNotEmpty
                ? () => _copyToClipboard(context, provider.recognizedText)
                : null,
          ),
        ),
        
        const SizedBox(height: 8),
        
        // Tarjeta de traducción
        Expanded(
          child: LanguageCard(
            language: provider.targetLanguage,
            text: provider.translatedText,
            hintText: 'La traducción aparecerá aquí...',
            isSource: false,
            isLoading: provider.status == TranslationStatus.translating,
            onLanguageTap: () => _showLanguagePicker(context, false),
            onSpeakTap: provider.translatedText.isNotEmpty
                ? () => provider.speakTranslation()
                : null,
            onCopyTap: provider.translatedText.isNotEmpty
                ? () => _copyToClipboard(context, provider.translatedText)
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildMicrophoneSection(TranslationProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        MicrophoneButton(
          isListening: provider.isListening,
          isEnabled: !provider.isProcessing,
          size: 60,
          onPressed: () {
            if (provider.isListening) {
              provider.stopListening();
            } else {
              provider.startListening();
            }
          },
        ),
        const SizedBox(width: 12),
        Text(
          provider.isListening
              ? 'Toca para detener'
              : 'Toca para hablar',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    final theme = Theme.of(context);
    const websiteUrl = 'https://fabiangonzalez.com.ar';
    
    return InkWell(
      onTap: () async {
        if (kIsWeb) {
          // En web, usar JavaScript directamente
          url_helper.openUrl(websiteUrl);
        } else {
          // En móvil, usar url_launcher
          final uri = Uri.parse(websiteUrl);
          try {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (e) {
            debugPrint('No se pudo abrir el enlace: $e');
          }
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Text(
          'Desarrollado por Fabian Ceferino Gonzalez ®',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.primary,
            decoration: TextDecoration.underline,
            decorationColor: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  void _showLanguagePicker(BuildContext context, bool isSource) {
    final provider = context.read<TranslationProvider>();
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Título
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                isSource ? 'Idioma de origen' : 'Idioma de destino',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // Lista de idiomas
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: SupportedLanguages.all.length,
                itemBuilder: (context, index) {
                  final language = SupportedLanguages.all[index];
                  final isSelected = isSource
                      ? language == provider.sourceLanguage
                      : language == provider.targetLanguage;
                  
                  return ListTile(
                    leading: Text(
                      language.flagEmoji,
                      style: const TextStyle(fontSize: 28),
                    ),
                    title: Text(
                      language.nativeName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(language.name),
                    trailing: isSelected
                        ? Icon(
                            Icons.check_circle,
                            color: Theme.of(context).colorScheme.primary,
                          )
                        : null,
                    selected: isSelected,
                    selectedTileColor: Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onTap: () {
                      if (isSource) {
                        provider.setSourceLanguage(language);
                      } else {
                        provider.setTargetLanguage(language);
                      }
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showHistoryBottomSheet(BuildContext context) {
    final provider = context.read<TranslationProvider>();
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Text(
                    'Historial',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (provider.history.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        provider.clearHistory();
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Limpiar'),
                    ),
                ],
              ),
            ),
            // Lista de historial
            Expanded(
              child: provider.history.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 64,
                            color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No hay traducciones recientes',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount: provider.history.length,
                      itemBuilder: (context, index) {
                        return TranslationHistoryCard(
                          result: provider.history[index],
                          onTap: () {
                            // Aplicar la traducción del historial
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSettingsBottomSheet(BuildContext context) {
    final provider = context.read<TranslationProvider>();
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(bottom: 20),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Configuración',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            // Reproducción automática
            StatefulBuilder(
              builder: (context, setState) {
                return SwitchListTile(
                  title: const Text('Reproducción automática'),
                  subtitle: const Text('Reproduce la traducción automáticamente'),
                  value: provider.autoSpeak,
                  onChanged: (value) {
                    provider.toggleAutoSpeak();
                    setState(() {});
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            // Información de la app
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Acerca de'),
              subtitle: const Text('PolyGlot Live v1.0.0 by Fabian Ceferino Gonzalez'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onTap: () {
                Navigator.pop(context);
                _showAboutDialog(context);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.secondary,
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.translate_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Text('PolyGlot Live'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Versión 1.0.0'),
            SizedBox(height: 12),
            Text(
              'Una aplicación de traducción en tiempo real con reconocimiento de voz y síntesis de texto.',
            ),
            SizedBox(height: 12),
            Text('© 2026 PolyGlot Live by Fabian Ceferino Gonzalez.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Texto copiado al portapapeles'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
