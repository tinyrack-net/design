import 'dart:js_interop';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

// Use the actual hit path, not hover state: a popup may cover a menu row.
final _marker = Object();
final _listener = _handleMenu.toJS;
int _mounted = 0;

void _handleMenu(web.MouseEvent event) {
  if (event.button != 2 || event.defaultPrevented) return;
  final target = event.target;
  if (!target.isA<web.Element>()) return;
  final view = (target as web.Element).closest('flutter-view');
  final id = int.tryParse(view?.getAttribute('flt-view-id') ?? '');
  if (view == null || id == null) return;
  final rect = view.getBoundingClientRect();
  final position = Offset(event.clientX - rect.left, event.clientY - rect.top);
  final result = HitTestResult();
  WidgetsBinding.instance.hitTestInView(result, position, id);
  for (final entry in result.path) {
    final hit = entry.target;
    if (hit is! RenderMetaData || !identical(hit.metaData, _marker)) continue;
    event.preventDefault();
    return;
  }
}

Widget browserMenuTarget({required bool enabled, required Widget child}) =>
    _Target(enabled: enabled, child: child);

class _Target extends StatefulWidget {
  const _Target({required this.enabled, required this.child});
  final bool enabled;
  final Widget child;
  @override
  State<_Target> createState() => _TargetState();
}

class _TargetState extends State<_Target> {
  @override
  void initState() {
    super.initState();
    if (_mounted++ == 0) {
      web.document.addEventListener('contextmenu', _listener, true.toJS);
    }
  }

  @override
  void dispose() {
    if (--_mounted == 0) {
      web.document.removeEventListener('contextmenu', _listener, true.toJS);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      MetaData(metaData: widget.enabled ? _marker : null, child: widget.child);
}
