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

Omit `useSheet` for automatic compact presentation. Set it to `true` to show
eligible actions in a sheet at any width, or override an outer policy locally
with `false` to keep commands next to their trigger. Comfortable menu rows
retain at least 48 logical pixels even with a small trigger. The menu owns row
padding, focus and dismissal; supply the accessible trigger label and commands.

```dart
TRAdaptiveActions(
  useSheet: false,
  child: TRMenu.icon(
    label: 'Document options',
    icon: const Icon(Icons.more_horiz),
    uiSize: TRUiSize.sm,
    menuChildren: [TRMenuItem(onPressed: edit, child: const Text('Edit'))],
  ),
)
```

# Viewers

Use showTRViewer for a bounded reader or live session with its own chrome. Supply wideBuilder for a structured desktop overlay. For pictures, showTRImageViewer(context: context, title: Text(name), image: image) owns zoom and back navigation; supply a semantic image label and no surrounding scroll view.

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
