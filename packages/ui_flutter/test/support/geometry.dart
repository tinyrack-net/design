import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Compare rendered surfaces, not the constants used to lay them out.
void expectEqualGaps(Iterable<double> gaps, {double tolerance = 0.01}) {
  final first = gaps.first;
  expect(first, greaterThan(0), reason: 'surfaces must not touch');
  for (final gap in gaps.skip(1)) {
    expect(gap, closeTo(first, tolerance), reason: 'measured gaps: $gaps');
  }
}

void expectEqualInsets(Rect interior, List<Rect> rows, List<Rect> dividers) {
  expect(dividers, hasLength(rows.length - 1));
  for (final line in dividers) {
    expect(line.left, closeTo(interior.left, .01));
    expect(line.right, closeTo(interior.right, .01));
  }
  expectEqualGaps([
    rows.first.top - interior.top,
    interior.bottom - rows.last.bottom,
    for (final surface in rows) ...[
      surface.left - interior.left,
      interior.right - surface.right,
    ],
    for (final (i, line) in dividers.indexed) ...[
      line.top - rows[i].bottom,
      rows[i + 1].top - line.bottom,
    ],
  ]);
}

void expectVerticallyCentered(
  Rect outer,
  Rect inner, {
  double tolerance = 0.5,
}) {
  expect(inner.center.dy, closeTo(outer.center.dy, tolerance));
}

void expectNoSurfaceOverlap(List<Rect> surfaces) {
  for (var i = 1; i < surfaces.length; i++) {
    expect(
      surfaces[i].top,
      greaterThan(surfaces[i - 1].bottom),
      reason: 'adjacent surfaces: $surfaces',
    );
  }
}

/// Row surfaces and separators tile the complete inner frame without gaps.
void expectFullBleed(Rect interior, List<Rect> rows, List<Rect> dividers) {
  expect(dividers, hasLength(rows.length - 1));
  var top = interior.top;
  for (final (i, row) in rows.indexed) {
    expect(row.left, interior.left);
    expect(row.right, interior.right);
    expect(row.top, top);
    expect(row.height, greaterThan(0));
    top = row.bottom;
    if (i < dividers.length) {
      final line = dividers[i];
      expect(line.left, interior.left);
      expect(line.right, interior.right);
      expect(line.top, top);
      expect(line.height, greaterThan(0));
      top = line.bottom;
    }
  }
  expect(top, interior.bottom);
}
