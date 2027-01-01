import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import {
  tinyrackBorders,
  tinyrackBreakpoints,
  tinyrackComfortableControlMetrics,
  tinyrackComfortableFontSizes,
  tinyrackComfortableRadii,
  tinyrackComfortableSpacing,
  tinyrackControlMetrics,
  tinyrackLayers,
  tinyrackMeasurements,
  tinyrackMotion,
  tinyrackOpacity,
  tinyrackRadii,
  tinyrackSemanticColors,
  tinyrackShadows,
  tinyrackSpacing,
  tinyrackSpinnerMetrics,
  tinyrackTypography,
} from './index.js';
import { tinyrackComponentColors } from './tokens.js';

const repoRoot = process.cwd();
const coreCssSource = readFileSync(join(repoRoot, 'src/core/core.css'), 'utf8');
const generatedTokensCss = readFileSync(
  join(repoRoot, 'src/core/tokens.generated.css'),
  'utf8',
);
const coreCss = `${coreCssSource
  .replace(
    '@import "pretendard-jp/dist/web/variable/pretendardvariable-jp-dynamic-subset.css";',
    '',
  )
  .replace(
    '@import "pretendard/dist/web/variable/pretendardvariable-dynamic-subset.css";',
    '',
  )
  .replace('@import "./tokens.generated.css";', '')}\n${generatedTokensCss}`;

const textLineHeights = {
  '2xs': 'sm',
  xs: 'sm',
  sm: 'md',
  md: 'md',
  lg: 'md',
  xl: 'sm',
  '2xl': 'sm',
  '3xl': 'sm',
  '4xl': 'sm',
  '5xl': 'sm',
  '6xl': 'xs',
} as const satisfies Record<
  keyof typeof tinyrackTypography.fontSize,
  keyof typeof tinyrackTypography.lineHeight
>;

function camelToKebab(value: string) {
  return value.replace(/[A-Z]/g, (letter) => `-${letter.toLowerCase()}`);
}

function tokenDeclarations(values: Record<string, string | number>, prefix: string) {
  return Object.fromEntries(
    Object.entries(values).map(([name, value]) => [
      `--${prefix}-${camelToKebab(name)}`,
      String(value),
    ]),
  );
}

function tokenReferences(
  names: readonly string[],
  publicPrefix: string,
  runtimePrefix: string,
) {
  return Object.fromEntries(
    names.map((name) => [
      `--${publicPrefix}-${camelToKebab(name)}`,
      `var(--${runtimePrefix}-${camelToKebab(name)})`,
    ]),
  );
}

function parseCssBlocks(css: string) {
  const source = css
    .replaceAll('\r\n', '\n')
    .replaceAll(/\/\*[\s\S]*?\*\//g, '')
    .trim();
  const blocks = new Map<string, string>();
  let cursor = 0;

  while (cursor < source.length) {
    const openBrace = source.indexOf('{', cursor);
    if (openBrace === -1) {
      throw new Error(`Unexpected CSS after the final block: ${source.slice(cursor)}`);
    }

    const header = source.slice(cursor, openBrace).trim();
    let depth = 1;
    let closeBrace = openBrace + 1;

    while (closeBrace < source.length && depth > 0) {
      if (source[closeBrace] === '{') {
        depth += 1;
      } else if (source[closeBrace] === '}') {
        depth -= 1;
      }
      closeBrace += 1;
    }

    if (depth !== 0) {
      throw new Error(`Unclosed CSS block: ${header}`);
    }
    if (blocks.has(header)) {
      throw new Error(`Duplicate CSS block: ${header}`);
    }

    blocks.set(header, source.slice(openBrace + 1, closeBrace - 1));
    cursor = closeBrace;
    while (/\s/.test(source[cursor] ?? '')) {
      cursor += 1;
    }
  }

  return blocks;
}

function parseDeclarations(block: string, header: string) {
  const declarations = new Map<string, string>();
  let pendingDeclaration = '';

  for (const line of block.split(/\r?\n/)) {
    pendingDeclaration = `${pendingDeclaration} ${line.trim()}`.trim();
    if (pendingDeclaration.length === 0 || !pendingDeclaration.endsWith(';')) {
      continue;
    }

    const declaration = pendingDeclaration;
    pendingDeclaration = '';
    const match = /^((?:--)?[a-z][a-z0-9-]*):\s*(.+);$/.exec(declaration);
    if (!match) {
      throw new Error(`Unexpected declaration in ${header}: ${declaration}`);
    }

    const [, name, rawValue] = match;
    const value = rawValue?.replace(/\(\s+/g, '(').replace(/\s+\)/g, ')');
    if (!name || !value) {
      throw new Error(`Invalid declaration in ${header}: ${declaration}`);
    }
    if (declarations.has(name)) {
      throw new Error(`Duplicate declaration in ${header}: ${name}`);
    }

    declarations.set(name, value);
  }

  if (pendingDeclaration.length > 0) {
    throw new Error(`Unterminated declaration in ${header}: ${pendingDeclaration}`);
  }

  return Object.fromEntries(declarations);
}

const cssBlocks = parseCssBlocks(coreCss);

function declarationsFor(header: string) {
  const block = cssBlocks.get(header);
  if (block === undefined) {
    throw new Error(`Missing CSS block: ${header}`);
  }
  return parseDeclarations(block, header);
}

function controlsFor(
  controls: typeof tinyrackControlMetrics | typeof tinyrackComfortableControlMetrics,
) {
  return Object.fromEntries(
    Object.entries(controls).flatMap(([size, metrics]) => [
      [`--tinyrack-control-height-${size}`, metrics.height],
      [`--tinyrack-control-padding-inline-${size}`, metrics.paddingInline],
      [`--tinyrack-control-gap-${size}`, metrics.gap],
      [
        `--tinyrack-control-font-size-${size}`,
        `var(--tinyrack-text-${metrics.fontSize})`,
      ],
      [`--tinyrack-control-line-height-${size}`, metrics.lineHeight],
      [`--tinyrack-control-icon-size-${size}`, metrics.iconSize],
    ]),
  );
}
const selection = `:where(
  :root,
  [data-theme="tinyrack-light"],
  [data-theme="tinyrack-dark"],
  input,
  textarea
)::selection`;

describe('core.css source contract', () => {
  it('exposes TypeScript breakpoints only through the Tailwind theme', () => {
    const themeBreakpoints = Object.fromEntries(
      Object.entries(declarationsFor('@theme static')).filter(([name]) =>
        name.startsWith('--breakpoint-'),
      ),
    );

    expect(coreCss).not.toContain('@custom-media');
    expect(themeBreakpoints).toEqual(
      Object.fromEntries(
        Object.entries(tinyrackBreakpoints).map(([name, value]) => [
          `--breakpoint-${name}`,
          value,
        ]),
      ),
    );
  });

  it('is a source-owned core stylesheet with only the public foundation blocks', () => {
    expect(coreCss).not.toContain('Generated from');
    expect(coreCss).not.toContain('.tr-btn');
    expect(coreCss).not.toContain('.tr-table');
    expect(coreCss).not.toContain('daisyui');
    expect(coreCss).not.toContain('mantine');
    expect(coreCss).not.toContain('starlight');
    expect([...cssBlocks.keys()]).toEqual([
      ':where(html, body)',
      selection,
      '@theme static',
      ':root',
      '[data-tinyrack-density="standard"]',
      '[data-tinyrack-density="comfortable"]',
      '[data-theme="tinyrack-light"]',
      '[data-theme="tinyrack-dark"]',
    ]);
    expect(declarationsFor(selection)).toEqual({
      'background-color': 'var(--tinyrack-text-selection)',
      color: 'var(--tinyrack-text)',
    });
    expect(declarationsFor(':where(html, body)')).toEqual({
      'background-color': 'var(--tinyrack-surface)',
      color: 'var(--tinyrack-text)',
    });
  });

  it('rebinds exactly the density scales and local control font references', () => {
    for (const [mode, spacing, radii, fonts, controls] of [
      [
        'standard',
        tinyrackSpacing,
        tinyrackRadii,
        tinyrackTypography.fontSize,
        tinyrackControlMetrics,
      ],
      [
        'comfortable',
        tinyrackComfortableSpacing,
        tinyrackComfortableRadii,
        tinyrackComfortableFontSizes,
        tinyrackComfortableControlMetrics,
      ],
    ] as const) {
      expect(declarationsFor(`[data-tinyrack-density="${mode}"]`)).toEqual({
        ...tokenDeclarations(spacing, 'tinyrack-space'),
        ...tokenDeclarations(radii, 'tinyrack-radius'),
        ...tokenDeclarations(fonts, 'tinyrack-text'),
        ...controlsFor(controls),
      });
    }
  });

  it('matches every root foundation variable to its TypeScript token', () => {
    expect(declarationsFor(':root')).toEqual({
      ...tokenDeclarations(tinyrackTypography.fontStack, 'tinyrack-font'),
      ...tokenDeclarations(tinyrackTypography.fontSize, 'tinyrack-text'),
      ...tokenDeclarations(tinyrackTypography.lineHeight, 'tinyrack-leading'),
      ...tokenDeclarations(tinyrackTypography.letterSpacing, 'tinyrack-tracking'),
      ...tokenDeclarations(tinyrackTypography.fontWeight, 'tinyrack-weight'),
      ...tokenDeclarations(tinyrackSpacing, 'tinyrack-space'),
      ...tokenDeclarations(tinyrackRadii, 'tinyrack-radius'),
      ...tokenDeclarations(tinyrackBorders.width, 'tinyrack-border-width'),
      '--tinyrack-focus-width': tinyrackBorders.focus.width,
      '--tinyrack-focus-offset': tinyrackBorders.focus.offset,
      ...tokenDeclarations(tinyrackShadows, 'tinyrack-shadow'),
      ...tokenDeclarations(tinyrackMotion.duration, 'tinyrack-duration'),
      '--tinyrack-ease-standard': tinyrackMotion.easing.standard,
      '--tinyrack-ease-out': tinyrackMotion.easing.easeOut,
      '--tinyrack-ease-linear': tinyrackMotion.easing.linear,
      ...tokenDeclarations(tinyrackOpacity, 'tinyrack-opacity'),
      ...tokenDeclarations(tinyrackLayers, 'tinyrack-layer'),
      ...tokenDeclarations(tinyrackComponentColors, 'tinyrack'),
      ...controlsFor(tinyrackControlMetrics),
      ...tokenDeclarations(tinyrackMeasurements, 'tinyrack'),
      ...tokenDeclarations(tinyrackSpinnerMetrics, 'tinyrack-spinner'),
    });
  });

  it('matches every light and dark semantic variable to TypeScript', () => {
    for (const theme of ['light', 'dark'] as const) {
      expect(declarationsFor(`[data-theme="tinyrack-${theme}"]`)).toEqual({
        'color-scheme': theme,
        ...tokenDeclarations(tinyrackSemanticColors[theme], 'tinyrack'),
      });
    }
  });

  it('matches the complete Tailwind token bridge to TypeScript', () => {
    const textDeclarations = Object.fromEntries(
      Object.keys(tinyrackTypography.fontSize).flatMap((name) => [
        [`--text-tinyrack-${name}`, `var(--tinyrack-text-${name})`],
        [
          `--text-tinyrack-${name}--line-height`,
          `var(--tinyrack-leading-${textLineHeights[name as keyof typeof textLineHeights]})`,
        ],
      ]),
    );
    const controlTextDeclarations = Object.fromEntries(
      Object.keys(tinyrackControlMetrics).flatMap((size) => [
        [
          `--text-tinyrack-control-${size}`,
          `var(--tinyrack-control-font-size-${size})`,
        ],
        [
          `--text-tinyrack-control-${size}--line-height`,
          `var(--tinyrack-control-line-height-${size})`,
        ],
        [
          `--leading-tinyrack-control-${size}`,
          `var(--tinyrack-control-line-height-${size})`,
        ],
      ]),
    );
    const controlSpacingDeclarations = Object.fromEntries(
      Object.keys(tinyrackControlMetrics).flatMap((size) =>
        ['height', 'padding-inline', 'gap', 'icon-size'].map((metric) => [
          `--spacing-tinyrack-control-${metric}-${size}`,
          `var(--tinyrack-control-${metric}-${size})`,
        ]),
      ),
    );
    const measurementSpacingDeclarations = tokenReferences(
      Object.keys(tinyrackMeasurements).filter(
        (name) =>
          name !== 'overlay-closed-scale' &&
          name !== 'text-decoration-thickness' &&
          name !== 'text-underline-offset' &&
          /(?:px|rem)$/u.test(
            String(tinyrackMeasurements[name as keyof typeof tinyrackMeasurements]),
          ),
      ),
      'spacing-tinyrack',
      'tinyrack',
    );
    const containerDeclarations = {
      ...tokenReferences(
        Object.keys(tinyrackMeasurements).filter((name) => name.startsWith('measure-')),
        'container-tinyrack',
        'tinyrack',
      ),
      ...Object.fromEntries(
        Object.keys(tinyrackMeasurements)
          .filter(
            (name) =>
              name.startsWith('overlay-width-') ||
              name.startsWith('page-width-') ||
              name.startsWith('reading-width-'),
          )
          .map((name) => [
            `--container-tinyrack-${name.replace('width-', '')}`,
            `var(--tinyrack-${name})`,
          ]),
      ),
    };

    const tailwindDeclarations = declarationsFor('@theme static');

    expect(tailwindDeclarations).toEqual({
      ...tokenDeclarations(tinyrackBreakpoints, 'breakpoint'),
      ...tokenReferences(
        Object.keys(tinyrackTypography.fontStack),
        'font-tinyrack',
        'tinyrack-font',
      ),
      ...textDeclarations,
      ...controlTextDeclarations,
      ...tokenReferences(
        Object.keys(tinyrackTypography.lineHeight),
        'leading-tinyrack',
        'tinyrack-leading',
      ),
      ...tokenReferences(
        Object.keys(tinyrackTypography.letterSpacing),
        'tracking-tinyrack',
        'tinyrack-tracking',
      ),
      ...tokenReferences(
        Object.keys(tinyrackTypography.fontWeight),
        'font-weight-tinyrack',
        'tinyrack-weight',
      ),
      ...tokenReferences(
        Object.keys(tinyrackSpacing),
        'spacing-tinyrack',
        'tinyrack-space',
      ),
      ...controlSpacingDeclarations,
      ...measurementSpacingDeclarations,
      ...tokenReferences(
        ['size-sm', 'size-md', 'size-lg', 'stroke-width'],
        'spacing-tinyrack-spinner',
        'tinyrack-spinner',
      ),
      ...containerDeclarations,
      ...tokenReferences(
        Object.keys(tinyrackBorders.width),
        'border-width-tinyrack',
        'tinyrack-border-width',
      ),
      '--outline-width-tinyrack-focus': 'var(--tinyrack-focus-width)',
      '--outline-offset-tinyrack-focus': 'var(--tinyrack-focus-offset)',
      ...tokenReferences(
        Object.keys(tinyrackRadii),
        'radius-tinyrack',
        'tinyrack-radius',
      ),
      ...tokenReferences(
        Object.keys(tinyrackShadows),
        'shadow-tinyrack',
        'tinyrack-shadow',
      ),
      ...tokenReferences(
        Object.keys(tinyrackMotion.duration),
        'transition-duration-tinyrack',
        'tinyrack-duration',
      ),
      '--ease-tinyrack-standard': 'var(--tinyrack-ease-standard)',
      '--ease-tinyrack-ease-out': 'var(--tinyrack-ease-out)',
      '--ease-tinyrack-linear': 'var(--tinyrack-ease-linear)',
      ...tokenReferences(
        Object.keys(tinyrackOpacity),
        'opacity-tinyrack',
        'tinyrack-opacity',
      ),
      '--opacity-tinyrack-spinner-track': 'var(--tinyrack-spinner-track-opacity)',
      ...tokenReferences(
        Object.keys(tinyrackLayers),
        'z-index-tinyrack',
        'tinyrack-layer',
      ),
      '--scale-tinyrack-overlay-closed': 'var(--tinyrack-overlay-closed-scale)',
      '--scale-tinyrack-floating-sheet': 'var(--tinyrack-floating-sheet-extent)',
      '--text-decoration-thickness-tinyrack':
        'var(--tinyrack-text-decoration-thickness)',
      '--text-underline-offset-tinyrack': 'var(--tinyrack-text-underline-offset)',
      ...tokenReferences(
        Object.keys(tinyrackSemanticColors.light),
        'color-tinyrack',
        'tinyrack',
      ),
    });
    expect(declarationsFor('@theme static')).not.toHaveProperty(
      '--color-tinyrack-blue-700',
    );
    expect(coreCss).not.toMatch(/--tinyrack-(?:neutral|blue|green|amber|red)-\d+/);

    const runtimeTokens = new Set([
      ...Object.keys(declarationsFor(':root')),
      ...Object.keys(declarationsFor('[data-theme="tinyrack-light"]')).filter((name) =>
        name.startsWith('--tinyrack-'),
      ),
    ]);
    const componentOnlyTokens = new Set([
      ...Object.keys(tinyrackComponentColors).map(
        (name) => `--tinyrack-${camelToKebab(name)}`,
      ),
      ...Object.entries(tinyrackMeasurements)
        .filter(([, value]) => /(?:deg|turn|vw)$/u.test(String(value)))
        .map(([name]) => `--tinyrack-${camelToKebab(name)}`),
    ]);
    const bridgedTokens = new Set(
      Object.values(tailwindDeclarations).flatMap((value) =>
        [...value.matchAll(/var\((--tinyrack-[a-z0-9-]+)\)/g)].flatMap((match) =>
          match[1] === undefined ? [] : [match[1]],
        ),
      ),
    );

    expect([...bridgedTokens].sort()).toEqual(
      [...runtimeTokens].filter((name) => !componentOnlyTokens.has(name)).sort(),
    );
  });
});
