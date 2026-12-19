import 'package:flutter/widgets.dart';
import '../tokens.dart';
import '../ui_density.dart';
import '../types.dart';

/// A surface starts before its content. Keep the same content rail as a
/// large card without shrinking the clickable row to the text bounds.
class CardRowLayout extends InheritedWidget {
  const CardRowLayout({required this.inset, required super.child, super.key});
  final double inset;
  static const content = TRSpacing.large;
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
