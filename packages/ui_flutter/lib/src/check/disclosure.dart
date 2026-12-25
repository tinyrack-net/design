part of 'tinyrack_ui_check.dart';

const _disclosures = {
  'TRDisclosureRow',
  'TRDisclosureButton',
  'TRCollapsible',
  'TRAccordionItem',
};

extension _DisclosureContracts on _CheckVisitor {
  // Resolve only the values actually composed in this slot. In particular a
  // helper returning a placeholder is not itself a standalone layout.
  void _walkSlot(
    Expression? raw,
    bool Function(InstanceCreationExpression) visit, {
    bool followHelpers = false,
    bool singleChild = false,
  }) {
    final seen = <AstNode>{};
    void walk(AstNode? node) {
      if (node == null || !seen.add(node)) return;
      switch (node) {
        case Identifier():
          walk(variables[_variableElement(node.element)]);
        case PropertyAccess():
          walk(variables[_variableElement(node.propertyName.element)]);
        case ParenthesizedExpression():
          walk(node.expression);
        case ConditionalExpression():
          walk(node.thenExpression);
          walk(node.elseExpression);
        case MethodInvocation() when followHelpers:
          walk(declarations.returns[node.methodName.element?.baseElement]);
        case ListLiteral() when !singleChild:
          node.elements.forEach(walk);
        case IfElement():
          walk(node.thenElement);
          walk(node.elseElement);
        case ForElement():
          walk(node.body);
        case SpreadElement():
          walk(node.expression);
        case InstanceCreationExpression():
          if (visit(node)) {
            walk(_arg(node, 'child'));
            if (!singleChild) walk(_arg(node, 'children'));
          }
      }
    }

    walk(raw);
  }

  void _checkDisclosure(InstanceCreationExpression node, String? owner) {
    if (owner == null) return;
    void report(Expression raw, AstNode item, String rule, String fix) {
      _add(
        node.offset <= item.offset &&
                item.end <= node.end &&
                identical(node.root, item.root)
            ? item
            : raw,
        rule,
        tinyrackRules[rule]!,
        fix,
      );
    }

    if (owner == 'TRDisclosureRow') {
      final parent = node.parent;
      if ((parent is ExpressionFunctionBody || parent is ReturnStatement) &&
          node.thisOrAncestorOfType<MethodDeclaration>()?.name.lexeme ==
              'build' &&
          node.thisOrAncestorOfType<FunctionExpression>() == null) {
        report(
          node,
          node,
          'layout/disclosure-row',
          'Wrap the row in a TRNavigationGroup or TRDividedRows.',
        );
      }
    }
    if (owner == 'Padding' ||
        owner == 'Transform' &&
            node.constructorName.name?.name == 'translate') {
      final child = _resolve(_arg(node, 'child'));
      if (_widget(child) == 'TRDisclosureButton') {
        _add(
          node,
          'layout/content-start',
          'An inline action already aligns its label to the text column.',
          'Apply insets to the surrounding group instead.',
        );
      }
    }
    if ({'Column', 'TRFlowColumn', 'ListView'}.contains(owner)) {
      final children = _resolve(_arg(node, 'children'));
      if (children is ListLiteral) {
        String? previous;
        for (final part in children.elements) {
          final kind = part is Expression ? _widget(_resolve(part)) : null;
          if (previous == 'TRTextField' && kind == 'TRDisclosureButton') {
            _add(
              identical(node.root, part.root) ? part : node,
              'layout/field-help',
              'Field help must share the field layout.',
              'Place the disclosure in TRTextField.help.',
            );
          }
          previous = kind;
        }
      }
    }
    final list = _groups.contains(owner) || owner == 'TRSettingsGroup';
    final proxy = const {
      'Semantics',
      'Focus',
      'IgnorePointer',
      'AbsorbPointer',
      'KeyedSubtree',
      'MouseRegion',
    }.contains(owner);
    for (final slot in [
      'children',
      'child',
      'content',
      'header',
      'label',
      'trigger',
      'description',
      'summary',
      'leading',
      'trailing',
    ]) {
      final raw = _arg(node, slot);
      if (raw == null) continue;
      final rowSlot = list && slot == 'children';
      final header =
          _disclosures.contains(owner) &&
          const {
            'label',
            'description',
            'summary',
            'trigger',
            'leading',
          }.contains(slot);
      final content =
          (_disclosures.contains(owner) && slot == 'content') ||
          (owner == 'TRDisclosureRegion' && slot == 'child');
      _walkSlot(raw, (item) {
        final kind = _widget(item);
        if (kind == null) return false;
        if (rowSlot && (kind == 'TRCollapsible' || kind == 'TRAccordion')) {
          report(
            raw,
            item,
            'layout/disclosure-panel',
            'Use TRDisclosureRow children instead.',
          );
        }
        if (kind == 'TRDisclosureRow' && !rowSlot && !proxy && !header) {
          report(
            raw,
            item,
            'layout/disclosure-row',
            'Place it directly in TRSettingsForm, TRListCard, TRDividedRows or TRNavigationGroup.',
          );
        }
        if (header &&
            const {
              ..._actions,
              'TRPressTarget',
              'TRNavigationRow',
              'TRDisclosureButton',
              'TRDisclosureRow',
              'TRCollapsible',
              'IconButton',
              'TextButton',
              'InkWell',
              'GestureDetector',
            }.contains(kind)) {
          report(
            raw,
            item,
            'a11y/disclosure-action',
            'Move the action into the revealed content.',
          );
        }
        if (content &&
            const {
              'TRListCard',
              'TRCard',
              'TRSettingsForm',
              'TRSettingsGroup',
              'TRAccordion',
            }.contains(kind)) {
          report(
            raw,
            item,
            'layout/disclosure-content',
            'Use TRDividedRows or TRNavigationGroup.',
          );
        }
        return (header || content || rowSlot) &&
            const {
              'Padding',
              'Align',
              'Center',
              'SizedBox',
              'Container',
              'Column',
              'Row',
              'Flex',
              'Wrap',
              'TRFlowColumn',
              'TRActionGroup',
              'Expanded',
              'Flexible',
              'Semantics',
              'KeyedSubtree',
              'IgnorePointer',
              'Focus',
            }.contains(kind);
      });
    }
    if (owner == 'Icon') {
      final data = node.argumentList.arguments.firstOrNull;
      if (data is! Expression) return;
      Expression? resolveIcon(Expression? value) {
        final seen = <Element>{};
        while (true) {
          final element = _variableElement(switch (value) {
            Identifier() => value.element,
            PropertyAccess() => value.propertyName.element,
            _ => null,
          });
          if (element == null ||
              !seen.add(element) ||
              variables[element] == null) {
            return value;
          }
          value = variables[element];
        }
      }

      final value = resolveIcon(data);

      String? chevron(Expression expression) {
        final icon = resolveIcon(expression);
        final element = switch (icon) {
          Identifier() => icon.element,
          PropertyAccess() => icon.propertyName.element,
          _ => null,
        };
        if (_libraryUri(element)?.startsWith('package:lucide_flutter/') !=
                true ||
            _ownerName(element) != 'LucideIcons') {
          return null;
        }
        final name = element?.lookupName;
        return const {
              'chevronDown',
              'chevronUp',
              'chevronRight',
              'chevronLeft',
            }.contains(name)
            ? name
            : null;
      }

      if (value is! ConditionalExpression) {
        if (value == null || chevron(value) == null) return;
        final action = node.parent
            ?.thisOrAncestorOfType<InstanceCreationExpression>();
        if (action == null) return;
        final kind = _widget(action);
        if (!{
          'TRNavigationRow',
          'TRButton',
          'GestureDetector',
          'TRPressTarget',
          'TRIconButton',
        }.contains(kind)) {
          return;
        }
        final callback = _resolve(
          _arg(action, 'onPressed') ?? _arg(action, 'onTap'),
        );
        final toggle = _StateToggle();
        callback?.accept(toggle);
        if (toggle.found) {
          report(
            data,
            node,
            'interaction/manual-disclosure',
            'Use TRDisclosureRow or TRDisclosureButton.',
          );
        } else if ({'TRNavigationRow', 'TRButton'}.contains(kind) &&
            identical(_arg(action, 'leading'), node)) {
          report(
            data,
            node,
            'interaction/reserved-chevron',
            'Use a command icon or TRDisclosureRow.',
          );
        }
        return;
      }
      final a = chevron(value.thenExpression);
      final b = chevron(value.elseExpression);
      if (a != null && b != null && a != b && {a, b}.contains('chevronDown')) {
        report(
          data,
          node,
          'interaction/manual-disclosure',
          'Use TRDisclosureIndicator or TRDisclosureButton.',
        );
      }
    }
  }
}

// A fixed chevron with a boolean inversion in setState is also a hand-made
// disclosure. Paging buttons that increment an index are not toggles.
final class _StateToggle extends RecursiveAstVisitor<void> {
  bool found = false;
  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final rhs = node.rightHandSide;
    if (rhs is PrefixExpression &&
        rhs.operator.lexeme == '!' &&
        rhs.operand.toSource() == node.leftHandSide.toSource() &&
        node.thisOrAncestorOfType<MethodInvocation>()?.methodName.name ==
            'setState') {
      found = true;
    }
    super.visitAssignmentExpression(node);
  }
}
