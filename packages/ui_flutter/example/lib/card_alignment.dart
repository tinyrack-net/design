import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

/// Compare real cards with a non-interactive overlay on their content edges.
class CardAlignment extends StatefulWidget {
  const CardAlignment({super.key});
  @override
  State<CardAlignment> createState() => _CardAlignmentState();
}

class _CardAlignmentState extends State<CardAlignment> {
  bool dark = Uri.base.queryParameters['theme'] == 'dark',
      rtl = false,
      comfortable = false,
      guides = true,
      enabled = true;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: dark ? TinyrackTheme.dark() : TinyrackTheme.light(),
    home: TRSurface.page(
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: TRUiDensityScope(
          density: comfortable ? TRUiDensity.comfortable : TRUiDensity.standard,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(TRSpacing.large),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: TRMeasurements.readingWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: TRSpacing.large,
                  children: [
                    const TRText(
                      'Card alignment',
                      variant: TRTextVariant.headingMd,
                    ),
                    TRActionGroup(
                      children: [
                        for (final (name, active, toggle)
                            in <(String, bool, VoidCallback)>[
                              ('Guides', guides, () => guides = !guides),
                              (
                                'Comfortable',
                                comfortable,
                                () => comfortable = !comfortable,
                              ),
                              ('RTL', rtl, () => rtl = !rtl),
                              ('Dark', dark, () => dark = !dark),
                            ])
                          TRButton(
                            appearance: active
                                ? TRAppearance.solid
                                : TRAppearance.outline,
                            onPressed: () => setState(toggle),
                            child: Text(name),
                          ),
                      ],
                    ),
                    Stack(
                      children: [
                        TRFlowColumn.pageGroups(
                          children: [
                            TRCard(
                              padding: TRCardPadding.lg,
                              child: TRSectionHeader(
                                title: 'Services',
                                description: 'Allow new connections',
                                trailing: TRSwitch(
                                  semanticLabel: 'Allow connections',
                                  checked: enabled,
                                  onCheckedChange: (v) =>
                                      setState(() => enabled = v),
                                ),
                              ),
                            ),
                            const TRListCard(
                              header: TRSectionHeader(title: 'Servers'),
                              children: [
                                TRText(
                                  'No servers yet.',
                                  color: TRTextColor.muted,
                                ),
                              ],
                            ),
                            TRListCard(
                              header: const TRSectionHeader(
                                title: 'Skills',
                                description:
                                    'Tools available to this workspace.',
                              ),
                              children: [
                                for (final title in ['Runtime', 'Browser'])
                                  TRNavigationRow(
                                    leading: const Icon(LucideIcons.bookOpen),
                                    label: Text(title),
                                    onPressed: () {},
                                  ),
                              ],
                            ),
                            const TRCard(
                              header: TRSectionHeader(title: 'Profile'),
                              child: TRTextField(placeholder: 'Name'),
                            ),
                            const TRListCard(children: [TRText('No header')]),
                            TRCard.media(
                              child: ColoredBox(
                                color: context.tinyrackTheme.surfaceMuted,
                                child: const SizedBox(
                                  height: TRMeasurements.measureXs,
                                  child: Center(child: Icon(LucideIcons.image)),
                                ),
                              ),
                            ),
                            TRChatRequestCard(
                              icon: LucideIcons.fileText,
                              title: 'Read this file?',
                              body: const TRCodeBlock(code: 'README.md'),
                              secondaryActions: [
                                TRButton(
                                  appearance: TRAppearance.ghost,
                                  onPressed: () {},
                                  child: const Text('Deny'),
                                ),
                              ],
                              actions: [
                                TRButton(
                                  intent: TRIntent.primary,
                                  onPressed: () {},
                                  child: const Text('Allow once'),
                                ),
                                const TRMenu.icon(
                                  label: 'Options',
                                  icon: Icon(LucideIcons.chevronDown),
                                  menuChildren: [Text('Scope')],
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (guides)
                          for (final left in [true, false])
                            Positioned(
                              top: 0,
                              bottom: 0,
                              left: left
                                  ? TRSpacing.large +
                                        TRControlMetrics.borderWidth
                                  : null,
                              right: left
                                  ? null
                                  : TRSpacing.large +
                                        TRControlMetrics.borderWidth,
                              child: IgnorePointer(
                                child: Builder(
                                  builder: (context) => ColoredBox(
                                    color: context.tinyrackTheme.focus,
                                    child: const SizedBox(
                                      width: TRControlMetrics.borderWidth,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
