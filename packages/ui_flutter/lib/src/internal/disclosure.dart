import 'package:flutter/rendering.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import '../types.dart';

/// A settings disclosure owns an independent expandable surface, including
/// while its asynchronous content is represented by a placeholder.
abstract interface class SettingsDisclosure {}

/// Which list surface owns the rows around a disclosure.
enum RowListKind {
  /// TRSettingsForm and TRSettingsGroup.
  settings,

  /// TRDividedRows, including TRListCard.
  divided,

  /// TRNavigationGroup.
  navigation,
}

/// Marks one direct child slot of a row list. Lists wrap every child, so a
/// disclosure row can tell whether it is the slot itself or was composed into
/// other content, and a standalone panel can tell that it sits in a list.
class RowListScope extends InheritedWidget {
  const RowListScope({
    required this.kind,
    this.radius,
    this.clearance = EdgeInsets.zero,
    required super.child,
    super.key,
  });
  final RowListKind kind;
  final BorderRadius? radius;

  /// Former separator gaps, now inside the target rather than outside it.
  final EdgeInsets clearance;

  static BorderRadius? radiusOf(BuildContext context) =>
      outsideDisclosureContent<RowListScope>(context)?.radius;

  /// The nearest list, unless disclosure content starts closer.
  static RowListKind? kindOf(BuildContext context) {
    final list = context
        .getElementForInheritedWidgetOfExactType<RowListScope>();
    final content = context
        .getElementForInheritedWidgetOfExactType<DisclosureContentScope>();
    if (list == null || (content != null && content.depth > list.depth)) {
      return null;
    }
    return (list.widget as RowListScope).kind;
  }

  /// The list kind when [context] fills a list slot directly. Only proxies
  /// (semantics, focus, pointer and context-menu wrappers) may sit between
  /// the slot and the row. Padding, alignment or a flex container mean the
  /// row was composed into other content and lost the list's geometry.
  static RowListKind? directKindOf(BuildContext context) {
    RowListKind? found;
    var direct = true;
    context.visitAncestorElements((element) {
      final widget = element.widget;
      if (widget is RowListScope) {
        found = widget.kind;
        return false;
      }
      if (widget is DisclosureContentScope) return false;
      if (element is RenderObjectElement &&
          element.renderObject is! RenderProxyBox) {
        direct = false;
      }
      return true;
    });
    return direct ? found : null;
  }

  @override
  bool updateShouldNotify(RowListScope oldWidget) =>
      oldWidget.kind != kind ||
      oldWidget.radius != radius ||
      oldWidget.clearance != clearance;
}

/// Keeps a keyed row matched to its state when a list wraps it in a slot.
Key? rowSlotKey(Widget child) =>
    child.key == null ? null : ValueKey<Key>(child.key!);

/// Transfer the parent rail to a direct list or its continuation toggle only.
/// A list inside arbitrary padded content must not consume it again.
class DisclosureRail extends InheritedWidget {
  const DisclosureRail(
    this.inset, {
    this.settings = false,
    required super.child,
    super.key,
  });
  final double inset;
  final bool settings;
  static bool settingsOf(BuildContext context, Widget target) {
    final host = context.dependOnInheritedWidgetOfExactType<DisclosureRail>();
    return identical(host?.child, target) && host!.settings;
  }

  static double? of(BuildContext context, Widget target) {
    final host = context.dependOnInheritedWidgetOfExactType<DisclosureRail>();
    return identical(host?.child, target) ? host?.inset : null;
  }

  @override
  bool updateShouldNotify(DisclosureRail oldWidget) =>
      oldWidget.settings != settings ||
      oldWidget.inset != inset ||
      oldWidget.child != child;
}

/// Wraps revealed content. Rows and surfaces inside it start a new context:
/// they no longer inherit the enclosing list's settings geometry, and a card
/// placed directly inside would stack a second surface on the first.
class DisclosureContentScope extends InheritedWidget {
  const DisclosureContentScope({required super.child, super.key});

  static bool encloses(BuildContext context) =>
      context
          .getElementForInheritedWidgetOfExactType<DisclosureContentScope>() !=
      null;

  @override
  bool updateShouldNotify(DisclosureContentScope oldWidget) => false;
}

/// The nearest [T] unless disclosure content starts closer. Content opens a
/// new layout context: list geometry and settings rails do not leak into it.
T? outsideDisclosureContent<T extends InheritedWidget>(
  BuildContext context, {
  bool listen = true,
}) {
  final element = context.getElementForInheritedWidgetOfExactType<T>();
  if (element == null) return null;
  final content = context
      .getElementForInheritedWidgetOfExactType<DisclosureContentScope>();
  if (content != null && content.depth > element.depth) return null;
  if (listen) context.dependOnInheritedElement(element);
  return element.widget as T;
}

/// Size of the disclosure glyph next to a label of [size]. Shared with the
/// navigation chevron so disclosure rows and links line up in one list.
double disclosureChevronSize(TRUiSize size) =>
    size == TRUiSize.md ? TRSpacing.medium : TRControlMetrics.iconSizeOf(size);

/// The one disclosure glyph. Closed, it points toward the reading direction
/// like a navigation chevron; open, it turns a quarter toward the content
/// below. An upward disclosure (a dock that grows above its trigger) points
/// up and turns half a turn. Settings expand down and point up when open.
class DisclosureChevron extends StatelessWidget {
  const DisclosureChevron({
    required this.open,
    this.size,
    this.color,
    this.upward = false,
    this.settings = false,
    super.key,
  });
  final bool open;
  final double? size;
  final Color? color;
  final bool upward;
  final bool settings;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final icon = settings
        ? LucideIcons.chevronDown
        : upward
        ? LucideIcons.chevronUp
        : rtl
        ? LucideIcons.chevronLeft
        : LucideIcons.chevronRight;
    final turns = !open
        ? 0.0
        : upward || settings
        ? 0.5
        : rtl
        ? -0.25
        : 0.25;
    return ExcludeSemantics(
      child: AnimatedRotation(
        turns: turns,
        curve: TRMotion.standard,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : TRMotion.fast,
        child: Icon(icon, size: size, color: color),
      ),
    );
  }
}

/// Reveals [child] from the top edge. Content stays mounted while it closes,
/// so the collapse animates the real content instead of an empty box, and is
/// removed from the tree once closed. Closing content takes no focus, pointer
/// or semantics.
class DisclosureRegion extends StatefulWidget {
  const DisclosureRegion({required this.open, required this.child, super.key});
  final bool open;
  final Widget child;

  @override
  State<DisclosureRegion> createState() => _DisclosureRegionState();
}

class _DisclosureRegionState extends State<DisclosureRegion>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: TRMotion.normal,
    value: widget.open ? 1 : 0,
  )..addStatusListener(_statusChanged);
  late final _size = CurvedAnimation(
    parent: _controller,
    curve: TRMotion.standard,
  );

  void _statusChanged(AnimationStatus status) {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(DisclosureRegion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.open ? 1 : 0;
    } else if (widget.open) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _size.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.open && _controller.isDismissed) {
      return const SizedBox(width: double.infinity);
    }
    final content = ExcludeFocus(
      excluding: !widget.open,
      child: ExcludeSemantics(
        excluding: !widget.open,
        child: IgnorePointer(ignoring: !widget.open, child: widget.child),
      ),
    );

    return SizeTransition(
      sizeFactor: _size,
      alignment: Alignment.topCenter,
      child: SizedBox(width: double.infinity, child: content),
    );
  }
}
