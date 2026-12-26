import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import test from 'node:test';

// Floating surfaces are one design language with two implementations. A change
// to only one of them has to fail here.
const root = resolve(import.meta.dirname, '..');
const read = (path: string) =>
  readFileSync(join(root, path), 'utf8').replaceAll('\r\n', '\n');
const webOwner = read('packages/ui_web/src/internal/layer-parts.css');
const flutterOwner = read('packages/ui_flutter/lib/src/internal/floating.dart');
const kebab = (name: string) => name.replace(/([a-z])([A-Z])/g, '$1-$2').toLowerCase();

test('both owners read the same floating tokens', () => {
  const roles = [
    'surfaceFloatingMuted',
    'surfaceFloatingHover',
    'surfaceFloatingSelected',
    'surfaceFloatingPressed',
    'surfaceFloating',
    'borderFloating',
    'floatingRadiusAnchored',
    'floatingRadiusModal',
  ];
  for (const role of roles) {
    assert.match(flutterOwner, new RegExp(`\\.${role}\\b`), `Flutter: ${role}`);
    assert.match(webOwner, new RegExp(`--tinyrack-${kebab(role)}\\)`), `Web: ${role}`);
  }
  const webInsets = ['popover/popover', 'dialog/dialog', 'drawer/drawer']
    .map((name) => read(`packages/ui_web/src/components/${name}.css`))
    .join('\n');
  for (const role of ['floatingInsetAnchored', 'floatingInsetModal']) {
    assert.match(flutterOwner, new RegExp(`\\.${role}\\b`), `Flutter: ${role}`);
    assert.match(webInsets, new RegExp(`--tinyrack-${kebab(role)}\\)`), `Web: ${role}`);
  }
});

test('floating tokens belong to both platforms', () => {
  for (const platform of ['web', 'flutter']) {
    assert.doesNotMatch(
      read(`design-tokens/platform/${platform}.tokens.json`),
      /floating/i,
      `${platform} must not own a floating token`,
    );
  }
});

test('only the shared owner frames a Web popup', () => {
  const popup =
    /\.tr-(?:layer|dialog-box|alert-dialog-popup|drawer-popup|context-menu-popup|preview-card-popup|navigation-menu-popup|menu-content)$/;
  const components = join(root, 'packages/ui_web/src/components');
  let checked = 0;
  for (const component of readdirSync(components, { withFileTypes: true })) {
    if (!component.isDirectory()) continue;
    const directory = join(components, component.name);
    for (const file of readdirSync(directory).filter((name) => name.endsWith('.css'))) {
      const source = readFileSync(join(directory, file), 'utf8').replace(
        /\/\*[\s\S]*?\*\//g,
        '',
      );
      for (const [, selectors, body] of source.matchAll(/([^{};]+)\{([^{}]*)\}/g)) {
        if (!selectors?.split(',').some((selector) => popup.test(selector.trim()))) {
          continue;
        }
        checked += 1;
        assert.doesNotMatch(
          body ?? '',
          /(?:^|[\s;])(?:border|border-radius|box-shadow|border-color)\s*:/,
          `${file}: ${selectors.trim()} must inherit its frame`,
        );
      }
    }
  }
  assert.ok(checked >= 7, `expected every popup, checked ${checked}`);
});

function dartEnum(source: string, name: string) {
  const body = source.match(
    new RegExp(`enum ${name} \\{([\\s\\S]*?)(?:;|\\n\\})`),
  )?.[1];
  assert.ok(body, `missing ${name}`);
  return [
    ...body.replace(/\/\/[^\n]*/g, '').matchAll(/^\s*(\w+)\s*(?:\([^)]*\))?\s*,?$/gm),
  ]
    .map((match) => match[1])
    .sort();
}

function union(source: string, name: string) {
  const body = source.match(new RegExp(`type ${name} =([^;]+);`))?.[1];
  assert.ok(body, `missing ${name}`);
  return [...body.matchAll(/'(\w+)'/g)].map((match) => match[1]).sort();
}

test('named sizes match on both platforms', () => {
  assert.deepEqual(
    union(
      read('packages/ui_web/src/components/dialog/dialog-popup.tsx'),
      'TRDialogSize',
    ),
    dartEnum(
      read('packages/ui_flutter/lib/src/components/dialog/dialog.dart'),
      'TRDialogSize',
    ),
  );
  assert.deepEqual(
    union(
      read('packages/ui_web/src/components/popover/popover-popup.tsx'),
      'TRPanelWidth',
    ),
    dartEnum(
      read('packages/ui_flutter/lib/src/components/popover/popover.dart'),
      'TRPanelWidth',
    ),
  );
});
