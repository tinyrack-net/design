import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../internal/optical.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../button/button.dart';
import '../menu/menu.dart';
import '../pane_header/pane_header.dart';
import '../separator/separator.dart';

/// Fixed chrome for a file viewer or document editor: a header, a body, an
/// optional find or go-to layer over the body, and a bottom tool bar.
///
/// The frame owns the geometry between the slots. The header and the tool bar
/// keep their height while the body changes state (loading, ready, find open,
/// a different file), so the body rect only depends on the pane size. Find
/// fields and page inputs belong in [overlay]; they float over the top of the
/// body instead of pushing it down. Commands that cannot run yet stay in the
/// tool bar, disabled, rather than disappearing.
///
/// ```dart
/// TRViewerFrame(
///   header: TRPaneHeader.standard(title: TRPaneTitle.text('report.pdf')),
///   body: pages,
///   overlay: finding ? findField : null,
///   toolbar: TRViewerToolbar(leading: [previous, page, next]),
/// )
/// ```
class TRViewerFrame extends StatelessWidget {
  const TRViewerFrame({
    required this.body,
    this.header,
    this.toolbar,
    this.overlay,
    this.chromeVisible = true,
    super.key,
  });

  /// Usually a [TRPaneHeader.standard] with a persistent title.
  final Widget? header;

  /// Content that fills the space between header and tool bar.
  final Widget body;

  /// A [TRViewerToolbar]. Keep it present in every state of one viewer.
  final Widget? toolbar;

  /// Transient input shown over the top of [body], such as find or go to
  /// page. The frame supplies its surface, inset and width cap.
  final Widget? overlay;

  /// Hides the header and tool bar for immersive viewing while keeping their
  /// space, so the body neither moves nor rescales when the chrome returns.
  final bool chromeVisible;

  /// Distance from the top of the body to just below a single-row
  /// [overlay], such as a find field. Scrolling content shown together
  /// with the overlay starts here so the first line is not covered.
  static double overlayExtentOf(BuildContext context) =>
      TRSpacing.medium +
      TRSpacing.small * 2 +
      TRControlMetrics.heightOf(TRUiDensityScope.resolveSize(context, null)) +
      TRSpacing.small;

  @override
  Widget build(BuildContext context) {
    Widget chrome(Widget child) =>
        TRViewerChrome(visible: chromeVisible, child: child);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null) chrome(header!),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              body,
              if (overlay != null)
                PositionedDirectional(
                  top: TRSpacing.medium,
                  start: TRSpacing.medium,
                  end: TRSpacing.medium,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: TRMeasurements.overlayWidthMd,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: _OverlaySurface(child: overlay!),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (toolbar != null) chrome(toolbar!),
      ],
    );
  }
}

/// Fades viewer chrome that lives outside a [TRViewerFrame], such as a
/// thumbnail strip, together with the frame's own header and toolbar.
///
/// Hidden chrome keeps its space, so the body does not move, and it is
/// removed from hit testing, focus traversal and semantics. Reduced motion
/// switches visibility without animating.
class TRViewerChrome extends StatelessWidget {
  const TRViewerChrome({required this.visible, required this.child, super.key});

  /// Whether the chrome is shown and interactive.
  final bool visible;

  /// The chrome. It keeps its layout size while hidden.
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !visible,
    child: ExcludeFocus(
      excluding: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : TRMotion.fast,
          child: child,
        ),
      ),
    ),
  );
}

class _OverlaySurface extends StatelessWidget {
  const _OverlaySurface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final start = opticalInset(context, child, start: true);
    final end = opticalInset(context, child);
    final rail = surfaceRail(TRSpacing.small, [
      start,
      end,
    ], paintedBorder: true);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.border),
          borderRadius: const BorderRadius.all(TRRadii.large),
          boxShadow: const [TRShadows.overlay],
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            edgePadding(rail, start),
            TRSpacing.small,
            edgePadding(rail, end),
            TRSpacing.small,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A secondary command in a [TRViewerToolbar].
///
/// With [selected] it is a toggle: the glyph keeps its place and only its
/// fill changes, and the overflow menu shows a check.
class TRViewerAction {
  const TRViewerAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.selected,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool? selected;
}

/// The bottom command rail of a [TRViewerFrame].
///
/// It rests at the same height as a pane header in the same density, never
/// wraps and aligns the first glyph with a header's leading glyph.
///
/// * [leading] starts the row. When it does not fit, it scrolls sideways
///   instead of wrapping or overflowing.
/// * [middle] takes the remaining width, e.g. a seek slider.
/// * [trailing] ends the row at its natural width.
/// * [actions] follow [trailing] as icon buttons and collapse into one
///   overflow menu on a compact rail.
///
/// The arrangement depends only on the rail width, never on the state of a
/// command: a command that cannot run stays in place, disabled.
class TRViewerToolbar extends StatelessWidget {
  const TRViewerToolbar({
    this.leading = const [],
    this.middle,
    this.trailing = const [],
    this.actions = const [],
    this.semanticLabel,
    this.overflowLabel,
    this.padded = true,
    super.key,
  });

  final List<Widget> leading;
  final Widget? middle;
  final List<Widget> trailing;
  final List<TRViewerAction> actions;
  final String? semanticLabel;

  /// Accessible name of the overflow menu. Defaults to the platform's
  /// "More" label.
  final String? overflowLabel;

  /// Whether the rail supplies the pane's inline inset. Turn it off when the
  /// frame already sits inside a padded document layout.
  final bool padded;

  /// Height of the rail without its top rule.
  static double heightOf(BuildContext context) =>
      TRPaneHeader.restingHeightOf(context);

  /// Gap between neighbouring commands in [context].
  static double gapOf(BuildContext context) =>
      TRUiDensityScope.of(context) == TRUiDensity.comfortable
      ? 0
      : TRSpacing.extraSmall;

  /// Below this rail width [actions] move into the overflow menu.
  static const double compactWidth = TRPaneHeader.compactWidth;

  @override
  Widget build(BuildContext context) {
    final height = heightOf(context);
    final control = TRControlMetrics.heightOf(
      TRUiDensityScope.resolveSize(context, null),
    );
    final gap = gapOf(context);
    Widget action(TRViewerAction item) {
      final button = TRIconButton(
        appearance: item.selected == true
            ? TRAppearance.solid
            : TRAppearance.ghost,
        label: item.label,
        icon: Icon(item.icon),
        onPressed: item.onPressed,
      );
      return item.selected == null
          ? button
          : Semantics(toggled: item.selected, child: button);
    }

    return Semantics(
      container: true,
      label: semanticLabel,
      child: FocusTraversalGroup(
        policy: ReadingOrderTraversalPolicy(),
        child: ColoredBox(
          color: context.tinyrackTheme.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TRSeparator(variant: TRSeparatorVariant.muted),
              SizedBox(
                height: height,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final collapse = box.maxWidth < compactWidth;
                    // A selected icon and its ghost state share one position,
                    // including when the action group collapses into a menu.
                    double paddingFor(Widget? edge, {bool start = false}) {
                      if (!padded) return 0;
                      final icon =
                          edge is TRIconButton ||
                          (!start && actions.isNotEmpty);
                      final offset = icon
                          ? TRPaneHeader.glyphInsetOf(context)
                          : opticalInset(context, edge, start: start);
                      return math.max(
                        edgePadding(
                          TRPaneHeader.inlineInsetFor(box.maxWidth),
                          offset,
                        ),
                        (height - control) / 2,
                      );
                    }

                    return Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: paddingFor(leading.firstOrNull, start: true),
                        end: paddingFor(trailing.lastOrNull),
                      ),
                      child: Row(
                        spacing: gap,
                        children: [
                          if (middle == null)
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  primary: false,
                                  child: Row(spacing: gap, children: leading),
                                ),
                              ),
                            )
                          else ...[
                            ...leading,
                            Expanded(child: middle!),
                          ],
                          ...trailing,
                          if (actions.isNotEmpty && collapse)
                            TRMenu.icon(
                              icon: const Icon(LucideIcons.ellipsis),
                              label:
                                  overflowLabel ??
                                  MaterialLocalizations.of(
                                    context,
                                  ).moreButtonTooltip,
                              menuChildren: [
                                for (final item in actions)
                                  if (item.selected == null)
                                    TRMenuItem(
                                      leadingIcon: Icon(item.icon),
                                      onPressed: item.onPressed,
                                      child: Text(item.label),
                                    )
                                  else
                                    TRMenuCheckboxItem(
                                      value: item.selected,
                                      closeOnActivate: true,
                                      onChanged: item.onPressed == null
                                          ? null
                                          : (_) => item.onPressed!(),
                                      child: Text(item.label),
                                    ),
                              ],
                            )
                          else
                            for (final item in actions) action(item),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A numeric status in a [TRViewerToolbar], such as `3 / 12`, `125%` or a
/// playback time.
///
/// Figures are tabular and the box reserves the width of [reserve], the
/// widest value it will show, so neighbours do not move as the value changes.
class TRViewerReadout extends StatelessWidget {
  /// A passive value at control height.
  const TRViewerReadout(
    this.value, {
    required this.reserve,
    this.semanticLabel,
    this.liveRegion = false,
    this.muted = false,
    super.key,
  }) : onPressed = null,
       _button = false;

  /// A value that opens a related command, such as go to page or reset zoom.
  /// It keeps its button chrome while [onPressed] is null.
  const TRViewerReadout.button(
    this.value, {
    required this.reserve,
    required this.onPressed,
    this.semanticLabel,
    this.liveRegion = false,
    super.key,
  }) : muted = false,
       _button = true;

  final String value;

  /// The widest text [value] may take, e.g. `'88 / 88'` for a 12 page file.
  final String reserve;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final bool liveRegion;
  final bool muted;
  final bool _button;

  /// Tabular label style the readout measures and paints with.
  static TextStyle styleOf(BuildContext context) =>
      TRControlMetrics.labelStyleOf(
        TRUiDensityScope.resolveSize(context, null),
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// Width the readout's text box reserves in [context].
  static double widthOf(BuildContext context, String reserve) {
    final painter = TextPainter(
      text: TextSpan(text: reserve, style: styleOf(context)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width.ceilToDouble();
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final style = styleOf(context);
    final colors = context.tinyrackTheme;
    final text = SizedBox(
      width: widthOf(context, reserve),
      child: Text(
        value,
        textAlign: TextAlign.center,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        style: _button
            ? style
            : style.copyWith(color: muted ? colors.textMuted : colors.text),
      ),
    );
    final Widget content = _button
        ? TRButton(
            appearance: TRAppearance.ghost,
            onPressed: onPressed,
            child: text,
          )
        : SizedBox(
            height: TRControlMetrics.heightOf(
              TRUiDensityScope.resolveSize(context, null),
            ),
            child: Center(child: text),
          );
    return Semantics(
      liveRegion: liveRegion,
      label: semanticLabel,
      child: content,
    );
  }
}
