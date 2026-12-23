import 'package:material_ui/material_ui.dart';

import '../../internal/framed_actions.dart';
import '../../generated/tokens.g.dart';
import '../../internal/card_layout.dart';
import '../../internal/optical.dart';
import '../../internal/disclosure.dart';

import '../../internal/focus_source.dart';
import '../text/text.dart';
import '../tree_nav/tree_nav.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../separator/separator.dart';

/// A list owns both the inset inside its border and the clearance on each
/// side of a separator. Rows own only the content inside their hit surface.
class TRListCard extends StatelessWidget {
  const TRListCard({
    required this.children,
    this.header,
    this.navigation = false,
    super.key,
  });

  /// Set for navigation rows built through application-specific wrappers.
  /// Direct TRNavigationRow children are recognized automatically.
  final bool navigation;

  final List<Widget> children;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final inset = CardRowLayout.surface(context);
    final extra = CardRowLayout.content - inset;
    final isNavigation =
        navigation ||
        children.isNotEmpty && children.every((row) => row is TRSettingsRow);
    final heading = header;
    return TRCard._list(
      inset: inset,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (heading != null)
            Padding(
              padding: EdgeInsets.fromLTRB(
                CardRowLayout.content,
                extra,
                CardRowLayout.content,
                children.isEmpty ? extra : CardRowLayout.content,
              ),
              child: heading,
            ),
          if (children.isNotEmpty)
            if (isNavigation)
              CardRowLayout(
                inset: extra,
                child: TRDividedRows._card(inset, children: children),
              )
            else
              Padding(
                padding: EdgeInsets.only(
                  top: heading == null ? extra : 0,
                  bottom: extra,
                ),
                child: TRDividedRows._card(
                  CardRowLayout.content,
                  children: children,
                ),
              ),
        ],
      ),
    );
  }
}

/// A divided list embedded in a section that already owns its heading and
/// surface. Prefer [TRListCard] for a standalone list.
class TRDividedRows extends StatelessWidget {
  const TRDividedRows({required this.children, super.key}) : _inset = null;
  const TRDividedRows._card(this._inset, {required this.children});
  final double? _inset;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: CardRowLayout.surface(context),
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const TRSeparator(),
        if (_inset case final inset?)
          Padding(
            key: rowSlotKey(children[i]),
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: CardContentBoundary(
              inset: inset,
              child: RowListScope(
                kind: RowListKind.divided,
                child: children[i],
              ),
            ),
          )
        else
          RowListScope(
            key: rowSlotKey(children[i]),
            kind: RowListKind.divided,
            child: children[i],
          ),
      ],
    ],
  );
}

/// A heading shared by settings cards, lists and forms. Its parent owns insets.
class TRSectionHeader extends StatelessWidget {
  const TRSectionHeader({
    required this.title,
    this.description,
    this.trailing,
    super.key,
  });
  final String title;
  final String? description;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Row(
    spacing: TRSpacing.medium,
    children: [
      Expanded(
        child: TRCardHeader(
          children: [
            Semantics(
              header: true,
              child: TRText(title, variant: TRTextVariant.headingSm),
            ),
            if (description case final subtitle?)
              TRText(
                subtitle,
                variant: TRTextVariant.bodySm,
                color: TRTextColor.muted,
              ),
          ],
        ),
      ),
      if (trailing != null) Semantics(container: true, child: trailing),
    ],
  );
}

// @tinyrack-preview card
/// A structured Tinyrack content surface.
class TRCard extends StatefulWidget {
  const TRCard({
    required this.child,
    this.header,
    this.focused = false,
    this.padding,
    this.semanticContainer = true,
    this.variant = TRCardVariant.defaultVariant,
    super.key,
  }) : _listInset = null,
       _media = false;

  /// Edge-to-edge media. The card clips the inner surface to the inner
  /// border arc; the outer owner still handles interaction and naming.
  const TRCard.media({
    required this.child,
    this.focused = false,
    this.semanticContainer = true,
    super.key,
  }) : _listInset = null,
       _media = true,
       header = null,
       padding = TRCardPadding.none,
       variant = TRCardVariant.defaultVariant;

  const TRCard._list({required this.child, required double inset})
    : _listInset = inset,
      _media = false,
      header = null,
      focused = false,
      padding = null,
      semanticContainer = true,
      variant = TRCardVariant.defaultVariant;

  final Widget? header;
  final bool _media;
  final double? _listInset;
  final Widget child;

  /// Whether the card paints the focus ring for the group it hosts.
  ///
  /// A card that frames several focusable children sets this while one of them
  /// holds focus so the group reads as one control. Give a field inside such a
  /// group [TRFieldAppearance.plain] so the ring is painted once, around the
  /// group, rather than twice. A field using [TRFieldAppearance.ghost] paints
  /// its own focus emphasis, so a card wrapping only that field should leave
  /// this off instead.
  /// The ring is painted over the card rather than around it, so turning it on
  /// never changes the card's size or layout.
  final bool focused;

  final TRCardPadding? padding;
  final bool semanticContainer;
  final TRCardVariant variant;

  @override
  State<TRCard> createState() => _TRCardState();
}

class _TRCardState extends State<TRCard> with TRFocusSourceMixin {
  @override
  void initState() {
    super.initState();
    initFocusSource();
  }

  @override
  void dispose() {
    disposeFocusSource();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    assert(
      !DisclosureContentScope.encloses(context),
      'Use TRDividedRows instead of a card in disclosure content.',
    );
    final padding = TRUiDensityScope.resolveCardPadding(
      context,
      widget.padding ?? (widget.header != null ? TRCardPadding.lg : null),
    );
    final base =
        widget._listInset ??
        switch (padding) {
          TRCardPadding.none => 0.0,
          TRCardPadding.sm => TRGeneratedSpacing.sm,
          TRCardPadding.md => TRGeneratedSpacing.md,
          TRCardPadding.lg => CardRowLayout.content,
        };
    // Support the documented header/content/footer column and direct slots.
    // Move padding inside the column, never paint outside its hit-test box.
    const innerRadius = TRGeneratedRadii.lg - TRGeneratedBorders.defaultWidth;
    final body = widget._media
        ? ClipRRect(
            borderRadius: const BorderRadius.all(
              Radius.elliptical(
                innerRadius,
                innerRadius -
                    TRGeneratedFlutterRendering.cardBlockInsetCorrection,
              ),
            ),
            child: widget.child,
          )
        : widget.child;
    final slots = body is Column ? body.children : [body];
    final footer = slots.lastOrNull;
    final start =
        footer is TRCardFooter && !slots.any((slot) => slot is Flexible)
        ? opticalInset(context, footer.children.firstOrNull, start: true)
        : 0.0;
    final inset = surfaceRail(base, [start]);
    final outer = widget._listInset == null && start == 0 ? inset : 0.0;
    Widget pad(Widget slot) => Padding(
      key: rowSlotKey(slot),
      padding: EdgeInsetsDirectional.only(
        start: slot is TRCardFooter ? edgePadding(inset, start) : inset,
        end: inset,
      ),
      child: slot,
    );
    final aligned = start == 0
        ? body
        : body is Column
        ? Column(
            key: body.key,
            mainAxisAlignment: body.mainAxisAlignment,
            mainAxisSize: body.mainAxisSize,
            crossAxisAlignment: body.crossAxisAlignment,
            textDirection: body.textDirection,
            verticalDirection: body.verticalDirection,
            textBaseline: body.textBaseline,
            spacing: body.spacing,
            children: [for (final item in slots) pad(item)],
          )
        : pad(body);
    final decoration = BoxDecoration(
      color: switch (widget.variant) {
        TRCardVariant.defaultVariant => colors.surface,
        TRCardVariant.outlined => Colors.transparent,
        TRCardVariant.elevated => colors.surfaceMuted,
      },
      border: Border.all(
        color: widget.variant == TRCardVariant.elevated
            ? Colors.transparent
            : colors.border,
        width: TRGeneratedBorders.defaultWidth,
      ),
      borderRadius: const BorderRadius.all(
        Radius.circular(TRGeneratedRadii.lg),
      ),
      boxShadow: widget.variant == TRCardVariant.elevated
          ? const [TRGeneratedShadows.raised]
          : null,
    );
    return Semantics(
      container: widget.semanticContainer,
      child: DecoratedBox(
        decoration: decoration,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: focusVisible(hasFocus: widget.focused)
                ? Border.all(
                    color: colors.focus,
                    width: TRGeneratedBorders.focusWidth,
                  )
                : null,
            borderRadius: const BorderRadius.all(
              Radius.circular(TRGeneratedRadii.lg),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: outer + TRGeneratedBorders.defaultWidth,
              // CSS line boxes retain their 1/64 px layout precision. Split
              // the residual block-size fraction across both card edges.
              vertical:
                  base +
                  TRGeneratedBorders.defaultWidth +
                  // The CSS text-line correction does not apply to a list of
                  // independently measured interaction surfaces.
                  (widget._listInset == null
                      ? TRGeneratedFlutterRendering.cardBlockInsetCorrection
                      : 0),
            ),
            child: CardContentBoundary(
              inset: outer,
              child: widget.header == null
                  ? aligned
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: CardRowLayout.content,
                      children: [
                        if (start == 0) widget.header! else pad(widget.header!),
                        aligned,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Groups a card title and description with the canonical small gap.
class TRCardHeader extends StatelessWidget {
  const TRCardHeader({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: TRGeneratedSpacing.xs,
    children: children,
  );
}

/// A card heading using the canonical heading-small typography.
class TRCardTitle extends StatelessWidget {
  const TRCardTitle({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: TRTypography.resolve(context, TRTextVariant.headingSm),
    child: child,
  );
}

/// Supporting card text using the canonical muted body-small typography.
class TRCardDescription extends StatelessWidget {
  const TRCardDescription({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: TRTypography.resolve(
      context,
      TRTextVariant.bodySm,
    ).copyWith(color: context.tinyrackTheme.textMuted),
    child: child,
  );
}

/// The main content region of a card.
class TRCardContent extends StatelessWidget {
  const TRCardContent({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// A wrapping row for card actions.
class TRCardFooter extends StatelessWidget {
  const TRCardFooter({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => FramedActions(
    child: Wrap(
      spacing: TRGeneratedSpacing.sm,
      runSpacing: TRGeneratedSpacing.sm,
      children: children,
    ),
  );
}
