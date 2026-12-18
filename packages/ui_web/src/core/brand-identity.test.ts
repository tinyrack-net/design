import { describe, expect, it } from 'vitest';
import { tinyrackPalettes, tinyrackSemanticColors } from './index.js';

describe('Tinyrack Refined Neutral identity', () => {
  it('keeps the dark foundation neutral while using light actions', () => {
    expect(tinyrackSemanticColors.dark).toMatchObject({
      surface: '#191b1a',
      surfaceMuted: '#232523',
      surfaceHover: '#2c302d',
      surfaceSelected: '#343735',
      text: '#f7f8f7',
      textMuted: '#a6aba7',
      border: '#343735',
      focus: '#d3d7d3',
      primary: '#eaedea',
      primaryForeground: '#f2f4f2',
      onPrimary: '#191b1a',
      danger: '#991b1b',
      dangerForeground: '#f87171',
      onDanger: '#ffffff',
    });
  });

  it('reserves color for status and uses charcoal for actions', () => {
    expect(tinyrackPalettes.neutral[950]).toBe('#191b1a');
    expect(tinyrackPalettes.blue[700]).toBe('#1d4ed8');
    expect(tinyrackSemanticColors.light).toMatchObject({
      surface: '#ffffff',
      surfaceHover: '#f2f4f2',
      surfaceSelected: '#eaedea',
      focus: '#474b48',
      primary: '#232523',
      primaryForeground: '#343735',
      onPrimary: '#ffffff',
    });
    expect(tinyrackPalettes.red[700]).toBe('#b91c1c');
  });
});
