import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// An opaque themed background for a page or a routed content region.
///
/// Layout widgets such as panes and navigators are transparent, so a route that
/// is transformed independently of its parent — an Android predictive Back
/// gesture scaling the outgoing page, for example — composites over whatever
/// sits beneath it. Wrapping the region in [TRSurface] gives it a background of
/// its own that travels with the transform.
///
/// The fill takes the size of [child]; place it around a child that already
/// expands to the region it should cover.
class TRSurface extends StatelessWidget {
  const TRSurface({required this.child, super.key}) : _kind = _SurfaceKind.fill;

  /// A full route with keyboard avoidance and the regular ambient text style.
  const TRSurface.page({required this.child, super.key})
    : _kind = _SurfaceKind.page;

  /// A transparent material host for focus, ink and inherited text in overlays.
  const TRSurface.overlay({required this.child, super.key})
    : _kind = _SurfaceKind.overlay;
  final _SurfaceKind _kind;

  /// Content painted over the surface.
  final Widget child;

  @override
  Widget build(BuildContext context) => switch (_kind) {
    _SurfaceKind.fill => ColoredBox(
      color: context.tinyrackTheme.surface,
      child: child,
    ),
    _SurfaceKind.page => Scaffold(body: child),
    _SurfaceKind.overlay => Material(
      type: MaterialType.transparency,
      child: child,
    ),
  };
}

enum _SurfaceKind { fill, page, overlay }
