import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Gives Escape to the most recently opened menu, wherever focus is.
///
/// Focus can leave an open menu, for example with Tab or an arrow key from its
/// trigger. Its own shortcuts then never see Escape, and the surface hosting
/// the menu would close instead. Only one menu closes per key press.
class TRMenuEscape {
  TRMenuEscape(this._close);

  final VoidCallback _close;
  static final List<TRMenuEscape> _open = [];
  static FocusManager? _manager;

  void opened() {
    _open
      ..remove(this)
      ..add(this);
    final manager = FocusManager.instance;
    if (identical(manager, _manager)) return;
    _manager?.removeEarlyKeyEventHandler(_handle);
    _manager = manager..addEarlyKeyEventHandler(_handle);
  }

  void closed() {
    _open.remove(this);
    if (_open.isNotEmpty) return;
    _manager?.removeEarlyKeyEventHandler(_handle);
    _manager = null;
  }

  static KeyEventResult _handle(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        _open.isEmpty) {
      return KeyEventResult.ignored;
    }
    _open.last._close();
    return KeyEventResult.handled;
  }
}
