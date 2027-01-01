import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';

import '../../internal/floating.dart';
import '../../internal/framed_actions.dart';
import '../../generated/tokens.g.dart';
import '../../internal/optical.dart';
import '../../internal/layer.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../scroll_area/scroll_area.dart';

/// Named outer sizes of a [TRDialog], limited by the available space.
enum TRDialogSize {
  /// One short decision or form. Height follows the content.
  standard,

  /// Browsing or searching. The frame stays put while the content changes.
  large,

  /// Side-by-side reading that needs the whole window.
  full,
}

// @tinyrack-preview dialog
/// A structured Tinyrack dialog surface for use with [showTRDialog].
class TRDialog extends StatelessWidget {
  const TRDialog({
    this.title,
    this.description,
    this.content,
    this.actions,
    this.size = TRDialogSize.standard,
    this.semanticLabel,
    super.key,
  }) : assert(
         title != null ||
             description != null ||
             content != null ||
             actions != null,
         'A dialog must contain at least one slot.',
       );

  /// The dialog owns insets and scrolling. Except in [TRDialogSize.standard]
  /// the body fills the remaining height even with short content.
  final TRDialogSize size;
  final Widget? title;
  final Widget? description;
  final Widget? content;
  final Widget? actions;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final media = MediaQuery.of(context);
    final start = opticalInset(context, actions, start: true);
    final end = opticalInset(context, actions);
    final rail = surfaceRail(TRFloatingStyles.modalInset, [start, end]);
    final languageCode = Localizations.localeOf(context).languageCode;
    final descriptionHeightFactor = languageCode == 'ko' || languageCode == 'ja'
        ? (TRGeneratedTypographySizes.sm *
                  TRGeneratedTypographyLineHeights.md) /
              (TRGeneratedTypographySizes.sm *
                      TRGeneratedTypographyLineHeights.md +
                  1)
        : 1.0;
    final maxHeight =
        media.size.height - TRGeneratedSpacing.size4xl - TRGeneratedSpacing.lg;
    final width = math.max(
      0.0,
      math.min(
        media.size.width - TRGeneratedSpacing.xl,
        TRGeneratedMeasurements.floatingDialogWidthStandard,
      ),
    );
    final fixedSize = switch (size) {
      TRDialogSize.standard => null,
      TRDialogSize.large => const Size(
        TRGeneratedMeasurements.floatingDialogWidthLarge,
        TRGeneratedMeasurements.floatingDialogHeightLarge,
      ),
      TRDialogSize.full => media.size,
    };
    final dialogConstraints = fixedSize != null
        ? BoxConstraints.tightFor(
            width: fixedSize.width,
            height: math.min(fixedSize.height, math.max(0.0, maxHeight)),
          )
        : BoxConstraints(
            minWidth: width,
            maxWidth: TRGeneratedMeasurements.floatingDialogWidthStandard,
            maxHeight: maxHeight,
          );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        TRFloatingStyles.radiusOf(TRFloatingFamily.modal),
      ),
      side: TRFloatingStyles.sideOf(context),
    );

    return Align(
      alignment: Alignment.center,
      child: Padding(
        padding: EdgeInsets.all(TRSpacing.of(context).md),
        child: ConstrainedBox(
          constraints: dialogConstraints,
          child: TRLayerBoundary(
            kind: TRLayerBoundaryKind.dialog,
            child: Material(
              clipBehavior: Clip.antiAlias,
              color: TRFloatingStyles.fillOf(context),
              elevation: 0,
              shadowColor: Colors.transparent,
              shape: shape,
              surfaceTintColor: Colors.transparent,
              type: MaterialType.card,
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                label: semanticLabel,
                role: SemanticsRole.dialog,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TRGeneratedBorders.defaultWidth,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical:
                          TRFloatingStyles.modalInset +
                          TRGeneratedBorders.defaultWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (title case final title?)
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: rail),
                            child: Transform.translate(
                              offset: const Offset(
                                0,
                                -TRGeneratedBorders.defaultWidth,
                              ),
                              child: TRLayerPartBoundary(
                                name: 'title',
                                child: DefaultTextStyle.merge(
                                  style: TRFloatingStyles.modalTitleOf(context),
                                  child: title,
                                ),
                              ),
                            ),
                          ),
                        if (description case final description?)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              rail,
                              TRSpacing.of(context).sm,
                              rail,
                              0,
                            ),
                            child: Align(
                              alignment: AlignmentDirectional.topStart,
                              heightFactor: descriptionHeightFactor,
                              child: TRLayerPartBoundary(
                                name: 'description',
                                child: SizedBox(
                                  width: double.infinity,
                                  child: DefaultTextStyle.merge(
                                    style: TRGeneratedTextStyles.bodySm
                                        .copyWith(
                                          color: colors.textMuted,
                                          fontFamilyFallback:
                                              TRGeneratedFontFamilies.fallback,
                                        ),
                                    child: description,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (content case final content?)
                          Flexible(
                            fit: fixedSize != null
                                ? FlexFit.tight
                                : FlexFit.loose,
                            child: SizedBox(
                              width: double.infinity,
                              child: Padding(
                                padding: EdgeInsets.only(
                                  top: title != null && description == null
                                      ? TRSpacing.of(context).md
                                      : TRSpacing.of(context).sm,
                                  bottom: TRSpacing.of(context).sm,
                                ),
                                child: TRLayerPartBoundary(
                                  name: 'body',
                                  child: LayoutBuilder(
                                    builder: (context, constraints) =>
                                        TRScrollArea(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: rail,
                                          ),
                                          thumbVisibility: null,
                                          child: DefaultTextStyle.merge(
                                            style: TRGeneratedTextStyles.bodySm
                                                .copyWith(
                                                  color: colors.text,
                                                  fontFamilyFallback:
                                                      TRGeneratedFontFamilies
                                                          .fallback,
                                                ),
                                            child: fixedSize == null
                                                ? content
                                                : ConstrainedBox(
                                                    constraints: BoxConstraints(
                                                      minHeight:
                                                          constraints.maxHeight,
                                                    ),
                                                    child: content,
                                                  ),
                                          ),
                                        ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (actions case final actions?)
                          Padding(
                            padding: EdgeInsetsDirectional.fromSTEB(
                              edgePadding(rail, start),
                              content != null
                                  ? TRSpacing.of(context).xs
                                  : FramedActions.gap(context),
                              edgePadding(rail, end),
                              0,
                            ),
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: FramedActions(child: actions),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows a modal Tinyrack dialog and resolves with the value passed to pop.
Future<T?> showTRDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  String? barrierLabel,
  bool useRootNavigator = true,
  bool useSafeArea = true,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
  bool? requestFocus,
}) {
  assert(debugCheckHasMaterialLocalizations(context));
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final colors = context.tinyrackTheme;
  final disableAnimations = MediaQuery.disableAnimationsOf(context);
  final resolvedBarrierLabel =
      barrierLabel ??
      MaterialLocalizations.of(context).modalBarrierDismissLabel;

  return navigator.push<T>(
    RawDialogRoute<T>(
      anchorPoint: anchorPoint,
      barrierColor: colors.scrim,
      barrierDismissible: barrierDismissible,
      barrierLabel: resolvedBarrierLabel,
      pageBuilder: (routeContext, animation, secondaryAnimation) {
        Widget page = Builder(builder: builder);
        if (useSafeArea) page = SafeArea(child: page);
        page = Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(routeContext).bottom,
          ),
          child: page,
        );
        return themes.wrap(page);
      },
      requestFocus: requestFocus,
      settings: routeSettings,
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        if (disableAnimations) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: TRMotion.easeOut,
          reverseCurve: TRMotion.standard,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: TRGeneratedMeasurements.overlayClosedScale,
              end: 1,
            ).animate(curved),
            child: child,
          ),
        );
      },
      transitionDuration: disableAnimations ? Duration.zero : TRMotion.slow,
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
    ),
  );
}
