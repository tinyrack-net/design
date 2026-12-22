import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../button/button.dart';
import '../radial_meter/radial_meter.dart';
import '../spinner/spinner.dart';
import '../tooltip/tooltip.dart';

/// One pending attachment in a [TRChatComposer] strip: an image preview or a
/// file tile, with a remove button on its corner.
///
/// While [progress] is not null the attachment is uploading (0 to 1, or a
/// spinner for an unknown amount); with [error] it failed and shows the
/// reason in a tooltip. Without [onRemove] the attachment cannot be removed,
/// as in a sent message.
class TRChatAttachment extends StatelessWidget {
  const TRChatAttachment({
    required this.name,
    this.image,
    this.detail,
    this.progress,
    this.uploading = false,
    this.error,
    this.onRemove,
    this.onOpen,
    this.removeLabel = 'Remove',
    super.key,
  });

  /// File name, shown on file tiles and announced for images.
  final String name;

  /// A preview for image attachments. Null shows a file tile.
  final ImageProvider? image;

  /// Short secondary text on a file tile, such as its size or type.
  final String? detail;

  /// Upload progress from 0 to 1 while [uploading].
  final double? progress;

  /// Whether the attachment is still uploading.
  final bool uploading;

  /// Why the upload failed.
  final String? error;

  final VoidCallback? onRemove;

  /// Opens the attachment (for example a full-size preview).
  final VoidCallback? onOpen;

  /// Accessible name of the remove button.
  final String removeLabel;

  /// Edge length of an image preview and height of a file tile.
  static const double extent = TRGeneratedSpacing.size4xl;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final radius = const BorderRadius.all(TRRadii.large);
    final failed = error != null;
    final image = this.image;
    Widget body = image != null
        ? SizedBox.square(
            dimension: extent,
            child: Image(
              image: image,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
          )
        : SizedBox(
            height: extent,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: extent,
                maxWidth: TRMeasurements.measureMd,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TRSpacing.medium,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: TRSpacing.small,
                  children: [
                    Icon(
                      LucideIcons.fileText,
                      size: TRControlMetrics.iconSizeOf(TRUiSize.lg),
                      color: colors.textMuted,
                    ),
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TRGeneratedTextStyles.bodySm.copyWith(
                              color: colors.text,
                              fontFamilyFallback:
                                  TRGeneratedFontFamilies.fallback,
                            ),
                          ),
                          if (detail case final detail?)
                            Text(
                              detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TRGeneratedTextStyles.caption.copyWith(
                                color: colors.textMuted,
                                fontFamilyFallback:
                                    TRGeneratedFontFamilies.fallback,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
    if (uploading || failed) {
      body = Stack(
        alignment: Alignment.center,
        children: [
          body,
          Positioned.fill(
            child: ColoredBox(
              color: colors.surface.withValues(alpha: TROpacity.dropOverlay),
            ),
          ),
          if (failed)
            Icon(
              LucideIcons.circleAlert,
              size: TRControlMetrics.iconSizeOf(TRUiSize.lg),
              color: colors.dangerForeground,
            )
          else
            TRSpinner(uiSize: TRVisualSize.md, value: progress),
        ],
      );
    }
    Widget tile = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: failed ? colors.dangerBorder : colors.border,
          width: TRGeneratedBorders.defaultWidth,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(color: colors.surfaceMuted, child: body),
      ),
    );
    if (onOpen != null) {
      tile = TRPressTarget(onTap: onOpen, child: tile);
    }
    if (failed) tile = TRTooltip(message: error!, child: tile);
    final remove = onRemove;
    return Semantics(
      container: true,
      label: name,
      value: failed ? error : null,
      image: image != null,
      child: remove == null
          ? tile
          : Stack(
              clipBehavior: Clip.none,
              children: [
                tile,
                PositionedDirectional(
                  // The badge overhangs the corner by half its size, so it
                  // never hides the preview and stays easy to hit.
                  top: -TRSpacing.small,
                  end: -TRSpacing.small,
                  child: _RemoveBadge(label: removeLabel, onPressed: remove),
                ),
              ],
            ),
    );
  }
}

class _RemoveBadge extends StatelessWidget {
  const _RemoveBadge({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.surface,
        border: Border.all(
          color: colors.borderStrong,
          width: TRGeneratedBorders.defaultWidth,
        ),
      ),
      child: TRIconButton(
        label: label,
        appearance: TRAppearance.ghost,
        uiSize: TRUiSize.md,
        icon: const Icon(LucideIcons.x),
        onPressed: onPressed,
      ),
    );
  }
}

/// A floating "jump to the latest message" button, centred over the bottom
/// edge of a transcript just above its composer.
///
/// It fades and slides in while [visible]; hidden, it takes no pointer
/// events. Place it in a [Stack] over the transcript (for example with
/// a bottom-anchored `Positioned` spanning the transcript width).
class TRChatJumpButton extends StatelessWidget {
  const TRChatJumpButton({
    required this.visible,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final bool visible;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : TRMotion.fast;
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: TweenAnimationBuilder<double>(
          duration: duration,
          curve: TRMotion.standard,
          tween: Tween(end: visible ? 1 : 0),
          builder: (context, shown, child) => Opacity(
            opacity: shown,
            child: Transform.translate(
              offset: Offset(0, TRSpacing.small * (1 - shown)),
              child: child,
            ),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: TRSpacing.small),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.surface,
                  border: Border.all(
                    color: colors.border,
                    width: TRGeneratedBorders.defaultWidth,
                  ),
                  boxShadow: const [TRShadows.raised],
                ),
                child: TRIconButton(
                  label: label,
                  appearance: TRAppearance.ghost,
                  uiSize: TRUiDensityScope.resolveSize(context, null),
                  icon: const Icon(LucideIcons.arrowDown),
                  onPressed: onPressed,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Connection state of a live chat.
enum TRChatConnection { connected, connecting, disconnected }

/// A small status dot for a live connection, with its state in a tooltip
/// and for assistive technology.
class TRChatConnectionDot extends StatelessWidget {
  const TRChatConnectionDot({
    required this.state,
    required this.label,
    super.key,
  });

  final TRChatConnection state;

  /// Localized description of [state], such as "Connected".
  final String label;

  /// Diameter of the dot.
  static const double size = TRGeneratedSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final color = switch (state) {
      TRChatConnection.connected => colors.successForeground,
      TRChatConnection.connecting => colors.warningForeground,
      TRChatConnection.disconnected => colors.dangerForeground,
    };
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : TRMotion.normal;
    return TRTooltip(
      message: label,
      child: Semantics(
        label: label,
        liveRegion: true,
        child: SizedBox.square(
          // A touch target around the dot so the tooltip can be opened.
          dimension: TRControlMetrics.heightOf(TRUiSize.md),
          child: Center(
            child: AnimatedContainer(
              duration: duration,
              curve: TRMotion.standard,
              width: size,
              height: size,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }
}

/// A usage meter for a chat composer: a small ring that shows a tooltip on
/// hover, focus or long press and calls [onPressed] when tapped (to open
/// details).
class TRChatUsageMeter extends StatelessWidget {
  const TRChatUsageMeter({
    required this.value,
    required this.label,
    this.onPressed,
    this.variant,
    super.key,
  });

  /// Fraction used, from 0 to 1. Null shows an empty ring (unknown).
  final double? value;

  /// Localized description, such as "Context 42% · 54k of 128k tokens".
  final String label;

  final VoidCallback? onPressed;

  /// Overrides the colour, which otherwise follows [value]: neutral, then
  /// warning from 70 % and danger from 90 %.
  final TRStatusVariant? variant;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    final variant =
        this.variant ??
        switch (value) {
          null => TRStatusVariant.neutral,
          >= .9 => TRStatusVariant.danger,
          >= .7 => TRStatusVariant.warning,
          _ => TRStatusVariant.neutral,
        };
    final size = TRUiDensityScope.resolveSize(context, null);
    return TRTooltip(
      message: label,
      child: TRIconButton(
        label: label,
        appearance: TRAppearance.ghost,
        uiSize: size,
        onPressed: onPressed,
        icon: TRRadialMeter(
          value: (value ?? 0) * 100,
          semanticLabel: label,
          variant: variant,
          uiSize: size.visual,
        ),
      ),
    );
  }
}
