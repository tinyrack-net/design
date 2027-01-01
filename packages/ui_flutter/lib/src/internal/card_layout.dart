import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';
import '../tokens.dart';
import '../ui_density.dart';
import '../types.dart';

/// A surface starts before its content. Keep the same content rail as a
/// large card without shrinking the clickable row to the text bounds.
class CardRowLayout extends InheritedWidget {
  const CardRowLayout({required this.inset, required super.child, super.key});
  final double inset;
  static double content(BuildContext context) => TRSpacing.of(context).lg;
  static double surface(BuildContext context) =>
      switch (TRUiDensityScope.of(context)) {
        TRUiDensity.standard => TRSpacing.small,
        TRUiDensity.comfortable => TRSpacing.medium,
      };
  static double? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CardRowLayout>()?.inset;
  @override
  bool updateShouldNotify(CardRowLayout oldWidget) => oldWidget.inset != inset;
}

/// A horizontal rule inside a nested group (such as skeleton rows) can use
/// the nearest card's padding only when it spans the whole content column.
class CardContentBoundary extends SingleChildRenderObjectWidget {
  const CardContentBoundary({
    required this.inset,
    required super.child,
    super.key,
  });
  final double inset;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderCardFrame(inset);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderCardFrame renderObject,
  ) {
    renderObject.inset = inset;
  }
}

class RenderCardFrame extends RenderProxyBox {
  RenderCardFrame(this._inset);
  double _inset;
  double get inset => _inset;
  set inset(double value) {
    if (value == _inset) return;
    _inset = value;
    markNeedsLayout();
  }
}

class CardRule extends SingleChildRenderObjectWidget {
  const CardRule({required super.child, super.key});
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderCardRule();
}

class _RenderCardRule extends RenderShiftedBox {
  _RenderCardRule() : super(null);
  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      child!.getDryLayout(constraints);
  @override
  void performLayout() {
    double inset = 0;
    for (RenderObject? p = parent; p != null; p = p.parent) {
      if (p is RenderCardFrame) {
        if (constraints.hasBoundedWidth &&
            constraints.maxWidth == p.constraints.maxWidth) {
          inset = p.inset;
        }
        break;
      }
    }
    child!.layout(
      constraints.copyWith(maxWidth: constraints.maxWidth + inset + inset),
      parentUsesSize: true,
    );
    size = constraints.constrain(child!.size);
    (child!.parentData! as BoxParentData).offset = Offset(-inset, 0);
  }
}
