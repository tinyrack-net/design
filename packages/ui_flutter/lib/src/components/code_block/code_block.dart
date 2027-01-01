import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import '../../generated/tokens.g.dart';
import '../../internal/optical.dart';
import '../../tokens.dart';
import '../../ui_density.dart';
import '../../types.dart';
import '../../providers/code_highlighter.dart';
import '../../theme.dart';
import '../code_block_highlighter/code_block_highlighter.dart';

// @tinyrack-preview code-block
/// A multi-line, scrollable monospace code surface.
class TRCodeBlock extends StatefulWidget {
  const TRCodeBlock({
    required this.code,
    this.highlighter,
    this.language,
    this.onHighlightFailure,
    this.title,
    this.placeholder,
    this.trailing,
    this.footer,
    this.wrap = false,
    this.framed = true,
    this.inset = false,
    super.key,
  }) : embedded = false;

  /// Plain content in a parent-owned surface such as a list card. The parent
  /// owns the background, insets, accessible label and selection area. Code
  /// keeps its horizontal scrolling, highlighting and optional footer actions.
  const TRCodeBlock.embedded({
    required this.code,
    this.highlighter,
    this.language,
    this.onHighlightFailure,
    this.footer,
    this.wrap = false,
    super.key,
  }) : embedded = true,
       framed = false,
       inset = false,
       title = null,
       placeholder = null,
       trailing = null;

  final bool embedded;

  final String code;
  final TRCodeHighlighter? highlighter;
  final String? language;
  final ValueChanged<TRCodeHighlightFailure>? onHighlightFailure;

  /// Names the block in a header row above the code. [trailing] moves into that
  /// row, so stacked blocks share one action rail and code keeps the full width.
  final String? title;

  /// Shown instead of blank code, e.g. while output is pending. Never selectable
  /// as if it were content.
  final String? placeholder;

  /// Action pinned to the block's top-trailing corner, clear of the code. With a
  /// [title] it sits in the header row instead.
  final Widget? trailing;

  /// Actions below the code, without reserving an inline gutter.
  final Widget? footer;

  final bool wrap;

  /// Set false for a full-bleed document pane. Only the border and corners
  /// change; the fill, text insets, selection, scrolling and actions are shared.
  final bool framed;

  /// Use the canvas tone against a muted parent surface.
  final bool inset;

  @override
  State<TRCodeBlock> createState() => _TRCodeBlockState();
}

final class _TRCodeBlockState extends State<TRCodeBlock>
    with SingleTickerProviderStateMixin {
  _TRCodeBlockRequest? _activeRequest;
  ValueChanged<TRCodeHighlightFailure>? _failureHandler;
  TRCodeHighlightResult? _result;
  int _requestGeneration = 0;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  Ticker? _panTicker;
  Offset? _panPointer;
  Duration _panElapsed = Duration.zero;

  @override
  void dispose() {
    _panTicker?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Pans an unwrapped block while a held pointer sits past its code.
  ///
  /// A block wider than its viewport hides the tail of every long line, and
  /// selecting text is the gesture that has to get there. The pointer cannot
  /// travel past the clip and no ancestor scrolls this axis, so without this a
  /// drag can only ever select what happened to be visible when it started. The
  /// block's own padding is the gutter: reaching it brings the rest over.
  void _dragTowards(Offset globalPosition) {
    if (widget.wrap) return;
    _panPointer = globalPosition;
    final ticker = _panTicker ??= createTicker(_pan);
    if (!ticker.isActive) {
      _panElapsed = Duration.zero;
      ticker.start();
    }
  }

  void _stopDragging() {
    _panTicker?.stop();
    _panPointer = null;
  }

  /// Advances the pan by one frame, or all the way when motion is off.
  ///
  /// The speed is one viewport per slow beat, so a long line arrives at about
  /// the rate it can be read rather than snapping past the selection.
  void _pan(Duration elapsed) {
    final frame = _panElapsed == Duration.zero
        ? Duration.zero
        : elapsed - _panElapsed;
    _panElapsed = elapsed;
    final pointer = _panPointer;
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (pointer == null || viewport is! RenderBox || !viewport.hasSize) {
      _stopDragging();
      return;
    }
    if (!_scrollController.hasClients) {
      _stopDragging();
      return;
    }
    final position = _scrollController.position;
    final origin = viewport.localToGlobal(Offset.zero).dx;
    final overshoot = switch (pointer.dx) {
      final x when x > origin + viewport.size.width =>
        x - origin - viewport.size.width,
      final x when x < origin => x - origin,
      _ => 0.0,
    };
    if (overshoot == 0) {
      _stopDragging();
      return;
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    final step = reduced
        ? position.maxScrollExtent
        : viewport.size.width *
              frame.inMicroseconds /
              TRGeneratedMotion.slow.inMicroseconds;
    final target = (position.pixels + (overshoot.isNegative ? -step : step))
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (target == position.pixels) {
      _stopDragging();
      return;
    }
    position.jumpTo(target);
  }

  void _synchronizeHighlight(
    TRCodeHighlighterProvider? provider,
    Brightness brightness,
  ) {
    _failureHandler = widget.onHighlightFailure ?? provider?.onHighlightFailure;
    final request = _TRCodeBlockRequest(
      brightness: brightness,
      code: widget.code,
      highlighter: widget.highlighter ?? provider?.highlighter,
      language: widget.language,
    );
    if (request.matches(_activeRequest)) return;

    _activeRequest = request;
    _result = null;
    _requestGeneration += 1;
    if (request.language == null) return;
    final generation = _requestGeneration;
    scheduleMicrotask(() => _runHighlight(request, generation));
  }

  Future<void> _runHighlight(
    _TRCodeBlockRequest request,
    int generation,
  ) async {
    if (!mounted || generation != _requestGeneration) return;
    final language = request.language;
    if (language == null) return;

    final highlighter = request.highlighter;
    if (highlighter == null) {
      _reportFailure(
        request,
        const _TRCodeBlockFailure(TRCodeHighlightFailureReason.noHighlighter),
        generation,
      );
      return;
    }

    try {
      final result = await highlighter(
        TRCodeHighlightRequest(
          brightness: request.brightness,
          code: request.code,
          language: language,
        ),
      );
      if (!mounted || generation != _requestGeneration) return;
      if (result == null) {
        _reportFailure(
          request,
          const _TRCodeBlockFailure(
            TRCodeHighlightFailureReason.unsupportedLanguage,
          ),
          generation,
        );
        return;
      }
      setState(() => _result = result);
    } catch (error, stackTrace) {
      _reportFailure(
        request,
        _TRCodeBlockFailure(
          TRCodeHighlightFailureReason.highlightFailed,
          error: error,
          stackTrace: stackTrace,
        ),
        generation,
      );
    }
  }

  void _reportFailure(
    _TRCodeBlockRequest request,
    _TRCodeBlockFailure details,
    int generation,
  ) {
    if (!mounted || generation != _requestGeneration) return;
    final failure = TRCodeHighlightFailure(
      code: request.code,
      error: details.error,
      language: request.language!,
      reason: details.reason,
      stackTrace: details.stackTrace,
    );
    final handler = _failureHandler;
    if (handler != null) {
      handler(failure);
      return;
    }
    if (details.reason == TRCodeHighlightFailureReason.highlightFailed) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: details.error!,
          stack: details.stackTrace,
          library: 'tinyrack_ui',
          context: ErrorDescription(
            'while highlighting ${request.language} code in TRCodeBlock',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final brightness = Theme.of(context).brightness;
    final provider = TRCodeHighlighterProvider.maybeOf(context);
    _synchronizeHighlight(provider, brightness);
    final generated = brightness == Brightness.light
        ? TRGeneratedColors.light
        : TRGeneratedColors.dark;
    final result = _result;
    final content = Text.rich(
      result?.span ?? TextSpan(text: widget.code),
      style: TRTypography.readingCodeOf(
        context,
      ).copyWith(color: result?.foregroundColor ?? colors.text),
    );

    final code = widget.wrap
        ? content
        : Listener(
            // A move event carries a button, so this is a drag rather than a
            // hover; a selection is the only thing a drag here can mean.
            onPointerMove: (event) => _dragTowards(event.position),
            onPointerUp: (_) => _stopDragging(),
            onPointerCancel: (_) => _stopDragging(),
            child: MouseRegion(
              // Leaving the block ends the pull; whatever the pointer is doing
              // now, it is not asking for more of this line.
              onExit: (_) => _stopDragging(),
              child: SingleChildScrollView(
                key: _viewportKey,
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                child: content,
              ),
            ),
          );
    final footer = widget.footer;
    if (widget.embedded) {
      if (footer == null) return code;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TRSpacing.of(context).xs,
        children: [code, footer],
      );
    }
    final trailing = widget.trailing;
    if (widget.title case final title?) {
      return _titled(context, title, code, trailing, footer, result);
    }
    final body = trailing == null
        ? code
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: code),
              SizedBox(width: TRSpacing.of(context).sm),
              trailing,
            ],
          );

    const border = TRGeneratedBorders.defaultWidth;
    final start = opticalInset(context, footer, start: true);
    final end = opticalInset(context, footer);
    final command = opticalInset(context, trailing);
    // A copy/expand footer can appear after highlighting or streaming. Reserve
    // its rail up front so it cannot change the scrollable viewport width.
    final size = TRUiDensityScope.resolveSize(context, null);
    final inset = surfaceRail(TRSpacing.of(context).lg, [
      TRControlMetrics.ghostInsetOf(size == TRUiSize.md ? TRUiSize.lg : size),
      start,
      end,
      command,
    ]);
    final paddedBody = Padding(
      padding: EdgeInsetsDirectional.only(
        start: inset,
        end: edgePadding(inset, command),
      ),
      child: body,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color:
            result?.backgroundColor ??
            (widget.inset ? colors.surface : colors.surfaceMuted),
        border: widget.framed
            ? Border.all(
                color: generated.border,
                width: TRGeneratedBorders.defaultWidth,
              )
            : null,
        borderRadius: widget.framed
            ? BorderRadius.circular(TRRadii.of(context).lg)
            : null,
      ),
      child: Padding(
        // The border is never part of the available optical gutter.
        padding: EdgeInsets.symmetric(
          horizontal: border,
          vertical: TRSpacing.of(context).md + border,
        ),
        child: footer == null
            ? paddedBody
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: TRSpacing.of(context).xs,
                children: [
                  paddedBody,
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: edgePadding(inset, start),
                      end: edgePadding(inset, end),
                    ),
                    child: footer,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _titled(
    BuildContext context,
    String title,
    Widget code,
    Widget? trailing,
    Widget? footer,
    TRCodeHighlightResult? result,
  ) {
    final colors = context.tinyrackTheme;
    final inset = TRSpacing.of(context).md;
    final command = opticalInset(context, trailing);
    final note = TRGeneratedTextStyles.bodySm.copyWith(
      color: colors.textMuted,
      fontFamilyFallback: TRGeneratedFontFamilies.fallback,
    );
    final placeholder = widget.code.trim().isEmpty ? widget.placeholder : null;
    final line = BorderSide(
      color: colors.border,
      width: TRGeneratedBorders.defaultWidth,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color:
            result?.backgroundColor ??
            (widget.inset ? colors.surface : colors.surfaceMuted),
        border: widget.framed ? Border.fromBorderSide(line) : null,
        borderRadius: widget.framed
            ? BorderRadius.circular(TRRadii.of(context).lg)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(TRGeneratedBorders.defaultWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(border: Border(bottom: line)),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: inset,
                  // The glyph ends on the code rail while the whole target and
                  // its focus ring stay inside the frame.
                  end: trailing == null
                      ? inset
                      : math.max(ghostClearance, edgePadding(inset, command)),
                  top: ghostClearance,
                  bottom: ghostClearance,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: TRControlMetrics.heightOf(
                      TRUiDensityScope.secondaryActionSize(context),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectionContainer.disabled(
                          child: Text(
                            title,
                            style: note,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(inset),
              child: placeholder == null
                  ? code
                  : SelectionContainer.disabled(
                      child: Text(placeholder, style: note),
                    ),
            ),
            if (footer != null)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: inset,
                  end: inset,
                  bottom: inset,
                ),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}

final class _TRCodeBlockRequest {
  const _TRCodeBlockRequest({
    required this.brightness,
    required this.code,
    required this.highlighter,
    required this.language,
  });

  final Brightness brightness;
  final String code;
  final TRCodeHighlighter? highlighter;
  final String? language;

  bool matches(_TRCodeBlockRequest? other) =>
      other != null &&
      brightness == other.brightness &&
      code == other.code &&
      identical(highlighter, other.highlighter) &&
      language == other.language;
}

final class _TRCodeBlockFailure {
  const _TRCodeBlockFailure(this.reason, {this.error, this.stackTrace});

  final Object? error;
  final TRCodeHighlightFailureReason reason;
  final StackTrace? stackTrace;
}
