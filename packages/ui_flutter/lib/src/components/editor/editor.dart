import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../internal/optical.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../adaptive_pane/adaptive_pane.dart';
import '../button/button.dart';
import '../pane_header/pane_header.dart';
import '../scroll_area/scroll_area.dart';
import '../dialog/dialog.dart';

/// Layout contract for document views. Hosts supply labelled controls and
/// their keyboard actions. Only visible rows consume a gap. The page variant
/// aligns with the page header; inside a card the card owns the outer inset.
class TRDocumentLayout extends StatelessWidget {
  const TRDocumentLayout({
    required this.child,
    this.toolbar,
    this.search,
    this.page = false,
    super.key,
  });
  final Widget child;
  final Widget? toolbar, search;
  final bool page;

  /// Editor engines place the gutter before this inset, not inside it.
  static const codePadding = EdgeInsets.fromLTRB(
    TRSpacing.medium,
    TRSpacing.medium,
    TRSpacing.large,
    TRSpacing.medium,
  );
  @override
  Widget build(BuildContext context) {
    Widget body(double inline) {
      Widget row(Widget slot) => !page
          ? slot
          : Padding(
              padding: EdgeInsetsDirectional.only(
                start: edgePadding(
                  inline,
                  opticalInset(context, slot, start: true),
                ),
                end: edgePadding(inline, _endInset(context, slot)),
              ),
              child: slot,
            );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TRSpacing.of(context).sm,
        children: [
          if (toolbar case final bar?) row(bar),
          if (search case final fields?) row(fields),
          Expanded(
            child: page
                ? Padding(
                    padding: EdgeInsets.symmetric(horizontal: inline),
                    child: child,
                  )
                : child,
          ),
        ],
      );
    }

    if (!page) return body(0);
    return LayoutBuilder(
      builder: (context, box) => Padding(
        padding: const EdgeInsets.symmetric(vertical: TRSpacing.large),
        child: body(TRPaneHeader.inlineInsetFor(box.maxWidth)),
      ),
    );
  }

  double _endInset(BuildContext context, Widget slot) {
    if (slot is TRDocumentToolbar) {
      final last = slot.actions.lastOrNull;
      // Only a fixed icon is guaranteed to stay a glyph at every width.
      return last != null && last.iconOnly && last.intent != TRIntent.primary
          ? TRPaneHeader.glyphInsetOf(context)
          : 0;
    }
    if (slot is TRDocumentSearch) {
      // A shared column must leave room for framed actions on either row.
      final find = slot.findActions.lastOrNull;
      final replace = slot.replace == null
          ? null
          : slot.replaceActions.lastOrNull;
      if (find == null || replace == null) {
        return opticalInset(context, find ?? replace);
      }
      return math.min(
        opticalInset(context, find),
        opticalInset(context, replace),
      );
    }
    return opticalInset(context, slot);
  }
}

/// Pairs equally wide find and replace fields with trailing buttons.
/// Reserve the same action rail on both rows without shrinking tap targets.
class TRDocumentSearch extends StatelessWidget {
  const TRDocumentSearch({
    required this.find,
    required this.findActions,
    this.replace,
    this.replaceActions = const [],
    super.key,
  });
  final Widget find;
  final List<Widget> findActions, replaceActions;
  final Widget? replace;
  @override
  Widget build(BuildContext context) {
    Widget rail(List<Widget> actions) => Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      spacing: TRSpacing.of(context).xs,
      children: actions,
    );
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: {
        0: FlexColumnWidth(),
        1: FixedColumnWidth(TRSpacing.of(context).sm),
        2: IntrinsicColumnWidth(),
      },
      children: [
        TableRow(children: [find, const SizedBox.shrink(), rail(findActions)]),
        if (replace != null) ...[
          TableRow(
            children: [
              SizedBox(height: TRSpacing.of(context).sm),
              SizedBox.shrink(),
              SizedBox.shrink(),
            ],
          ),
          TableRow(
            children: [replace!, const SizedBox.shrink(), rail(replaceActions)],
          ),
        ],
      ],
    );
  }
}

/// Push a native page on compact viewports, otherwise present a dialog.
/// Keep the route kind stable while rotating or resizing an open editor.
/// Builders with their own bounded chrome may also use this route directly.
Future<T?> showTREditor<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  RouteSettings? routeSettings,
}) => showTRViewer<T>(
  context: context,
  builder: builder,
  routeSettings: routeSettings,
);

/// Open bounded content on a safe page, or in an overlay on wide screens.
/// Use [wideBuilder] for a different wide surface, e.g. a structured dialog.
/// Like an editor, the presentation is determined once at open time.
Future<T?> showTRViewer<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  WidgetBuilder? wideBuilder,
  bool barrierDismissible = true,
  RouteSettings? routeSettings,
}) {
  if (TRAdaptiveWidthClass.fromWidth(MediaQuery.sizeOf(context).width) !=
      TRAdaptiveWidthClass.compact) {
    return showTRDialog<T>(
      context: context,
      builder: wideBuilder ?? builder,
      barrierDismissible: barrierDismissible,
      routeSettings: routeSettings,
    );
  }
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  return navigator.push<T>(
    MaterialPageRoute<T>(
      settings: routeSettings,
      builder: (context) => themes.wrap(
        Scaffold(
          backgroundColor: context.tinyrackTheme.surface,
          body: SafeArea(
            child: _Page(child: Builder(builder: builder)),
          ),
        ),
      ),
    ),
  );
}

/// View a zoomable image without putting pan gestures inside a scrolling form.
/// Compact pages own the labelled back action and all space below the header.
Future<void> showTRImageViewer({
  required BuildContext context,
  required Widget title,
  required Widget image,
  double maxScale = 4,
}) => showTRViewer<void>(
  context: context,
  wideBuilder: (_) => TRDialog(
    title: title,
    content: InteractiveViewer(maxScale: maxScale, child: image),
  ),
  builder: (page) => Column(
    children: [
      TRPaneHeader(
        title: title,
        leading: TRIconButton(
          appearance: TRAppearance.ghost,
          label: MaterialLocalizations.of(page).backButtonTooltip,
          icon: const BackButtonIcon(),
          onPressed: () => Navigator.maybePop(page),
        ),
      ),
      Expanded(
        child: InteractiveViewer(
          maxScale: maxScale,
          child: Center(child: image),
        ),
      ),
    ],
  ),
);

class _Page extends InheritedWidget {
  const _Page({required super.child});
  @override
  bool updateShouldNotify(_Page oldWidget) => false;
}

/// Owns the scroll viewport, safe content insets and accessible back/cancel.
/// Supply an unpadded form and a primary button that pops a typed result.
/// Set [confirmDiscard] only while dirty. Successful saves use Navigator.pop;
/// dismissal attempts go through maybePop, including the system back action.
class TREditor extends StatefulWidget {
  const TREditor({
    required this.title,
    required this.content,
    required this.primaryAction,
    this.cancelLabel,
    this.busy = false,
    this.confirmDiscard,
    super.key,
  });
  final Widget title, content, primaryAction;
  final String? cancelLabel;
  final bool busy;
  final Future<bool> Function()? confirmDiscard;
  @override
  State<TREditor> createState() => _TREditorState();
}

class _TREditorState extends State<TREditor> {
  bool confirming = false;
  Future<void> _dismiss(bool popped, Object? result) async {
    final confirm = widget.confirmDiscard;
    if (popped || confirming || widget.busy || confirm == null) return;
    confirming = true;
    try {
      if (await confirm() &&
          mounted &&
          !widget.busy &&
          ModalRoute.of(context)!.isCurrent) {
        Navigator.pop(context);
      }
    } finally {
      confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context);
    final page = context.dependOnInheritedWidgetOfExactType<_Page>() != null;
    final cancel = widget.busy ? null : () => Navigator.maybePop(context);
    return PopScope<Object?>(
      canPop: !widget.busy && widget.confirmDiscard == null,
      onPopInvokedWithResult: _dismiss,
      child: page
          ? TRFloatingPane(
              keepTitle: true,
              titleSurface: false,
              header: TRPaneHeader.standard(
                title: TRPaneTitle.custom(widget.title),
                leading: TRPaneLeading.custom(
                  TRIconButton(
                    label: labels.backButtonTooltip,
                    icon: const BackButtonIcon(),
                    appearance: TRAppearance.ghost,
                    onPressed: cancel,
                  ),
                ),
                trailing: TRPaneTrailing.custom([widget.primaryAction]),
              ),
              body: Builder(
                builder: (context) {
                  final inset = TRPaneHeader.inlineInsetFor(
                    MediaQuery.sizeOf(context).width,
                  );
                  return TRScrollArea(
                    padding: EdgeInsets.fromLTRB(
                      inset,
                      TRFloatingPane.topInsetOf(context) + TRSpacing.large,
                      inset,
                      TRSpacing.large,
                    ),
                    child: widget.content,
                  );
                },
              ),
            )
          : TRDialog(
              title: widget.title,
              content: widget.content,
              actions: Wrap(
                spacing: TRSpacing.of(context).sm,
                runSpacing: TRSpacing.small,
                alignment: WrapAlignment.end,
                children: [
                  TRButton(
                    appearance: TRAppearance.ghost,
                    onPressed: cancel,
                    child: Text(widget.cancelLabel ?? labels.cancelButtonLabel),
                  ),
                  widget.primaryAction,
                ],
              ),
            ),
    );
  }
}
