# Adaptive actions and selection

Wrap the navigator in TRAdaptiveActions (for example, in MaterialApp.builder) so pushed pages and dialogs inherit the policy. Compact icon triggers and touch long presses open flat commands in a content-sized TRDrawer with safe insets and a drag handle. Keep a labelled trigger available for keyboard and screen reader access. The drawer owns gaps and scrolling. Controlled, nested and non-closing menus retain their anchor. Use TRSelectPresentation.adaptive(context) for both searchable and short lists.

```dart
TRAdaptiveActions(
  child: TRMenu.icon(
    label: 'Options',
    icon: const Icon(Icons.more_horiz),
    menuChildren: [TRMenuItem(onPressed: edit, child: const Text('Edit'))],
  ),
)
```

# Adaptive form

Use the same form for both presentations. The route owns the safe area and keyboard insets; TREditor owns content padding, scrolling, the primary action rail and localized back/cancel affordance. Pass confirmDiscard only for unsaved edits, busy during submission and disable the primary button while saving. Keep alerts on showTRAlertDialog.


```dart
final name = TextEditingController();
final result = await showTREditor<String>(
  context: context,
  builder: (page) => TREditor(
    title: const Text('Rename'),
    content: TRTextField(label: 'Name', controller: name),
    primaryAction: TRButton(
      onPressed: () => Navigator.pop(page, name.text),
      child: const Text('Save'),
    ),
  ),
);
```
