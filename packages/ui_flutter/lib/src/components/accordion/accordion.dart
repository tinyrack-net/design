import 'package:material_ui/material_ui.dart';

import '../card/card.dart';
import '../disclosure/disclosure.dart';

/// A single disclosure item within [TRAccordion].
class TRAccordionItem {
  const TRAccordionItem({
    required this.value,
    required this.trigger,
    required this.content,
    this.description,
    this.disabled = false,
  });

  final String value;
  final Widget trigger;

  /// Optional secondary line inside the item's activation target.
  final Widget? description;
  final Widget content;
  final bool disabled;
}

// @tinyrack-preview accordion
/// A bordered list of [TRDisclosureRow]s with coordinated open state.
///
/// The accordion owns only which items are open. Each item is an ordinary
/// disclosure row, so it has the height, label, chevron, focus and keyboard
/// behavior of a TRNavigationRow. To coordinate rows inside an existing
/// settings list, use controlled TRDisclosureRow children instead.
class TRAccordion extends StatefulWidget {
  const TRAccordion({
    required this.items,
    this.value,
    this.defaultValue = const [],
    this.multiple = false,
    this.onValueChange,
    super.key,
  });

  final List<TRAccordionItem> items;
  final List<String>? value;
  final List<String> defaultValue;
  final bool multiple;
  final ValueChanged<List<String>>? onValueChange;

  @override
  State<TRAccordion> createState() => _TRAccordionState();
}

class _TRAccordionState extends State<TRAccordion> {
  late Set<String> _uncontrolledValue = widget.defaultValue.toSet();

  void _toggle(String value) {
    final current = widget.value?.toSet() ?? _uncontrolledValue;
    final next = <String>{...current};
    if (widget.multiple) {
      if (!next.add(value)) next.remove(value);
    } else {
      next
        ..clear()
        ..addAll(current.contains(value) ? const <String>{} : {value});
    }
    if (widget.value == null) setState(() => _uncontrolledValue = next);
    widget.onValueChange?.call(next.toList(growable: false));
  }

  @override
  Widget build(BuildContext context) {
    final open = widget.value?.toSet() ?? _uncontrolledValue;
    return TRListCard(
      children: [
        for (final item in widget.items)
          TRDisclosureRow(
            key: ValueKey(item.value),
            label: item.trigger,
            description: item.description,
            content: item.content,
            enabled: !item.disabled,
            open: open.contains(item.value),
            onOpenChange: (_) => _toggle(item.value),
          ),
      ],
    );
  }
}
