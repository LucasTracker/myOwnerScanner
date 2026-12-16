import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';

/// Editorial empty state matching Stitch `Empty Scans — Editorial`.
class EmptyScansScreen extends StatelessWidget {
  const EmptyScansScreen({
    super.key,
    required this.onCaptureFirstPage,
  });

  final VoidCallback onCaptureFirstPage;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.gutterXl,
          AppSpacing.section,
          AppSpacing.gutterXl,
          112,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.8),
                    ),
                  ),
                  child: Icon(
                    Icons.document_scanner_outlined,
                    size: 38,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.gutterXl),
                Text(
                  'Nothing Scanned Yet',
                  style: textTheme.displayMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.gutterMd),
                Text(
                  'Your personal PDF archive starts with a single page.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.section),
                FilledButton.icon(
                  key: const ValueKey('btn-capture-first'),
                  onPressed: onCaptureFirstPage,
                  icon: const Icon(Icons.document_scanner_outlined, size: 20),
                  label: const Text('Capture First Page'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
