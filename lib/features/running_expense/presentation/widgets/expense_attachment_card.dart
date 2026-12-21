import 'package:flutter/material.dart';

import '../../domain/entities/running_expense_entity.dart';
import 'expense_style.dart';

class ExpenseAttachmentCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  final ExpenseAttachmentEntity? attachment;

  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  const ExpenseAttachmentCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.attachment,
    required this.onTap,
    required this.onRemove,
  });

  // ============================================================
  // CHECK PDF FILE
  // ============================================================

  bool _isPdf(ExpenseAttachmentEntity file) {
    return file.fileName
        .trim()
        .toLowerCase()
        .endsWith('.pdf');
  }

  // ============================================================
  // FORMAT FILE SIZE
  // ============================================================

  String _formatFileSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }

    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '$bytes B';
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final primary = isDark
        ? const Color(0xFF8ED8AC)
        : ExpenseStyle.primary;

    final file = attachment;

    final textScale =
        MediaQuery.textScalerOf(context).scale(12) / 12;

    final extraHeight =
        textScale > 1
            ? (textScale - 1) * 55
            : 0.0;

    return Material(
      color: colors.surface,

      borderRadius: BorderRadius.circular(13),

      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: onTap,

        child: Container(
          width: double.infinity,

          height: 88 + extraHeight,

          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),

            border: Border.all(
              color: file == null
                  ? colors.outlineVariant
                  : primary.withValues(alpha: 0.60),
            ),
          ),

          child: file == null

              // EMPTY ATTACHMENT

              ? _buildEmptyCard(
                  colors,
                  primary,
                )

              // PDF ATTACHMENT

              : _isPdf(file)

                  ? _buildPdfCard(
                      file,
                      colors,
                      primary,
                    )

                  // IMAGE ATTACHMENT

                  : _buildImageCard(file),
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY ATTACHMENT CARD
  // ============================================================

  Widget _buildEmptyCard(
    ColorScheme colors,
    Color primary,
  ) {
    return Padding(
      padding: const EdgeInsets.all(9),

      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,

            decoration: BoxDecoration(
              color: primary.withValues(
                alpha: 0.10,
              ),

              borderRadius:
                  BorderRadius.circular(10),
            ),

            child: Icon(
              icon,
              color: primary,
              size: 20,
            ),
          ),

          const SizedBox(width: 7),

          Expanded(
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,

              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  '$title *',

                  maxLines: 2,

                  overflow: TextOverflow.ellipsis,

                  style: TextStyle(
                    fontSize: 12,

                    fontWeight: FontWeight.w700,

                    color: colors.onSurface,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  subtitle,

                  maxLines: 2,

                  overflow: TextOverflow.ellipsis,

                  style: TextStyle(
                    fontSize: 10,

                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PDF DOCUMENT CARD
  // ============================================================

  Widget _buildPdfCard(
    ExpenseAttachmentEntity file,
    ColorScheme colors,
    Color primary,
  ) {
    const pdfColor = Color(0xFFD64545);

    final fileSize = _formatFileSize(
      file.bytes.lengthInBytes,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              8,
              8,
              onRemove != null ? 30 : 8,
              8,
            ),

            child: Row(
              children: [
                // PDF ICON

                Container(
                  width: 30,
                  height: 39,

                  decoration: BoxDecoration(
                    color: pdfColor.withValues(
                      alpha: 0.10,
                    ),

                    borderRadius:
                        BorderRadius.circular(9),
                  ),

                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: pdfColor,
                    size: 23,
                  ),
                ),

                const SizedBox(width: 6),

                // FILE INFORMATION

                Expanded(
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,

                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      // FILE NAME

                      Tooltip(
                        message: file.fileName,

                        child: Text(
                          file.fileName,

                          maxLines: 1,

                          overflow:
                              TextOverflow.ellipsis,

                          style: TextStyle(
                            fontSize: 11,

                            fontWeight:
                                FontWeight.w700,

                            color: colors.onSurface,
                          ),
                        ),
                      ),

                      const SizedBox(height: 4),

                      // FILE TYPE AND SIZE

                      Text(
                        'PDF · $fileSize',

                        maxLines: 1,

                        overflow:
                            TextOverflow.ellipsis,

                        style: TextStyle(
                          color:
                              colors.onSurfaceVariant,

                          fontSize: 9.5,
                        ),
                      ),

                      const SizedBox(height: 5),

                      // ATTACHMENT STATUS

                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,

                            color: primary,

                            size: 12,
                          ),

                          const SizedBox(width: 3),

                          Expanded(
                            child: Text(
                              'Attached',

                              maxLines: 1,

                              overflow:
                                  TextOverflow.ellipsis,

                              style: TextStyle(
                                color: primary,

                                fontSize: 10,

                                fontWeight:
                                    FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // ======================================================
        // REMOVE PDF BUTTON
        // ======================================================

        if (onRemove != null)
          Positioned(
            top: 3,
            right: 3,

            child: Tooltip(
              message: 'Remove PDF',

              child: InkWell(
                onTap: onRemove,

                borderRadius:
                    BorderRadius.circular(20),

                child: SizedBox(
                  width: 28,
                  height: 30,

                  child: Icon(
                    Icons.cancel_rounded,

                    color: colors.onSurfaceVariant,

                    size: 19,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ============================================================
  // IMAGE PREVIEW CARD
  // ============================================================

  Widget _buildImageCard(
    ExpenseAttachmentEntity file,
  ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),

      child: Stack(
        fit: StackFit.expand,

        children: [
          // IMAGE PREVIEW

          Image.memory(
            file.bytes,

            fit: BoxFit.cover,

            cacheWidth: 400,

            gaplessPlayback: true,

            errorBuilder: (_, __, ___) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Icon(
                      Icons.broken_image_outlined,

                      size: 25,
                    ),

                    SizedBox(height: 4),

                    Text(
                      'Image unavailable',

                      style: TextStyle(
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // IMAGE GRADIENT

          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,

                  end: Alignment.bottomCenter,

                  colors: [
                    Colors.transparent,

                    Colors.black.withValues(
                      alpha: 0.75,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ====================================================
          // REMOVE IMAGE BUTTON
          // ====================================================

          if (onRemove != null)
            Positioned(
              top: 5,
              right: 5,

              child: Material(
                color: Colors.black.withValues(
                  alpha: 0.35,
                ),

                shape: const CircleBorder(),

                child: InkWell(
                  onTap: onRemove,

                  customBorder:
                      const CircleBorder(),

                  child: const SizedBox(
                    width: 30,
                    height: 30,

                    child: Icon(
                      Icons.close_rounded,

                      color: Colors.white,

                      size: 18,
                    ),
                  ),
                ),
              ),
            ),

          // ====================================================
          // IMAGE ATTACHMENT STATUS
          // ====================================================

          Positioned(
            bottom: 8,
            left: 8,
            right: 8,

            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,

                  color: Color(0xFF9EE6B5),

                  size: 14,
                ),

                const SizedBox(width: 5),

                Expanded(
                  child: Text(
                    '$title added',

                    maxLines: 1,

                    overflow:
                        TextOverflow.ellipsis,

                    style: const TextStyle(
                      fontSize: 11,

                      color: Colors.white,

                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}