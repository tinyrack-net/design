part of 'tinyrack_ui_check.dart';

// Resolve constructor identity, not source spellings. Limit the walk to the
// immediate list: nested sections, headings and trailing actions own their layout.
String? _widget(Expression? value) {
  if (value is! InstanceCreationExpression) return null;
  final element = value.constructorName.element;
  if (!_fromFlutterDesignUi(element) && !_fromTinyrack(element)) return null;
  return _ownerName(element);
}

// analyzer 12 represents named arguments as NamedExpression, 14 as
// NamedArgument. Both expose the value as the last expression child.
Expression? _arg(Expression? widget, String name) {
  if (widget is! InstanceCreationExpression) return null;
  for (final argument in widget.argumentList.arguments) {
    if (argument.beginToken.lexeme == name &&
        argument.beginToken.next?.lexeme == ':') {
      return argument.childEntities.whereType<Expression>().lastOrNull;
    }
  }
  return null;
}

const _settingsLists = {'TRSettingsGroup', 'TRSettingsForm'};
const _groups = {
  'TRListCard',
  'TRNavigationGroup',
  'TRDividedRows',
  ..._settingsLists,
};
const _controls = {
  ..._settingsLists,
  'TRWindowControl',
  'TRDesktopTitleBar',
  'TRNavigationRow',
  'TRDisclosureRow',
  'TRDisclosureButton',
  'TRTemplateField',
  'TRTextField',
  'TRTextarea',
  'TRFieldSkeleton',
  'TRSelect',
  'TRButton',
  'TRIconButton',
  'TRSettingsAction',
  'TRSwitch',
};

extension _LayoutContracts on _CheckVisitor {
  Expression? _resolve(Expression? value) {
    final seen = <Element>{};
    while (value is SimpleIdentifier) {
      final variable = _variableElement(value.element);
      if (variable == null || !seen.add(variable)) break;
      final next = variables[variable];
      if (next == null) break;
      value = next;
    }
    return value;
  }

  // Only diagnose known icon/action shapes. Badges, units and arbitrary
  // custom field content must remain valid escape hatches.
  void _checkFieldSlot(Expression? raw) {
    final slot = _resolve(raw);
    if (slot is ConditionalExpression) {
      _checkFieldSlot(slot.thenExpression);
      _checkFieldSlot(slot.elseExpression);
      return;
    }
    if (slot is! InstanceCreationExpression) return;
    final kind = _widget(slot);
    final explicitSize = _arg(slot, 'size');
    final wrapped =
        kind == 'Padding' ||
        (kind == 'Transform' && slot.constructorName.name?.name == 'translate');
    const buttons = {'TRButton', 'TRIconButton', 'IconButton', 'TextButton'};
    if (buttons.contains(kind) ||
        (kind == 'Icon' &&
            explicitSize != null &&
            explicitSize is! NullLiteral) ||
        (wrapped &&
            {
              'Icon',
              ...buttons,
            }.contains(_widget(_resolve(_arg(slot, 'child')))))) {
      _add(
        slot,
        'layout/field-slot',
        'Manual icon sizing, offsets or nested buttons override field alignment.',
        'Use leadingIcon, an unsized Icon or TRTextField.trailingAction with TRFieldAction.',
      );
    }
  }

  // Follow slot composition, not arbitrary constructor arguments or callbacks.
  // A menu's popup, for example, is not part of its trigger's layout.
  void _checkHeaderSlot(Expression? raw) {
    if (raw == null) return;
    final seen = <AstNode>{};
    void visit(AstNode? part) {
      if (part == null || !seen.add(part)) return;
      switch (part) {
        case ParenthesizedExpression():
          visit(part.expression);
        case Identifier():
          visit(variables[_variableElement(part.element)]);
        case ConditionalExpression():
          visit(part.thenExpression);
          visit(part.elseExpression);
        case ListLiteral():
          part.elements.forEach(visit);
        case IfElement():
          visit(part.thenElement);
          visit(part.elseElement);
        case ForElement():
          visit(part.body);
        case SpreadElement():
          visit(part.expression);
        case InstanceCreationExpression():
          final kind = _widget(part);
          if (kind == null) return;
          bool specified(String name) {
            final value = _resolve(_arg(part, name));
            return value != null && value is! NullLiteral;
          }
          final manual = switch (kind) {
            'Padding' ||
            'AnimatedPadding' ||
            'Transform' ||
            'ConstrainedBox' ||
            'FittedBox' ||
            'TRUiDensityScope' => true,
            'SizedBox' =>
              part.constructorName.name != null ||
                  specified('width') ||
                  specified('height'),
            'Container' || 'AnimatedContainer' => [
              'width',
              'height',
              'padding',
              'margin',
              'constraints',
              'transform',
            ].any(specified),
            'Icon' => specified('size'),
            _ =>
              _fromTinyrack(part.constructorName.element) &&
                  specified('uiSize'),
          };
          if (manual) {
            // Imported aliases have offsets relative to another source file.
            _add(
              identical(part.root, raw.root) ? part : raw,
              'layout/header-contract',
              'Manual sizing, insets, transforms or density override pane header geometry.',
              'Remove the wrapper or explicit size and inherit the header defaults.',
            );
          }
          if ({
            'Row',
            'Column',
            'Wrap',
            'Stack',
            'Flex',
            'TRFlowColumn',
            'TRActionGroup',
          }.contains(kind)) {
            visit(_arg(part, 'children'));
          } else if ({
            'Align',
            'Center',
            'Expanded',
            'Flexible',
            'Semantics',
            'Tooltip',
            'KeyedSubtree',
            'MouseRegion',
            'SizedBox',
            'Container',
            'AnimatedContainer',
            'Padding',
            'AnimatedPadding',
            'Transform',
            'ConstrainedBox',
            'FittedBox',
            'TRUiDensityScope',
            'TRButton',
          }.contains(kind)) {
            visit(_arg(part, 'child'));
          } else if (kind == 'TRIconButton') {
            visit(_arg(part, 'icon'));
          }
      }
    }

    visit(raw);
  }

  bool _horizontalInset(Expression? raw) {
    final inset = _resolve(raw);
    if (inset is! InstanceCreationExpression ||
        !{'EdgeInsets', 'EdgeInsetsDirectional'}.contains(_widget(inset))) {
      return false;
    }
    // Unknown runtime values may be zero. Only flag proven horizontal insets.
    bool nonzero(Expression? value) {
      final constant = _resolve(value)?.computeConstantValue()?.value;
      return (constant?.toDoubleValue() ?? constant?.toIntValue() ?? 0) != 0;
    }

    final args = inset.argumentList.arguments.whereType<Expression>().toList();
    return switch (inset.constructorName.name?.name) {
      'all' => nonzero(args.firstOrNull),
      'fromLTRB' ||
      'fromSTEB' => args.length == 4 && (nonzero(args[0]) || nonzero(args[2])),
      'symmetric' => nonzero(_arg(inset, 'horizontal')),
      'only' => [
        'start',
        'end',
        'left',
        'right',
      ].any((name) => nonzero(_arg(inset, name))),
      _ => false,
    };
  }

  void _checkRowActions(Expression? slot) {
    if (slot == null) return;
    // Stop at the action itself: popup items, icons and custom content are
    // not row actions. Check each padded subtree independently of its peers.
    const wrappers = {
      'Padding',
      'AnimatedPadding',
      'Container',
      'AnimatedContainer',
      'Row',
      'Wrap',
      'TRActionGroup',
      'TRTooltip',
      'Semantics',
      'Tooltip',
      'Flexible',
      'Expanded',
      'Align',
      'Center',
    };
    _walkSlot(slot, (part) {
      final kind = _widget(part);
      if (!wrappers.contains(kind)) return false;
      if (!_horizontalInset(_arg(part, 'padding'))) return true;
      _walkSlot(_arg(part, 'child'), (action) {
        final type = _widget(action);
        if (wrappers.contains(type)) return true;
        final appearance = _resolve(_arg(action, 'appearance'));
        final element = switch (appearance) {
          Identifier() => appearance.element,
          PropertyAccess() => appearance.propertyName.element,
          DotShorthandPropertyAccess() => appearance.propertyName.element,
          _ => null,
        };
        if (type == 'TRSettingsAction' ||
            (type == 'TRMenu' &&
                const {
                  'icon',
                  'split',
                }.contains(action.constructorName.name?.name)) ||
            (type == 'TRSkeleton' &&
                action.constructorName.name?.name == 'iconAction') ||
            ((type == 'TRIconButton' || type == 'TRButton') &&
                _fromTinyrack(element) &&
                _ownerName(element) == 'TRAppearance' &&
                element?.lookupName == 'ghost')) {
          _add(
            identical(part.root, slot.root) ? part : slot,
            'layout/row-action-padding',
            'Horizontal padding overrides optical alignment of surface actions.',
            'Remove horizontal padding and use Row.spacing between actions.',
          );
        }
        return false;
      });
      return false;
    });
  }

  // Only walk the single-child rail. A composite accessory, artwork or
  // custom widget owns its internal layout, including any gaps in a Row.
  void _checkRail(Expression? slot, {String? name}) {
    if (slot == null) return;
    const wrappers = {
      'Semantics',
      'KeyedSubtree',
      'Align',
      'Center',
      'Tooltip',
      'TRTooltip',
      'Padding',
      'AnimatedPadding',
      'Container',
      'AnimatedContainer',
      'SizedBox',
      'Transform',
    };
    _walkSlot(slot, (part) {
      final kind = _widget(part);
      if (!wrappers.contains(kind)) return false;
      final height = _resolve(_arg(part, 'height'));
      final fixed = height != null && height is! NullLiteral;
      final moved =
          kind == 'Transform' && part.constructorName.name?.name == 'translate';
      final inset = _horizontalInset(_arg(part, 'padding'));
      final directRow =
          name == null &&
          kind == 'Padding' &&
          _widget(_resolve(_arg(part, 'child'))) == 'TRNavigationRow';
      if (!fixed && !moved && !inset && !directRow) return true;
      _walkSlot(
        _arg(part, 'child'),
        (child) {
          final type = _widget(child);
          if (wrappers.contains(type)) return true;
          final content = name == null
              ? const {
                  'TRNavigationRow',
                  'TRDisclosureRow',
                  'TRTemplateField',
                  'TRTextField',
                  'TRTextarea',
                  'TRSelect',
                  'TRRadioGroup',
                  'TRFieldSkeleton',
                }.contains(type)
              : type == 'Icon' ||
                    (const {'label', 'description'}.contains(name) &&
                        const {'Text', 'TRText'}.contains(type));
          final accessory =
              name != null &&
              (_controls.contains(type) ||
                  const {'TRMenu', 'Text', 'TRText'}.contains(type));
          if (!content && !accessory) {
            return false;
          }
          void report(String rule) => _add(
            identical(part.root, slot.root) ? part : slot,
            rule,
            tinyrackRules[rule]!,
            'Remove the wrapper and let the parent align its slots.',
          );
          if (fixed) report('layout/control-height');
          if (moved) report('layout/control-transform');
          if (directRow || (inset && content)) report('layout/row-padding');
          return false;
        },
        singleChild: true,
        followHelpers: true,
      );
      return true;
    }, followHelpers: true);
  }

  void _checkOwnedGaps(
    InstanceCreationExpression node, {
    bool settings = false,
  }) {
    _walkSlot(_arg(node, 'children'), (item) {
      final kind = _widget(item);
      // A sized child is content. Keep shrink/expand and unsized placeholders
      // distinct from boxes with an explicit gap dimension.
      bool supplied(String name) {
        final value = _resolve(_arg(item, name));
        return value != null && value is! NullLiteral;
      }

      if (kind == 'Spacer' ||
          (kind == 'SizedBox' &&
              !supplied('child') &&
              (supplied('height') || (!settings && supplied('width'))))) {
        _add(
          identical(item.root, node.root) ? item : node,
          'layout/double-spacing',
          'The parent already supplies the gap between children.',
          'Remove the spacer or use a custom layout.',
        );
      }
      return false; // Nested layouts own their own children.
    }, followHelpers: settings);
  }

  // A builder must return the group, not an individual field inside a
  // padded slot. Follow only known vertical layouts and returned widgets;
  // never descend into accessory actions, dialogs or arbitrary callbacks.
  void _checkEmbeddedFields(InstanceCreationExpression node) {
    final rows = _arg(node, 'children');
    if (rows == null) return;
    _walkSlot(rows, (row) {
      final listMode = _resolve(_arg(row, 'settings'));
      if (_widget(row) == 'TRTextRows' &&
          listMode is BooleanLiteral &&
          listMode.value) {
        const rule = 'layout/settings-list';
        _add(
          identical(row.root, node.root) ? row : rows,
          rule,
          tinyrackRules[rule]!,
          'Move the settings list outside the parent form.',
        );
      }
      if (_widget(row) == 'TRButton' && _widget(node) != 'TRListCard') {
        const rule = 'layout/settings-command';
        _add(
          identical(row.root, node.root) ? row : rows,
          rule,
          tinyrackRules[rule]!,
          'Use TRNavigationRow(disclosure: false) or place the action outside the group.',
        );
      }
      final seen = <AstNode>{};
      void inspect(Expression? value) {
        _walkSlot(value, (child) {
          if (!seen.add(child)) return false;
          final kind = _widget(child);
          if (!identical(child, row) &&
              const {
                'TRSelect',
                'TRTemplateField',
                'TRTextField',
                'TRTextarea',
              }.contains(kind)) {
            const rule = 'layout/embedded-field';
            _add(
              identical(row.root, node.root) ? row : rows,
              rule,
              tinyrackRules[rule]!,
              'Spread direct fields into children, or move the builder outside the form.',
            );
          } else if (kind == 'Column' ||
              (kind == 'TRFlowColumn' &&
                  child.constructorName.name?.name != 'sections')) {
            inspect(_arg(child, 'children'));
          } else if (const {
            'Builder',
            'FutureBuilder',
            'StreamBuilder',
            'ValueListenableBuilder',
            'LayoutBuilder',
          }.contains(kind)) {
            final builder = _resolve(_arg(child, 'builder'));
            if (builder is FunctionExpression) {
              final body = builder.body;
              if (body is ExpressionFunctionBody) inspect(body.expression);
              if (body is BlockFunctionBody) {
                for (final statement
                    in body.block.statements.whereType<ReturnStatement>()) {
                  inspect(statement.expression);
                }
              }
            }
          } else if (kind == null) {
            inspect(
              declarations.builds[child
                  .constructorName
                  .element
                  ?.enclosingElement],
            );
          }
          return false;
        }, followHelpers: true);
      }

      inspect(row);
      return false;
    }, followHelpers: true);
  }

  // Follow only a row's single-child wrappers. Selects in trailing slots,
  // callbacks or a nested group are not themselves settings rows.
  void _checkSettingsSelect(InstanceCreationExpression node) {
    final rows = _arg(node, 'children');
    if (rows == null) return;
    _walkSlot(rows, (row) {
      _walkSlot(
        _arg(row, 'child'),
        (item) {
          if (_widget(item) != 'TRSelect') return true;
          const rule = 'layout/settings-select';
          _add(
            identical(row.root, node.root) ? row : rows,
            rule,
            tinyrackRules[rule]!,
            'Remove the wrapper. For pending values use TRSelect.loading directly.',
          );
          return false;
        },
        followHelpers: true,
        singleChild: true,
      );
      return false;
    }, followHelpers: true);
  }

  void _checkLayout(InstanceCreationExpression node) {
    final owner = _widget(node);
    if (owner == 'TRSettingsForm' ||
        owner == 'TRListCard' ||
        owner == 'TRDividedRows' ||
        node.constructorName.name?.name == 'list' &&
            declarations.settingsSections.contains(
              node.constructorName.element?.enclosingElement,
            )) {
      _checkSettingsSelect(node);
      _checkEmbeddedFields(node);
    }
    _checkDisclosure(node, owner);
    if (_settingsLists.contains(owner)) {
      _checkRail(_arg(node, 'children'));
      _checkOwnedGaps(node, settings: true);
    }
    if (const {
          'Padding',
          'AnimatedPadding',
          'Container',
          'AnimatedContainer',
        }.contains(owner) &&
        _widget(_resolve(_arg(node, 'child'))) == 'TRSettingsAction' &&
        _horizontalInset(_arg(node, 'padding'))) {
      const rule = 'layout/row-action-padding';
      _add(
        node,
        rule,
        tinyrackRules[rule]!,
        'Pass TRSettingsAction directly to trailing.',
      );
    }
    if (owner == 'Transform' &&
        node.constructorName.name?.name == 'translate' &&
        const {
          ..._settingsLists,
          'TRSettingsAction',
        }.contains(_widget(_resolve(_arg(node, 'child'))))) {
      const rule = 'layout/control-transform';
      _add(
        node,
        rule,
        tinyrackRules[rule]!,
        'Remove the offset around the settings component.',
      );
    }
    if (owner == 'TRCard' &&
        node.constructorName.name?.name == 'media' &&
        _widget(_resolve(_arg(node, 'child'))) == 'ClipRRect') {
      _add(
        node,
        'layout/card-inset',
        'A media card already clips its inner border.',
        'Remove the second ClipRRect.',
      );
    }
    if (owner == 'TRSurface' &&
        node.constructorName.name == null &&
        _widget(_resolve(_arg(node, 'child'))) == 'TRFieldset') {
      _add(
        node,
        'layout/fieldset-fill',
        'A square surface behind the rounded fieldset paints past its corners.',
        'Use TRFieldset.filled for an opaque panel.',
      );
    }
    if (owner == 'TRContextMenu' &&
        _resolve(_arg(node, 'skipTraversal'))?.toSource() == 'true' &&
        const {
          'Text',
          'TRText',
          'Icon',
          'Image',
        }.contains(_widget(_resolve(_arg(node, 'child'))))) {
      _add(
        node,
        'a11y/menu-traversal',
        'The context menu child has no keyboard target.',
        'Leave skipTraversal false or supply a focusable child.',
      );
    }
    if (owner == 'TRChatInset' &&
        node.constructorName.name?.name == 'actions') {
      _checkRowActions(_arg(node, 'child'));
    }
    if (owner == 'TRNavigationSection') {
      _checkRowActions(_arg(node, 'action'));
    }
    if (owner == 'TRNavigationRow') {
      for (final name in [
        'leading',
        'label',
        'description',
        'trailing',
        'actionPlaceholder',
        'reorderHandle',
      ]) {
        _checkRail(_arg(node, name), name: name);
      }
      _checkRowActions(_arg(node, 'leading'));
      _checkRowActions(_arg(node, 'trailing'));
    }
    if (const {
      'TRDialog',
      'TRAlertDialog',
      'TRDrawer',
      'TRPopover',
      'TRChatRequestCard',
    }.contains(owner)) {
      _checkRowActions(_arg(node, 'actions'));
      _checkRowActions(_arg(node, 'secondaryActions'));
    }
    if (owner == 'TRCardFooter' || owner == 'TRSettingsForm') {
      _checkRowActions(_arg(node, 'children'));
    }
    if (owner == 'TRCodeBlock') {
      _checkRowActions(_arg(node, 'footer'));
      _checkRowActions(_arg(node, 'trailing'));
    }
    if (owner == 'TRPaneTrailing' &&
        node.constructorName.name?.name == 'custom') {
      for (final arg in node.argumentList.arguments.whereType<Expression>()) {
        _walkSlot(arg, (entry) {
          if (const {
            'Row',
            'Wrap',
            'Column',
            'TRActionGroup',
            'TRButton',
          }.contains(_widget(entry))) {
            const rule = 'layout/header-actions';
            _add(
              identical(entry.root, node.root) ? entry : node,
              rule,
              tinyrackRules[rule]!,
              'Use paneActions or TRPaneTrailing.icons so the pane owns overflow and feedback.',
            );
          }
          return false;
        });
      }
    }
    if (owner == 'TRPaneHeader') {
      if (strict && node.constructorName.name == null) {
        _add(
          node,
          'layout/header-contract',
          'The unnamed pane header constructor is for compatibility only.',
          'Use TRPaneHeader.standard with semantic header slots.',
        );
      }
      for (final name in [
        'title',
        'description',
        'leading',
        'trailing',
        'actions',
      ]) {
        _checkHeaderSlot(_arg(node, name));
      }
      return;
    }
    if ({'TRPaneTitle', 'TRPaneLeading', 'TRPaneTrailing'}.contains(owner) &&
        {
          'custom',
          'accessory',
          'icons',
        }.contains(node.constructorName.name?.name)) {
      for (final argument in node.argumentList.arguments) {
        _checkHeaderSlot(
          argument.beginToken.next?.lexeme == ':'
              ? argument.childEntities.whereType<Expression>().lastOrNull
              : argument as Expression,
        );
      }
      return;
    }
    if (owner == 'TRViewerFrame') {
      final toolbar = _resolve(_arg(node, 'toolbar'));
      final kind = _widget(toolbar);
      if (kind != null && kind != 'TRViewerToolbar') {
        _add(
          toolbar!,
          'layout/viewer-toolbar',
          'A viewer tool bar sized by its content moves the body between states.',
          'Pass TRViewerToolbar so the rail keeps the header height.',
        );
      }
      return;
    }
    if (owner == 'TRViewerToolbar') {
      void visit(CollectionElement part) {
        switch (part) {
          case IfElement():
            visit(part.thenElement);
            if (part.elseElement case final other?) visit(other);
          case ForElement():
            visit(part.body);
          case SpreadElement():
            final items = _resolve(part.expression);
            if (items is ListLiteral) items.elements.forEach(visit);
          case Expression():
            final child = _resolve(part);
            final kind = _widget(child);
            final manual = switch (kind) {
              'Wrap' || 'TRActionGroup' || 'TRToolbar' || 'Padding' => true,
              'SizedBox' => _arg(child, 'height') != null,
              _ => false,
            };
            if (manual) {
              _add(
                child!,
                'layout/viewer-toolbar',
                'Wrapping, nested tool bars or manual insets change the rail height.',
                'Place commands directly in TRViewerToolbar and move extras into a menu.',
              );
            }
          default:
            return;
        }
      }

      for (final slot in ['leading', 'trailing']) {
        final children = _resolve(_arg(node, slot));
        if (children is ListLiteral) children.elements.forEach(visit);
      }
      return;
    }
    if (owner == 'TRSelect' || owner == 'TRSelectFormField') {
      _checkFieldSlot(_arg(node, 'leading'));
      return;
    }
    if (owner == 'TRTextField') {
      final inline = _resolve(_arg(node, 'inlineValue'));
      final lines = _resolve(_arg(node, 'maxLines'));
      if (inline is BooleanLiteral &&
          inline.value &&
          (_arg(node, 'label') == null ||
              lines is NullLiteral ||
              (lines is IntegerLiteral && lines.value != 1))) {
        const rule = 'layout/inline-editor';
        _add(
          node,
          rule,
          tinyrackRules[rule]!,
          'Use stacked layout for unlabelled or multiline editors.',
        );
      }
      _checkFieldSlot(_arg(node, 'prefix'));
      _checkFieldSlot(_arg(node, 'suffix'));
      return;
    }
    if (owner == 'SizedBox' || owner == 'Container') {
      final height = _arg(node, 'height');
      if (height != null &&
          height is! NullLiteral &&
          _controls.contains(_widget(_resolve(_arg(node, 'child'))))) {
        _add(
          node,
          'layout/control-height',
          'A fixed wrapper overrides the control height.',
          'Use uiSize or TRUiDensityScope.',
        );
      }
      return;
    }
    if (owner == 'TRCard' &&
        _widget(_resolve(_arg(node, 'child'))) == 'TRDividedRows') {
      _add(
        node,
        'layout/double-spacing',
        'Card insets and row gaps have independent owners.',
        'Use TRListCard.',
      );
      return;
    }
    final flow = owner == 'TRFlowColumn';
    if (flow || owner == 'TRActionGroup') _checkOwnedGaps(node);
    final group = _groups.contains(owner);
    if (!group && !flow && owner != 'Column' && owner != 'ListView') return;
    if (owner == 'TRNavigationGroup' &&
        _resolve(_arg(node, 'divided'))?.toSource() == 'true') {
      _add(
        node,
        'layout/manual-divider',
        'Divided navigation does not own its surrounding card.',
        'Use TRListCard or TRDividedRows.',
      );
    }
    final children = _resolve(_arg(node, 'children'));
    if (children is! ListLiteral) return;
    final spacing = _resolve(_arg(node, 'spacing'));
    final spaced =
        flow ||
        (spacing != null &&
            spacing.toSource() != '0' &&
            spacing.toSource() != '0.0');
    final active = <ListLiteral>{};
    bool adjacent = false;
    bool manualDivider = false;
    // Track which surfaces could immediately precede the current element.
    const row = 1, line = 2, heading = 4;
    // Does this collection end in a row on at least one path? Do not count
    // mutually exclusive branches as siblings. Walk loop bodies twice at most.
    int visit(CollectionElement part, int previous) {
      if (part is IfElement) {
        final yes = visit(part.thenElement, previous);
        final no = part.elseElement == null
            ? previous
            : visit(part.elseElement!, previous);
        return yes | no;
      }
      if (part is ForElement) {
        final end = visit(part.body, previous);
        if ((end & ~previous) != 0) visit(part.body, previous | end);
        return previous | end;
      }
      if (part is SpreadElement) {
        final items = _resolve(part.expression);
        if (items is! ListLiteral || !active.add(items)) return 0;
        for (final entry in items.elements) {
          previous = visit(entry, previous);
        }
        active.remove(items);
        return previous;
      }
      if (part is! Expression) return 0;
      final item = _resolve(part);
      final kind = _widget(item);
      if (strict && !group) {
        if ((previous & heading) != 0) {
          final content = kind == 'Padding'
              ? _resolve(_arg(item, 'child'))
              : item;
          if (const {
            'TRSettingsForm',
            'TRSettingsGroup',
            'TRSettingsSection',
          }.contains(_widget(content))) {
            _settingsSectionIssue(
              identical(node.root, part.root) ? part : node,
            );
          }
          if (kind == 'SizedBox' &&
              _arg(item, 'height') != null &&
              _arg(item, 'child') == null) {
            return heading;
          }
        }
        if (_hasSettingsHeading(item)) return heading;
      }
      if (kind == 'TRNavigationRow') {
        adjacent |= (previous & row) != 0;
        manualDivider |= (previous & line) != 0;
        return row;
      }
      if (kind == 'TRSeparator') manualDivider |= (previous & row) != 0;
      if (group) {
        if ((owner == 'TRListCard' ||
                owner == 'TRDividedRows' ||
                owner == 'TRSettingsForm') &&
            (kind == 'TRCard' ||
                kind == 'TRListCard' ||
                kind == 'TRSettingsGroup' ||
                kind == 'TRSettingsForm')) {
          _add(
            part,
            'layout/nested-card',
            'A divided list already owns its surface.',
            'Use a row here or move the card outside the group.',
          );
        }
        if (!_settingsLists.contains(owner) &&
            kind == 'Padding' &&
            _widget(_resolve(_arg(item, 'child'))) == 'TRNavigationRow') {
          _add(
            part,
            'layout/row-padding',
            'A navigation row has a second inset inside a group.',
            'Remove the row wrapper; the group owns spacing.',
          );
        }
        if (kind == 'TRSeparator' ||
            (!_settingsLists.contains(owner) &&
                kind == 'SizedBox' &&
                _arg(item, 'height') != null &&
                _arg(item, 'child') == null)) {
          _add(
            part,
            'layout/double-spacing',
            'A group already supplies the space between rows.',
            'Remove the explicit spacer or separator.',
          );
        }
      }
      return kind == 'TRSeparator' ? line : 0;
    }

    var previous = 0;
    for (final part in children.elements) {
      previous = visit(part, previous);
    }
    if (group) return;
    if (manualDivider) {
      _add(
        node,
        'layout/manual-divider',
        'Navigation rows and dividers are manually interleaved.',
        'Use TRListCard or TRDividedRows.',
      );
    } else if (adjacent && !spaced) {
      _add(
        node,
        'layout/ungrouped-rows',
        'Adjacent navigation surfaces can touch.',
        'Use TRNavigationGroup.',
      );
    }
  }
}
