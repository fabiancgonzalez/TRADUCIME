import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/language_model.dart';

/// Tarjeta de idioma que muestra texto (origen o traducción)
class LanguageCard extends StatelessWidget {
  final Language language;
  final String text;
  final String hintText;
  final bool isSource;
  final bool isLoading;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onSpeakTap;
  final VoidCallback? onCopyTap;
  final ValueChanged<String>? onTextChanged;

  const LanguageCard({
    super.key,
    required this.language,
    required this.text,
    required this.hintText,
    this.isSource = true,
    this.isLoading = false,
    this.onLanguageTap,
    this.onSpeakTap,
    this.onCopyTap,
    this.onTextChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: isSource
              ? theme.colorScheme.primary.withOpacity(0.2)
              : theme.colorScheme.secondary.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header con idioma
          _buildHeader(context),
          
          // Contenido principal
          Expanded(
            child: _buildContent(context),
          ),
          
          // Footer con acciones
          if (text.isNotEmpty) _buildFooter(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isSource
            ? theme.colorScheme.primaryContainer.withOpacity(0.3)
            : theme.colorScheme.secondaryContainer.withOpacity(0.3),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onLanguageTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow.withOpacity(0.05),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    language.flagEmoji,
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    language.nativeName,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isSource
                  ? theme.colorScheme.primary.withOpacity(0.1)
                  : theme.colorScheme.secondary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              isSource ? 'ORIGEN' : 'TRADUCCIÓN',
              style: theme.textTheme.labelSmall?.copyWith(
                color: isSource
                    ? theme.colorScheme.primary
                    : theme.colorScheme.secondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                fontSize: 9,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: theme.colorScheme.primary,
              strokeWidth: 2,
            )
                .animate(onPlay: (controller) => controller.repeat())
                .shimmer(duration: 1200.ms),
            const SizedBox(height: 8),
            Text(
              'Traduciendo...',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
                .animate()
                .fadeIn()
                .then()
                .animate(onPlay: (controller) => controller.repeat())
                .shimmer(duration: 1500.ms),
          ],
        ),
      );
    }

    if (isSource && onTextChanged != null) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          maxLines: null,
          expands: true,
          textAlignVertical: TextAlignVertical.top,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: 14,
            height: 1.4,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
              fontSize: 14,
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: onTextChanged,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: text.isEmpty
            ? Text(
                hintText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
                  fontSize: 14,
                  height: 1.4,
                ),
              )
            : Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  height: 1.4,
                ),
              )
                .animate()
                .fadeIn(duration: 300.ms)
                .slideY(begin: 0.1, end: 0),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outline.withOpacity(0.1),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (onSpeakTap != null)
            IconButton(
              onPressed: onSpeakTap,
              icon: const Icon(Icons.volume_up_rounded, size: 18),
              tooltip: 'Reproducir',
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                foregroundColor: theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.primaryContainer.withOpacity(0.5),
                padding: const EdgeInsets.all(6),
              ),
            ),
          const SizedBox(width: 4),
          if (onCopyTap != null)
            IconButton(
              onPressed: onCopyTap,
              icon: const Icon(Icons.copy_rounded, size: 18),
              tooltip: 'Copiar',
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurfaceVariant,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                padding: const EdgeInsets.all(6),
              ),
            ),
        ],
      ),
    );
  }
}
