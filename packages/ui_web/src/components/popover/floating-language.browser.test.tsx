import '../../core/core.css';
import '../alert-dialog/alert-dialog.css';
import '../dialog/dialog.css';
import '../drawer/drawer.css';
import './popover.css';
import '../toast/toast.css';
import '../tooltip/tooltip.css';
import { afterEach, expect, test } from 'vitest';
import { page } from 'vitest/browser';
import { render } from 'vitest-browser-react';
import { TRDrawer } from '../drawer/index.js';
import { TRAdaptivePanel } from './index.js';

const families = {
  anchored: ['tr-layer', 'tr-toast'],
  modal: ['tr-dialog-box', 'tr-alert-dialog-popup', 'tr-drawer-popup'],
} as const;

afterEach(() => {
  delete document.documentElement.dataset['theme'];
});

function resolved(property: 'backgroundColor' | 'color', variable: string) {
  const probe = document.createElement('div');
  probe.style[property] = `var(${variable})`;
  document.body.append(probe);
  const value = getComputedStyle(probe)[property];
  probe.remove();
  return value;
}

test.each(['light', 'dark'])('each family shares one frame in %s', (theme) => {
  document.documentElement.dataset['theme'] = `tinyrack-${theme}`;
  const fill = resolved('backgroundColor', '--tinyrack-surface-floating');
  const edge = resolved('color', '--tinyrack-border-floating');
  for (const [family, classes] of Object.entries(families)) {
    for (const className of classes) {
      const element = document.createElement('div');
      element.className = className;
      const child = document.createElement('div');
      child.style.backgroundColor = 'var(--tinyrack-surface-hover)';
      element.append(child);
      document.body.append(element);
      const style = getComputedStyle(element);
      expect(style.backgroundColor, className).toBe(fill);
      expect(style.borderTopColor, className).toBe(edge);
      expect(style.borderTopLeftRadius, className).toBe(
        family === 'modal' ? '14px' : '10px',
      );
      expect(style.boxShadow === 'none', className).toBe(family === 'modal');
      expect(getComputedStyle(child).backgroundColor, className).not.toBe(fill);
      element.remove();
    }
  }
});

test('the tooltip keeps its inverse label', () => {
  document.documentElement.dataset['theme'] = 'tinyrack-dark';
  const element = document.createElement('div');
  element.className = 'tr-layer tr-tooltip-content';
  document.body.append(element);
  const style = getComputedStyle(element);
  expect(style.backgroundColor).toBe(
    resolved('backgroundColor', '--tinyrack-surface-inverse'),
  );
  expect(style.borderTopLeftRadius).toBe('6px');
  element.remove();
});

test('a titled drawer closes from its header', async () => {
  document.documentElement.dataset['theme'] = 'tinyrack-light';
  const screen = await render(
    <TRDrawer.Root defaultOpen>
      <TRDrawer.Portal>
        <TRDrawer.Viewport>
          <TRDrawer.Popup>
            <TRDrawer.Content>
              <TRDrawer.Header closeLabel="Close">
                <TRDrawer.Title>Filters</TRDrawer.Title>
              </TRDrawer.Header>
            </TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );
  const close = screen.getByRole('button', { name: 'Close' });
  await expect.element(close).toBeVisible();
  const style = getComputedStyle(close.element());
  expect(style.borderTopColor).toBe('rgba(0, 0, 0, 0)');
  expect(close.element().getBoundingClientRect().height).toBeGreaterThanOrEqual(32);
  await close.click();
  await expect.element(screen.getByText('Filters')).not.toBeInTheDocument();
});

test('an adaptive panel keeps its state while changing form', async () => {
  document.documentElement.dataset['theme'] = 'tinyrack-light';
  await page.viewport(1000, 800);
  const screen = await render(
    <TRAdaptivePanel
      actions={(close) => (
        <button onClick={close} type="button">
          Apply
        </button>
      )}
      closeLabel="Close"
      title="Filters"
      trigger={<button type="button">Open</button>}
    >
      Body
    </TRAdaptivePanel>,
  );
  await screen.getByRole('button', { name: 'Open' }).click();
  await expect.element(screen.getByText('Body')).toBeVisible();
  const popover = document.querySelector<HTMLElement>('.tr-popover-popup');
  expect(getComputedStyle(popover as HTMLElement).width).toBe('320px');
  await page.viewport(390, 800);
  await expect.poll(() => document.querySelector('.tr-drawer-popup')).not.toBeNull();
  expect(document.querySelector('.tr-popover-popup')).toBeNull();
  await expect.element(screen.getByText('Body')).toBeVisible();
  await screen.getByRole('button', { name: 'Apply' }).click();
  await expect.element(screen.getByText('Body')).not.toBeInTheDocument();
  await page.viewport(1280, 720);
});
