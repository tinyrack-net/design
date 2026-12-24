import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../../generated/tokens.g.dart';
import '../button/button.dart';
import '../field/field.dart';
import '../tree_nav/tree_nav.dart';
import '../card/card.dart' show TRSectionHeader;
import '../../internal/settings_field.dart' show textFieldSupport;
import '../text_field/text_field.dart';

/// Edits an ordered list of short entries with one or more single-line cells
/// per row, such as command arguments or environment variables.
///
/// The component owns the label, row gaps, remove buttons and the trailing
/// add button. The parent supplies the outer insets. Values are controlled:
/// [onChanged] receives every edit, including a newly added empty row, and
/// each row always holds one value per entry of [placeholders].
///
/// ```dart
/// TRTextRows(
///   label: 'Environment variables',
///   placeholders: const ['NAME', 'Value'],
///   value: variables,
///   onChanged: (rows) => setState(() => variables = rows),
///   addLabel: 'Add variable',
///   removeLabel: (i) => 'Remove variable ${i + 1}',
/// )
/// ```
class TRTextRows extends StatefulWidget {
  const TRTextRows({
    required this.value,
    required this.onChanged,
    required this.addLabel,
    required this.removeLabel,
    this.settings = false,
    this.cellLabel,
    this.placeholders = const [''],
    this.label,
    this.description,
    this.errorText,
    this.invalidRows = const {},
    this.disabled = false,
    super.key,
  }) : assert(placeholders.length > 0);

  /// For a settings section, give each cell a full row and let a separate
  /// trailing action remove its record. [label] names the group; descriptions
  /// stay outside the form and are not replaced by validation errors.
  final bool settings;

  /// Localized name of a settings cell. Receives zero-based row and column.
  final String Function(int row, int column)? cellLabel;
  final List<List<String>> value;
  final ValueChanged<List<List<String>>> onChanged;

  /// Hint for each cell, which also fixes the number of cells in a row.
  final List<String> placeholders;
  final String addLabel;

  /// Accessible name of the remove button of the row at an index.
  final String Function(int index) removeLabel;
  final String? label;
  final String? description;
  final String? errorText;

  /// Rows whose cells are marked invalid.
  final Set<int> invalidRows;
  final bool disabled;

  @override
  State<TRTextRows> createState() => _TRTextRowsState();
}

class _TRTextRowsState extends State<TRTextRows> {
  final _rows = <({int id, List<TextEditingController> cells})>[];
  var _next = 0;
  FocusNode? _focusNew;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(TRTextRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  bool _matches() {
    if (_rows.length != widget.value.length) return false;
    for (final (i, row) in _rows.indexed) {
      for (final (j, cell) in row.cells.indexed) {
        final value = widget.value[i];
        if (cell.text != (j < value.length ? value[j] : '')) return false;
      }
    }
    return true;
  }

  /// Keeps controllers (and so cursors and focus) unless the value changed
  /// from outside.
  void _sync() {
    if (_matches()) return;
    while (_rows.length > widget.value.length) {
      _dispose(_rows.removeLast());
    }
    for (final (i, value) in widget.value.indexed) {
      if (i == _rows.length) _rows.add(_row());
      for (final (j, cell) in _rows[i].cells.indexed) {
        final text = j < value.length ? value[j] : '';
        if (cell.text != text) cell.text = text;
      }
    }
  }

  ({int id, List<TextEditingController> cells}) _row() => (
    id: _next++,
    cells: [for (final _ in widget.placeholders) TextEditingController()],
  );

  void _dispose(({int id, List<TextEditingController> cells}) row) {
    for (final cell in row.cells) {
      cell.dispose();
    }
  }

  List<List<String>> get _values => [
    for (final row in _rows) [for (final cell in row.cells) cell.text],
  ];

  void _add() {
    setState(() => _rows.add(_row()));
    _focusNew?.dispose();
    _focusNew = FocusNode();
    widget.onChanged(_values);
  }

  void _remove(int index) {
    final row = _rows.removeAt(index);
    setState(() {});
    widget.onChanged(_values);
    WidgetsBinding.instance.addPostFrameCallback((_) => _dispose(row));
  }

  @override
  void dispose() {
    _rows.forEach(_dispose);
    _focusNew?.dispose();
    super.dispose();
  }

  /// Below this width per cell, the cells of a row stack.
  static const _minCellWidth = TRGeneratedMeasurements.measureMd;

  Widget _cell(int i, int j, TextEditingController cell, FocusNode? focusNew) =>
      Semantics(
        label: [
          ?widget.label,
          '${i + 1}',
          if (widget.placeholders[j].isNotEmpty) widget.placeholders[j],
        ].join(' '),
        child: TRTextField(
          controller: cell,
          focusNode: i == _rows.length - 1 && j == 0 ? focusNew : null,
          autofocus: focusNew != null && i == _rows.length - 1 && j == 0,
          enabled: !widget.disabled,
          invalid: widget.invalidRows.contains(i),
          placeholder: widget.placeholders[j],
          onChanged: (_) => widget.onChanged(_values),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final focusNew = _focusNew;
    if (widget.settings) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: TRSpacing.small,
        children: [
          if (widget.label case final label?) TRSectionHeader(title: label),
          TRSettingsForm(
            children: [
              for (final (i, row) in _rows.indexed)
                for (final (j, cell) in row.cells.indexed)
                  TRTextField(
                    key: ObjectKey(cell),
                    controller: cell,
                    enabled: !widget.disabled,
                    focusNode: i == _rows.length - 1 && j == 0
                        ? focusNew
                        : null,
                    autofocus:
                        focusNew != null && i == _rows.length - 1 && j == 0,
                    invalid: widget.invalidRows.contains(i),
                    label:
                        widget.cellLabel?.call(i, j) ??
                        [
                          if (row.cells.length > 1)
                            widget.placeholders[j]
                          else
                            ?widget.label,
                          '${i + 1}',
                        ].join(' '),
                    placeholder: widget.placeholders[j],
                    onChanged: (_) => widget.onChanged(_values),
                    trailingAction: j != 0
                        ? null
                        : TRFieldAction(
                            label: widget.removeLabel(i),
                            icon: LucideIcons.x,
                            onPressed: widget.disabled
                                ? null
                                : () => _remove(i),
                          ),
                  ),
              TRNavigationRow(
                disclosure: false,
                enabled: !widget.disabled,
                leading: const Icon(LucideIcons.plus),
                label: Text(widget.addLabel),
                onPressed: widget.disabled ? null : _add,
              ),
            ],
          ),
          if (widget.errorText case final error?)
            Semantics(
              liveRegion: true,
              child: textFieldSupport(context, error, error: true),
            ),
          if (widget.description case final hint?)
            textFieldSupport(context, hint),
        ],
      );
    }
    final cells = widget.placeholders.length;
    return TRField(
      label: widget.label,
      description: widget.description,
      errorText: widget.errorText,
      control: LayoutBuilder(
        builder: (context, constraints) {
          // Every cell keeps a usable width: on a narrow column the cells of
          // a row stack, and rows are set apart by the wider section gap.
          final gaps = TRSpacing.small * cells;
          final removeWidth = TRControlMetrics.heightOf(
            TRUiDensityScope.resolveSize(context, null),
          );
          final stacked =
              cells > 1 &&
              constraints.maxWidth.isFinite &&
              (constraints.maxWidth - gaps - removeWidth) / cells <
                  _minCellWidth;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: TRSpacing.small,
            children: [
              for (final (i, row) in _rows.indexed)
                Padding(
                  key: ValueKey(row.id),
                  padding: EdgeInsets.only(
                    top: stacked && i > 0 ? TRSpacing.small : 0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: TRSpacing.small,
                    children: [
                      Row(
                        spacing: TRSpacing.small,
                        children: [
                          for (final (j, cell) in row.cells.indexed)
                            if (!stacked || j == 0)
                              Expanded(child: _cell(i, j, cell, focusNew)),
                          TRIconButton(
                            appearance: TRAppearance.ghost,
                            icon: const Icon(LucideIcons.x),
                            label: widget.removeLabel(i),
                            onPressed: widget.disabled
                                ? null
                                : () => _remove(i),
                          ),
                        ],
                      ),
                      // Later cells keep the first cell's column.
                      if (stacked)
                        for (final (j, cell) in row.cells.indexed.skip(1))
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              end: removeWidth + TRSpacing.small,
                            ),
                            child: _cell(i, j, cell, focusNew),
                          ),
                    ],
                  ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TRButton(
                  appearance: TRAppearance.ghost,
                  leading: const Icon(LucideIcons.plus),
                  onPressed: widget.disabled ? null : _add,
                  child: Text(widget.addLabel),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
