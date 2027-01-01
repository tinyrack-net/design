import 'package:material_ui/material_ui.dart';

import '../../internal/framed_actions.dart';
import '../../generated/tokens.g.dart';
import '../../internal/card_layout.dart';
import '../../internal/row_surface.dart' show SettingsRail;
import '../../internal/settings_field.dart';
import '../../internal/optical.dart';
import '../../internal/disclosure.dart';

import '../../internal/focus_source.dart';
import '../text/text.dart';
import '../tree_nav/tree_nav.dart';
import '../disclosure/disclosure.dart' show TRDisclosureButton;
import '../../theme.dart';
import '../../tokens.dart';
import '../../layout_flow.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../separator/separator.dart';

/// A list owns the frame and separators. Each interactive row includes its
/// clearance in the hit target and paints up to the adjacent separators.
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
    return TRCard._list(
      inset: header == null && children.isEmpty
          ? CardRowLayout.surface(context)
          : 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header case final heading?)
            Padding(
              padding: EdgeInsets.all(CardRowLayout.content(context)),
              child: heading,
            ),
          if (children.isNotEmpty)
            TRDividedRows._card(header != null, navigation, children: children),
        ],
      ),
    );
  }
}

/// A divided list embedded in a section that already owns its heading and
/// surface. Prefer [TRListCard] for a standalone list.
class TRDividedRows extends StatelessWidget {
  const TRDividedRows({required this.children, super.key})
    : _hasHeader = null,
      _navigation = false;
  const TRDividedRows._card(
    this._hasHeader,
    this._navigation, {
    required this.children,
  });
  final bool? _hasHeader;
  final bool _navigation;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final gap = CardRowLayout.surface(context);
    final card = _hasHeader != null;
    final rail = DisclosureRail.of(context, this);
    final settings = DisclosureRail.settingsOf(context, this);
    final inset = card ? CardRowLayout.content(context) : rail ?? 0.0;
    final arc = Radius.circular(
      TRRadii.of(context).lg - TRGeneratedBorders.defaultWidth,
    );
    Widget slot(int index) {
      final child = children[index];
      final first = index == 0;
      final last = index == children.length - 1;
      final row = child is TRSettingsRow || _navigation;
      final field = child is SettingsFullRow;
      // Embedded settings rows own their target height. Never add card
      // clearance to both ends of a full-row action.
      final embedded = settings && child is TRSettingsRow;
      final clearance = settings
          ? EdgeInsets.symmetric(
              vertical: child is TRDisclosureButton ? 0 : TRSpacing.small,
            )
          : EdgeInsets.only(
              top: first && _hasHeader != false ? 0 : gap,
              bottom: last && !card ? 0 : gap,
            );
      // Keep plain content on the original rail. Only full-row controls
      // take ownership of the space between their contents and the frame.
      Widget body = child;
      if (child is SettingsTextInput || child is SettingsTextPlaceholder) {
        body = SettingsFieldScope(
          inset: inset,
          select: false,
          textRow: true,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: child,
          ),
        );
      } else if (field) {
        body = SettingsFieldScope(
          inset: inset,
          select: child is SettingsChoice,
          child: child,
        );
      } else if (embedded) {
        body = SettingsRail(icons: false, inset: inset, child: child);
      } else if (row && (card || rail != null)) {
        body = CardRowLayout(inset: inset, child: child);
      } else if (!row) {
        body = card
            ? Padding(
                padding:
                    EdgeInsets.symmetric(
                      horizontal: CardRowLayout.content(context),
                    ).copyWith(
                      top: first
                          ? (_hasHeader ? 0 : CardRowLayout.content(context))
                          : gap,
                      bottom: last ? CardRowLayout.content(context) : gap,
                    ),
                child: CardContentBoundary(
                  inset: CardRowLayout.content(context),
                  child: child,
                ),
              )
            : rail != null &&
                  child is TRDisclosureButton &&
                  child.content is TRDividedRows
            ? Padding(
                padding: clearance,
                child: DisclosureRail(rail, child: child),
              )
            : Padding(
                padding: clearance.copyWith(left: inset, right: inset),
                child: child,
              );
      }
      return RowListScope(
        key: rowSlotKey(child),
        kind: embedded ? RowListKind.settings : RowListKind.divided,
        radius: BorderRadius.vertical(
          top: first && _hasHeader == false ? arc : Radius.zero,
          bottom: last && card ? arc : Radius.zero,
        ),
        clearance: row && !embedded ? clearance : EdgeInsets.zero,
        child: SettingsTextRow.wrap(child, body),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0 || (settings && children[i] is TRNavigationRow))
            if (settings)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: inset),
                child: const TRSeparator(variant: TRSeparatorVariant.muted),
              )
            else
              const TRSeparator(),
          slot(i),
        ],
      ],
    );
  }
}

/// A non-interactive heading aligned to the outside of a settings surface.
/// The section owns the heading-to-content gap. Place siblings in
/// [TRFlowColumn.pageGroups]. A trailing action owns its own semantics.
class TRSettingsSection extends StatelessWidget {
  const TRSettingsSection({
    required this.title,
    required Widget this.child,
    this.description,
    this.trailing,
    super.key,
  });

  /// For a lazy list whose first card is built by a separate sliver. The
  /// heading includes the same bottom gap as the composed section.
  const TRSettingsSection.heading({
    required this.title,
    this.description,
    this.trailing,
    super.key,
  }) : child = null;

  final String title;
  final String? description;
  final Widget? trailing;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final caption = Semantics(
      header: true,
      child: Text(
        title,
        style: TRTypography.settingsGroupLabelOf(
          context,
        ).copyWith(color: context.tinyrackTheme.textMuted),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (trailing case final action?)
          Row(
            spacing: TRSpacing.of(context).sm,
            children: [
              Expanded(child: caption),
              action,
            ],
          )
        else
          caption,
        if (description case final detail?) ...[
          SizedBox(height: TRSpacing.of(context).xs),
          TRText(
            detail,
            variant: TRTextVariant.bodySm,
            color: TRTextColor.muted,
          ),
        ],
        SizedBox(height: TRSpacing.of(context).sm),
        ?child,
      ],
    );
  }
}

/// A general heading for non-settings cards, lists and forms. Its parent owns insets.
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
    spacing: TRSpacing.of(context).md,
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
          TRCardPadding.sm => TRSpacing.of(context).sm,
          TRCardPadding.md => TRSpacing.of(context).md,
          TRCardPadding.lg => CardRowLayout.content(context),
        };
    // Support the documented header/content/footer column and direct slots.
    // Move padding inside the column, never paint outside its hit-test box.
    final innerRadius =
        TRRadii.of(context).lg - TRGeneratedBorders.defaultWidth;
    final body = widget._media
        ? ClipRRect(
            borderRadius: BorderRadius.all(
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
      borderRadius: BorderRadius.all(Radius.circular(TRRadii.of(context).lg)),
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
            borderRadius: BorderRadius.all(
              Radius.circular(TRRadii.of(context).lg),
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
            child: FramedFields(
              child: CardContentBoundary(
                inset: outer,
                child: widget.header == null
                    ? aligned
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: CardRowLayout.content(context),
                        children: [
                          if (start == 0)
                            widget.header!
                          else
                            pad(widget.header!),
                          aligned,
                        ],
                      ),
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
    spacing: TRSpacing.of(context).xs,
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
      spacing: TRSpacing.of(context).sm,
      runSpacing: TRSpacing.of(context).sm,
      children: children,
    ),
  );
}
