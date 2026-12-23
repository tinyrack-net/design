import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Tracks whether the focus a control currently holds arrived by pointer or by
/// keyboard, so controls can paint focus emphasis only for the keyboard.
///
/// [FocusHighlightMode] cannot answer this. `FocusManager` only switches to
/// [FocusHighlightMode.touch] for touch and stylus input, and every desktop
/// platform defaults to [FocusHighlightMode.traditional], so a mouse click and
/// a Tab press are indistinguishable through it.
///
/// The modality is sampled when the primary focus moves rather than read live.
/// A control focused by a click must keep its emphasis off while the user types
/// into it, and a popup that restores focus to its trigger after a mouse-driven
/// close must not light that trigger up. Both fall out of snapshotting at the
/// moment focus changes.
///
/// This mirrors what `@tinyrack/ui` publishes on the web as
/// `data-tr-focus-modality`, while preserving Flutter's own focus behavior.
class TRFocusSource extends ChangeNotifier {
  TRFocusSource._();

  static final TRFocusSource instance = TRFocusSource._();

  bool _installed = false;
  // Non-pointer activation (including a semantic tap) is not evidence
  // that the user navigated the popup using the keyboard.
  bool _keyboardObserved = false;
  bool get hasKeyboardInput => _modalityOverride ?? _keyboardObserved;
  // Other controls retain the keyboard-safe fallback on startup.
  bool _keyboardModality = true;
  bool _snapshot = true;
  // Auto-focused editors must not inherit keyboard emphasis merely because
  // the app started on desktop or the last key typed was a character.
  bool _traversalPending = false;
  bool _fieldSnapshot = false;
  bool get isFieldTraversal => _modalityOverride ?? _fieldSnapshot;
  bool? _modalityOverride;
  FocusNode? _lastPrimaryFocus;
  FocusManager? _observedFocusManager;

  /// Whether the focus held right now should paint emphasis.
  bool get isKeyboardFocus => _modalityOverride ?? _snapshot;

  /// Starts observing input, if it is not observing already.
  ///
  /// Controls install from `initState` rather than on first read: the state
  /// properties that read [isKeyboardFocus] resolve lazily, so waiting for a
  /// read would miss the very pointer press that decides the answer.
  void install() {
    if (!_installed) {
      _installed = true;
      GestureBinding.instance.pointerRouter.addGlobalRoute(_handlePointerEvent);
    }
    _observeFocusManager();
  }

  void _observeFocusManager() {
    final manager = FocusManager.instance;
    if (identical(manager, _observedFocusManager)) return;
    _observedFocusManager?.removeListener(_handleFocusChange);
    _observedFocusManager?.removeEarlyKeyEventHandler(_handleKeyEvent);
    manager.addEarlyKeyEventHandler(_handleKeyEvent);
    _observedFocusManager = manager;
    manager.addListener(_handleFocusChange);
    // A different focus manager means a different binding, so this is a fresh
    // app rather than a continuation. Start from the safe default instead of
    // inheriting the previous one's modality. In production there is one
    // manager for the life of the process, so this runs exactly once.
    _keyboardObserved = false;
    _keyboardModality = true;
    _snapshot = true;
    _fieldSnapshot = false;
    _traversalPending = false;
    _lastPrimaryFocus = manager.primaryFocus;
  }

  void _handlePointerEvent(PointerEvent event) {
    if (event is PointerDownEvent) {
      _keyboardObserved = false;
      _keyboardModality = false;
      _traversalPending = false;
      // A click in the same editor moves the caret, not primary focus.
      // Drop only the editor traversal ring; typing must not restore it.
      if (_fieldSnapshot) {
        _fieldSnapshot = false;
        notifyListeners();
      }
    }
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    // A modifier on its own is not navigation, and neither is the combo it is
    // about to form, which is usually an application or platform shortcut.
    if (!HardwareKeyboard.instance.logicalKeysPressed.every(_isNavigable)) {
      return KeyEventResult.ignored;
    }
    _keyboardObserved = true;
    _keyboardModality = true;
    if (event.logicalKey == LogicalKeyboardKey.tab) {
      _traversalPending = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _traversalPending = false,
      );
    }
    return KeyEventResult.ignored;
  }

  static bool _isNavigable(LogicalKeyboardKey key) =>
      !_modifiers.contains(key.keyId);

  static final Set<int> _modifiers = {
    for (final key in <LogicalKeyboardKey>[
      LogicalKeyboardKey.control,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.controlRight,
      LogicalKeyboardKey.meta,
      LogicalKeyboardKey.metaLeft,
      LogicalKeyboardKey.metaRight,
      LogicalKeyboardKey.alt,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.altRight,
    ])
      key.keyId,
  };

  /// Pins the modality a widget test declares, or restores sampling when given
  /// null.
  ///
  /// Widget tests share one process and one singleton, so without an explicit
  /// override one test's mouse press can decide the next test's focus ring.
  @visibleForTesting
  void debugSetKeyboardModality(bool? keyboard) {
    if (_modalityOverride == keyboard) return;
    _modalityOverride = keyboard;
    notifyListeners();
  }

  /// Drops the override and the sampled modality.
  @visibleForTesting
  void debugReset() {
    _modalityOverride = null;
    _keyboardObserved = false;
    _keyboardModality = true;
    _snapshot = true;
    _fieldSnapshot = false;
    _traversalPending = false;
    _lastPrimaryFocus = FocusManager.instance.primaryFocus;
    notifyListeners();
  }

  void _handleFocusChange() {
    final primary = FocusManager.instance.primaryFocus;
    if (identical(primary, _lastPrimaryFocus)) return;
    _lastPrimaryFocus = primary;
    final traversal = _traversalPending;
    _traversalPending = false;
    if (_snapshot == _keyboardModality && _fieldSnapshot == traversal) return;
    _fieldSnapshot = traversal;
    _snapshot = _keyboardModality;
    notifyListeners();
  }
}

/// Rebuilds a control when the focus source changes, and answers whether it
/// should paint focus emphasis.
mixin TRFocusSourceMixin<T extends StatefulWidget> on State<T> {
  /// Call from [State.initState].
  void initFocusSource() {
    TRFocusSource.instance
      ..install()
      ..addListener(_handleFocusSourceChange);
  }

  /// Call from [State.dispose].
  void disposeFocusSource() {
    TRFocusSource.instance.removeListener(_handleFocusSourceChange);
  }

  /// True when [hasFocus] is focus the keyboard granted, which is the only
  /// focus that gets a ring or a focus-coloured border.
  bool focusVisible({required bool hasFocus}) =>
      hasFocus && TRFocusSource.instance.isKeyboardFocus;

  void _handleFocusSourceChange() {
    if (mounted) setState(() {});
  }
}
