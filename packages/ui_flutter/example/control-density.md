# Compact artwork in comfortable controls

Let the parent own gaps and wrapping. Each control owns its gesture, focus
and accessible state. Supply names for controls with no visible label. The
radio label shares its option's target; it needs no separate tap handler.

```dart
TRUiDensityScope(
  density: TRUiDensity.comfortable,
  child: Wrap(
    spacing: TRSpacing.small,
    runSpacing: TRSpacing.small,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      const TRCheckbox(uiSize: TRUiSize.md, semanticLabel: 'Include archived'),
      const TRRadioGroup(
        defaultValue: 'all',
        children: [
          TRRadio(value: 'all', label: TRText('All projects')),
          TRRadio(value: 'mine', label: TRText('My projects')),
        ],
      ),
      const TRSwitch(semanticLabel: 'Notify me'),
      TRIconButton(
        uiSize: TRUiSize.md,
        label: 'Add project',
        icon: const Icon(Icons.add),
        onPressed: addProject,
      ),
      TRButton(onPressed: save, child: const Text('Save')),
    ],
  ),
)
```

`uiSize` and `controlSize` select the visual size. Comfortable targets need
at least 48 logical pixels on both axes, even for a medium icon button. A
tight parent smaller than that wins: the button cannot claim a neighbor's
space. Keep the parent flexible instead of wrapping it in a small square.

`TRAvatar`, `TRBadge` and `TRSpinner` are displays, not additional tap
zones. They inherit visual size, or accept `uiSize: TRVisualSize.sm` for
compact metadata. Use `TRIconButton` for an actionable glyph.

Chat renderers use `TRChatTypography.bodyOf(context)` and `TRChatTypography.codeOf(context)` for reading copy. The bubble owns its padding; control targets remain independent.
