import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:my_own_scanner/core/storage/scanned_document.dart';
import 'package:my_own_scanner/core/theme/app_theme.dart';

/// Populated document feed matching Stitch `Documents — Clean Feed`.
class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({
    super.key,
    required this.documents,
    required this.onDocumentTap,
  });

  final List<ScannedDocument> documents;
  final void Function(ScannedDocument document) onDocumentTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              AppSpacing.gutterXl,
              AppSpacing.pageMargin,
              AppSpacing.gutterLg,
            ),
            sliver: SliverToBoxAdapter(
              child: Text(
                'All Scans',
                style: textTheme.displayMedium,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              0,
              AppSpacing.pageMargin,
              112,
            ),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.gutterMd,
                mainAxisSpacing: AppSpacing.gutterLg,
                childAspectRatio: 0.72,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final doc = documents[index];
                  return _DocumentCard(
                    key: ValueKey('doc-card-${doc.id}'),
                    document: doc,
                    onTap: () => onDocumentTap(doc),
                  );
                },
                childCount: documents.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({
    super.key,
    required this.document,
    required this.onTap,
  });

  final ScannedDocument document;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.regular),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppRadii.regular),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.7),
                    width: 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _ThumbnailPreview(thumbnailPath: document.thumbnailPath),
                    if (document.pageCount > 1)
                      Positioned(
                        right: AppSpacing.gutterSm,
                        bottom: AppSpacing.gutterSm,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.gutterSm,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.inverseSurface.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(AppRadii.full),
                          ),
                          child: Text(
                            '${document.pageCount}p',
                            style: AppTypography.monoBadge(
                              scheme.onInverseSurface,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.gutterSm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                document.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThumbnailPreview extends StatelessWidget {
  const _ThumbnailPreview({required this.thumbnailPath});

  final String? thumbnailPath;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (thumbnailPath != null && thumbnailPath!.isNotEmpty) {
      final file = File(thumbnailPath!);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _PaperPlaceholder(scheme: scheme),
        );
      }
    }
    return _PaperPlaceholder(scheme: scheme);
  }
}

class _PaperPlaceholder extends StatelessWidget {
  const _PaperPlaceholder({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: scheme.surfaceContainerLowest,
      padding: const EdgeInsets.all(AppSpacing.gutterLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.picture_as_pdf_outlined,
            size: 32,
            color: scheme.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: AppSpacing.gutterMd),
          Container(
            height: 6,
            width: double.infinity,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          Container(
            height: 6,
            width: 84,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
          ),
        ],
      ),
    );
  }
}
