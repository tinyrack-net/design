import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

/// Resize ?component=desktop-title-bar to collapse the menus. Add &theme=dark
/// for the dark palette. Window commands here only update the preview.
class DesktopTitleBarExample extends StatefulWidget {
  const DesktopTitleBarExample({super.key, this.dark = false});
  final bool dark;
  @override
  State<DesktopTitleBarExample> createState() => _ExampleState();
}

class _ExampleState extends State<DesktopTitleBarExample> {
  bool maximized = false;
  String last = '';
  Widget control(String label, TRWindowControlAction action) => TRWindowControl(
    label: label,
    action: action,
    onPressed: () => setState(() {
      last = label;
      if (action == TRWindowControlAction.maximize ||
          action == TRWindowControlAction.restore) {
        maximized = !maximized;
      }
    }),
  );
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: widget.dark ? TinyrackTheme.dark() : TinyrackTheme.light(),
    home: Material(
      child: Column(
        children: [
          TRDesktopTitleBar(
            logo: const Icon(Icons.layers, size: TRSpacing.large),
            menuLabel: 'Menu',
            menus: [
              for (final entry in const {
                'File': 'Open',
                'Edit': 'Copy',
                'View': 'Zoom',
                'Window': 'New window',
                'Help': 'About',
              }.entries)
                SubmenuButton(
                  menuChildren: [
                    MenuItemButton(
                      onPressed: () => setState(() => last = entry.value),
                      child: Text(entry.value),
                    ),
                  ],
                  child: Text(entry.key),
                ),
            ],
            dragArea: const SizedBox.expand(),
            minimize: control('Minimize', TRWindowControlAction.minimize),
            maximize: maximized
                ? control('Restore', TRWindowControlAction.restore)
                : control('Maximize', TRWindowControlAction.maximize),
            close: control('Close', TRWindowControlAction.close),
          ),
          Text(last),
        ],
      ),
    ),
  );
}
