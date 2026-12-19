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
