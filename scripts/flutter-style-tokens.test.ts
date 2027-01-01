import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import {
  loadDesignTokens,
  validateTokenClassifications,
} from './design-token-source.ts';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const flutterSource = resolve(root, 'packages/ui_flutter/lib/src');
function dartFiles(directory: string): string[] {
  return readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const path = join(directory, entry.name);
    if (entry.isDirectory()) return dartFiles(path);
    return entry.isFile() && entry.name.endsWith('.dart') ? [path] : [];
  });
}

const styleFiles = [
  ...dartFiles(join(flutterSource, 'components')),
  // Shared chrome resolvers pick real design values too, so they are held to
  // the same no-literals rule as the components that call them.
  ...dartFiles(join(flutterSource, 'internal')),
  join(flutterSource, 'theme.dart'),
];

const forbiddenStyleLiterals = [
  {
    label: 'numeric corner radius',
    pattern: /Radius\.circular\(\s*-?\d/u,
  },
  {
    label: 'literal font weight',
    pattern: /FontWeight\.w\d+/u,
  },
  {
    label: 'literal packaged font family',
    pattern: /fontFamily:\s*'packages\/tinyrack_ui\//u,
  },
  {
    label: 'literal color',
    pattern: /Color\(0x[0-9a-f]+\)/iu,
  },
  {
    label: 'numeric style property',
    pattern:
      /(?:fontSize|height|letterSpacing|strokeWidth|opacity|dimension|horizontal|vertical|top|bottom|left|right|width)\s*:\s*-?\d/u,
  },
] as const;

test('Flutter components consume generated tokens for design values', () => {
  const violations: string[] = [];
  for (const file of styleFiles) {
    const source = readFileSync(file, 'utf8');
    for (const rule of forbiddenStyleLiterals) {
      if (rule.pattern.test(source)) {
        violations.push(`${file}: ${rule.label}`);
      }
    }
  }
  assert.deepEqual(violations, []);
});

test('the canonical token source covers Flutter component metrics', async () => {
  const tokens = (await loadDesignTokens(root, 'flutter')) as {
    controlMetrics: Record<string, { iconSize?: string }>;
    flutterRenderingMetrics?: {
      alert?: { cjkDescriptionLineHeight?: number };
      card?: { blockInsetCorrection?: string };
      textField?: {
        paddingBlockCorrection?: string;
        paddingInlineCorrection?: string;
      };
    };
    spinnerMetrics?: {
      strokeWidth?: string;
      trackOpacity?: string;
    };
  };

  assert.deepEqual(
    Object.fromEntries(
      Object.entries(tokens.controlMetrics).map(([size, metrics]) => [
        size,
        metrics.iconSize,
      ]),
    ),
    { sm: '0.875rem', md: '1rem', lg: '1.25rem', xl: '1.25rem' },
  );
  assert.deepEqual(tokens.spinnerMetrics, {
    sizeSm: '0.75rem',
    sizeMd: '1rem',
    sizeLg: '1.25rem',
    sizeXl: '1.5rem',
    strokeWidth: '0.125rem',
    trackOpacity: '24%',
  });
  assert.deepEqual(tokens.flutterRenderingMetrics, {
    accordionHeader: { marginBlock: '18.72px' },
    fontFamily: {
      body: 'packages/tinyrack_ui/PretendardJPVariable',
      mono: 'packages/tinyrack_ui/IBMPlexMono',
    },
    alert: { cjkDescriptionLineHeight: 1.45 },
    card: { blockInsetCorrection: '0.296875px' },
    code: { inlineLineHeight: 1.25 },
    normalLine: { sm: '18px', md: '20px', lg: '23px' },
    textField: {
      paddingInlineCorrection: '0rem',
      paddingBlockCorrection: '0.1875rem',
    },
    windowFrame: {
      bodyLineHeight: '18.9px',
      browserTitleBarHeight: '41.59375px',
      controlClose: '#ff5f57',
      controlMinimize: '#febc2e',
      controlMaximize: '#28c840',
    },
    layerComponents: {
      anchorGap: '0.5rem',
      menuItemHeight: '1.75rem',
      optionItemHeight: '1.75rem',
      toastWidth: '24rem',
      drawerWidth: '32rem',
      navigationPanelWidth: '32rem',
      toolbarHeight: '2.5rem',
      treeItemHeight: '2rem',
      visuallyHiddenOpacity: 0,
      numberStepWidth: '2.75rem',
      sliderTrackThickness: '0.25rem',
      sliderVerticalWidth: '4.6875rem',
      appShellSmBreakpoint: '48rem',
      appShellLgBreakpoint: '64rem',
      appShellSidebarWidth: '18rem',
      appShellRailWidth: '4rem',
      appShellCollapsedWidth: 0,
      appShellHeaderHeight: '3rem',
    },
  });
});

test('the resolver keeps platform-only token surfaces separate', async () => {
  const web = (await loadDesignTokens(root, 'web')) as {
    breakpoints: Record<string, string>;
    spacing: Record<string, string>;
  };
  const flutter = (await loadDesignTokens(root, 'flutter')) as {
    breakpoints: Record<string, string>;
    spacing: Record<string, string>;
  };

  assert.deepEqual(web.breakpoints, {
    sm: '40rem',
    md: '48rem',
    lg: '64rem',
    xl: '80rem',
  });
  assert.deepEqual(flutter.breakpoints, {
    sm: '40rem',
    adaptiveCompact: '37.5rem',
    adaptiveMedium: '52.5rem',
    adaptiveLarge: '75rem',
    adaptiveExtraLarge: '100rem',
    xl: '80rem',
  });
  assert.equal(web.spacing['4xl'], undefined);
  assert.equal(flutter.spacing['4xl'], '4rem');
});

test('the Dart generator exposes every Flutter style category', () => {
  const generated = readFileSync(
    join(flutterSource, 'generated', 'tokens.g.dart'),
    'utf8',
  );
  for (const symbol of [
    'TRGeneratedBorders',
    'TRGeneratedControlMetrics',
    'TRGeneratedFlutterRendering',
    'TRGeneratedFontFamilies',
    'TRGeneratedFontWeights',
    'TRGeneratedMeasurements',
    'TRGeneratedSpinnerMetrics',
    'TRGeneratedSpinnerOpacity',
    'TRGeneratedTypographyLineHeights',
    'TRGeneratedTypographyTracking',
  ]) {
    assert.match(generated, new RegExp(`class ${symbol}\\b`, 'u'));
  }
});

test('each source token needs an explicit classification and only scales can grow', () => {
  const dimension = { $type: 'dimension', $value: { value: 1, unit: 'rem' } };
  const classified = (classification: string, comfortable?: number) => ({
    ...dimension,
    $extensions: { 'net.tinyrack': { classification, comfortable } },
  });
  assert.throws(
    () => validateTokenClassifications({ newGroup: { inset: dimension } }),
    /newGroup\.inset requires classification/,
  );
  assert.throws(
    () => validateTokenClassifications({ unknown: classified('other') }),
    /requires classification/,
  );
  for (const token of [
    classified('fixed'),
    classified('density'),
    classified('density', 1),
    classified('density', 0.5),
  ]) {
    assert.throws(
      () => validateTokenClassifications({ spacing: { md: token } }),
      /larger comfortable/,
    );
  }
  assert.throws(
    () => validateTokenClassifications({ radii: { full: classified('density', 2) } }),
    /cannot vary/,
  );
  assert.throws(
    () =>
      validateTokenClassifications({ breakpoints: { sm: classified('layout', 2) } }),
    /cannot vary/,
  );
});

test('both density scales preserve Standard and expose matching Web and Dart keys', async () => {
  const web = await loadDesignTokens(root, 'web');
  const flutter = await loadDesignTokens(root, 'flutter');
  const dart = readFileSync(join(flutterSource, 'generated', 'tokens.g.dart'), 'utf8');
  const css = readFileSync(
    join(root, 'packages/ui_web/src/core/tokens.generated.css'),
    'utf8',
  );
  const baseline = {
    spacing: {
      '3xs': 1,
      '2xs': 2,
      xs: 4,
      sm: 8,
      md: 12,
      lg: 16,
      xl: 24,
      '2xl': 32,
      '3xl': 48,
      bubbleInline: 20,
      bubbleBlock: 14,
      '4xl': 64,
    },
    radii: { xs: 3, sm: 6, md: 8, lg: 10, xl: 14, full: 9999, chat: 24 },
  };
  for (const [group, title, prefix] of [
    ['spacing', 'Spacing', 'space'],
    ['radii', 'Radii', 'radius'],
  ] as const) {
    const comfortable = `comfortable${title}`;
    for (const platform of [flutter, web]) {
      assert.deepEqual(
        Object.keys(platform[comfortable]),
        Object.keys(platform[group]),
      );
    }
    const standardFields = dart.split(`class TRGenerated${title} {`)[1]?.split('}')[0];
    const comfortableFields = dart
      .split(`class TRGeneratedComfortable${title} {`)[1]
      ?.split('}')[0];
    for (const [name, px] of Object.entries(baseline[group])) {
      const field = /^\d/.test(name) ? `size${name}` : name;
      const standard = name === 'full' ? '9999px' : `${px / 16}rem`;
      const next = flutter[comfortable][name];
      assert.equal(flutter[group][name], standard);
      const amount = Number.parseFloat(next) * (next.endsWith('rem') ? 16 : 1);
      assert.ok(
        name === 'full' || name === 'bubbleInline' ? amount === px : amount > px,
        `${group}.${name}`,
      );
      assert.ok(standardFields?.includes(`double ${field} = ${px}.0;`));
      assert.ok(comfortableFields?.includes(`double ${field} = ${amount}.0;`));
      if (['bubbleInline', 'bubbleBlock', '4xl', 'chat'].includes(name)) {
        assert.equal(web[comfortable][name], undefined);
        continue;
      }
      assert.equal(web[group][name], standard);
      assert.equal(web[comfortable][name], next);
      for (const [mode, value] of [
        ['standard', standard],
        ['comfortable', next],
      ]) {
        const block = css
          .split(`[data-tinyrack-density="${mode}"] {`)[1]
          ?.split('}')[0];
        assert.ok(block?.includes(`--tinyrack-${prefix}-${name}: ${value};`));
      }
    }
  }
});
