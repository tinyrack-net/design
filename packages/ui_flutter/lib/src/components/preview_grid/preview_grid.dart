import 'package:flutter/widgets.dart';

import '../../tokens.dart';

/// Arranges equal-height previews in one to four columns within a bounded width.
///
/// The grid owns cell sizes and gaps. The parent supplies outer insets and
/// scrolling. Each preview owns its interaction, focus and accessible label;
/// the caller should group loading announcements outside the grid.
///
/// ```dart
/// TRPreviewGrid(
///   itemCount: titles?.length,
///   itemBuilder: (context, index) => TRCard(
///     child: titles == null ? const SizedBox.shrink() : TRText(titles[index]),
///   ),
/// )
/// ```
class TRPreviewGrid extends StatelessWidget {
  const TRPreviewGrid({
    required this.itemCount,
    required this.itemBuilder,
    super.key,
  }) : assert(itemCount == null || itemCount >= 0);

  /// With null, [itemBuilder] builds two full rows of placeholders.
  final int? itemCount;

  /// Builds previews in reading order, excluding unused trailing cells.
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = TRSpacing.medium;
      final target = box.maxWidth < TRBreakpoints.compact
          ? TRMeasurements.measureSm
          : TRMeasurements.measureMd;
      final columns = ((box.maxWidth + gap) ~/ (target + gap)).clamp(1, 4);
      final width = (box.maxWidth - gap * (columns - 1)) / columns;
      final height = MediaQuery.textScalerOf(
        context,
      ).scale(width.clamp(TRMeasurements.measureSm, TRMeasurements.measureMd));
      final count = itemCount ?? columns * 2;
      Widget tile(int index) {
        if (index >= count) return const SizedBox.shrink();
        return SizedBox(height: height, child: itemBuilder(context, index));
      }

      return Column(
        spacing: gap,
        children: [
          for (var start = 0; start < count; start += columns)
            Row(
              spacing: gap,
              children: [
                for (var i = 0; i < columns; i++)
                  Expanded(child: tile(start + i)),
              ],
            ),
        ],
      );
    },
  );
}
