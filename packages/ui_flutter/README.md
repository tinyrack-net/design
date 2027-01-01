# Tinyrack UI for Flutter

Tinyrack UI provides Material 3 themes, shared design tokens, and accessible
Flutter widgets for Android, iOS, Linux, macOS, web, and Windows.

Component-owned glyphs use Lucide. Application-supplied icons should use the
same `lucide_flutter` package so stroke weight and geometry stay consistent.

Applications that use the Material app and widget APIs shown below must add the
standalone package directly:

```sh
flutter pub add material_ui
```

```dart
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

MaterialApp(
  theme: TinyrackTheme.light(),
  darkTheme: TinyrackTheme.dark(),
  home: Scaffold(
    body: Center(
      child: TRButton(
        intent: TRIntent.primary,
        onPressed: deploy,
        child: const Text('Deploy'),
      ),
    ),
  ),
);
```

Products can choose a more readable interface scale for narrow or touch-first
surfaces. Decide the responsive condition in the product, then wrap the
affected subtree:

```dart
TRUiDensityScope(
  density: narrow
      ? TRUiDensity.comfortable
      : TRUiDensity.standard,
  child: const App(),
)
```

Controls take `TRUiSize.md` (32), `lg` (40) or `xl` (48). Inherit the
nearest scope rather than picking individual heights. Use
`TRUiDensityScope.secondaryActionSize(context)` for ancillary commands,
`size.compactStep` for nested toolbars (floored at `md`). A presentation-only
`TRVisualSize.sm` remains available to `TRBadge`, `TRSpinner`, `TRAvatar`,
`TRProgress`, `TRRadialMeter` and `TRQrCode`. Convert a control size with
`size.visual`, not by ordinal. A small indicator never defines its tap target.

Comfortable density uses 48-pixel `xl` controls, advances typography by one
semantic step, and enlarges default card padding and status indicators.

To change only the control size, pass `controlSize`. Every control that omits
`uiSize` takes it, so a row of a field, a select and buttons keeps one height:

```dart
TRUiDensityScope(controlSize: TRUiSize.lg, child: const App())
```
Explicit `uiSize` and card padding always win, so compact title-bar actions can
remain `TRUiSize.md` inside a comfortable subtree.

Flutter-rendered popup rows follow the same scope independently from their
anchor's explicit size: standard density defaults to `TRUiSize.md` and
comfortable density to `TRUiSize.xl`. An inherited `controlSize` overrides
these defaults. Set `popupSize: TRUiSize.md` alongside `controlSize: TRUiSize.lg`
for compact desktop commands and choices without changing form targets. The
nearest scope owns both decisions; use `xl` for touch. Simple command menus
fit their content from 128px. Select panels own a single search row, separator
and inset; a selected option announces selection and is marked by its fill.
Supply `trailing` for an additional indicator. Settings rows use 48/56px minima for one
or two lines and grow to fit scaled text and validation. Row heights are minimums, not clipping bounds. This applies to menus and submenus,
menubars, Flutter context menus, selects, autocompletes, comboboxes, and inline
suggestions, including root-overlay layers. `TRMenu.uiSize` still sizes only the
trigger. Wrap a specific popup anchor in a nested standard scope when its rows
must remain compact.

Autocomplete and inline suggestions own their row insets and text alignment.
Descriptions move below the label on compact or content-sized layers and at
enlarged text scales when horizontal space is insufficient. Keep hints short.
For inline suggestions, keep focus in the editor, forward unmodified navigation
keys outside IME composition, and supply a localized semantic label. The host
owns matching, insertion and execution; the popup announces selection.

`TRSelect` leaves the responsive presentation decision to the product. Pass a
typed layer or sheet presentation, and resolve that value from the same
application-owned width policy used by the surrounding layout:

```dart
final widthClass = TRAdaptiveWidthClass.fromWidth(
  MediaQuery.sizeOf(context).width,
);
final presentation = widthClass == TRAdaptiveWidthClass.compact
    ? const TRSelectPresentation.sheet(maxExtent: 0.7)
    : const TRSelectPresentation.layer(
        width: TRLayerWidth.atLeastAnchor(
          max: TRMeasurements.overlayWidthSm,
        ),
      );

TRSelect<String>(
  items: channels,
  presentation: presentation,
);
```

A Select can also stand in for a value inside a row that already supplies its
own inline inset, such as a settings list or a toolbar. Pair
`TRFieldAppearance.ghost` with `TRFieldPadding.none` and leave `width` unset:
the trigger then shrinks to the value it shows and draws that value and its
chevron against its own edges, so it lines up with a switch or a badge in a
neighbouring row instead of stopping an inset short of them. It keeps the
height its size scale defines, so the hit target is unchanged.

```dart
TRSelect<ThemeMode>.controlled(
  items: modes,
  value: mode,
  appearance: TRFieldAppearance.ghost,
  padding: TRFieldPadding.none,
  onValueChange: onModeChanged,
);
```

The presentation is captured when the Select opens, so resizing cannot replace
an active layer with a sheet. Searchable anchored layers capture their full,
unfiltered intrinsic size, while sheets capture their full-list height and keep
tracking the viewport width. Those values stay stable until close; an explicit
fixed width or height remains authoritative. The search field and separator stay
outside the single scrollable options viewport; wheel, trackpad, and drag input
over the search field does not move the list or the sheet. Sheet option padding,
typography, and icons still follow the resolved density, and touch targets
remain at least 48 logical pixels tall.

In a bounded row, use `TRMenu.trailingAction` for an independent command.
The menu owns the gap and anchors to the whole row. With `matchAnchor` both
popup edges follow the row even when the action or viewport changes size.
Only the trigger opens the menu; the action has its own label, focus and
callback. Let both controls inherit the same size. `round` affects only the
trigger surface and focus ring, not the popup.

```dart
TRMenu(
  round: true,
  trigger: const Text('Queue'),
  trailingAction: TRIconButton(
    label: 'Pause', icon: const Icon(Icons.pause), onPressed: pause,
  ),
  layerSize: const TRLayerSize(width: TRLayerWidth.matchAnchor()),
  menuChildren: [TRMenuItem(onPressed: edit, child: const Text('Edit next'))],
)
```

Use `TRLayerSize` for caller-sized anchored layers. Width can follow content,
use a fixed value, match the anchor, or stay at least as wide as the anchor.
Height can follow content or use a fixed value. Content policies accept minimum
and maximum bounds. The policy describes the complete layer, including its
border and padding, and the safe viewport remains the final hard cap for every
mode:

```dart
const contentSized = TRLayerSize(
  width: TRLayerWidth.content(
    min: TRMeasurements.measureMd,
    max: TRMeasurements.overlayWidthSm,
  ),
  height: TRLayerHeight.content(max: TRMeasurements.measureXl),
);
const fixed = TRLayerSize(
  width: TRLayerWidth.fixed(TRMeasurements.measureLg),
  height: TRLayerHeight.fixed(TRMeasurements.measureSm),
);
const anchorMatched = TRLayerSize(
  width: TRLayerWidth.matchAnchor(
    min: TRMeasurements.measureMd,
    max: TRMeasurements.overlayWidthSm,
  ),
);
const anchorMinimum = TRLayerSize(
  width: TRLayerWidth.atLeastAnchor(
    min: TRMeasurements.measureMd,
    max: TRMeasurements.overlayWidthSm,
  ),
);
```

`atLeastAnchor` lets content grow from the anchor width. If the anchor itself
is wider than `max`, the anchor still wins unless the safe viewport is smaller.

`TRSelectPresentation.layer` takes the two axes as separate `width` and `height`
arguments rather than one `TRLayerSize`, each defaulting on its own. Stating a
fixed popup width therefore keeps the height cap, instead of silently letting
the option list grow to the viewport. Read the pair back as one policy through
`TRSelectLayerPresentation.layerSize`.

The shared policy is available on these anchored surfaces:

| Component | Default layer size |
| --- | --- |
| `TRSelectPresentation.layer` | At least the anchor and `TRMeasurements.measureMd`; content may grow through `TRMeasurements.overlayWidthSm`, while a wider anchor still wins; content height up to `TRMeasurements.measureXl` |
| `TRAutocomplete`, `TRAutocompleteFormField` | Match the anchor; content height up to `TRMeasurements.measureXl` |
| `TRCombobox`, `TRMultiCombobox`, and their FormField variants | Match the anchor; content height up to `TRMeasurements.measureXl` |
| `TRInlineSuggestions` | Match the anchor; content height up to `TRMeasurements.measureXl` |
| `TRMenu`, `TRMenuSubmenu` | Content width from `TRMeasurements.measureMd` through `TRMeasurements.overlayWidthSm + TRSpacing.twoExtraLarge`; content height up to `TRMeasurements.measureXl` |
| `TRNavigationMenu` | Fixed navigation-panel width token; content height |
| `TRPopover`, `TRPreviewCard` | Fixed `TRMeasurements.overlayWidthSm`; content height |

Top and bottom `TRDrawer` surfaces show a drag-to-dismiss handle by default.
Set `showDragHandle: false` when a sheet must not advertise or accept that drag
gesture. Side drawers never show the handle.

`TRDrawerDragBehavior.surface` is the default. A top or bottom drawer without
`snapPoints` keeps its intrinsic height. Upward drags scroll overflow content
without lifting the sheet, while downward drags return the content to its
leading edge before dismissing the sheet. Supplying `snapPoints` opts into
viewport-relative expansion: the sheet expands first, then scrolls its content
at the largest snap point. The reverse drag scrolls back to the leading edge
before collapsing the sheet. These transitions happen within one continuous
gesture from the header or content region.

Use `TRDrawerDragBehavior.handleOnly` when the drawer content owns a dedicated
scroll viewport. Only the visible handle then resizes, snaps, or dismisses the
drawer; gestures that start on the content stay with the content. Pair it with
`scrollContent: false` when the content contains a fixed header and its own
scrolling region. Side drawers have no handle and continue to use their complete
surface.

Use `TRSplitView` when two application-owned surfaces need a controlled,
resizable boundary. The caller owns the ratio and decides when a responsive
layout should render the split:

```dart
TRSplitView(
  axis: Axis.horizontal,
  ratio: ratio,
  separatorLabel: 'Resize editor panes',
  onRatioChanged: (value) => setState(() => ratio = value),
  onRatioChangeEnd: saveRatio,
  first: const EditorPane(),
  second: const PreviewPane(),
)
```

Compose `TRAdaptiveNavigationLayout` and `TRAdaptiveListDetailLayout` around a
routed application surface. Their width classes use the canonical 600, 840,
1200, and 1600 logical-pixel boundaries. Compact windows show only content,
medium and expanded windows keep navigation beside one content surface, and
large windows keep navigation and collection fixed beside detail:

```dart
final contentNavigator = Navigator(
  key: contentNavigatorKey,
  pages: contentPages,
  onDidRemovePage: handleRemovedPage,
);

TRAdaptiveNavigationLayout(
  navigationPane: const WorkspaceNavigation(),
  contentPane: TRAdaptiveListDetailLayout(
    singlePane: contentNavigator,
    collectionPane: const WorkspaceCollection(),
    detailPane: contentNavigator,
  ),
)
```

Both layouts are state-free. Keep destination history in `Navigator` and
`Page`, where system Back, Android predictive Back, interrupted transitions,
and reduced motion use Flutter's Material route lifecycle. Pass the same keyed
content Navigator as `singlePane` and `detailPane` when its state must survive a
breakpoint change. Use `TRPageTransitionsBuilder.none()` on a fixed routed
region that needs Page identity without entry or exit motion.

A nested content `Navigator` does not receive system Back on its own: wrap it
in Flutter's `NavigatorPopHandler` (or let a router such as `go_router` own
the nested navigator) so Android Back and the browser Back button pop the
detail before leaving the enclosing route. In a compact window, push the
detail over a root page that shows the navigation list; the same pages then
show the list beside the detail when the window widens.

Compose navigation content with `TRNavigationPane` and
`TRNavigationSection`; use `TRTreeNav` inside each section so selection,
hover, press, keyboard, and semantics behavior remains shared. Their default
block rhythm follows `TRUiDensityScope`, while an explicit navigation-pane
padding still wins. Use `TRPaneHeader` to keep pane titles, descriptions,
leading navigation, actions, and the body divider aligned. It rests at
`TRMeasurements.headerHeight`, the same height `TRAppShellHeader` uses, so a
header stacked above another and two headers sitting side by side line up
whether or not either carries an action. Both take one `TRSpacing.large` step
under comfortable density, where a control is exactly the standard resting
height and would otherwise fill the bar edge to edge. The height is a floor
rather than a fixed box: a description, a wrapped title, or an enlarged text
scale grows the header instead of being clipped. When a pane body uses a
centred readable-width cap, pass the same `contentMaxWidth` to keep the header
identity and actions on that rail while its divider stays full width.
Pane contents can read the complete viewport decision from
`TRAdaptiveLayoutScope` without classifying the smaller width left after fixed
panes are placed:

```dart
Builder(
  builder: (context) {
    final layout = TRAdaptiveLayoutScope.of(context);
    return Column(
      children: [
        TRPaneHeader(
          contentMaxWidth: 640,
          leading: backButton,
          title: const Text('Projects'),
          description: Text('${projects.length} projects'),
          actions: [createButton],
        ),
        Expanded(
          child: ProjectCollection(
          showSelection: switch (layout.widthClass) {
            TRAdaptiveWidthClass.large ||
            TRAdaptiveWidthClass.extraLarge => true,
            _ => false,
          },
          ),
        ),
      ],
    );
  },
)
```

Use `TRVirtualList` for a large bounded linear collection whose items can be
inserted, removed, reordered, or resized. Stable keys keep one visible item at
the same viewport-relative coordinate. A trailing-follow list stays pinned only
while the reader is already at the trailing edge, so streaming content does not
move a scrolled-up viewport:

```dart
TRVirtualList<Message, String>(
  items: messages,
  itemKey: (message) => message.id,
  estimatedItemExtent: (message, index) => TRMeasurements.measureSm,
  initialPosition: const TRVirtualListInitialPosition.trailing(),
  follow: TRVirtualListFollow.trailing,
  itemBuilder: (context, message, index) => MessageRow(message),
)
```

The list owns its bounded viewport and lazily mounts only the visible and cached
range. Use `TRScrollArea` for ordinary non-virtual content, and use non-virtual
rendering when full-document search, print, selection, or assistive virtual-
cursor access must include every offscreen item.

`TRTabs` composes one full-width tab strip from optional capabilities. Provide
`panelBuilder` when the component should draw the active panel, add `onClose`
to individual tabs when they can close, and pass `TRTabsDragConfiguration` to
move tabs within or between application-owned groups. The drop callback
receives both strip identities and the destination insertion index; tab
ownership and persistence remain application state.

Use `tabWidth: TRTabsWidth.fixed` when each document tab should keep the
`TRMeasurements.measureSm` width and the strip should scroll once the tabs no
longer fit. The default `TRTabsWidth.fill` policy divides the available strip
between its tabs.

Use `TRTabs.pills` for short category filters. Each pill sizes to its label,
keeps the same geometry on selection, and exposes the selected button to
assistive technology. The strip owns spacing, horizontal scrolling and reveal
on focus or selection; its parent supplies the outer page inset. Enter and
Space activate the focused pill. Use regular tabs for draggable documents.

```dart
TRTabs.pills(
  semanticLabel: 'Search filters',
  value: scope,
  onValueChange: (value) => setState(() => scope = value),
  tabs: const [
    TRTabsTab(value: 'all', label: 'All'),
    TRTabsTab(value: 'chat', label: 'Chats'),
    TRTabsTab(value: 'notes', label: 'Notes'),
  ],
)
```

The package bundles Pretendard JP Variable for Latin, Korean, and Japanese
text and IBM Plex Mono for code. The three files total about 14 MB before
platform packaging and require no runtime downloads. See the SIL Open Font
License files in `assets/fonts/`.

Terminal emulation lives in the style-neutral `termworld` package at
`tinyrack-net/flutter-packages/packages/termworld`. Products compose its
`TerminalView` with public Tinyrack tokens and components; `tinyrack_ui` does
not ship a terminal engine or compatibility adapter.

## Enforce the design system in an application

Run the package-owned analyzer check from the application root. New applications
should gate CI with both Flutter analysis and the full strict check:

```sh
flutter analyze
flutter pub run tinyrack_ui:tinyrack_ui_check --strict
```

Strict mode scans the default lib tree (excluding generated/build paths), rejects
custom source filters, compilation errors, empty runs and inline suppressions.
Use --list-rules to discover diagnostic IDs, --category layout to investigate
one group, and --format json or --format github for automation. Category filters
cannot be combined with --strict. Exit codes: 0 clean, 1 violations, 2 invalid
invocation or analysis failure. Strict checks cover statically identifiable
patterns, not runtime layout, dynamic values or every possible wrapper. Use
rendered tests for semantics, interaction, and geometry.

The original compatibility mode remains available:

```sh
dart run tinyrack_ui:tinyrack_ui_check --root .
```

The checker scans `lib/**` by default and rejects private `tinyrack_ui` imports,
Flutter Material or Cupertino APIs with public Tinyrack equivalents, framework
icons and theme values, visual expressions containing arbitrary literals, and
applications that omit either `TinyrackTheme.light()` or
`TinyrackTheme.dark()`. It follows resolved declarations, so import prefixes and
named constructors are covered while unrelated local symbols with the same name
are not.

### List geometry

Use `TRListCard` for a bordered list and `TRSectionHeader` for shared titles.
The title, description and empty state follow the large card content inset.
Interactive rows include the list clearance in their hit targets. Hover, press,
selection and focus meet the separators with square corners. Only the first
and last exposed edges follow the frame; a heading or revealed content owns
its own outside edge. Undivided navigation remains independent.

A `TRCollapsible` with `content: TRDividedRows(children: [TRTextField(label: 'URL'), TRSelect<int>.controlled(label: 'Protocol', items: const [TRSelectItem(value: 1, label: 'Chat')], value: 1)])` keeps the same interaction rails as the header. Put builders outside the list or spread returned fields. A vertical wrapper that hides fields inside one padded slot fails `layout/embedded-field`; independent sections and accessory controls remain independent.

Embedded text fields use the same row minima as choices: 48 logical pixels for a single line, 56 for a label plus value. The list owns the horizontal rail and hit surface. The field stack owns vertical spacing once, including when loading. Real lines, text scaling, errors, help and independent action targets can grow the row; do not use a fixed height. Standalone editors keep their normal control size. See `?component=field-alignment`.

Give `TRSettingsForm`, `TRListCard` and `TRDividedRows` direct fields rather
than wrapping each field in another surface. The row owns feedback around the
label, editor and support text. Clicking the gutter or label focuses the
editor without adding a second semantics action; help and accessories keep
their own targets. Nested fields in cards, request bodies and disclosures use
ghost chrome locally. An independent search box keeps its search border.
Standalone fields keep their own resting appearance. Tab and Shift+Tab show the
editing ring. Clicking or tapping an editor keeps the caret and active fill
without a focus ring; validation errors remain visible. The editing fill is
distinct from the page, the resting card and a hovered neighbor.
Horizontal dividers span the inner frame. Narrow embedded columns and vertical
separators keep their local bounds.
Set `navigation: true` for wrapped navigation rows, including loading rows.
Use the example routes `?component=card-alignment` and `?component=field-alignment`
to inspect the actual widgets with guides.
Pass the rows directly; no padding, spacers or manual separators. Put conditional
rows in the collection rather than returning empty widgets from a row builder.
Use `TRNavigationGroup` for undivided peers and `TRDividedRows` inside an
existing section with independent content. Don't wrap the latter in a bare card.

The default check includes layout rules. To enforce only these rules in an
existing application run `dart run tinyrack_ui:tinyrack_ui_check --layout-only`.
The rules reject adjacent unspaced navigation rows, manual row dividers,
extra padding and spacers inside row groups, and forced control heights.
They use resolved constructors, including prefixes and local final aliases.
Runtime builders and custom row wrappers still require rendered tests.

Configure monorepo source roots with `tinyrack.check.json`:

```json
{
  "include": ["packages/app/lib/**"]
}
```

Structural values that cannot be expressed by a public token require a narrow,
reasoned suppression immediately above the expression:

```dart
// tinyrack-check-ignore-next-line tokens/no-literal -- viewport-owned split ratio
final width = constraints.maxWidth * 0.7;
```

### Revealing details

Use `TRCollapsible` for a standalone bordered panel and `TRAccordion` to
coordinate several panels. For a short text toggle, use `TRDisclosureButton`. Its label and body share the text column. Use `TRTextField.help` for a disclosure about one field. The field places help below validation feedback; the toggle owns the hit area and focus ring. Keep ghost commands symmetrically padded.
In a list, replace `TRCollapsible(embedded: true, trigger: …)` with
`TRDisclosureRow(label: …)`. Keep `content` and `description`, and map
`disabled` to `enabled: !disabled`.

```dart
const TRListCard(
  children: [
    TRDisclosureRow(
      label: Text('Backups'),
      description: Text('Daily'),
      content: Text('Last backup: 09:00'),
    ),
  ],
)
```

Pass the row directly to `TRSettingsGroup`, `TRSettingsForm`, `TRListCard`,
`TRDividedRows` or `TRNavigationGroup`. The parent owns gaps and dividers.
Keep labels and descriptions noninteractive: the row is one focus target
that announces its expanded state. Put controls in `content`. For loading,
use `TRDisclosureRow.placeholder` with the same label, description and leading
widget, and announce loading once on the parent.

Use `defaultOpen` for initial state or update `open` from `onOpenChange`.
For a custom trigger, share one boolean between `Semantics(expanded: …)` on
the trigger, `TRDisclosureIndicator(open: …)` and `TRDisclosureRegion(open: …,
child: …)`. Closing the region immediately excludes focus, pointer input and
semantics during the animation.

## Control geometry during interaction

Open the Flutter example at `?component=field-alignment`. Tab from the title
into the notes: `TRTextarea` paints its outline without shifting the text or
following controls. Change density and toggle Loading: `TRButton` replaces a
leading glyph with a spinner in the same slot; `TRIconButton` does likewise.
Disabled and loading commands leave keyboard traversal until enabled. The
caller supplies the label and callback, not offsets. `TRSwitch` moves from
logical start to end; toggle RTL to check both directions. `TREditor` owns
the gap between actions even when they wrap in narrow dialogs.

Enable **200% text** in the alignment example to compare a single-line
field, a select and a labelled button. These controls own their height: the
standard token is the minimum and the scaled label must clear the focus ring.
Do not pin a text control to an icon's square. The standard square, embedded
editor, multiline and settings-row layouts retain their own contracts. Select
options allow one complete line before truncating long labels horizontally.

## Cross-platform component contract

React and Flutter share semantic tokens and component purposes where both
platforms provide the same concept. They do not promise identical public APIs,
anatomy, interaction details, or rendered pixels. Platform-specific components
and adaptations are explicit repository contracts rather than parity exceptions.

| Before | Now |
| --- | --- |
| `TRAlert.intent`, `TRBadge.intent` | `variant: TRStatusVariant.*` |
| `TRIconButton` without visual or loading options | `appearance`, `loading`, and `loadingLabel` |
| Free-form `TRCard.padding` | `TRCardPadding` plus `TRCardVariant` |
| One-piece card content | `TRCardHeader`, `TRCardTitle`, `TRCardDescription`, `TRCardContent`, and `TRCardFooter` |
| Spinner inherited color only | `variant: TRSpinnerVariant.*` |
| `TRText.role`, `TRTextStyle`, and arbitrary `Color` | `variant: TRTextVariant.*` plus typed `color`, `align`, `weight`, and `truncate` |

Flutter-only editing and Form lifecycle properties remain available on
`TRTextField`, including secure single-line fields and bounded multiline
editors through `obscureText`, `minLines`, and `maxLines`.

`TRTreeNavGroup` and `TRTreeNavLeaf` accept an optional `description` for a
muted secondary line and an optional `key` that identifies the rendered row.
Set `TRTreeNavLeaf.showDisclosureIndicator` when a leaf opens a deeper surface;
existing leaves omit the indicator by default. Use `TRNavigationRow` for a
standalone destination instead of constructing a one-item tree. It adds a
direction-aware disclosure indicator whenever the row is actionable and keeps
trailing controls ahead of that indicator.

Within a `ReorderableListView` with `buildDefaultDragHandles: false`, use
`TRNavigationRow(key: ValueKey(id), reorderHandle: (index: index, label: moveLabel, uiSize: TRUiDensityScope.secondaryActionSize(context)), label: Text(title), onPressed: edit, trailing: moveMenu)`.
The drag slot replaces `leading`, shares the row inset and owns its full-height
hit area in either direction. Supply localized labels and alternative move
commands in the trailing menu for assistive technology and keyboard users.

Navigation rows use `TRSpacing.small` above and below their content at every UI
size. `TRTreeNav.uiSize` and `TRNavigationRow.uiSize` override row scale; when
omitted, both follow `TRUiDensityScope`. Standard density preserves the 40
logical pixel minimum for one-line leaf rows, while two-line rows grow with the
shared vertical padding. Comfortable density provides larger labels,
descriptions, and inherited icons.
`TRWindowFrameTitleBar` takes any widget in its `leading` and `actions` slots,
so window commands are composed from `TRIconButton`.

Use a direct `TRSettingsForm` body for grouped input in `TRChatRequestCard`.
The form shares the card's text rail and square field rows, including full-width
focus feedback and rules. Keep autofill scopes outside the card. Use an outline
alternative with a filled primary for paired decisions; both retain the full hit target.

`TRChatRequestCard` owns the context, title, supporting copy and body gaps.
Pass `TRChatRequestOptions` directly: it aligns the editable answer with
option labels in either direction. Long destinations wrap; never truncate a
host or rely on an icon to identify a service.

Use `TRChatStatusRow.preparing` before a compact tool has details. It shares
its header with `TRChatToolDisclosure`: one leading spinner and a
single-line label. It has no tap action
and retains the complete accessible label. Keep both in the same list slot
with the same neighbors; only explicit expansion adds detail height.

Use `subject` for a safe target. Standard and `nested` rows show it below the action, other compact rows beside it. The button name includes the untruncated subject.

A compact row owns its clearance to messages inside a 44px target, so place it
next to them without a gap. Set `joinAfter` and `joinBefore` where two activity
rows touch: their text then keeps a 32px pitch. Set `nested` on rows inside
another disclosure's `details`. Summarize problems with `issueLabel`. Set
`pinnedInset` on a long group to keep its header below a floating page header.

`TRChatToolDisclosure` accepts an optional `secondaryLabel` for the concrete
activity after its action label. A running disclosure or `TRChatStatusRow`
shimmers its visible text while keeping the localized status in semantics;
reduced-motion environments render the same text without animation.

From the repository root, verify the cross-platform inventory and each
platform's own behavior and rendering baselines with:

```sh
pnpm scripts:check
pnpm --filter @tinyrack/ui test:e2e
pnpm flutter:test
```

The inventory check requires every public component to resolve to a shared
purpose, an explicit adaptation, or a platform-only capability. React browser
tests and Flutter widget and golden tests then enforce the behavior and visual
contract of their own rendering engines.

### Pane headers

Use `TRPaneHeader.standard` for new panes. Supply `TRPaneLeading.icon`,
`TRPaneTitle.text` (or `.menu` for a labelled menu) and `TRPaneAction`s.
The pane owns control size, spacing and overflow. With `TRFloatingPane`, set
`keepTitle: true` for interactive titles. Back, title and commands share a
minimum painted height; descriptions and scaled text may grow without clipping.
Use `.accessory` for a live label and switch. Reserve `.custom` for integrated
shell controls, selectors, branding and stateful feedback. Provide accessible
names and callbacks, not insets, transforms or size overrides. Compatibility
mode accepts the unnamed constructor; strict mode requires `.standard`.

### Horizontal edges of commands

Let the surface own the inset. A ghost action aligns by its resting icon box
or text; an outlined or filled action aligns by its frame. Only the outermost
standard controls in a horizontal Row or Wrap contribute, not their siblings.
Use `Row.spacing` for gaps, not padding around a command. The control keeps
its own semantics, focus, hover background and full hit area. Provide an
accessible label for each icon; headings supply header semantics.

```dart
TRNavigationSection.heading(
  label: const Text('Projects'),
  action: TRIconButton(
    appearance: TRAppearance.ghost,
    uiSize: TRUiSize.md,
    icon: const Icon(Icons.add),
    label: 'Create project',
    onPressed: createProject,
  ),
)
```

Framed surfaces reserve the focus stroke and offset plus a clear gap before
subtracting a ghost action's transparent margin. The title, body and actions
share this rail. Use the `actions` slot of a dialog, drawer or popover, not
an action row buried in the body. Group related settings in `TRSettingsForm`
or `TRSettingsGroup`; use `TRCardFooter` directly or as the last child of a
non-flex card column. An aligned action can be wrapped in `Align`, `Semantics`
or a tooltip without losing optical alignment. Do not inset or translate the
button itself. `layout/row-action-padding` checks manual horizontal padding
around buttons, icon actions, menus and their loading slots.

Touch and focus clearance take precedence over exact equality. Custom widgets, decorated
controls and unknown wrappers align by their own box; no glyph-path or
per-pixel compensation is inferred. A wrapping group shares a single pair
of insets across runs. Standalone controls without a parent gutter are
unchanged. Test new surfaces against their neighbors in both directions.

### Framed action faces

A button in a request footer, card footer, mixed settings form, dialog,
alert, drawer or popover action slot keeps its full activation and semantics
bounds. The background, outline, press feedback and focus ring follow the
smaller centered face (32 on a 40 target, 40 on a 48 target at normal text
scale). Enlarged text takes precedence over the paint inset. Standalone
buttons retain their full surface. Never add padding to the button or shrink
its hit bounds. The request card owns separation from the preview and the
inner border. Keep approvals and their options in `actions`, dismissals in
`secondaryActions`. Inspect `?component=card-alignment` in both densities.

### Loading and wrapped commands

Use `const TRSkeleton.iconAction()` instead of a full painted square in the
trailing slot of a loading `TRNavigationRow`. It reserves the menu target,
paints the icon box and has no action or accessible name. Announce loading
once on the surrounding region. Use the same `uiSize` for both states.

Stateful controls can advertise the same geometry without exposing their
implementation. Keep the accessible name, focus and tap handling on the
actual button. Do not implement this interface on framed controls.

```dart
class CopyAction extends StatelessWidget implements TRGhostIconSlot {
  const CopyAction(this.copy, {super.key});
  final VoidCallback copy;
  @override
  TRUiSize? ghostIconSize(BuildContext context) => null; // inherited
  @override
  Widget build(BuildContext context) => TRIconButton(
    appearance: TRAppearance.ghost,
    uiSize: ghostIconSize(context),
    icon: const Icon(Icons.copy), label: 'Copy', onPressed: copy,
  );
}
```

For a `TRCodeBlock` footer, put `CopyAction(copy)` in an end-aligned `Align`
or at the end of a `Row`. The block owns the gutter and never borrows the
border or the code's scrollable width. For a fixed icon-only pane header,
prefer `TRPaneTrailing.icons(CopyAction(copy))`.

### Composing unframed content

Use `TRFlowColumn.sections` for independent sections, `.fields` for form
controls, `.group` for one heading/body/footer group, and `.related` for a
heading with its supporting content. `TRActionGroup` wraps peer commands in
reading order and owns both axes. See `example/lib/card_alignment.dart`.
These layouts add no outer padding, focus behavior, or semantics; the parent
owns edge clearance and the controls own targets, labels and traversal.
Do not insert spacers between children or substitute flows for divided lists.
Use `TRLayoutGap` by relationship only when a lazy or custom layout cannot
use a flow. In particular keep page insets, field spacing and surface padding
independent even if their defaults match.

### Focus and interaction surfaces

`TRFieldAction.loading` keeps a field-owned action slot in place. Supply a
localized action label for both states. In an adaptive comfortable composer,
the send/stop control borrows the free half-gap on each side for a single
larger Material and semantics target; the frame, painted icon and editor
stay put. During rail transitions and in very tight rows the original target
wins. Set `TRChatComposer.loadingLabel` for progress without a stop action.
For an editing composer, use `TRChatComposer(sendIcon: LucideIcons.save, sendLabel: localizedSave, onSend: saveEdit)`.
The primary button keeps its hit area and uses the label for accessibility and hover help. The callback still receives trimmed text and clears the field; stop and progress retain their own icons.

Leave `TRContextMenu.skipTraversal` false for text and other passive targets.
Set it true for a focusable navigation row: Tab lands on the row; Shift+F10
or the menu key opens its context menu. The accessibility checker flags
skipping an unambiguously passive child. `TRTabs` and `.pills` follow visual
arrow direction, skip disabled entries and activate on Enter or Space.
Toggle selection stays visible on hover and press; mixed checkboxes use a
minus and mixed semantics. See `example/lib/field_alignment.dart` and the
chat and tree navigation recipes in `example/lib/preview_examples.dart`.

### Page groups and loading fields

For a page made of independently titled blocks use `TRFlowColumn.pageGroups`.
It owns only the 24-unit inter-block gap. Keep normal sections and fields at
16 and a heading and its own body in `.group` (12). Never add an extra gap
before or after the stack. See `example/lib/card_alignment.dart`.

`TRFieldSkeleton(label: 'Name')` reserves an ordinary field. With `lines: 3`
it matches `TRTextarea(label: 'Notes', minLines: 3)`. For a growing text
field, use `TRFieldSkeleton.input(lines: 3, helperText: '…')` and match the
label, helper and minimum line count. These are minimum, not content-dependent
heights. No editable, focus node, form entry or separate announcement is
created. Announce loading once at the parent. Do not set an outer height;
the field and settings context own the metrics. See `field_alignment.dart`.

A menu's trigger owns its accessible label, expanded state and tap. Keep any
separate trailing command outside the trigger; it retains independent focus.

### Rounded surfaces and contrast

Use `TRCard.media` for a flush attachment preview. It owns clipping against
both inner border radii, including the fractional vertical correction. The
caller owns the tap target, accessible name and focus state. Never add a
second `ClipRRect`. For a floating group over a transcript, replace a square
`TRSurface` behind a fieldset with `TRFieldset.filled`. It owns the rounded
fill, border and insets; the group still owns scrolling and announcements.
Examples: `card_alignment.dart` and the fieldset preview.

Unselected checkbox and radio indicators use `inputEdge`. Solid fields and
selects keep the quiet `controlBorder` at rest and `borderStrong` on hover;
keyboard focus and errors use their own stronger outlines. `choiceHint`, `actionDangerText` and `actionSuccessText` must
stay readable on hover and pressed fills. Guard the rendered controls in both
schemes, including the quiet resting state. Keep toast reading time independent
from motion: reduced motion removes automatic travel, not direct gestures.

`TRMenu.split` owns both targets, the shared edge and the divider. Pass the main command as `primaryAction`, its text as `trigger`, and name the separate options button with `label`. No extra gutter between halves. Use `TRCodeBlock(inset: true)` for code on a muted card; the block owns the frame and action gutter. Name stacked blocks with `title`: their `trailing` actions then share one header rail. Use `placeholder` for pending or blank content.

For short settings choices use `inlineValue: true` on both `TRSelect.loading` and the live select directly in `TRSettingsForm`. The select owns the full target, direction-aware gap, label and value semantics and wraps rather than clipping. Put comparative help on `TRSelectItem.description` so it appears when the user opens the menu or sheet. Keep required warnings visible.

In settings, `TRSelectPresentation.adaptive(context)` sizes desktop choices to content (192–320 logical pixels, 256–480 when searchable). Inline choices follow the value edge, including RTL. Explicit layer geometry takes precedence. For unfiltered sheets, the title and option text share a rail inside the touch surface. Searchable sheets keep the search surface aligned with the title.

`TRToolbarButton` owns focus, hit bounds and selection semantics. Supply `selected` for a toggle (including `false` when off), omit it for a command and name icon-only actions. `TRToolbarGroup` owns the gap.

For a Flutter template, pass the source controller and safe display names. Keep the field directly in the settings list. The field owns the action target, the accessible label and one scaled feedback line by default. The list owns outer spacing. Tap a reference or press F2 at its edge to edit it; arrow keys cross it in one step. The controller and clipboard contain the full expression. Never pass resolved credentials. `secretTokens` adds a lock, not redaction. Use `tokenPattern` to consume complete expressions and escapes; unmatched keys stay literal. There is no React counterpart to this Flutter editing behavior.

```dart
// In State; dispose the controller with the screen.
final template = TextEditingController(text: 'Hello {{name}}');

Widget greetingField(ValueChanged<String> update) => TRTemplateField(
  controller: template,
  label: 'Greeting',
  tokens: const {'{{name}}': 'Recipient'},
  onChanged: update,
);
```

Use `TRTextField(reserveErrorSpace: true)` for short asynchronous validation errors that would shift a nearby submit button. The field owns the support gap and one scaled line, excluded from semantics while empty. Longer messages still grow. Do not add a spacer or an empty helper.

In `TRSettingsForm`, place `TRDividedRows` directly in `TRDisclosureRow.content`. The list keeps field backgrounds, focus and pointer targets at the row edges; labels use the form inset. A direct `TRDisclosureButton` can reveal another divided list on the same rails. The toggle retains its own focus and expanded semantics. Ordinary detail text remains inset.

Settings value rows use muted labels and primary values, never the reverse. Use `inlineValue: true` on both `TRTextField` and `TRFieldSkeleton` for short named values. The field stacks when the translated label and a scaled editing area do not fit. Typing scrolls in place; URLs, secrets, prose and identifiers stay stacked. Put commands in `TRNavigationRow(disclosure: false)` and form actions outside the list. The row owns the hit target, while the editable carries its label and focus.

`TRTextRows(settings: true)` owns the entire group, including field focus, dividers, and the add command. Supply a localized `cellLabel` for named columns. Removal stays a separate accessible action. Keep this group outside other settings lists. See the field-alignment example.

On compact editor pages a single primary command shares the leading control’s line. Long plain titles ellipsize and keep their full tooltip and accessible name. Prefer short localized commands. Multi-command toolbars use `paneActions` for overflow. Settings text field actions are independent of the editable target and align with the entire row.

A session header fills only a primary solid icon: `TRPaneAction(iconOnly: true, intent: TRIntent.primary)` or a primary `TRIconButton` in `TRPaneTrailing.icons`. Use one per header, such as Save. Pass `onPressed: null` when there is nothing to save (neutral surface, dimmed glyph) and `loading: true` while saving (filled surface, spinner). Its position does not change.

Use `TRPaneHeader.standard` for a session rail. The title has no capsule. The leading control and the trailing group own neutral surfaces with independent hit, keyboard and semantics targets. `TRFloatingPane(keepTitle: true, titleSurface: false)` supplies the non-interactive contrast gradient; use its measured top inset once inside the scroll content. Use `paneActions` for commands (last is primary), `TRPaneTrailing.icons` for stateful icons. The compact editor adopts the same rail; wide dialogs keep their footer. Native pinned title bars must not put a scrolling viewport under system buttons.
