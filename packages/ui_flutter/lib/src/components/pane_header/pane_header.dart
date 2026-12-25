import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../internal/optical.dart';
import '../../internal/header_controls.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../button/button.dart';
import '../menu/menu.dart';
import '../separator/separator.dart';
import '../spinner/spinner.dart';

part 'pane_action.dart';
part 'pane_slots.dart';
part 'floating_pane.dart';

/// One row above a document. Keeps the file identity available on narrow
/// screens and delegates action overflow and hit targets to the pane rail.
/// The parent owns outer padding. The last action stays visible.
class TRDocumentToolbar extends StatelessWidget {
  const TRDocumentToolbar({
    required this.title,
    this.actions = const [],
    super.key,
  });
  final Widget title;
  final List<TRPaneAction> actions;
  @override
  Widget build(BuildContext context) {
    final identity = DefaultTextStyle.merge(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      child: title,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: TRControlMetrics.heightOf(
          TRUiDensityScope.resolveSize(context, null),
        ),
      ),
      child: actions.isEmpty
          ? Align(alignment: AlignmentDirectional.centerStart, child: identity)
          : _PaneActionRow(
              identity: identity,
              actions: actions,
              title: title,
              leadingWidth: 0,
            ),
    );
  }
}

/// How [TRPaneHeader] places its leading content against the inline inset.
enum TRPaneHeaderLeadingAlignment {
  /// The leading content is an icon control of the scope's size (a menu or
  /// Back button). Align its glyph to the content inset unless that would
  /// leave less space beside the control than above it.
  glyph,

  /// The leading content's box starts at the inset (an avatar or a logo).
  box,
}

/// Shared title, description, and action chrome for one application pane.
///
/// The inline inset follows the pane's width: a compact pane (a phone) uses
/// [TRSpacing.large], the inset its content uses, and wider panes use
/// [TRSpacing.extraLarge]. A leading icon control is aligned by its glyph
/// (see [TRPaneHeaderLeadingAlignment]).
class TRPaneHeader extends StatelessWidget {
  /// Standard pane chrome. All slots share the scoped control height.
  /// Use either paneActions or a special trailing group, never both.
  factory TRPaneHeader.standard({
    required TRPaneTitle title,
    TRPaneLeading? leading,
    TRPaneTrailing? trailing,
    List<TRPaneAction> paneActions = const [],
    Widget? description,
    TRPaneHeaderLeadingAlignment leadingAlignment =
        TRPaneHeaderLeadingAlignment.glyph,
    double? contentMaxWidth,
    bool divider = false,
    Key? key,
  }) {
    if (trailing != null && paneActions.isNotEmpty) {
      throw ArgumentError('Use trailing or paneActions, not both.');
    }
    return TRPaneHeader(
      key: key,
      session: true,
      title: title._build(),
      leading: leading?._build(),
      actions: trailing?._children ?? const [],
      fixedIcons: trailing?._singleLine ?? false,
      paneActions: paneActions,
      description: description,
      leadingAlignment: leadingAlignment,
      contentMaxWidth: contentMaxWidth,
      divider: divider,
    );
  }

  /// Compatibility constructor. New code uses [TRPaneHeader.standard].
  const TRPaneHeader({
    required this.title,
    this.description,
    this.leading,
    this.leadingAlignment = TRPaneHeaderLeadingAlignment.glyph,
    this.actions = const <Widget>[],
    this.fixedIcons = false,
    this.session = false,
    this.paneActions = const <TRPaneAction>[],
    this.contentMaxWidth,
    this.divider = true,
    super.key,
  });
  final bool fixedIcons;

  /// Shared neutral floating controls. The compatibility constructor opts out.
  final bool session;

  /// Below this pane width the header uses the compact inline inset.
  static const double compactWidth = TRGeneratedBreakpoints.adaptiveCompact;

  /// Inline inset of a header (and of content that shares its leading edge)
  /// in a pane [width] wide.
  static double inlineInsetFor(double width) =>
      width < compactWidth ? TRSpacing.large : TRSpacing.extraLarge;

  /// Distance between an icon control's box and its glyph in [context].
  static double glyphInsetOf(BuildContext context) {
    final size = TRUiDensityScope.resolveSize(context, null);
    return TRControlMetrics.iconInsetOf(size);
  }

  /// How [leading] meets the inline inset.
  final TRPaneHeaderLeadingAlignment leadingAlignment;

  /// The pane's primary heading.
  final Widget title;

  /// Optional supporting text rendered below [title].
  final Widget? description;

  /// Optional content before the title group, such as a Back action.
  final Widget? leading;

  /// Actions associated with the entire pane.
  ///
  /// A single editor action shares the title line. Use paneActions for
  /// multiple commands that need overflow rather than legacy wrapping.
  final List<Widget> actions;

  /// Single-line alternative to [actions]. Buttons and overflow use the same
  /// scoped size as standalone header controls. The last action stays visible
  /// when secondary commands move into the overflow menu.
  final List<TRPaneAction> paneActions;

  /// Optional maximum width for the header identity and action rail.
  ///
  /// The divider continues to span the complete pane. A pane whose body caps
  /// and centres its readable content can pass the same cap here so its title,
  /// actions, and body retain one leading edge on a wide window.
  final double? contentMaxWidth;

  /// Whether to separate the header from the pane body.
  final bool divider;

  /// Height a header rests at in [context], with or without controls.
  ///
  /// The header token, or the scope's control plus the header's block inset
  /// when that is taller: a header must hold its own controls without growing,
  /// or a header with a back button stands taller than the one beside it and
  /// their rules part. [TRAppShellHeader] and product chrome that sits beside
  /// a pane header (a sidebar brand bar) use the same height.
  static double restingHeightOf(BuildContext context) {
    final comfortable = TRUiDensityScope.of(context) == TRUiDensity.comfortable;
    final base = comfortable
        ? TRMeasurements.headerHeight + TRSpacing.large
        : TRMeasurements.headerHeight;
    final control = TRControlMetrics.heightOf(
      TRUiDensityScope.resolveSize(context, null),
    );
    return math.max(base, control + TRSpacing.small * 2);
  }

  @override
  Widget build(BuildContext context) {
    // A resting height rather than an inset that the content adds to. Sized by
    // its contents, a header carrying an action stood a control taller than a
    // title-only one, so two panes side by side put their titles and their
    // rules on different lines. The inset that remains is breathing room for
    // content that outgrows the resting height, not the thing that sets it.
    final minHeight = TRPaneHeader.restingHeightOf(context);
    return LayoutBuilder(
      builder: (context, constraints) =>
          _build(context, minHeight, constraints.maxWidth),
    );
  }

  Widget _build(BuildContext context, double minHeight, double width) {
    // Centre the content rail before compensating either edge independently.
    final inset = contentMaxWidth != null && width.isFinite
        ? math.max(inlineInsetFor(width), (width - contentMaxWidth!) / 2)
        : inlineInsetFor(width);
    // Anchor the glyph to the content rail, but never leave less space
    // beside the hit target than above it. A full-size phone control thus
    // sits in a square the height of the header, including its focus fill.
    final icon =
        leading != null &&
        leadingAlignment == TRPaneHeaderLeadingAlignment.glyph;
    final size = TRUiDensityScope.resolveSize(context, null);
    final blockInset = (minHeight - TRControlMetrics.heightOf(size)) / 2;
    final iconInset = math.max(
      edgePadding(inset, glyphInsetOf(context)),
      blockInset,
    );
    final start = icon ? iconInset : inset;
    // Responsive actions only know their painted edge after collapsing labels.
    final end = paneActions.isNotEmpty
        ? 0.0
        : fixedIcons || (session && actions.length == 1 && description == null)
        ? iconInset
        : math.max(
            blockInset,
            edgePadding(inset, opticalInset(context, actions.lastOrNull)),
          );
    assert(actions.isEmpty || paneActions.isEmpty);
    final single = description == null && !fixedIcons && actions.length == 1;
    final caption = title;
    final oneLine = DefaultTextStyle.merge(
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      child: title,
    );
    final floating = _FloatState.of(context);
    // Diffuse only the glyphs passing behind the caption, not the whole
    // header. The tooltip and the title paint above the filter. Search and
    // interactive custom titles keep their own layout and focus identity.
    final soften =
        floating != null &&
        floating.keepTitle &&
        !floating.titleSurface &&
        floating.progress > 0;
    final identity = _TRPaneHeaderIdentity(
      endsWithMenu: title is _MenuTitle && description == null,
      title: description != null && paneActions.isEmpty
          ? title
          : caption is Text && caption.data != null
          ? Tooltip(
              message: caption.data!,
              excludeFromSemantics: true,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (soften)
                    Positioned.fill(
                      left: -TRSpacing.extraSmall,
                      right: -TRSpacing.extraSmall,
                      child: IgnorePointer(
                        child: ClipRRect(
                          borderRadius: const BorderRadius.all(TRRadii.small),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(
                              sigmaX: TRSpacing.extraSmall * floating.progress,
                              sigmaY: TRSpacing.extraSmall * floating.progress,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  oneLine,
                ],
              ),
            )
          : oneLine,
      description: description,
      // A decorative glyph is not a floating control.
      leading: leading == null || (session && leading is Icon)
          ? leading
          : _FloatingGroup(child: leading!),
      gap: icon ? TRSpacing.small : TRSpacing.medium,
    );
    final side = TRControlMetrics.heightOf(size);
    final reservedTitle =
        TRMeasurements.measureXs +
        TRSpacing.small +
        (leading == null ? 0 : side + TRSpacing.small);
    final maxAction = math.max(side, width - start - end - reservedTitle);
    final content = paneActions.isNotEmpty
        ? _PaneActionRow(
            session: session,
            identity: identity,
            actions: paneActions,
            endInset: inset,
            minimumEnd: blockInset,
            title: title,
            leadingWidth: leading == null
                ? 0
                : TRControlMetrics.heightOf(size) +
                      (icon ? TRSpacing.small : TRSpacing.medium),
          )
        : single
        ? Row(
            spacing: TRSpacing.small,
            children: [
              Expanded(child: identity),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxAction),
                child: _FloatingGroup(
                  child: DefaultTextStyle.merge(
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    child: actions.single,
                  ),
                ),
              ),
            ],
          )
        : fixedIcons
        ? Row(
            children: [
              Expanded(child: identity),
              SizedBox(width: icon ? TRSpacing.small : TRSpacing.medium),
              _FloatingGroup(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing:
                      TRUiDensityScope.of(context) == TRUiDensity.comfortable
                      ? 0
                      : TRSpacing.small,
                  children: actions,
                ),
              ),
            ],
          )
        : Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            // Centres the runs inside the resting height, so a short identity sits
            // on the header's middle line rather than against its top inset.
            runAlignment: WrapAlignment.center,
            spacing: TRSpacing.extraLarge,
            runSpacing: TRSpacing.medium,
            children: <Widget>[
              identity,
              if (actions.isNotEmpty)
                _FloatingGroup(
                  child: Wrap(
                    spacing: TRSpacing.small,
                    runSpacing: TRSpacing.small,
                    children: actions,
                  ),
                ),
            ],
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              start,
              TRSpacing.small,
              end,
              TRSpacing.small,
            ),
            child: session ? HeaderControls(child: content) : content,
          ),
        ),
        if (divider && _FloatState.of(context) == null)
          const TRSeparator(
            orientation: TRSeparatorOrientation.horizontal,
            variant: TRSeparatorVariant.muted,
          ),
      ],
    );
  }
}

class _TRPaneHeaderIdentity extends StatelessWidget {
  const _TRPaneHeaderIdentity({
    required this.endsWithMenu,
    required this.title,
    required this.description,
    required this.leading,
    required this.gap,
  });

  final bool endsWithMenu;
  final double gap;

  final Widget title;
  final Widget? description;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final content = _FloatingTitle(
      endsWithMenu: endsWithMenu,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: DefaultTextStyle.merge(
              style: TRTypography.resolve(context, TRTextVariant.headingSm),
              child: title,
            ),
          ),
          if (description case final description?) ...<Widget>[
            const SizedBox(height: TRSpacing.extraSmall),
            DefaultTextStyle.merge(
              style: TRTypography.resolve(
                context,
                TRTextVariant.bodySm,
              ).copyWith(color: context.tinyrackTheme.textMuted),
              child: description,
            ),
          ],
        ],
      ),
    );
    final leading = this.leading;
    if (leading == null) return content;
    // A title can itself be a row of controls, taller than one text line.
    // Centre its actual box unless supporting text needs a first-line anchor.
    if (description == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          leading,
          SizedBox(width: gap),
          Flexible(child: content),
        ],
      );
    }
    // The leading control sits on the title's line, whatever its size. It is
    // a control of the scope's size (a back or menu button), so the line it
    // centres on is that control's height: the title gets half the
    // difference as top inset and the control is centred within the line.
    // Top-aligned, a control taller than the title's line box left the title
    // riding high; a description below the title must not move the control
    // either, which centring the whole row would do.
    final titleStyle = TRTypography.resolve(context, TRTextVariant.headingSm);
    final titleLine =
        MediaQuery.textScalerOf(context).scale(titleStyle.fontSize!) *
        titleStyle.height!;
    final control = TRControlMetrics.heightOf(
      TRUiDensityScope.resolveSize(context, null),
    );
    final line = math.max(control, titleLine);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: line,
          child: Center(widthFactor: 1, child: leading),
        ),
        SizedBox(width: gap),
        Flexible(
          child: Padding(
            padding: EdgeInsets.only(top: (line - titleLine) / 2),
            child: content,
          ),
        ),
      ],
    );
  }
}
