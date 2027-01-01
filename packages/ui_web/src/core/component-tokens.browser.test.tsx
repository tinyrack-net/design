import '../components/button/button.css';
import '../components/card/card.css';
import '../components/field/field.css';
import '../components/tabs/tabs.css';
import './core.css';
import { afterEach, expect, test } from 'vitest';
import { cleanup, render } from 'vitest-browser-react';
import { TRButton } from '../components/button/index.js';
import { TRCard } from '../components/card/index.js';
import { TRField } from '../components/field/index.js';
import { TRTabs } from '../components/tabs/index.js';

afterEach(() => {
  cleanup();
  document.documentElement.removeAttribute('style');
});

function renderSharedControls() {
  return render(
    <div>
      <TRButton uiSize="md">Deploy</TRButton>
      <TRField.Root>
        <TRField.Control aria-label="Rack" />
      </TRField.Root>
      <TRTabs.Root defaultValue="overview" uiSize="md">
        <TRTabs.List aria-label="Sections">
          <TRTabs.Tab value="overview">Overview</TRTabs.Tab>
        </TRTabs.List>
        <TRTabs.Panel value="overview">Overview panel</TRTabs.Panel>
      </TRTabs.Root>
    </div>,
  );
}

test('TRButton, TRForm, and TRTabs share the medium control recipe', async () => {
  document.documentElement.dataset['theme'] = 'tinyrack-dark';
  await renderSharedControls();

  const button = document.querySelector('.tr-btn');
  const input = document.querySelector('.tr-field-control');
  const tab = document.querySelector('.tr-tabs-tab');

  for (const control of [button, input, tab]) {
    if (control === null) {
      throw new Error('Unable to find shared control.');
    }

    const styles = getComputedStyle(control);
    expect(styles.height).toBe('32px');
    expect(styles.paddingLeft).toBe('12px');
    expect(styles.fontSize).toBe('14px');
  }
});

test('global foundation overrides flow through every control', async () => {
  document.documentElement.dataset['theme'] = 'tinyrack-light';
  document.documentElement.style.setProperty('--tinyrack-radius-md', '14px');
  await renderSharedControls();

  expect(
    getComputedStyle(document.querySelector('.tr-btn') as Element).borderRadius,
  ).toBe('14px');
  expect(
    getComputedStyle(document.querySelector('.tr-field-control') as Element)
      .borderRadius,
  ).toBe('14px');
  expect(
    getComputedStyle(document.querySelector('.tr-tabs-tab') as Element)
      .borderTopLeftRadius,
  ).toBe('14px');
});

test('component recipe overrides remain isolated from the global recipe', async () => {
  document.documentElement.dataset['theme'] = 'tinyrack-dark';
  document.documentElement.style.setProperty('--tr-btn-height', '3.5rem');
  await renderSharedControls();

  expect(getComputedStyle(document.querySelector('.tr-btn') as Element).height).toBe(
    '56px',
  );
  expect(
    getComputedStyle(document.querySelector('.tr-field-control') as Element).height,
  ).toBe('32px');
});

test.each(['tinyrack-light', 'tinyrack-dark'])(
  'nested density scopes reset geometry and text in %s',
  async (theme) => {
    const sample = (
      <TRCard.Root>
        <TRButton uiSize="md">Deploy</TRButton>
        <TRField.Root>
          <TRField.Control aria-label="Rack" />
        </TRField.Root>
      </TRCard.Root>
    );
    await render(
      <div data-theme={theme}>
        {sample}
        <section data-tinyrack-density="comfortable">
          {sample}
          <section data-tinyrack-density="standard">{sample}</section>
          {sample}
        </section>
      </div>,
    );
    const cards = document.querySelectorAll('.tr-card');
    expect(cards).toHaveLength(4);
    cards.forEach((card, index) => {
      const roomy = index === 1 || index === 3;
      const style = getComputedStyle(card);
      expect(style.paddingTop).toBe(roomy ? '14px' : '12px');
      expect(style.borderTopLeftRadius).toBe(roomy ? '12px' : '10px');
      expect(style.borderTopWidth).toBe('1px');
      const controls = card.querySelectorAll('.tr-btn, .tr-field-control');
      expect(controls).toHaveLength(2);
      for (const control of controls) {
        const metrics = getComputedStyle(control);
        expect(metrics.height).toBe(roomy ? '48px' : '32px');
        expect(metrics.fontSize).toBe(roomy ? '16px' : '14px');
        expect(metrics.paddingLeft).toBe(roomy ? '20px' : '12px');
      }
    });
  },
);
