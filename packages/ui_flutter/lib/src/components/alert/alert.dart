import '../../tokens.dart';
import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../types.dart';

// @tinyrack-preview alert
/// A persistent semantic status message.
class TRAlert extends StatelessWidget {
  const TRAlert({
    required this.title,
    this.actions = const [],
    this.description,
    this.icon,
    this.variant = TRStatusVariant.neutral,
    super.key,
  });

  final List<Widget> actions;
  final Widget? description;
  final Widget? icon;
  final TRStatusVariant variant;
  final Widget title;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final foreground = colors.foregroundForStatus(variant);
    final languageCode = Localizations.localeOf(context).languageCode;
    final descriptionHeight = languageCode == 'ko' || languageCode == 'ja'
        ? TRGeneratedFlutterRendering.alertCjkDescriptionLineHeight
        : TRGeneratedTypographyLineHeights.md;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        DefaultTextStyle.merge(
          style: TRGeneratedTextStyles.bodySm.copyWith(
            color: foreground,
            fontWeight: TRGeneratedFontWeights.strong,
            height: TRGeneratedTypographyLineHeights.sm,
          ),
          child: title,
        ),
        if (description case final description?)
          Padding(
            padding: EdgeInsets.only(top: TRSpacing.of(context).xs),
            child: DefaultTextStyle.merge(
              style: TRGeneratedTextStyles.bodySm.copyWith(
                color: colors.text,
                // CJK fallback metrics need a tighter multiplier to preserve
                // the same 21px CSS line box as the web component.
                height: descriptionHeight,
              ),
              child: description,
            ),
          ),
        if (actions.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: TRSpacing.of(context).md),
            child: Wrap(
              spacing: TRSpacing.of(context).sm,
              runSpacing: TRSpacing.of(context).sm,
              children: actions,
            ),
          ),
      ],
    );
    return Semantics(
      container: true,
      liveRegion: variant != TRStatusVariant.neutral,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceForStatus(variant, subtle: true),
          border: Border.all(
            color: colors.border,
            width: TRGeneratedBorders.defaultWidth,
          ),
          borderRadius: BorderRadius.all(
            Radius.circular(TRRadii.of(context).md),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal:
                TRSpacing.of(context).lg + TRGeneratedBorders.defaultWidth,
            vertical:
                TRSpacing.of(context).md + TRGeneratedBorders.defaultWidth,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon case final icon?) ...[
                IconTheme(
                  data: IconThemeData(color: foreground),
                  child: icon,
                ),
                SizedBox(width: TRSpacing.of(context).md),
              ],
              Expanded(child: content),
            ],
          ),
        ),
      ),
    );
  }
}
