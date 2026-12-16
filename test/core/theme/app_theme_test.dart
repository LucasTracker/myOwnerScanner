import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';

void main() {
  group('AppTheme Stitch Material 3 tokens', () {
    testWidgets('applies exact Stitch light tokens and typography', (tester) async {
      late ThemeData captured;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) {
              captured = Theme.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(captured.colorScheme.brightness, Brightness.light);
      expect(captured.colorScheme.primary, const Color(0xFF00685F));
      expect(captured.colorScheme.surface, const Color(0xFFF5FAF8));
      expect(captured.colorScheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(captured.colorScheme.onSurface, const Color(0xFF171D1C));
      expect(captured.colorScheme.outlineVariant, const Color(0xFFBCC9C6));
      expect(captured.textTheme.headlineLarge?.fontFamily, 'Jost');
      expect(captured.textTheme.bodyMedium?.fontFamily, 'Radio Canada Big');
      expect(
        captured.extension<AppSemanticColors>()?.success,
        const Color(0xFF00867B),
      );
    });

    testWidgets('applies exact Stitch dark tokens and semantic extension', (tester) async {
      late ThemeData captured;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Builder(
            builder: (context) {
              captured = Theme.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(captured.colorScheme.brightness, Brightness.dark);
      expect(captured.colorScheme.primary, const Color(0xFF6BD8CB));
      expect(captured.colorScheme.surface, const Color(0xFF0F1413));
      expect(captured.colorScheme.surfaceContainerLowest, const Color(0xFF0A0F0E));
      expect(captured.colorScheme.onSurface, const Color(0xFFDEE4E1));
      expect(captured.colorScheme.outlineVariant, const Color(0xFF3D4947));
      expect(
        AppTypography.monoMetric(captured.colorScheme.onSurface).fontFamily,
        'Source Code Pro',
      );
      expect(
        captured.extension<AppSemanticColors>()?.onSuccess,
        const Color(0xFF070707),
      );
    });
  });
}
