import '../tokens.dart';
import 'package:material_ui/material_ui.dart';

import '../generated/tokens.g.dart';
import '../theme.dart';

/// Resolve against the constrained popup, not the window. Content-sized
/// layers have no guaranteed width, so prefer the stacked presentation.
bool stackSuggestions(BuildContext context, BoxConstraints constraints) {
  final scale =
      MediaQuery.textScalerOf(
        context,
      ).scale(TRGeneratedTextStyles.bodySm.fontSize!) /
      TRGeneratedTextStyles.bodySm.fontSize!;
  return constraints.minWidth <
      TRGeneratedBreakpoints.adaptiveCompact * scale.clamp(1, double.infinity);
}

/// The host button owns focus, hit area and selection. Keep secondary text
/// inside the label column so it aligns independently of icons and avatars.
class TRSuggestionContent extends StatelessWidget {
  const TRSuggestionContent({
    required this.label,
    required this.stacked,
    this.description,
    this.hint,
    this.tag,
    super.key,
  });
  final Widget label;
  final bool stacked;
  final String? description;
  final String? hint;
  final Widget? tag;

  @override
  Widget build(BuildContext context) {
    final secondary = TRGeneratedTextStyles.bodySm.copyWith(
      color: context.tinyrackTheme.textMuted,
      fontFamilyFallback: TRGeneratedFontFamilies.fallback,
    );
    final details = <Widget>[
      ?tag,
      if (hint?.isNotEmpty ?? false)
        Text(
          hint!,
          style: secondary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      if (description?.isNotEmpty ?? false)
        Text(
          description!,
          style: secondary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
    ];
    if (details.isEmpty) return label;
    final subtitle = stacked && (description?.isNotEmpty ?? false)
        ? details.removeLast()
        : null;
    final title = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(flex: 2, child: label),
        for (final detail in details) ...[
          SizedBox(width: TRSpacing.of(context).sm),
          Flexible(child: detail),
        ],
      ],
    );
    if (subtitle == null) return title;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [title, subtitle],
    );
  }
}
