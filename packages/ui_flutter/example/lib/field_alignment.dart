import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

/// Open the example with ?component=field-alignment. Guides are painted over
/// real controls, without participating in layout or pointer hit testing.
class FieldAlignment extends StatefulWidget {
  const FieldAlignment({super.key});
  @override
  State<FieldAlignment> createState() => _FieldAlignmentState();
}

class _FieldAlignmentState extends State<FieldAlignment> {
  TRUiSize size = TRUiSize.xl;
  bool dark = Uri.base.queryParameters['theme'] == 'dark';
  bool rtl = false,
      guides = true,
      icons = false,
      hits = false,
      content = false,
      largeText = false,
      saving = false,
      loading = false,
      obscure = true;
  List<List<String>> arguments = [
    ['--debug'],
  ];
  final search = TextEditingController(text: 'design');
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Widget toggle(String label, bool value, ValueChanged<bool> onChange) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: TRSpacing.small,
    children: [
      TRSwitch(
        checked: value,
        semanticLabel: label,
        onCheckedChange: (v) => setState(() => onChange(v)),
      ),
      Text(label),
    ],
  );
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: dark ? TinyrackTheme.dark() : TinyrackTheme.light(),
    builder: (context, child) => largeText
        ? MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          )
        : child!,
    home: Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(TRSpacing.large),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: TRMeasurements.measureLg * 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: TRSpacing.large,
                children: [
                  const TRText(
                    'Field alignment',
                    variant: TRTextVariant.headingMd,
                  ),
                  Wrap(
                    spacing: TRSpacing.small,
                    runSpacing: TRSpacing.small,
                    children: [
                      for (final s in TRUiSize.values)
                        TRButton(
                          appearance: s == size
                              ? TRAppearance.solid
                              : TRAppearance.outline,
                          onPressed: () => setState(() => size = s),
                          child: Text(s.name.toUpperCase()),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: TRSpacing.medium,
                    runSpacing: TRSpacing.small,
                    children: [
                      toggle('Guides', guides, (v) => guides = v),
                      toggle('Icon bounds', icons, (v) => icons = v),
                      toggle('Hit areas', hits, (v) => hits = v),
                      toggle('Content', content, (v) => content = v),
                      toggle('RTL', rtl, (v) => rtl = v),
                      toggle('Dark', dark, (v) => dark = v),
                      toggle('200% text', largeText, (v) => largeText = v),
                    ],
                  ),
                  const TRSeparator(),
                  Directionality(
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                    child: TRUiDensityScope(
                      controlSize: size,
                      child: Builder(
                        builder: (context) {
                          final theme = context.tinyrackTheme;
                          Widget sample(
                            Widget child, {
                            bool action = false,
                            bool whole = false,
                          }) => CustomPaint(
                            foregroundPainter: _Rails(
                              size,
                              rtl,
                              guides,
                              icons,
                              hits,
                              content,
                              action,
                              whole,
                              theme,
                            ),
                            child: child,
                          );
                          return Column(
                            spacing: TRSpacing.small,
                            children: [
                              sample(
                                const TRSelect<String>(
                                  width: double.infinity,
                                  leadingIcon: LucideIcons.monitor,
                                  defaultValue: 'dev',
                                  items: [
                                    TRSelectItem(
                                      value: 'dev',
                                      label: 'Dev box',
                                    ),
                                    TRSelectItem(
                                      value: 'local',
                                      label: 'Local',
                                    ),
                                  ],
                                ),
                                whole: true,
                              ),
                              ValueListenableBuilder(
                                valueListenable: search,
                                builder: (context, value, _) => sample(
                                  TRTextField(
                                    controller: search,
                                    leadingIcon: LucideIcons.search,
                                    placeholder: 'Search',
                                    trailingAction: value.text.isEmpty
                                        ? null
                                        : TRFieldAction(
                                            icon: LucideIcons.x,
                                            label: 'Clear',
                                            onPressed: search.clear,
                                          ),
                                  ),
                                  action: value.text.isNotEmpty,
                                ),
                              ),
                              sample(
                                TRTextField(
                                  leadingIcon: LucideIcons.lock,
                                  placeholder: 'Password',
                                  obscureText: obscure,
                                  trailingAction: TRFieldAction(
                                    icon: obscure
                                        ? LucideIcons.eye
                                        : LucideIcons.eyeOff,
                                    label: 'Toggle password',
                                    onPressed: () =>
                                        setState(() => obscure = !obscure),
                                  ),
                                ),
                                action: true,
                              ),
                              sample(
                                TRTextField(
                                  initialValue: 'Project notes',
                                  trailingAction: TRFieldAction(
                                    icon: LucideIcons.save,
                                    label: saving
                                        ? 'Saving notes'
                                        : 'Save notes',
                                    loading: saving,
                                    onPressed: () =>
                                        setState(() => saving = true),
                                  ),
                                ),
                                action: true,
                              ),
                              const TRTextarea(
                                initialValue: 'Project notes',
                                minLines: 3,
                              ),
                              Wrap(
                                spacing: TRSpacing.small,
                                runSpacing: TRSpacing.small,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  TRButton(
                                    leading: const Icon(LucideIcons.save),
                                    loading: saving,
                                    onPressed: () =>
                                        setState(() => saving = true),
                                    child: const Text('Save'),
                                  ),
                                  toggle('Loading', saving, (v) => saving = v),
                                ],
                              ),
                              sample(
                                TRNavigationRow(
                                  alignToControl: true,
                                  leading: const Icon(LucideIcons.folder),
                                  label: const Text('Projects'),
                                  onPressed: () {},
                                ),
                                whole: true,
                              ),
                              toggle(
                                'Field loading',
                                loading,
                                (v) => loading = v,
                              ),
                              if (loading)
                                const TRFieldSkeleton(label: 'Name')
                              else
                                const TRTextField(label: 'Name'),
                              TRSettingsForm(
                                children: [
                                  if (loading)
                                    const TRSelect<String>.loading(
                                      label: 'Channel',
                                      loadingLabel: 'Loading',
                                      helperText: 'Release track',
                                    )
                                  else
                                    TRSelect<String>.controlled(
                                      label: 'Channel',
                                      helperText: 'Release track',
                                      value: 'stable',
                                      items: const [
                                        TRSelectItem(
                                          value: 'stable',
                                          label: 'Stable',
                                        ),
                                      ],
                                      onValueChange: (_) {},
                                    ),
                                  if (loading)
                                    const TRFieldSkeleton(
                                      inlineValue: true,
                                      label: 'Name',
                                    )
                                  else
                                    const TRTextField(
                                      label: 'Name',
                                      inlineValue: true,
                                      placeholder: 'Name',
                                    ),
                                  if (loading)
                                    const TRFieldSkeleton.input(
                                      label: 'Key',
                                      helperText:
                                          'Leave blank to keep the saved key.',
                                    )
                                  else
                                    const TRTextField(
                                      label: 'Key',
                                      obscureText: true,
                                      helperText:
                                          'Leave blank to keep the saved key.',
                                    ),
                                  if (loading)
                                    const TRFieldSkeleton(
                                      label: 'Notes',
                                      lines: 3,
                                    )
                                  else
                                    const TRTextarea(
                                      label: 'Notes',
                                      minLines: 3,
                                    ),
                                  if (loading)
                                    const TRFieldSkeleton.input(
                                      label: "Details",
                                      lines: 2,
                                      helperText: "Optional",
                                    )
                                  else
                                    const TRTextField(
                                      label: "Details",
                                      minLines: 2,
                                      maxLines: null,
                                      helperText: "Optional",
                                    ),
                                ],
                              ),
                              TRPaneHeader.standard(
                                leading: TRPaneLeading.icon(
                                  label: 'Back',
                                  icon: LucideIcons.arrowLeft,
                                  onPressed: () {},
                                ),
                                title: const TRPaneTitle.text(
                                  'Edit provider connection',
                                ),
                                paneActions: [
                                  TRPaneAction(
                                    label: 'Save',
                                    icon: LucideIcons.save,
                                    iconOnly: true,
                                    intent: TRIntent.primary,
                                    onPressed: () {},
                                  ),
                                ],
                              ),
                              TRTextRows(
                                settings: true,
                                label: 'Arguments',
                                value: arguments,
                                onChanged: (v) => setState(() => arguments = v),
                                addLabel: 'Add argument',
                                removeLabel: (i) => 'Remove argument ${i + 1}',
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Rails extends CustomPainter {
  _Rails(
    this.size,
    this.rtl,
    this.guides,
    this.icons,
    this.hits,
    this.content,
    this.action,
    this.whole,
    this.theme,
  );
  final TRUiSize size;
  final bool rtl, guides, icons, hits, content, action, whole;
  final TinyrackThemeData theme;
  @override
  void paint(Canvas canvas, Size bounds) {
    final h = TRControlMetrics.heightOf(size),
        g = TRControlMetrics.iconSizeOf(size);
    final y = bounds.height / 2;
    final start = h / 2,
        end = bounds.width - start,
        label = start + g / 2 + TRControlMetrics.labelGapOf(size);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = TRControlMetrics.borderWidth;
    canvas.save();
    if (rtl) {
      canvas.translate(bounds.width, 0);
      canvas.scale(-1, 1);
    }
    if (hits && (action || whole)) {
      canvas.drawRect(
        whole
            ? Offset.zero & bounds
            : Rect.fromCenter(center: Offset(end, y), width: h, height: h),
        Paint()..color = theme.successBorder.withValues(alpha: 0.25),
      );
    }
    if (content) {
      canvas.drawRect(
        Rect.fromLTRB(label, 0, bounds.width - label, bounds.height),
        paint..color = theme.infoBorder,
      );
    }
    if (icons) {
      for (final x in [start, if (action || whole) end]) {
        canvas.drawRect(
          Rect.fromCenter(center: Offset(x, y), width: g, height: g),
          paint..color = theme.warningBorder,
        );
      }
    }
    if (guides) {
      for (final x in [start, label, end]) {
        canvas.drawLine(
          Offset(x, 0),
          Offset(x, bounds.height),
          paint..color = theme.dangerForeground.withValues(alpha: 0.65),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Rails oldDelegate) => true;
}
