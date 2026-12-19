import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../internal/focus_source.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../separator/separator.dart';

/// A list owns both the inset inside its border and the clearance on each
/// side of a separator. Rows own only the content inside their hit surface.
class TRListCard extends StatelessWidget {
  const TRListCard({required this.children, this.header, super.key});

  final List<Widget> children;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final inset = TRDividedRows._inset(context);
    return TRCard._list(
      inset: inset,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: inset,
        children: [
          ?header,
          if (children.isNotEmpty) TRDividedRows(children: children),
        ],
      ),
    );
  }
}

/// A divided list embedded in a section that already owns its heading and
/// surface. Prefer [TRListCard] for a standalone list.
class TRDividedRows extends StatelessWidget {
  const TRDividedRows({required this.children, super.key});
  final List<Widget> children;

  static double _inset(BuildContext context) =>
      switch (TRUiDensityScope.of(context)) {
        TRUiDensity.standard => TRSpacing.small,
        TRUiDensity.comfortable => TRSpacing.medium,
      };

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: _inset(context),
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const TRSeparator(),
        children[i],
      ],
    ],
  );
}

// @tinyrack-preview card
/// A structured Tinyrack content surface.
class TRCard extends StatefulWidget {
  const TRCard({
    required this.child,
    this.focused = false,
    this.padding,
    this.semanticContainer = true,
    this.variant = TRCardVariant.defaultVariant,
    super.key,
  }) : _listInset = null;

  const TRCard._list({required this.child, required double inset})
    : _listInset = inset,
      focused = false,
      padding = null,
      semanticContainer = true,
      variant = TRCardVariant.defaultVariant;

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
    final padding = TRUiDensityScope.resolveCardPadding(
      context,
      widget.padding,
    );
    final inset =
        widget._listInset ??
        switch (padding) {
          TRCardPadding.none => 0.0,
          TRCardPadding.sm => TRGeneratedSpacing.sm,
          TRCardPadding.md => TRGeneratedSpacing.md,
          TRCardPadding.lg => TRGeneratedSpacing.lg,
        };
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
              horizontal: inset + TRGeneratedBorders.defaultWidth,
              // CSS line boxes retain their 1/64 px layout precision. Split
              // the residual block-size fraction across both card edges.
              vertical:
                  inset +
                  TRGeneratedBorders.defaultWidth +
                  // The CSS text-line correction does not apply to a list of
                  // independently measured interaction surfaces.
                  (widget._listInset == null
                      ? TRGeneratedFlutterRendering.cardBlockInsetCorrection
                      : 0),
            ),
            child: widget.child,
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
  Widget build(BuildContext context) => Wrap(
    spacing: TRGeneratedSpacing.sm,
    runSpacing: TRGeneratedSpacing.sm,
    children: children,
  );
}
