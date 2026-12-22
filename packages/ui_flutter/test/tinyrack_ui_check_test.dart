@Timeout(Duration(minutes: 2))
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/tinyrack_ui_check.dart';

void main() {
  late Directory root;

  setUp(() {
    final fixtures = Directory(
      '${Directory.current.path}/.dart_tool/tinyrack-flutter-check-tests',
    )..createSync(recursive: true);
    root = fixtures.createTempSync('case-');
    Directory('${root.path}/lib').createSync();
  });

  tearDown(() => root.deleteSync(recursive: true));

  test(
    'strict follows aliases and rejects ignored styles but not data',
    () async {
      File('${root.path}/lib/z_tokens.dart').writeAsStringSync(
        "import 'package:tinyrack_ui/tinyrack_ui.dart'; const page=TRMeasurements.pageWidth; const fake=33.0;",
      );
      File('${root.path}/lib/main.dart').writeAsStringSync('''
import 'package:flutter/widgets.dart' as f;
import 'z_tokens.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light = ui.TinyrackTheme.light();
final dark = ui.TinyrackTheme.dark();
class Local { static const gap = 13.0; static const height=ui.TRSpacing.large; }
final good=f.SizedBox(width:page,height:Local.height);
final forged=f.SizedBox(width:fake);
bool fits(f.BoxConstraints box){final text=f.TextPainter(maxLines:1);return text.width<=box.maxWidth;}
final data = List.generate(17, (i) => i);
final ok = f.Row(spacing:ui.TRSpacing.medium, children:[f.Column(spacing:ui.TRChatTypography.blockSpacing,children:[])]);
final icon = f.Icon(null, size:Local.gap);
// tinyrack-check-ignore-next-line tokens/no-literal -- manual gap
final row = f.Column(spacing:13, children:[]);
final button = ui.TRIconButton(icon: f.Icon(null),label:' ',onPressed:(){});
final offset = f.Transform.translate(offset:f.Offset.zero,child:button);
final header = f.Padding(padding:f.EdgeInsets.zero,child:f.Text('hi'));
final card = ui.TRListCard(header:header,children:[]);
final invalidGroup = ui.TRListCard(children:[card,validGroup]);
final nested = ui.TRSettingsForm(children:[validGroup]);
final form = ui.TRSettingsForm(children:[ui.TRTextField(label:'Name')]);
final validGroup = ui.TRSettingsGroup(children:[ui.TRNavigationRow.toggle(label:f.Text('Sync'),checked:true,onChanged:null)]);
final bad = f.GestureDetector(onTap:(){},child:f.Icon(null));
final badPress = ui.TRPressTarget(onTap:(){},child:f.Text('Save'));
final artwork = ui.TRPressTarget(onTap:(){},child:f.CustomPaint());
bool compact(f.BoxConstraints c) => c.maxWidth < 600;
''');
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: true),
      );
      expect(
        result.violations.map((v) => v.ruleId),
        unorderedEquals([
          'tokens/no-literal',
          'tokens/no-literal',
          'tokens/no-literal',
          'architecture/suppression',
          'a11y/action-label',
          'layout/control-transform',
          'layout/card-inset',
          'layout/nested-card',
          'layout/nested-card',
          'layout/nested-card',
          'interaction/raw-action',
          'interaction/raw-action',
          'tokens/breakpoint',
        ]),
      );
    },
  );

  void source(String value) =>
      File('${root.path}/lib/main.dart').writeAsStringSync(value);

  test(
    'layout contracts follow resolved symbols, collections and local aliases',
    () async {
      source('''
      import 'package:flutter/widgets.dart';
      import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
      final light = ui.TinyrackTheme.light();
      final dark = ui.TinyrackTheme.dark();
      final row = ui.TRNavigationRow(label: Text('item'));
      final rows = [row, row];
      final card = ui.TRCard(child: Column(children:[row, const ui.TRSeparator(), row]));
      final bare = Column(children:[for (final x in rows) ui.TRNavigationRow(label: Text('item'))]);
      final spread = Column(children:[...rows]);
      final padded = ui.TRListCard(children:[Padding(padding:EdgeInsets.all(ui.TRSpacing.small),child:row)]);
      final fixed = SizedBox(height:ui.TRSpacing.large,child:ui.TRButton(onPressed:(){},child:Text('Save')));
      final doubleGap = ui.TRDividedRows(children:[row, const ui.TRSeparator(),row]);
      final legacy = ui.TRCard(child:ui.TRNavigationGroup(divided:true,children:rows));
      final nested = ui.TRCard(child:ui.TRDividedRows(children:rows));
      final valid = ui.TRListCard(children:rows);
      final toggles = ui.TRListCard(children:[ui.TRNavigationRow.toggle(label:Text('Sync'), checked:true, onChanged:null)]);
      final doubleCard = ui.TRListCard(children:[if(true) valid]);
      final embeddedCard = ui.TRDividedRows(children:[ui.TRCard(child:Text('Bad'))]);
      final sections = ListView(children:[row, Text('Footer'), ui.TRSeparator(), Text('Next')]);
      final mixed = Column(children:[if(true) row else ui.TRSeparator()]);
      final spaced = Column(spacing:ui.TRSpacing.small,children:[row,row]);
      final exclusive = Column(children:[if (true) row else row]);
      final unrelated = Column(children:[Text('heading'),const ui.TRSeparator(),Text('body')]);
      final external = Padding(padding:EdgeInsets.all(ui.TRSpacing.medium),child:row);
      class TRNavigationRow extends SizedBox {}
      final local = Column(children:[TRNavigationRow(),TRNavigationRow()]);
      const glyph=IconData(0);
      final icon=Icon(glyph,size:ui.TRSpacing.medium);
      final sized=ui.TRSelect<int>(items:[],leading:icon);
      final inset=ui.TRTextField(prefix:Padding(padding:EdgeInsets.all(ui.TRSpacing.small),child:Icon(glyph)));
      final shifted=ui.TRSelect<int>(items:[],leading:Transform.translate(offset:Offset.zero,child:Icon(glyph)));
      final nestedButton=ui.TRTextField(suffix:true?ui.TRIconButton(icon:Icon(glyph),label:'Clear',onPressed:(){}):null);
      final validField=ui.TRTextField(leadingIcon:glyph,trailingAction:ui.TRFieldAction(icon:glyph,label:'Clear',onPressed:(){}));
      final unit=ui.TRTextField(prefix:Icon(glyph),suffix:Padding(padding:EdgeInsets.zero,child:Text('ms')));
      final outside=Padding(padding:EdgeInsets.zero,child:icon);
    ''');
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path),
      );
      expect(
        result.violations
            .where((v) => v.ruleId.startsWith('layout/'))
            .map((v) => v.ruleId),
        unorderedEquals([
          'layout/manual-divider',
          'layout/ungrouped-rows',
          'layout/ungrouped-rows',
          'layout/nested-card',
          'layout/nested-card',
          'layout/row-padding',
          'layout/control-height',
          'layout/field-slot',
          'layout/field-slot',
          'layout/field-slot',
          'layout/field-slot',
          'layout/double-spacing',
          'layout/double-spacing',
          'layout/manual-divider',
        ]),
      );
    },
  );

  test(
    'pane header compatibility and slot geometry use resolved symbols',
    () async {
      expect(tinyrackRules, contains('layout/header-contract'));
      source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light = ui.TinyrackTheme.light();
final dark = ui.TinyrackTheme.dark();
class TRPaneHeader { TRPaneHeader({required Widget title}); }
class TRPaneLeading { TRPaneLeading.custom(Widget child); }
class Local extends SizedBox { const Local({required ui.TRUiSize uiSize}); }
final inset = Padding(padding:EdgeInsets.zero, child:Text('Inbox'));
final outside = TRPaneHeader(title:inset);
final unrelated = TRPaneLeading.custom(inset);
final normal = ui.TRIconButton(icon:Icon(null),label:'Back',onPressed:(){},uiSize:null);
final valid = ui.TRPaneHeader(title:Text('Inbox'),leading:normal,actions:[Local(uiSize:ui.TRUiSize.md)]);
final button = ui.TRIconButton(icon:Icon(null),label:'Save',onPressed:(){},uiSize:ui.TRUiSize.md);
final rail = [if(true) button, Transform.scale(scale:1,child:Text('Save'))];
final actions = [...rail, for(final x in rail) ui.TRUiDensityScope(child:x)];
final leading = SizedBox.square(dimension:ui.TRSpacing.medium,child:Icon(null));
final bad = ui.TRPaneHeader(title:true ? inset : Text('OK'),leading:leading,actions:actions);
final standard = ui.TRPaneHeader.standard(title:ui.TRPaneTitle.text('Inbox'),leading:ui.TRPaneLeading.custom(normal));
final invalid = ui.TRPaneTitle.custom(SizedBox(height:20));
final invalidAccessory = ui.TRPaneTitle.accessory(label:Text('Inbox'),trailing:Padding(padding:EdgeInsets.zero));
final invalidLeading = ui.TRPaneLeading.custom(Icon(null,size:12));
final invalidTrailing = ui.TRPaneTrailing.custom([SizedBox(width:2)]);
final invalidIconRail = ui.TRPaneTrailing.icons(normal,normal,SizedBox(width:2));
final iconRail = ui.TRPaneTrailing.icons(normal,normal,normal);
''');
      for (final strict in [false, true]) {
        final result = await checkTinyrackProject(
          TinyrackCheckOptions(root: root.path, strict: strict),
        );
        expect(
          result.violations
              .where((v) => v.ruleId == 'layout/header-contract')
              .map((v) => v.line),
          unorderedEquals([
            8,
            13,
            14,
            15,
            16,
            19,
            20,
            21,
            22,
            23,
            if (strict) ...[12, 17],
          ]),
        );
      }
    },
  );

  test('a persistent analysis cache reflects edits between runs', () async {
    final cache = Directory.systemTemp.createTempSync('tr-check-cache-');
    addTearDown(() => cache.deleteSync(recursive: true));
    Future<List<String>> rules() async => [
      for (final v in (await checkTinyrackProject(
        TinyrackCheckOptions(cachePath: cache.path, root: root.path),
      )).violations)
        v.ruleId,
    ];
    const themes = '''
      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''';
    source('''
      import 'package:tinyrack_ui/tinyrack_ui.dart';
      const gap = TRSpacing.medium;
      $themes
    ''');
    expect(await rules(), isEmpty);
    expect(cache.listSync(recursive: true), isNotEmpty);
    source('''
      import 'package:flutter/widgets.dart';
      import 'package:tinyrack_ui/tinyrack_ui.dart';
      final inset = EdgeInsets.only(left: 20);
      $themes
    ''');
    expect(await rules(), contains('tokens/no-literal'));
  });

  test('the checker version stays aligned with the package manifest', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: ${TinyrackCheckResult.packageVersion}'));
  });

  test('accepts public tokens, components, aliases, and both themes', () async {
    source('''
      import 'package:tinyrack_ui/tinyrack_ui.dart';
      const gap = TRSpacing.medium;
      final padding = EdgeInsets.all(gap);
      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
      final button = TRButton(label: 'Save', onPressed: () {});
    ''');
    expect(
      (await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path),
      )).violations,
      isEmpty,
    );
  });

  test(
    'rejects named design literals, Material controls, and private imports',
    () async {
      source('''
      import 'package:flutter/material.dart';
      import 'package:tinyrack_ui/src/theme.dart';
      final inset = EdgeInsets.only(left: 20, bottom: 4);
      final button = ElevatedButton(onPressed: () {}, child: const Text('Save'));
      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''');
      final rules = (await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path),
      )).violations.map((violation) => violation.ruleId);
      expect(rules.where((rule) => rule == 'tokens/no-literal'), hasLength(2));
      expect(rules, contains('components/no-material-equivalent'));
      expect(rules, contains('imports/no-private-tinyrack'));
    },
  );

  test('resolves prefixed, named, overlay, feedback, and icon APIs', () async {
    source('''
      import 'package:flutter/material.dart' as material;
      import 'package:flutter/cupertino.dart' as cupertino;
      import 'package:tinyrack_ui/tinyrack_ui.dart';

      void build(material.BuildContext context) {
        material.FilledButton.tonal(onPressed: () {}, child: const material.Text('Save'));
        cupertino.CupertinoButton(onPressed: () {}, child: const material.Text('Save'));
        material.showDialog<void>(context: context, builder: (_) => const material.Dialog());
        material.ScaffoldMessenger.of(context).showSnackBar(const material.SnackBar(content: material.Text('Saved')));
        const material.Icon(material.Icons.add);
        const cupertino.Icon(cupertino.CupertinoIcons.add);
        final color = material.Colors.red;
        final weight = material.FontWeight.w500;
        final text = material.Theme.of(context).textTheme;
        assert(color != null && weight != null && text != null);
      }

      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''');
    final rules = (await checkTinyrackProject(
      TinyrackCheckOptions(root: root.path),
    )).violations.map((violation) => violation.ruleId).toList();

    expect(
      rules.where((rule) => rule == 'components/no-material-equivalent'),
      hasLength(5),
    );
    expect(rules.where((rule) => rule == 'tokens/no-literal'), hasLength(5));
  });

  test(
    'enforces the same policy for standalone Material and Cupertino packages',
    () async {
      source('''
      import 'package:material_ui/material_ui.dart' as material;
      import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
      import 'package:tinyrack_ui/tinyrack_ui.dart';

      void build(material.BuildContext context) {
        material.FilledButton.tonal(onPressed: () {}, child: const material.Text('Save'));
        cupertino.CupertinoButton(onPressed: () {}, child: const material.Text('Save'));
        material.showDialog<void>(context: context, builder: (_) => const material.Dialog());
        material.ScaffoldMessenger.of(context).showSnackBar(const material.SnackBar(content: material.Text('Saved')));
        const material.Icon(material.Icons.add);
        const cupertino.Icon(cupertino.CupertinoIcons.add);
        final color = material.Colors.red;
        final weight = material.FontWeight.w500;
        final text = material.Theme.of(context).textTheme;
        assert(color != null && weight != null && text != null);
      }

      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''');
      final rules = (await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path),
      )).violations.map((violation) => violation.ruleId).toList();

      expect(
        rules.where((rule) => rule == 'components/no-material-equivalent'),
        hasLength(5),
      );
      expect(rules.where((rule) => rule == 'tokens/no-literal'), hasLength(5));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('does not reject unrelated local symbols with Flutter names', () async {
    source('''
      import 'package:tinyrack_ui/tinyrack_ui.dart';

      class Card { const Card(); }
      class Icons { static const add = 'add'; }
      void showDialog() {}

      final card = const Card();
      final icon = Icons.add;
      final overlay = showDialog();
      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''');

    expect(
      (await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path),
      )).violations,
      isEmpty,
    );
  });

  test('follows local constants that would otherwise hide a literal', () async {
    source('''
      import 'package:flutter/material.dart';
      import 'package:tinyrack_ui/tinyrack_ui.dart';
      const gap = 20.0;
      final inset = EdgeInsets.all(gap);
      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''');
    final result = await checkTinyrackProject(
      TinyrackCheckOptions(root: root.path),
    );
    expect(
      result.violations.map((violation) => violation.ruleId),
      contains('tokens/no-literal'),
    );
  });

  test('does not trust locally spoofed token class names', () async {
    source('''
      import 'package:flutter/material.dart';
      import 'package:tinyrack_ui/tinyrack_ui.dart' as tr;
      abstract final class TRSpacing { static const medium = 20.0; }
      const gap = TRSpacing.medium;
      final inset = EdgeInsets.all(gap);
      final light = tr.TinyrackTheme.light();
      final dark = tr.TinyrackTheme.dark();
    ''');
    final result = await checkTinyrackProject(
      TinyrackCheckOptions(root: root.path),
    );
    expect(
      result.violations.map((violation) => violation.ruleId),
      contains('tokens/no-literal'),
    );
  });

  test('rejects every literal mixed into a public token expression', () async {
    source('''
      import 'package:flutter/material.dart';
      import 'package:tinyrack_ui/tinyrack_ui.dart';
      const gap = TRSpacing.medium;
      final inset = EdgeInsets.all(gap + 123);
      final opacity = Opacity(opacity: TROpacity.disabled * 0.5, child: const SizedBox());
      final width = SizedBox(width: TRMeasurements.measureSm * 2);
      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''');
    final rules = (await checkTinyrackProject(
      TinyrackCheckOptions(root: root.path),
    )).violations.map((violation) => violation.ruleId);

    expect(rules.where((rule) => rule == 'tokens/no-literal'), hasLength(3));
  });

  test('accepts token-only composition and runtime-derived geometry', () async {
    source('''
      import 'package:flutter/material.dart';
      import 'package:tinyrack_ui/tinyrack_ui.dart';

      Widget build(BoxConstraints constraints, int depth) => SizedBox(
        width: TRSpacing.medium + TRSpacing.small,
        height: constraints.maxHeight,
        child: SizedBox(width: TRSpacing.medium * depth),
      );

      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''');

    expect(
      (await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path),
      )).violations,
      isEmpty,
    );
  });

  test('allows product policy APIs owned by the consumer', () async {
    source('''
      import 'package:flutter/material.dart';
      import 'package:lucide_flutter/lucide_flutter.dart';
      import 'package:tinyrack_ui/tinyrack_ui.dart';

      final icon = LucideIcons.plus;
      final drawer = TRDrawer(content: const SizedBox());
      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''');

    expect(
      (await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path),
      )).violations,
      isEmpty,
    );
  });

  test('supports reasoned suppressions and stable JSON output', () async {
    source('''
      import 'package:tinyrack_ui/tinyrack_ui.dart';
      // tinyrack-check-ignore-next-line tokens/no-literal -- data-owned canvas coordinate
      final inset = EdgeInsets.only(left: 20);
      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''');
    final result = await checkTinyrackProject(
      TinyrackCheckOptions(root: root.path),
    );
    expect(result.violations, isEmpty);
    expect(
      jsonDecode(formatTinyrackCheckResult(result, TinyrackCheckFormat.json)),
      containsPair('platform', 'flutter'),
    );
    expect(
      formatTinyrackCheckResult(result),
      'Tinyrack UI check passed (1 files).',
    );
    expect(
      formatTinyrackCheckResult(result, TinyrackCheckFormat.github),
      'Tinyrack UI check passed (1 files).',
    );
  });

  test('viewer frames keep one fixed bottom rail', () async {
    expect(tinyrackRules, contains('layout/viewer-toolbar'));
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light = ui.TinyrackTheme.light();
final dark = ui.TinyrackTheme.dark();
final find = ui.TRIconButton(icon:Icon(null),label:'Find',onPressed:(){});
final good = ui.TRViewerFrame(body:SizedBox(),toolbar:ui.TRViewerToolbar(leading:[find,ui.TRViewerReadout('1',reserve:'10')],middle:SizedBox(),trailing:[find]));
final rail = ui.TRToolbar(wrap:true,children:[find]);
final custom = ui.TRViewerFrame(body:SizedBox(),toolbar:rail);
final extra = [Padding(padding:EdgeInsets.zero,child:find)];
final bad = ui.TRViewerToolbar(leading:[if (true) Wrap(children:[find]), ...extra], trailing:[SizedBox(height:4)]);
final nested = ui.TRViewerToolbar(leading:[ui.TRToolbar(children:[find])]);
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(
        result.violations
            .where((v) => v.ruleId == 'layout/viewer-toolbar')
            .map((v) => v.line),
        unorderedEquals([7, 9, 10, 10, 11]),
        reason: 'strict: $strict',
      );
    }
  });

  test('does not accept local methods that spoof theme setup', () async {
    source('''
      class TinyrackTheme {
        static void light() {}
        static void dark() {}
      }
      void main() {
        TinyrackTheme.light();
        TinyrackTheme.dark();
      }
    ''');
    final rules = (await checkTinyrackProject(
      TinyrackCheckOptions(root: root.path),
    )).violations.map((violation) => violation.ruleId);

    expect(
      rules.where((rule) => rule == 'setup/require-tinyrack-theme'),
      hasLength(2),
    );
  });

  test('resolves a custom config relative to the project root', () async {
    source('''
      import 'package:tinyrack_ui/tinyrack_ui.dart';
      final inset = EdgeInsets.all(20);
      final light = TinyrackTheme.light();
      final dark = TinyrackTheme.dark();
    ''');
    File('${root.path}/custom.json').writeAsStringSync(
      jsonEncode(<String, Object>{
        'exclude': <String>['lib/**'],
      }),
    );
    final result = await checkTinyrackProject(
      TinyrackCheckOptions(configPath: 'custom.json', root: root.path),
    );
    expect(result.checkedFiles, 0);
    expect(result.violations, isEmpty);
  });

  test('reports syntax errors as checker errors', () async {
    source('final broken = ;');
    await expectLater(
      checkTinyrackProject(TinyrackCheckOptions(root: root.path)),
      throwsA(isA<FormatException>()),
    );
  });
}
