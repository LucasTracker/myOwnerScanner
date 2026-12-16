import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';
import 'package:my_own_scanner/core/widgets/app_brand_logo.dart';
import 'package:my_own_scanner/features/library/library_controller.dart';

/// Startup splash screen matching the Stitch `Home — Bottom Dock` loading view.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.libraryController,
    required this.onReady,
    this.minDisplayDuration = const Duration(milliseconds: 500),
  });

  final LibraryController libraryController;
  final VoidCallback onReady;
  final Duration minDisplayDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweepController;

  @override
  void initState() {
    super.initState();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _initialize();
  }

  Future<void> _initialize() async {
    await Future.wait([
      widget.libraryController.loadDocuments(),
      if (widget.minDisplayDuration > Duration.zero)
        Future<void>.delayed(widget.minDisplayDuration),
    ]);
    if (!mounted) return;
    widget.onReady();
  }

  @override
  void dispose() {
    _sweepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.gutterXl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppBrandLogo(size: 80, borderRadius: AppRadii.xl),
                  const SizedBox(height: AppSpacing.gutterXl),
                  Text(
                    'Loading Library',
                    style: textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.gutterLg),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    child: SizedBox(
                      height: 6,
                      width: double.infinity,
                      child: ColoredBox(
                        color: scheme.surfaceContainerHigh,
                        child: AnimatedBuilder(
                          animation: _sweepController,
                          builder: (context, _) {
                            final curved = AppMotion.standardCurve
                                .transform(_sweepController.value);
                            return FractionallySizedBox(
                              alignment: Alignment(-1.5 + curved * 3.0, 0),
                              widthFactor: 0.48,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.full),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
