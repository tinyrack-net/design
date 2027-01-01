part of 'text_field.dart';

/// Single-line Flutter editor for literal text interleaved with references.
///
/// The caller owns [controller]. It, [onChanged], [onSubmitted] and the native
/// clipboard always use source expressions, never labels or resolved secrets.
/// Supply only safe reference names and labels. Longest literal match wins;
/// unrecognized expressions and active IME composition remain editable text.
///
/// Place directly in settings lists. As for [TRTextField], the parent owns
/// outer spacing and the field owns the action, feedback and focus frame.
/// Tap a reference or press F2 at either edge to invoke [onTokenTap].
class TRTemplateField extends StatefulWidget implements SettingsTextInput {
  const TRTemplateField({
    super.key,
    required this.controller,
    required this.label,
    required this.tokens,
    required this.onChanged,
    this.tokenPattern,
    this.secretTokens = const {},
    this.onTokenTap,
    this.enabled = true,
    this.errorText,
    this.trailingAction,
    this.onSubmitted,
    this.reserveErrorSpace = true,
    this.helperText,
  });

  final TextEditingController controller;
  final String label;

  /// Complete source expression to accessible display label.
  final Map<String, String> tokens;

  /// Reference keys to mark with a lock. This is not a password field.
  final Set<String> secretTokens;

  /// Optional lexer. Only complete nonempty matches found in [tokens] become
  /// references. Match escapes as well to leave their contents literal.
  final RegExp? tokenPattern;
  final void Function(String token, TextRange range)? onTokenTap;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  @override
  final bool enabled;
  @override
  final String? errorText;
  final TRFieldAction? trailingAction;
  final bool reserveErrorSpace;
  final String? helperText;
  @override
  bool get invalid => errorText != null;
  @override
  bool get readOnly => false;
  @override
  FocusNode? get focusNode => null;

  @override
  State<TRTemplateField> createState() => _TRTemplateFieldState();
}

class _TRTemplateFieldState extends State<TRTemplateField> {
  late final _TemplateController _editor;

  @override
  void initState() {
    super.initState();
    _editor = _TemplateController(widget)..addListener(_publish);
    widget.controller.addListener(_sync);
  }

  void _publish() {
    if (widget.controller.value != _editor.value) {
      widget.controller.value = _editor.value;
    }
  }

  void _sync() {
    if (widget.controller.value != _editor.value) {
      _editor.load(widget.controller.value);
    }
  }

  @override
  void didUpdateWidget(TRTemplateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_sync);
      widget.controller.addListener(_sync);
    }
    _editor.configure(widget);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    _editor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = TRTextField(
      controller: _editor,
      label: widget.label,
      enabled: widget.enabled,
      errorText: widget.errorText,
      helperText: widget.helperText,
      reserveErrorSpace: widget.reserveErrorSpace,
      trailingAction: widget.trailingAction,
      onChanged: (_) => widget.onChanged(_editor.text),
      onSubmitted: widget.onSubmitted,
    )._build(context, false, widget);
    return CallbackShortcuts(
      bindings: {
        if (widget.enabled && widget.onTokenTap != null)
          const SingleActivator(LogicalKeyboardKey.f2): _editor.activate,
      },
      child: field,
    );
  }
}

class _TemplateController extends TextEditingController {
  _TemplateController(TRTemplateField field) {
    configure(field);
  }
  late TRTemplateField _field;
  RegExp? _pattern;

  void configure(TRTemplateField field) {
    _field = field;
    final keys = field.tokens.keys.where((key) => key.isNotEmpty).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    _pattern =
        field.tokenPattern ??
        (keys.isEmpty ? null : RegExp(keys.map(RegExp.escape).join('|')));
    load(field.controller.value);
  }

  Iterable<TextRange> _ranges(TextEditingValue input) sync* {
    final composing = input.composing;
    final pattern = _pattern;
    if (pattern == null) return;
    for (final match in pattern.allMatches(input.text)) {
      if (match.start == match.end || !_field.tokens.containsKey(match[0])) {
        continue;
      }
      if (!composing.isCollapsed &&
          match.start < composing.end &&
          match.end > composing.start) {
        continue;
      }
      yield TextRange(start: match.start, end: match.end);
    }
  }

  // External replacements already describe the entire new document. Only
  // normalize selection, never treat a programmatic replacement as a delete.
  void load(TextEditingValue next) {
    final s = next.selection;
    if (!s.isValid || !next.composing.isCollapsed) {
      super.value = next;
      return;
    }
    var start = s.start;
    var end = s.end;
    for (final r in _ranges(next)) {
      if (s.isCollapsed && r.start < start && start < r.end) {
        start = end = start < selection.extentOffset ? r.start : r.end;
        break;
      }
      if (r.start < start && start < r.end) start = r.start;
      if (r.start < end && end < r.end) end = r.end;
    }
    final reversed = s.baseOffset > s.extentOffset;
    super.value = next.copyWith(
      selection: s.copyWith(
        baseOffset: reversed ? end : start,
        extentOffset: reversed ? start : end,
      ),
    );
  }

  @override
  set value(TextEditingValue next) {
    if (next.text != text &&
        next.composing.isCollapsed &&
        value.composing.isCollapsed) {
      next = _expandEdit(next);
    }
    load(next);
  }

  // Find the replaced interval around the new caret, not just the common
  // prefix: repeated tokens and identical delimiters are otherwise ambiguous.
  TextEditingValue _expandEdit(TextEditingValue next) {
    final after = next.text;
    // A replacement of a whole selection can retain a common prefix with
    // its source. Do not remove this part of the newly pasted text.
    if (selection.isValid &&
        !selection.isCollapsed &&
        after.startsWith(text.substring(0, selection.start)) &&
        after.endsWith(text.substring(selection.end))) {
      return next;
    }
    final caret = next.selection.isValid ? next.selection.start : after.length;
    var start = 0;
    while (start < text.length &&
        start < caret &&
        text.codeUnitAt(start) == after.codeUnitAt(start)) {
      start++;
    }
    var end = text.length;
    var tail = after.length;
    while (end > start &&
        tail > caret &&
        text.codeUnitAt(end - 1) == after.codeUnitAt(tail - 1)) {
      end--;
      tail--;
    }
    if (start == end) return next;
    var left = start;
    var right = end;
    for (final r in _ranges(value)) {
      if (r.start < start && start < r.end) left = r.start;
      if (r.start < end && end < r.end) right = r.end;
    }
    if (left == start && right == end) return next;
    final replacement = after.substring(start, tail);
    return TextEditingValue(
      text: text.replaceRange(left, right, replacement),
      selection: TextSelection.collapsed(offset: left + replacement.length),
    );
  }

  void activate() {
    if (!value.composing.isCollapsed) return;
    for (final r in _ranges(value)) {
      if (selection.start >= r.start && selection.end <= r.end) {
        _field.onTokenTap?.call(r.textInside(text), r);
        return;
      }
    }
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final colors = context.tinyrackTheme;
    final spans = <InlineSpan>[];
    final composing = value.composing;
    var offset = 0;
    void plain(int end) {
      if (end <= offset) return;
      if (withComposing &&
          !composing.isCollapsed &&
          composing.start >= offset &&
          composing.end <= end) {
        spans.add(TextSpan(text: text.substring(offset, composing.start)));
        spans.add(
          TextSpan(
            text: composing.textInside(text),
            style: const TextStyle(decoration: TextDecoration.underline),
          ),
        );
        offset = composing.end;
      }
      spans.add(TextSpan(text: text.substring(offset, end)));
    }

    for (final range in _ranges(value)) {
      plain(range.start);
      final key = range.textInside(text);
      final label = _field.tokens[key]!;
      final secret = _field.secretTokens.contains(key);
      final tap = _field.enabled ? _field.onTokenTap : null;
      final foreground = secret ? colors.infoForeground : colors.text;
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Semantics(
            label: label,
            button: tap != null,
            excludeSemantics: true,
            onTap: tap == null ? null : () => tap(key, range),
            child: MouseRegion(
              cursor: tap == null
                  ? MouseCursor.defer
                  : SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: tap == null ? null : () => tap(key, range),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: secret ? colors.infoSurface : colors.surfaceSelected,
                    borderRadius: BorderRadius.circular(TRGeneratedRadii.xs),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TRGeneratedSpacing.xs,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: TRGeneratedSpacing.size2xs,
                      children: [
                        if (secret)
                          Icon(
                            Icons.lock_outline,
                            size: style?.fontSize,
                            color: foreground,
                          ),
                        Text(
                          label,
                          maxLines: 1,
                          textScaler: TextScaler.noScaling,
                          style: style?.copyWith(color: foreground),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      // WidgetSpan occupies one UTF-16 unit. Invisible continuation units
      // keep Flutter's selection, IME and clipboard in source coordinates.
      spans.add(
        TextSpan(
          text: '\u200b' * (range.end - range.start - 1),
          semanticsLabel: label,
        ),
      );
      offset = range.end;
    }
    plain(text.length);
    return TextSpan(style: style, children: spans);
  }
}
