import 'package:material_ui/material_ui.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../generated/tokens.g.dart';
import '../theme.dart';
import '../tokens.dart';

/// Both disclosure types own the entire vertical hit area. Their parents
/// supply the edge insets, focus, keyboard actions and expanded semantics.
class DisclosureHeader extends StatelessWidget {
  const DisclosureHeader({
    required this.trigger,
    required this.open,
    required this.insets,
    this.description,
    super.key,
  });
  final Widget trigger;
  final Widget? description;
  final bool open;
  final EdgeInsets insets;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    return Padding(
      padding:
          insets + const EdgeInsets.symmetric(vertical: TRGeneratedSpacing.lg),
      child: Row(
        children: [
          Expanded(
            child: DefaultTextStyle.merge(
              style: TRTypography.body.copyWith(
                color: colors.text,
                fontWeight: TRGeneratedFontWeights.medium,
              ),
              child: description == null
                  ? trigger
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: TRGeneratedSpacing.xs,
                      children: [
                        trigger,
                        DefaultTextStyle.merge(
                          style: TRTypography.bodySm.copyWith(
                            color: colors.textMuted,
                          ),
                          child: description!,
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(width: TRGeneratedSpacing.md),
          AnimatedRotation(
            curve: TRMotion.standard,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : TRMotion.normal,
            turns: open ? 0.5 : 0,
            child: Icon(
              LucideIcons.chevronDown,
              size: TRGeneratedControlMetrics.lgIconSize,
              color: colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
