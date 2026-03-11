import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/translation_result.dart';

/// Indicador de estado visual
class StatusIndicator extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color? color;
  final bool animate;

  const StatusIndicator({
    super.key,
    required this.message,
    required this.icon,
    this.color,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final indicatorColor = color ?? theme.colorScheme.primary;
    
    final Widget content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: indicatorColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: indicatorColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 20,
            color: indicatorColor,
          ),
          const SizedBox(width: 10),
          Text(
            message,
            style: theme.textTheme.labelLarge?.copyWith(
              color: indicatorColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    if (animate) {
      return content
          .animate(onPlay: (controller) => controller.repeat(reverse: true))
          .scale(
            begin: const Offset(1.0, 1.0),
            end: const Offset(1.05, 1.05),
            duration: 800.ms,
          );
    }

    return content;
  }
}

/// Indicador de escucha animado
class ListeningIndicator extends StatelessWidget {
  const ListeningIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return StatusIndicator(
      message: 'Escuchando...',
      icon: Icons.mic,
      color: Theme.of(context).colorScheme.error,
    );
  }
}

/// Indicador de traducción
class TranslatingIndicator extends StatelessWidget {
  const TranslatingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return StatusIndicator(
      message: 'Traduciendo...',
      icon: Icons.translate,
      color: Theme.of(context).colorScheme.primary,
    );
  }
}

/// Indicador de reproducción de audio
class SpeakingIndicator extends StatelessWidget {
  const SpeakingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return StatusIndicator(
      message: 'Reproduciendo...',
      icon: Icons.volume_up,
      color: Theme.of(context).colorScheme.secondary,
    );
  }
}

/// Widget de visualización de ondas de audio
class AudioWaveform extends StatelessWidget {
  final bool isActive;
  final Color? color;
  final int barCount;

  const AudioWaveform({
    super.key,
    this.isActive = false,
    this.color,
    this.barCount = 5,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final waveColor = color ?? theme.colorScheme.primary;

    return SizedBox(
      height: 40,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(barCount, (index) {
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            width: 4,
            height: isActive ? null : 8,
            decoration: BoxDecoration(
              color: waveColor,
              borderRadius: BorderRadius.circular(2),
            ),
          )
              .animate(
                target: isActive ? 1 : 0,
                onPlay: (controller) =>
                    isActive ? controller.repeat(reverse: true) : null,
              )
              .scaleY(
                begin: 0.3,
                end: 1.0,
                delay: Duration(milliseconds: index * 100),
                duration: 400.ms,
              );
        }),
      ),
    );
  }
}

/// Tarjeta de historial de traducción
class TranslationHistoryCard extends StatelessWidget {
  final TranslationResult result;
  final VoidCallback? onTap;

  const TranslationHistoryCard({
    super.key,
    required this.result,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '${_getFlagEmoji(result.sourceLanguage)} → ${_getFlagEmoji(result.targetLanguage)}',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const Spacer(),
                  Text(
                    _formatTime(result.timestamp),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                result.originalText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                result.translatedText,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getFlagEmoji(String code) {
    const flags = {
      'es': '🇪🇸',
      'pt': '🇧🇷',
      'en': '🇺🇸',
      'fr': '🇫🇷',
      'de': '🇩🇪',
      'it': '🇮🇹',
      'zh': '🇨🇳',
      'ja': '🇯🇵',
      'ru': '🇷🇺',
      'ar': '🇸🇦',
    };
    return flags[code] ?? '🌐';
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) {
      return 'Ahora';
    } else if (diff.inHours < 1) {
      return 'Hace ${diff.inMinutes} min';
    } else if (diff.inDays < 1) {
      return 'Hace ${diff.inHours} h';
    } else {
      return '${time.day}/${time.month}';
    }
  }
}
