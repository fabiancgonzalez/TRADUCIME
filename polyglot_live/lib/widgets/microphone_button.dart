import 'package:flutter/material.dart';
import 'package:avatar_glow/avatar_glow.dart';

/// Botón de micrófono animado
class MicrophoneButton extends StatelessWidget {
  final bool isListening;
  final bool isEnabled;
  final VoidCallback onPressed;
  final double size;

  const MicrophoneButton({
    super.key,
    required this.isListening,
    required this.onPressed,
    this.isEnabled = true,
    this.size = 80,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return AvatarGlow(
      animate: isListening,
      glowColor: theme.colorScheme.primary,
      glowRadiusFactor: 0.4,
      duration: const Duration(milliseconds: 1500),
      repeat: true,
      child: Material(
        elevation: isListening ? 8 : 4,
        shape: const CircleBorder(),
        shadowColor: theme.colorScheme.primary.withOpacity(0.4),
        child: InkWell(
          onTap: isEnabled ? onPressed : null,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isListening
                  ? LinearGradient(
                      colors: [
                        theme.colorScheme.error,
                        theme.colorScheme.error.withRed(220),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.secondary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
            ),
            child: Icon(
              isListening ? Icons.stop_rounded : Icons.mic_rounded,
              size: size * 0.45,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón de acción secundario
class ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool isLoading;

  const ActionButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Material(
      color: backgroundColor ?? theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foregroundColor ?? theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                Icon(
                  icon,
                  size: 20,
                  color: foregroundColor ?? theme.colorScheme.onSurfaceVariant,
                ),
              const SizedBox(width: 8),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: foregroundColor ?? theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
