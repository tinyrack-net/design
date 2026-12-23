import 'dart:async';
import 'dart:math' as math;

import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../internal/optical.dart';
import '../../internal/press_interaction.dart';
import '../../theme.dart';
import '../../types.dart';
import '../button/button.dart';

// @tinyrack-preview toast
// @tinyrack-preview snackbar
/// A brief confirmation. Tap the surface or swipe horizontally to dismiss.
abstract final class TRToast {
  static void show(
    BuildContext context, {
    required String message,
    TRStatusVariant variant = TRStatusVariant.neutral,
  }) {
    context.findAncestorStateOfType<_Region>()?.show(
      _Message(message, variant),
    );
  }
}

/// Only the action button invokes the callback, after dismissal. A body tap
/// or horizontal swipe dismisses without invoking it.
abstract final class TRSnackbar {
  static void show(
    BuildContext context, {
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    context.findAncestorStateOfType<_Region>()?.show(
      _Message(
        message,
        TRStatusVariant.neutral,
        action: (label: actionLabel, run: onAction),
      ),
    );
  }
}

class _Message {
  const _Message(this.text, this.variant, {this.action});
  final String text;
  final TRStatusVariant variant;
  final ({String label, VoidCallback run})? action;
  bool get urgent =>
      variant == TRStatusVariant.danger || variant == TRStatusVariant.warning;
  Duration get duration => action != null
      ? TRGeneratedMotion.toastShort * 2
      : urgent
      ? TRGeneratedMotion.toast
      : TRGeneratedMotion.toastShort;
}

/// Wrap the active composer, not its outer margin. The region owns the gap.
class TRFeedbackAnchor extends StatefulWidget {
  const TRFeedbackAnchor({super.key, required this.child});
  final Widget child;
  @override
  State<TRFeedbackAnchor> createState() => _Anchor();
}

class _Anchor extends State<TRFeedbackAnchor> {
  _Region? region;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    region = context.findAncestorStateOfType<_Region>();
    region?.anchors.add(this);
  }

  @override
  void deactivate() {
    region?.anchors.remove(this);
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Install above the navigator. Announcements share one slot; independent
/// background events belong in a TRNotificationRegion instead.
class TRFeedbackRegion extends StatefulWidget {
  const TRFeedbackRegion({
    super.key,
    required this.semanticLabel,
    required this.child,
  });
  final String semanticLabel;
  final Widget child;
  @override
  State<TRFeedbackRegion> createState() => _Region();
}

class _Region extends State<TRFeedbackRegion> with TickerProviderStateMixin {
  final anchors = <_Anchor>{};
  final pending = <_Message>[];
  late final motion = AnimationController(
    vsync: this,
    duration: TRGeneratedMotion.slow,
    reverseDuration: TRGeneratedMotion.fast,
  );
  _Message? current;
  Timer? timer;
  final elapsed = WidgetsBinding.instance.samplingClock.stopwatch();
  late Duration lifetime;
  Rect? anchor;
  bool watching = false, hovered = false, focused = false;

  bool reduced = false;
  late final swipe = AnimationController(vsync: this, lowerBound: -1, value: 0);
  double? swipeTarget;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduced = MediaQuery.disableAnimationsOf(context);
    if (!reduced || current == null) return;
    // Only settle autonomous motion. A live drag has no target yet.
    if (motion.status == AnimationStatus.reverse ||
        (swipeTarget != null && swipeTarget != 0)) {
      finish();
      return;
    }
    motion.value = 1;
    if (swipeTarget == 0) resetSwipe();
  }

  void resetSwipe() {
    swipeTarget = null;
    swipe.value = 0;
  }

  void settleSwipe(double? velocity) {
    // Match Dismissible's horizontal distance and fling thresholds.
    final x = swipe.value;
    final dismiss =
        velocity != null &&
        (velocity.abs() >= 700 ? velocity * x > 0 : x.abs() > 0.4);
    final target = dismiss ? x.sign : 0.0;
    if (reduced || target == x) {
      if (dismiss) {
        finish();
      } else {
        resetSwipe();
      }
      return;
    }
    swipeTarget = target;
    swipe
        .animateTo(
          target,
          duration: TRGeneratedMotion.slow * (target - x).abs(),
        )
        .then((_) {
          if (swipeTarget != target) return;
          if (dismiss) {
            finish();
          } else {
            resetSwipe();
          }
        });
  }

  // Sample only frames that already exist (e.g. keyboard or composer resizing).
  // No polling ticker and no rebuild while the measured rectangle is stable.
  void watch() {
    if (watching) return;
    watching = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      watching = false;
      if (!mounted || current == null) return;
      final next = measure();
      if (next != anchor) setState(() => anchor = next);
      watch();
    });
  }

  Rect? measure() {
    if (anchors.isEmpty) return null;
    final box = anchors.last.context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(
          Offset.zero,
          ancestor: context.findRenderObject(),
        ) &
        box.size;
  }

  void show(_Message next) {
    final visible = current;
    if (visible != null &&
        (visible.action != null ||
            visible.urgent && !next.urgent && next.action == null)) {
      if (next.action == null && !next.urgent) return;
      pending.add(next);
      return;
    }
    final fresh = visible == null;
    setState(() {
      current = next;
      anchor = measure();
    });
    // The region outlives routes. Accessibility gets extra reading time,
    // never a timerless message blocking the queue after navigation.
    elapsed.reset();
    lifetime = next.action != null && MediaQuery.accessibleNavigationOf(context)
        ? TRGeneratedMotion.toast * 4
        : next.duration;
    watch();
    resetSwipe();
    if (reduced) {
      motion.value = 1;
    } else {
      motion.forward(from: fresh ? 0 : motion.value);
    }
    schedule();
  }

  void schedule() {
    timer?.cancel();
    if (current == null) return;
    if (hovered || focused) {
      elapsed.stop();
      if (motion.status == AnimationStatus.reverse) motion.forward();
      return;
    }
    elapsed.start();
    timer = Timer(lifetime - elapsed.elapsed, () {
      if (reduced) {
        finish();
      } else {
        final exiting = current;
        motion.reverse().then((_) {
          if (mounted && current == exiting) finish();
        });
      }
    });
  }

  void finish() {
    elapsed.stop();
    motion.stop();
    resetSwipe();
    timer?.cancel();
    hovered = focused = false;
    setState(() => current = null);
    if (pending.isNotEmpty) show(pending.removeAt(0));
  }

  @override
  void dispose() {
    timer?.cancel();
    swipe.dispose();
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = current;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (message != null)
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final media = MediaQuery.of(context);
                final compact =
                    constraints.maxWidth <
                    TRGeneratedBreakpoints.adaptiveCompact;
                const edge = TRGeneratedSpacing.lg;
                final safe = media.padding;
                final floor = math.max(media.viewInsets.bottom, safe.bottom);
                final target = anchor;
                final bottom = target == null
                    ? floor +
                          (compact
                              ? TRGeneratedSpacing.size3xl
                              : TRGeneratedSpacing.size4xl)
                    : math.max(
                        floor + edge,
                        constraints.maxHeight -
                            target.top +
                            (compact
                                ? edge
                                : TRGeneratedSpacing.lg +
                                      TRGeneratedSpacing.xs),
                      );
                final left = safe.left + edge,
                    right = constraints.maxWidth - safe.right - edge;
                final width = math.min(
                  TRGeneratedLayerMetrics.toastWidth,
                  math.max(0.0, right - left),
                );
                final center = (target?.center.dx ?? (left + right) / 2).clamp(
                  left + width / 2,
                  math.max(left + width / 2, right - width / 2),
                );
                final action = message.action;
                Widget surface = _Surface(
                  message: message,
                  activate: () {
                    if (current != message || action == null) return;
                    finish();
                    action.run();
                  },
                );
                void dismiss() {
                  if (mounted && current == message) finish();
                }

                final body = trActionSurface(enabled: true, child: surface);
                surface = SlideTransition(
                  position: swipe.drive(
                    Tween(begin: Offset.zero, end: const Offset(1, 0)),
                  ),
                  child: Builder(
                    key: ObjectKey(message),
                    builder: (card) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTap: dismiss,
                      onHorizontalDragStart: (_) {
                        if (current != message) return;
                        swipe.stop();
                        swipeTarget = null;
                      },
                      onHorizontalDragUpdate: (details) {
                        if (current != message) return;
                        swipe.value += details.primaryDelta! / card.size!.width;
                      },
                      onHorizontalDragEnd: (details) {
                        if (current == message) {
                          settleSwipe(details.primaryVelocity);
                        }
                      },
                      onHorizontalDragCancel: () {
                        if (current == message && swipeTarget == null) {
                          settleSwipe(null);
                        }
                      },
                      child: body,
                    ),
                  ),
                );
                if (action != null) {
                  surface = MouseRegion(
                    key: ObjectKey(message),
                    onEnter: (_) {
                      hovered = true;
                      schedule();
                    },
                    onExit: (_) {
                      hovered = false;
                      schedule();
                    },
                    child: Focus(
                      canRequestFocus: false,
                      onFocusChange: (value) {
                        if (mounted && current == message) {
                          focused = value;
                          schedule();
                        }
                      },
                      child: surface,
                    ),
                  );
                }
                return Stack(
                  children: [
                    Positioned(
                      left: center - width / 2,
                      width: width,
                      bottom: math.min(
                        bottom,
                        math.max(
                          floor,
                          constraints.maxHeight -
                              safe.top -
                              TRGeneratedSpacing.size4xl,
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Semantics(
                          container: true,
                          liveRegion: true,
                          label: widget.semanticLabel,
                          onDismiss: dismiss,
                          child: AnimatedBuilder(
                            animation: motion,
                            child: surface,
                            builder: (_, child) {
                              final t = TRGeneratedMotion.easeOut.transform(
                                motion.value,
                              );
                              return Opacity(
                                opacity: t,
                                child: Transform.translate(
                                  offset: Offset(
                                    0,
                                    TRGeneratedSpacing.sm * (1 - t),
                                  ),
                                  child: child,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }
}

class _Surface extends StatelessWidget {
  const _Surface({required this.message, required this.activate});
  final _Message message;
  final VoidCallback activate;
  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final colors = light ? TRGeneratedColors.light : TRGeneratedColors.dark;
    final inverse = light ? TRGeneratedColors.dark : TRGeneratedColors.light;
    final icon = switch (message.variant) {
      TRStatusVariant.neutral => null,
      TRStatusVariant.info => (LucideIcons.info, inverse.infoForeground),
      TRStatusVariant.success => (
        LucideIcons.circleCheck,
        inverse.successForeground,
      ),
      TRStatusVariant.warning => (
        LucideIcons.triangleAlert,
        inverse.warningForeground,
      ),
      TRStatusVariant.danger => (LucideIcons.circleX, inverse.dangerForeground),
    };
    final action = message.action;
    final button = action == null
        ? null
        : TRButton(
            appearance: TRAppearance.ghost,
            onPressed: activate,
            child: Text(action.label),
          );
    final offset = opticalInset(context, button);
    final rail = surfaceRail(TRGeneratedSpacing.lg, [offset]);
    final text = Text(
      message.text,
      maxLines: action == null ? 3 : null,
      overflow: action == null ? TextOverflow.ellipsis : null,
      style: TextStyle(
        inherit: false,
        fontFamily: TRGeneratedFontFamilies.body,
        fontFamilyFallback: TRGeneratedFontFamilies.fallback,
        fontSize: TRGeneratedTypographySizes.sm,
        fontWeight: TRGeneratedFontWeights.medium,
        height:
            TRGeneratedFlutterRendering.normalLineMd /
            TRGeneratedTypographySizes.sm,
        color: colors.textInverse,
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceInverse,
        borderRadius: BorderRadius.circular(TRGeneratedRadii.xl),
        boxShadow: const [TRGeneratedShadows.raised],
      ),
      padding: action == null
          ? const EdgeInsets.symmetric(
              horizontal: TRGeneratedSpacing.lg,
              vertical: TRGeneratedSpacing.md,
            )
          : EdgeInsetsDirectional.fromSTEB(
              rail,
              TRGeneratedSpacing.sm,
              edgePadding(rail, offset),
              TRGeneratedSpacing.sm,
            ),
      child: button == null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              spacing: TRGeneratedSpacing.sm,
              children: [
                if (icon case (final glyph, final foreground))
                  Icon(
                    glyph,
                    color: foreground,
                    size: TRGeneratedControlMetrics.lgIconSize,
                  ),
                Flexible(child: text),
              ],
            )
          : OverflowBar(
              spacing: TRGeneratedSpacing.sm,
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                text,
                Theme(
                  data: light ? TinyrackTheme.dark() : TinyrackTheme.light(),
                  child: button,
                ),
              ],
            ),
    );
  }
}
