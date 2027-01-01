import 'package:material_ui/material_ui.dart';
import 'tokens.dart';
import 'package:flutter/rendering.dart' show RenderFlex, RenderWrap;

/// Outer relationships only. Prefer [TRFlowColumn] and [TRActionGroup] over
/// choosing individual gaps. Rows, cards and controls own their own insets.
abstract final class TRLayoutGap {
  static const pageInset = TRSpacing.large;
  static const pageBlock = TRSpacing.extraLarge;
  static const feature = TRSpacing.extraLarge;
  static const pageGroup = TRSpacing.extraLarge;
  static const section = TRSpacing.large;
  static const surface = TRSpacing.large;
  static const field = TRSpacing.large;
  static const group = TRSpacing.medium;
  static const heading = TRSpacing.small;
  static const inline = TRSpacing.small;
  static const caption = TRSpacing.extraSmall;
  static const toolbar = TRSpacing.extraSmall;
  static const action = TRSpacing.small;
}

/// An unframed content column. Each constructor owns only the space between
/// its children. No leading/trailing inset or additional semantics boundary.
final class TRFlowColumn extends Column {
  double _spacing(BuildContext context) {
    final gap = TRSpacing.of(context);
    return switch (spacing) {
      TRLayoutGap.pageGroup => gap.xl,
      TRLayoutGap.section => gap.lg,
      TRLayoutGap.group => gap.md,
      _ => gap.sm,
    };
  }

  @override
  RenderFlex createRenderObject(BuildContext context) =>
      super.createRenderObject(context)..spacing = _spacing(context);

  @override
  void updateRenderObject(BuildContext context, RenderFlex renderObject) {
    super.updateRenderObject(context, renderObject);
    renderObject.spacing = _spacing(context);
  }

  /// Independently titled blocks of a long page. Do not use between fields
  /// or around an introduction, which belongs to its first block.
  const TRFlowColumn.pageGroups({
    required super.children,
    super.key,
    super.mainAxisSize = MainAxisSize.min,
    super.crossAxisAlignment = CrossAxisAlignment.stretch,
  }) : super(spacing: TRLayoutGap.pageGroup);

  const TRFlowColumn.sections({
    required super.children,
    super.key,
    super.mainAxisSize = MainAxisSize.min,
    super.crossAxisAlignment = CrossAxisAlignment.stretch,
  }) : super(spacing: TRLayoutGap.section);
  const TRFlowColumn.fields({
    required super.children,
    super.key,
    super.mainAxisSize = MainAxisSize.min,
    super.crossAxisAlignment = CrossAxisAlignment.stretch,
  }) : super(spacing: TRLayoutGap.field);
  const TRFlowColumn.group({
    required super.children,
    super.key,
    super.mainAxisSize = MainAxisSize.min,
    super.crossAxisAlignment = CrossAxisAlignment.stretch,
  }) : super(spacing: TRLayoutGap.group);
  const TRFlowColumn.related({
    required super.children,
    super.key,
    super.mainAxisSize = MainAxisSize.min,
    super.crossAxisAlignment = CrossAxisAlignment.stretch,
  }) : super(spacing: TRLayoutGap.heading);
}

/// Peer actions wrap in reading order. The enclosing surface still owns
/// edge clearance, and each action owns its hit target and semantics.
final class TRActionGroup extends Wrap {
  @override
  RenderWrap createRenderObject(BuildContext context) =>
      super.createRenderObject(context)
        ..spacing = TRSpacing.of(context).sm
        ..runSpacing = TRSpacing.of(context).sm;

  @override
  void updateRenderObject(BuildContext context, RenderWrap renderObject) {
    super.updateRenderObject(context, renderObject);
    renderObject.spacing = renderObject.runSpacing = TRSpacing.of(context).sm;
  }

  const TRActionGroup({
    required super.children,
    super.key,
    super.alignment,
    super.crossAxisAlignment,
  }) : super(spacing: TRLayoutGap.action, runSpacing: TRLayoutGap.action);
}
