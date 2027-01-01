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

  test('settings and navigation slots own alignment in both modes', () async {
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
const gap=ui.TRSpacing.small;
const inset=EdgeInsetsDirectional.only(start:gap);
const text=Text('Name');
const icon=Icon(null);
final row=ui.TRNavigationRow(label:text);
Widget shifted() => Transform.translate(offset:Offset(gap,0),child:row);
final extras=[if(true) Spacer(), SizedBox(height:gap,child:null)];
final form=ui.TRSettingsForm(children:[shifted(),...extras,
  Padding(padding:inset,child:ui.TRTextField(label:'Name')),
  SizedBox(height:gap,child:Semantics(child:row)),
]);
final group=ui.TRSettingsGroup(children:[row]);
final moved=Transform.translate(offset:Offset(0,gap),child:group);
final fixed=SizedBox(height:gap,child:form);
final bad=ui.TRNavigationRow(
  label:Padding(padding:inset,child:text),
  description:Transform.translate(offset:Offset(gap,0),child:text),
  leading:Semantics(child:Padding(padding:inset,child:icon)),
  trailing:SizedBox(height:gap,child:icon),
);
final good=ui.TRNavigationRow(label:Padding(padding:EdgeInsets.only(top:gap),child:text),
  leading:Padding(padding:EdgeInsets.zero,child:icon),
  trailing:Padding(padding:inset,child:text));
final valid=ui.TRSettingsForm(children:[good,SizedBox.shrink(),SizedBox(width:gap),
  SizedBox(height:gap,child:text),Row(children:[icon,Spacer(),text])]);
final outside=Padding(padding:inset,child:group);
final action=ui.TRSettingsAction(label:'Reset',onPressed:null);
final edit=ui.TRSettingsAction.icon(label:'Edit',icon:icon,onPressed:null);
final direct=ui.TRNavigationRow.staticContent(label:text,trailing:action);
final padded=ui.TRNavigationRow.staticContent(label:text,trailing:Padding(padding:inset,child:edit));
final nested=ui.TRNavigationRow.staticContent(label:text,trailing:Padding(padding:inset,child:Semantics(child:action)));
final forced=SizedBox(height:gap,child:action);
final offset=Transform.translate(offset:Offset(gap,0),child:edit);
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(
        result.violations
            .where((v) => v.ruleId.startsWith('layout/'))
            .map((v) => v.ruleId),
        unorderedEquals([
          ...List.filled(4, 'layout/control-transform'),
          ...List.filled(4, 'layout/control-height'),
          ...List.filled(2, 'layout/row-action-padding'),
          ...List.filled(3, 'layout/row-padding'),
          ...List.filled(2, 'layout/double-spacing'),
        ]),
        reason: 'strict=$strict: ${result.violations}',
      );
    }
  });

  test('window controls own their height and require action labels', () async {
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light=ui.TinyrackTheme.light();
final dark=ui.TinyrackTheme.dark();
final close=ui.TRWindowControl(label:'Close', action:ui.TRWindowControlAction.close,onPressed:(){});
final bad=SizedBox(height:ui.TRSpacing.large,child:close);
final unnamed=ui.TRWindowControl(label:' ',action:ui.TRWindowControlAction.minimize,onPressed:(){});
final good=Row(children:[close]);
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(result.violations.map((v) => v.ruleId), [
        'layout/control-height',
        if (strict) 'a11y/action-label',
      ]);
    }
  });

  test('strict settings titles own heading roles and insets', () async {
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light=ui.TinyrackTheme.light();
final dark=ui.TinyrackTheme.dark();
final form=ui.TRSettingsForm(children:[]);
final group=ui.TRSettingsGroup(children:[]);
final heading=ui.TRSectionHeader(title:'Access');
final inset=EdgeInsets.all(ui.TRSpacing.medium);
final role=ui.TRTextVariant.headingSm;
final manual=Padding(padding:inset,child:ui.TRText('Access',variant:role));
final old=ui.TRFlowColumn.group(children:[heading,if (enabled) form]);
final padded=Column(children:[manual,Padding(padding:inset,child:group)]);
final row=ListView(children:[Row(children:[Expanded(child:heading)]),group]);
final card=ui.TRCard(header:heading,child:form);
final duplicate=ui.TRSettingsSection(title:'A',child:Padding(padding:inset,child:form));
final wrong=ui.TRSettingsSection(title:'A',child:group,trailing:heading);
final empty=ui.TRSettingsSection(title:' ',child:form);
final enabled=true;
class TRSectionHeader extends SizedBox {}
final valid=ui.TRSettingsSection(title:'A',description:'Details',trailing:Text('Edit'),child:group);
final explanation=Column(children:[Text('Read this'),form,Padding(padding:inset,child:ui.TRText('Info',variant:ui.TRTextVariant.bodySm)),group]);
final other=Column(children:[heading,Text('Article'),form,TRSectionHeader(),group]);
final alternate=Column(children:[if(enabled) heading else form]);
final ordinary=ui.TRCard(header:heading,child:Text('Story'));
final lazy=ui.TRSettingsSection.heading(title:'Lazy');
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(
        result.violations.map((v) => (v.ruleId, v.line)),
        unorderedEquals([
          if (strict)
            for (final line in [11, 12, 13, 14, 15, 16, 17])
              ('layout/settings-section', line),
        ]),
        reason: 'strict=$strict: ${result.violations}',
      );
    }
  });

  test('settings commands and inline editors keep dedicated roles', () async {
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light=ui.TinyrackTheme.light();
final dark=ui.TinyrackTheme.dark();
final command=ui.TRButton(onPressed:(){},child:Text('Reload'));
final list=ui.TRTextRows(settings:true,value:[],onChanged:(_){},addLabel:'Add',removeLabel:(i)=>'Remove');
final outside=Column(children:[list]);
final invalid=ui.TRSettingsForm(children:[list,command,ui.TRTextField(label:'Notes',inlineValue:true,maxLines:3)]);
final valid=ui.TRSettingsForm(children:[ui.TRNavigationRow(disclosure:false,label:Text('Reload'),onPressed:(){}),ui.TRTextField(label:'Name',inlineValue:true)]);
final footer=ui.TRActionGroup(children:[command]);
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(
        result.violations.map((v) => v.ruleId),
        unorderedEquals([
          'layout/settings-list',
          'layout/settings-command',
          'layout/inline-editor',
        ]),
      );
    }
  });
  test('compound settings fields cannot hide their row type', () async {
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light=ui.TinyrackTheme.light();
final dark=ui.TinyrackTheme.dark();
class Connection extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ui.TRFlowColumn.fields(children:[
    ui.TRSelect<int>.controlled(label:'Protocol',items:[],value:1),
    ui.TRTextField(label:'Key'),
  ]);
}
final choice=ui.TRSelect<int>.controlled(label:'Mode',items:[],value:1);
final bad=ui.TRSettingsForm(children:[Connection()]);
final lazy=ui.TRListCard(children:[Builder(builder:(_)=>choice)]);
final future=ui.TRDividedRows(children:[FutureBuilder<int>(future:null,builder:(_,s){return ui.TRTextField(label:'URL');})]);
final template=ui.TRTemplateField(controller:TextEditingController(),label:'Value',tokens:{},onChanged:(_){});
final direct=ui.TRSettingsForm(children:[template]);
final hidden=ui.TRSettingsForm(children:[Builder(builder:(_)=>template)]);
final badColumn=ui.TRSettingsForm(children:[Column(children:[choice])]);
final good=Builder(builder:(_)=>ui.TRSettingsForm(children:[choice,ui.TRTextField(label:'Key')]));
final standalone=Connection();
final action=ui.TRSettingsForm(children:[ui.TRNavigationRow(label:Text('Other'),trailing:choice)]);
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(
        result.violations.map((v) => v.ruleId),
        List.filled(5, 'layout/embedded-field'),
      );
    }
  });
  test('settings selects stay direct rows in both modes', () async {
    const rule = 'layout/settings-select';
    File('${root.path}/lib/other.dart').writeAsStringSync('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
class Section extends StatelessWidget {
  const Section.list({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(children:children);
}
final unrelated=Section.list(children:[IgnorePointer(child:ui.TRSelect<int>(items:[]))]);
''');
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light=ui.TinyrackTheme.light();
final dark=ui.TinyrackTheme.dark();
class Section extends StatelessWidget {
  const Section.list({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => ui.TRSettingsForm(children:children);
}
class LoadingRegion extends StatelessWidget {
  const LoadingRegion({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => IgnorePointer(child:child);
}
final select=ui.TRSelect<int>(label:'Choice',items:[]);
final outside=LoadingRegion(child:select);
final rows=[if (true) IgnorePointer(child:select)];
final form=ui.TRSettingsForm(children:[
  select,
  ...rows,
  Semantics(child:LoadingRegion(child:select)),
  ui.TRNavigationRow(label:Text('More'),trailing:outside),
  Column(children:[outside]),
  ui.TRSelect<int>.loading(label:'Choice',helperText:'Info',loadingLabel:'Loading'),
]);
class Page {
  Widget build() => Section.list(children:[choice(null),direct()]);
  Widget choice(int? value) {
    final select=ui.TRSelect<int>(label:'Choice',items:[]);
    return value == null ? LoadingRegion(child:select) : select;
  }
  Widget direct() {
    final unrelated=LoadingRegion(child:select);
    return select;
  }
}
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(result.violations.map((v) => v.ruleId), [rule, rule, rule]);
      expect(result.violations.map((v) => v.line), [19, 23, 32]);
    }
    expect(tinyrackRules, contains(rule));
  });

  test('skip traversal only for an interactive context target', () async {
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light=ui.TinyrackTheme.light();
final dark=ui.TinyrackTheme.dark();
final text=Text('File');
final a=ui.TRContextMenu(menuChildren:[],child:text);
final b=ui.TRContextMenu(menuChildren:[],skipTraversal:true,child:ui.TRNavigationRow(label:text,onPressed:(){}));
final c=ui.TRContextMenu(menuChildren:[],skipTraversal:true,child:text);
final d=ui.TRContextMenu.items(items:[],skipTraversal:true,child:ui.TRText('File'));
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(
        result.violations.map((v) => v.ruleId),
        List.filled(2, 'a11y/menu-traversal'),
      );
    }
  });

  test('loading and real fields own their heights', () async {
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light=ui.TinyrackTheme.light();
final dark=ui.TinyrackTheme.dark();
final ok=ui.TRFlowColumn.pageGroups(children:[ui.TRFieldSkeleton(lines:3),ui.TRTextarea(minLines:3)]);
final bad=SizedBox(height:ui.TRMeasurements.measureSm,child:ui.TRFieldSkeleton());
final fixed=Container(height:ui.TRMeasurements.measureSm,child:ui.TRTextarea());
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(
        result.violations.map((v) => v.ruleId),
        List.filled(2, 'layout/control-height'),
      );
    }
  });
  test('rounded surfaces own their clipping and background', () async {
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light=ui.TinyrackTheme.light();final dark=ui.TinyrackTheme.dark();
final a=ui.TRCard.media(child:ClipRRect(child:Text('test')));
final b=ui.TRCard.media(child:Text('test'));
final c=ui.TRSurface(child:ui.TRFieldset(children:[]));
final d=ui.TRFieldset.filled(children:[]);
final e=ui.TRSurface.page(child:ui.TRFieldset(children:[]));
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(
        result.violations.map((v) => v.ruleId),
        unorderedEquals(['layout/card-inset', 'layout/fieldset-fill']),
      );
    }
  });
  test('flow and action layouts own only their direct gaps', () async {
    const rule = 'layout/double-spacing';
    expect(tinyrackRules, contains(rule));
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light = ui.TinyrackTheme.light();
final dark = ui.TinyrackTheme.dark();
const gap = ui.TRLayoutGap.section;
const text = Text('A');
final row = ui.TRNavigationRow(label:text);
final flow = ui.TRFlowColumn.sections(children:[row,row]);
final nested = Row(children:[text,Spacer(),SizedBox(width:gap),text]);
final content = SizedBox(height:ui.TRLayoutGap.field,child:text);
final actions = ui.TRActionGroup(children:[content,nested,SizedBox.shrink()]);
final good = ui.TRFlowColumn.related(children:[actions,content,TRActionGroup(children:[SizedBox(width:gap)])]);
class TRActionGroup extends Wrap { TRActionGroup({required super.children}); }
final space = SizedBox(height:gap);
final extra = [if (true) SizedBox(width:ui.TRLayoutGap.action,child:null)];
final badFlow = ui.TRFlowColumn.group(children:[text,space,Spacer(),text]);
final badActions = ui.TRActionGroup(children:[text,...extra,Spacer(),text]);
final cross = ui.TRFlowColumn.fields(children:[SizedBox(width:gap),text]);
final other = ui.TRActionGroup(children:[text,SizedBox(height:gap)]);
final help = ui.TRDisclosureButton(label:text,content:text);
final detached = ui.TRFlowColumn.fields(children:[ui.TRTextField(label:'A'),help]);
final divided = ui.TRFlowColumn.sections(children:[row,ui.TRSeparator(),row]);
final toolbar = ui.TRViewerToolbar(leading:[actions]);
final card = ui.TRCard(header:flow,child:text);
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(
        result.violations.map((v) => v.ruleId),
        unorderedEquals([
          ...List.filled(6, rule),
          'layout/field-help',
          'layout/manual-divider',
          'layout/viewer-toolbar',
          if (strict) 'layout/card-header',
        ]),
        reason: 'strict=$strict: ${result.violations}',
      );
    }
  });

  test(
    'navigation row padding targets only horizontal ghost actions',
    () async {
      const rule = 'layout/row-action-padding';
      expect(tinyrackRules, contains(rule));
      source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
const gap = ui.TRSpacing.small;
final ghost = ui.TRIconButton(icon:Icon(null),label:'Edit',onPressed:null,appearance:ui.TRAppearance.ghost);
final solid = ui.TRIconButton(icon:Icon(null),label:'Edit',onPressed:null);
final menu = ui.TRMenu.icon(icon:Icon(null),label:'More',menuChildren:[Padding(padding:EdgeInsets.all(gap),child:ghost)]);
final leading = ui.TRNavigationRow(label:Text('A'),leading:Padding(padding:EdgeInsets.only(left:gap),child:ghost));
final items = [if(true) Padding(padding:EdgeInsetsDirectional.only(end:gap),child:menu)];
final trailing = ui.TRNavigationRow(label:Text('B'),trailing:Row(children:[solid,...items]));
final rail = ui.TRNavigationRow(label:Text('C'),trailing:Padding(padding:EdgeInsets.symmetric(horizontal:gap),child:Row(children:[ghost, menu])));
final container = ui.TRNavigationRow(label:Text('D'),leading:Container(padding:EdgeInsets.fromLTRB(0,0,4,0),child:menu));
final normal = ui.TRNavigationRow(label:Text('E'),trailing:Row(spacing:gap,children:[ghost,menu,Padding(padding:EdgeInsets.all(gap),child:solid)]));
final vertical = ui.TRNavigationRow(label:Text('F'),leading:Padding(padding:EdgeInsets.symmetric(vertical:gap),child:ghost),trailing:Padding(padding:EdgeInsetsDirectional.fromSTEB(0,4,0,4),child:menu));
final zero = ui.TRNavigationRow(label:Text('G'),leading:Padding(padding:EdgeInsets.zero,child:ghost),trailing:Padding(padding:EdgeInsets.only(right:0),child:menu));
final outside = Padding(padding:EdgeInsets.all(gap),child:ghost);
final content = ui.TRNavigationRow(label:outside,trailing:Padding(padding:EdgeInsets.all(gap),child:Text('OK')));
final shorthand = ui.TRNavigationRow(label:Text("H"),trailing:Padding(padding:EdgeInsets.all(gap),child:ui.TRIconButton(icon:Icon(null),label:"More",onPressed:null,appearance:.ghost)));
final badSkeleton=ui.TRNavigationRow(label:Text('Loading'),trailing:Padding(padding:EdgeInsets.all(gap),child:ui.TRSkeleton.iconAction()));
final goodSkeleton=ui.TRNavigationRow(label:Text('Loading'),trailing:ui.TRSkeleton.iconAction());
Widget dynamicInset(double dx) => ui.TRNavigationRow(label:Text("I"),leading:Padding(padding:EdgeInsets.only(left:dx),child:ghost));
final plain = ui.TRButton(appearance:ui.TRAppearance.ghost,onPressed:null,child:Text('Reset'));
final dialog = ui.TRDialog(actions:Wrap(children:[Padding(padding:EdgeInsets.all(gap),child:plain)]));
final pane = ui.TRSettingsForm(children:[Align(child:Padding(padding:EdgeInsets.all(gap),child:plain))]);
final ok = ui.TRDialog(actions:Wrap(spacing:gap, children:[plain, solid]));
final code = ui.TRCodeBlock(code:'sample',footer:Padding(padding:EdgeInsets.only(left:gap),child:plain));
final split = ui.TRMenu.split(trigger:Text('Run'),primaryAction:(){},label:'Options',menuChildren:[plain]);
final badSplit = ui.TRDialog(actions:Wrap(children:[Padding(padding:EdgeInsets.all(gap),child:split)]));
final goodSplit = ui.TRDialog(actions:Wrap(children:[split]));
final badChat = ui.TRChatInset.actions(child:Padding(padding:EdgeInsets.all(gap),child:ghost));
final goodChat = ui.TRChatInset.actions(user:true,child:Row(spacing:gap,children:[ghost,menu]));
''');
      for (final strict in [false, true]) {
        final result = await checkTinyrackProject(
          TinyrackCheckOptions(root: root.path, strict: strict),
        );
        expect(
          result.violations.where((v) => v.ruleId == rule).map((v) => v.line),
          unorderedEquals([7, 8, 10, 11, 17, 18, 22, 23, 25, 27, 29]),
        );
      }
    },
  );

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

  test('header commands use the responsive rail in both modes', () async {
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light=ui.TinyrackTheme.light();
final dark=ui.TinyrackTheme.dark();
final action=ui.TRButton(onPressed:(){},child:Text('Save'));
final bad=ui.TRPaneTrailing.custom([action]);
final wrapped=ui.TRPaneTrailing.custom([Wrap(children:[action])]);
final good=ui.TRPaneHeader.standard(title:ui.TRPaneTitle.text('Page'),paneActions:[ui.TRPaneAction(label:'Save',onPressed:(){})]);
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(result.violations.map((v) => v.ruleId), [
        'layout/header-actions',
        'layout/header-actions',
      ]);
    }
  });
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

  test(
    'disclosure contracts resolve slots and aliases in both modes with a warm cache',
    () async {
      final aliases = File('${root.path}/lib/z_aliases.dart');
      const imports = '''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
import 'package:lucide_flutter/lucide_flutter.dart' as l;
''';
      const declarations = '''
const text = Text('Details');
final action = ui.TRButton(onPressed: () {}, child:text);
const panel = ui.TRCollapsible(trigger:text,content:text);
const row = ui.TRDisclosureRow(label:text,content:text);
final open = DateTime.now().isUtc;
const down = l.LucideIcons.chevronDown;
''';
      source('''
$imports
import 'z_aliases.dart' as a;
final light = ui.TinyrackTheme.light();
final dark = ui.TinyrackTheme.dark();
Widget skeleton() => const ui.TRDisclosureRow.placeholder(label:a.text);
final mixed = ui.TRSettingsForm(children:[if(a.open) ...a.items, skeleton()]);
final list = ui.TRListCard(children:[a.row]);
final nav = ui.TRNavigationGroup(children:[a.row]);
final body = Column(children:[a.panel, a.standalone, Icon(a.icon), Icon(a.down),
  Icon(a.open ? l.LucideIcons.folderOpen : l.LucideIcons.folder),
  ui.TRDisclosureIndicator(open:a.open),
  ui.TRDisclosureButton(label:a.text, content:a.action),
  ui.TRAccordion(items:[ui.TRAccordionItem(value:'one',trigger:a.text,content:a.text)]),
]);
final divided = ui.TRDividedRows(children:[for(final _ in [true])
  ui.TRDisclosureRow(label:a.text, summary:Row(children:[a.subtitle]),content:a.details)]);
''');
      const expected = {
        'layout/disclosure-panel',
        'layout/disclosure-row',
        'layout/disclosure-content',
        'a11y/disclosure-action',
        'interaction/manual-disclosure',
      };
      expect(tinyrackRules.keys, containsAll(expected));
      for (final valid in [false, true]) {
        aliases.writeAsStringSync(
          imports +
              declarations +
              (valid
                  ? '''
const items = [row];
const standalone = panel;
const subtitle = text;
const details = ui.TRDividedRows(children:[row]);
final icon = open ? down : l.LucideIcons.plus;
'''
                  : '''
const items = [panel];
const standalone = row;
final subtitle = action;
const details = ui.TRListCard(children:[row]);
final icon = open ? down : l.LucideIcons.chevronRight;
'''),
        );
        for (final strict in [false, true]) {
          final result = await checkTinyrackProject(
            TinyrackCheckOptions(root: root.path, strict: strict),
          );
          expect(
            result.violations.map((v) => v.ruleId),
            unorderedEquals(valid ? <String>[] : expected),
            reason: 'strict=$strict valid=$valid: ${result.violations}',
          );
          expect(
            result.violations.every((v) => v.path == 'lib/main.dart'),
            isTrue,
          );
        }
      }
    },
  );

  test(
    'disclosure slots reject wrappers and reset ownership inside content',
    () async {
      source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
import 'package:lucide_flutter/lucide_flutter.dart';
final light = ui.TinyrackTheme.light();
final dark = ui.TinyrackTheme.dark();
const text = Text('Details');
const row = ui.TRDisclosureRow(label:text,content:text);
class Page extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ui.TRDisclosureRow(label:text,content:text);
}
final list = ui.TRListCard(children:[
  Padding(padding: EdgeInsets.all(ui.TRSpacing.small),child:row),
  ui.TRDisclosureRow(label:text,content:row),
  ui.TRDisclosureRow(label:text,content:ui.TRNavigationGroup(children:[row])),
  Center(child:ui.TRCollapsible(trigger:text,content:text)),
]);
final bad = ui.TRDisclosureRegion(open:true,child:ui.TRSettingsForm(children:[row]));
final action = ui.TRButton(onPressed:(){},child:text);
final panel = ui.TRCollapsible(trigger:action,content:action);
void setState(void Function() apply) => apply();
bool opened = false;
final raw = ui.TRButton(leading:Icon(LucideIcons.chevronRight),onPressed:()=>setState(()=>opened = !opened),child:text);
final more = ui.TRNavigationRow(label:text,leading:Icon(LucideIcons.chevronDown));
final normal = ui.TRNavigationRow(label:text,leading:Icon(LucideIcons.listPlus));
final inline=ui.TRDisclosureButton(label:text,content:text);
final help = ui.TRTextField(label:'Code',help:inline);
final detached=Column(children:[ui.TRTextField(label:'Code'),inline]);
final wrong=Padding(padding:EdgeInsets.all(ui.TRSpacing.medium),child:inline);
final aligned=Padding(padding:EdgeInsets.all(ui.TRSpacing.medium),child:Column(children:[text,inline]));
final next = ui.TRIconButton(label:'Next',onPressed:(){},icon:Icon(LucideIcons.chevronDown));
final indicator = Icon(DateTime.now().isUtc ? LucideIcons.chevronDown : LucideIcons.chevronUp);
class TRDisclosureRow extends SizedBox {}
final unrelated = Center(child:TRDisclosureRow());
''');
      for (final strict in [false, true]) {
        final result = await checkTinyrackProject(
          TinyrackCheckOptions(root: root.path, strict: strict),
        );
        expect(
          result.violations.map((v) => v.ruleId),
          unorderedEquals([
            'layout/disclosure-row',
            'layout/disclosure-row',
            'layout/disclosure-row',
            'layout/disclosure-panel',
            'layout/disclosure-content',
            'a11y/disclosure-action',
            'interaction/manual-disclosure',
            'interaction/manual-disclosure',
            'interaction/reserved-chevron',
            'layout/content-start',
            'layout/field-help',
          ]),
          reason: result.violations.toString(),
        );
      }
    },
  );

  test('a persistent analysis cache reflects edits between runs', () async {
    final cache = Directory.systemTemp.createTempSync('tr-check-cache-');
    // The analyzer does not wait for its cache writes on Windows, where a file
    // being written cannot be deleted. Retry until the last write has landed.
    addTearDown(() async {
      final waited = Stopwatch()..start();
      while (true) {
        try {
          cache.deleteSync(recursive: true);
          return;
        } on FileSystemException {
          if (!Platform.isWindows || waited.elapsed.inSeconds >= 20) rethrow;
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      }
    });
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

  test('floating surfaces cannot be drawn by a consumer', () async {
    source('''
import 'package:flutter/widgets.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart' as ui;
final light = ui.TinyrackTheme.light();
final dark = ui.TinyrackTheme.dark();
final entry = OverlayEntry(builder:(_) => SizedBox());
const shadow = BoxDecoration(boxShadow:[ui.TRShadows.raised]);
const own = BoxShadow();
void open(BuildContext c) => showGeneralDialog(context:c,pageBuilder:(_,_,_) => SizedBox());
abstract class Mine extends PopupRoute<void> {}
final lifted = ui.TRSurface.lifted(child:SizedBox());
void good(BuildContext c) => ui.showTRDialog(context:c,builder:(_) => ui.TRDialog(title:Text('Name')));
''');
    for (final strict in [false, true]) {
      final result = await checkTinyrackProject(
        TinyrackCheckOptions(root: root.path, strict: strict),
      );
      expect(
        result.violations
            .where((v) => v.ruleId == 'overlay/manual-surface')
            .map((v) => v.line),
        unorderedEquals([5, 6, 7, 8, 9]),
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
