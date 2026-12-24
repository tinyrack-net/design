part of 'tinyrack_ui_check.dart';

/// Stable diagnostic identifiers, also used by CLI category selection.
const tinyrackRules = {
  'layout/header-actions':
      'Use semantic commands instead of manually grouped header buttons.',
  'layout/settings-list': 'TRTextRows in settings mode already owns a group.',
  'layout/settings-command':
      'Use a full-width command row inside a settings form.',
  'layout/inline-editor':
      'Only labelled single-line text settings can use the inline editor.',
  'layout/embedded-field':
      'A compound settings row hides an input from its parent and shrinks its interaction surface.',
  'layout/settings-select':
      'Keep TRSelect directly in the settings list so the form recognizes the select row.',
  'layout/fieldset-fill':
      'Let a filled fieldset own its background and border.',
  'a11y/menu-traversal': 'Keep a keyboard target for context menu shortcuts.',
  'layout/field-help': 'Put contextual disclosures in TRTextField.help.',
  'layout/content-start':
      'Align inline actions with the text column without manual offsets.',
  'interaction/reserved-chevron': 'Do not mark a command as expandable.',
  'layout/disclosure-panel':
      'Keep standalone disclosure panels outside row lists.',
  'layout/disclosure-row': 'Disclosure rows need a direct list owner.',
  'layout/disclosure-content':
      'Avoid nested card surfaces in disclosure content.',
  'a11y/disclosure-action':
      'Disclosure headers are a single activation target.',
  'interaction/manual-disclosure': 'Use the shared disclosure chevron.',
  'imports/no-private-tinyrack': 'Use only public package entry points.',
  'components/no-material-equivalent':
      'Use the Tinyrack equivalent for platform controls and overlays.',
  'tokens/no-literal':
      'Use public tokens for visual properties, including aliases.',
  'tokens/breakpoint': 'Use a named breakpoint or content measurement.',
  'setup/require-tinyrack-theme': 'Configure both light and dark themes.',
  'layout/header-contract':
      'Use TRPaneHeader.standard and inherit slot geometry.',
  'layout/field-slot': 'Let fields size and position their icons and actions.',
  'layout/control-height': 'Do not override control height.',
  'layout/double-spacing': 'Use a single owner for child spacing.',
  'layout/manual-divider': 'Let the list own separators.',
  'layout/nested-card': 'Keep cards outside divided rows.',
  'layout/row-action-padding':
      'Let surface slots align ghost labels and icons without manual padding.',
  'layout/row-padding': 'Let the group own row insets.',
  'layout/ungrouped-rows': 'Group neighboring rows.',
  'layout/control-transform': 'Do not translate controls to repair alignment.',
  'layout/card-inset': 'Let the card own content and heading insets.',
  'layout/card-header':
      'Use a section header rather than composing heading rows.',
  'layout/viewer-toolbar':
      'Keep viewer commands in one fixed TRViewerToolbar row.',
  'a11y/action-label': 'Give icon actions a nonempty accessible name.',
  'a11y/nested-action': 'Do not nest interactive buttons.',
  'interaction/raw-action':
      'Use an accessible action rather than a raw tap target.',
  'architecture/suppression':
      'Strict checks do not accept inline suppressions.',
  'theme/manual-color':
      'Use semantic theme colors instead of brightness branches.',
};

const _actions = {
  'TRIconButton',
  'TRWindowControl',
  'TRButton',
  'TRSwitch',
  'TRLink',
  'TRFieldAction',
};

extension _StrictContracts on _CheckVisitor {
  void _strictWidget(InstanceCreationExpression node) {
    final kind = _widget(node);
    if (kind == null) return;
    final child = _widget(_resolve(_arg(node, 'child')));
    if (kind == 'TRListCard' || kind == 'TRCard') {
      final header = _resolve(_arg(node, 'header'));
      if (_widget(header) == 'Padding' || child == 'Padding') {
        _add(
          node,
          'layout/card-inset',
          'Card content has a second inset.',
          'Remove the Padding wrapper.',
        );
      }
      if ({'Row', 'Column', 'TRFlowColumn'}.contains(_widget(header))) {
        _add(
          node,
          'layout/card-header',
          'The header owns spacing and typography.',
          'Use TRSectionHeader.',
        );
      }
    }
    if (kind == 'Transform' &&
        node.constructorName.name?.name == 'translate' &&
        _controls.contains(child)) {
      _add(
        node,
        'layout/control-transform',
        'A control has a manual offset.',
        'Use the component layout contract.',
      );
    }
    if (_actions.contains(kind) && _actions.contains(child)) {
      _add(
        node,
        'a11y/nested-action',
        'Nested actions compete for focus.',
        'Use sibling actions.',
      );
    }
    if ({
      'TRIconButton',
      'TRWindowControl',
      'TRFieldAction',
      'TRAppShellTrigger',
      'TRAppShellClose',
      'TRAppShellSidebarToggle',
    }.contains(kind)) {
      final label = _resolve(_arg(node, 'label'));
      if (label == null ||
          label is NullLiteral ||
          label is StringLiteral && label.stringValue?.trim() == '') {
        _add(
          node,
          'a11y/action-label',
          'An icon action has no accessible name.',
          'Provide a localized action label.',
        );
      }
    }
    if ((kind == 'GestureDetector' || kind == 'TRPressTarget') &&
        _arg(node, 'onTap') != null &&
        {'Icon', 'Text', 'TRText', ..._actions}.contains(child)) {
      _add(
        node,
        'interaction/raw-action',
        'Raw tap target lacks button behavior.',
        'Use TRButton or TRIconButton.',
      );
    }
    if (_fromFlutterDesignUi(node.constructorName.element)) {
      for (final key in [
        'spacing',
        'runSpacing',
        'iconSize',
        'strokeWidth',
        'elevation',
        'duration',
        'padding',
        'margin',
        'fontSize',
        'letterSpacing',
        'borderRadius',
        'blurRadius',
        'spreadRadius',
        'thickness',
        'opacity',
        'color',
        'radius',
        'offset',
        'width',
        'height',
        'maxWidth',
        'minWidth',
        'minHeight',
        'maxHeight',
        'fontFamily',
        'curve',
        'shadowColor',
        'backgroundColor',
        'foregroundColor',
        'horizontal',
        'vertical',
        if (kind == 'PositionedDirectional' ||
            kind == 'EdgeInsetsDirectional') ...[
          'start',
          'end',
        ],
        'top',
        'bottom',
        'left',
        'right',
      ]) {
        final value = _arg(node, key);
        if (value == null) continue;
        if (key == 'curve' &&
                _ownerName(
                      value is PrefixedIdentifier ? value.element : null,
                    ) ==
                    'Curves' ||
            key == 'fontFamily' && value is StringLiteral) {
          _add(
            value,
            'tokens/no-literal',
            'Unmanaged style: $key',
            'Use TRMotion or TRTypography.',
          );
        } else {
          _checkExpression(value);
        }
        if (value is ConditionalExpression &&
            value.staticType?.getDisplayString() == 'Color' &&
            value.condition.toSource().contains('Brightness.')) {
          _add(
            value,
            'theme/manual-color',
            'Manual brightness branch.',
            'Use a semantic theme color.',
          );
        }
      }
      if (kind == 'Icon' || kind == 'IconThemeData') {
        final size = _arg(node, 'size');
        if (size != null) _checkExpression(size);
      }
    }
  }
}

final class _StrictVisitor extends RecursiveAstVisitor<void> {
  _StrictVisitor(this.check);
  final _CheckVisitor check;
  @override
  void visitCompilationUnit(CompilationUnit node) {
    for (var token = node.beginToken; !token.isEof; token = token.next!) {
      for (
        var c = token.precedingComments;
        c != null;
        c = c.next is CommentToken ? c.next as CommentToken : null
      ) {
        if (c.lexeme.contains('tinyrack-check-ignore-next-line')) {
          check._addAt(
            c.offset,
            'architecture/suppression',
            'Inline exclusions are disabled.',
            'Remove the directive and correct the violation.',
          );
        }
      }
    }
    super.visitCompilationUnit(node);
  }

  @override
  void visitBinaryExpression(BinaryExpression node) {
    if ({'<', '>', '<=', '>='}.contains(node.operator.lexeme)) {
      void inspect(Expression axis, Expression limit) {
        final element = switch (axis) {
          PrefixedIdentifier e => e.element,
          PropertyAccess e => e.propertyName.element,
          _ => null,
        };
        if (_fromFlutterSdk(element) &&
            {'Size', 'BoxConstraints'}.contains(_ownerName(element)) &&
            {
              'width',
              'maxWidth',
              'minWidth',
              'height',
              'maxHeight',
              'minHeight',
            }.contains(element?.lookupName) &&
            (limit is IntegerLiteral ||
                limit is DoubleLiteral ||
                limit is SimpleIdentifier ||
                limit is PrefixedIdentifier ||
                limit is BinaryExpression) &&
            _containsVisualLiteral(limit, check.variables)) {
          check._add(
            limit,
            'tokens/breakpoint',
            'Literal layout breakpoint.',
            'Use TRBreakpoints or a named content measurement.',
          );
        }
      }

      inspect(node.leftOperand, node.rightOperand);
      inspect(node.rightOperand, node.leftOperand);
    }
    super.visitBinaryExpression(node);
  }
}
