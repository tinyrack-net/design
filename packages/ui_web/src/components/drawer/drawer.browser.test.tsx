import '../../core/core.css';
import './drawer.css';
import { expect, test, vi } from 'vitest';
import { userEvent } from 'vitest/browser';
import { render } from 'vitest-browser-react';
import { openedRect, settledRect } from '../../../test-support/motion.ts';
import { createDrawerHandle, TRDrawer, TRDrawerBackdrop } from './index.js';

/** Fractional text layout may round a flush edge past the viewport. */
const subpixel = 0.01;

function TypedHandleFixture() {
  const handle = createDrawerHandle<{ title: string }>();

  return (
    <>
      <TRDrawer.Trigger handle={handle} payload={{ title: 'Rack actions' }}>
        Open typed drawer
      </TRDrawer.Trigger>
      <TRDrawer.Root handle={handle}>
        {({ payload }) => <span>{payload?.title}</span>}
      </TRDrawer.Root>
    </>
  );
}

void TypedHandleFixture;

test('renders the Tinyrack TRDrawer wrapper', async () => {
  expect(TRDrawer.Backdrop).toBe(TRDrawerBackdrop);
  await render(
    <TRDrawer.Root>
      <TRDrawer.Trigger>Open drawer</TRDrawer.Trigger>
    </TRDrawer.Root>,
  );
  expect(document.querySelector('.tr-drawer-trigger')).not.toBeNull();
});

test('applies the drawer width, box model, and disabled appearance without a DOM root', async () => {
  await render(
    <TRDrawer.Root defaultOpen modal={false}>
      <TRDrawer.Trigger disabled>Unavailable drawer</TRDrawer.Trigger>
      <TRDrawer.Portal>
        <TRDrawer.Viewport>
          <TRDrawer.Popup aria-label="Styled drawer">
            <TRDrawer.Content>Drawer content</TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );

  const popup = document.querySelector<HTMLElement>('.tr-drawer-popup');
  const trigger = document.querySelector<HTMLElement>('.tr-drawer-trigger');
  const popupStyle = getComputedStyle(popup as HTMLElement);
  const triggerStyle = getComputedStyle(trigger as HTMLElement);

  const contentStyle = getComputedStyle(
    document.querySelector('.tr-drawer-content') as HTMLElement,
  );

  expect(popupStyle.boxSizing).toBe('border-box');
  expect(Number.parseFloat(popupStyle.maxWidth)).toBeGreaterThan(0);
  expect(contentStyle.paddingTop).toBe('16px');
  expect(contentStyle.paddingInlineStart).toBe('16px');
  expect(triggerStyle.cursor).toBe('not-allowed');
  expect(triggerStyle.opacity).toBe('0.5');
});

test('keeps controlled visibility external and preserves change reasons', async () => {
  const onOpenChange = vi.fn();
  const view = await render(
    <TRDrawer.Root open={false} onOpenChange={onOpenChange}>
      <TRDrawer.Trigger>Open controlled drawer</TRDrawer.Trigger>
      <TRDrawer.Portal>
        <TRDrawer.Viewport>
          <TRDrawer.Popup aria-label="Controlled drawer">
            <TRDrawer.Content>
              <TRDrawer.Close>Close controlled drawer</TRDrawer.Close>
            </TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );

  document.querySelector<HTMLButtonElement>('.tr-drawer-trigger')?.click();
  expect(onOpenChange.mock.calls.at(-1)?.[0]).toBe(true);
  expect(onOpenChange.mock.calls.at(-1)?.[1]?.reason).toBe('trigger-press');
  expect(document.querySelector('.tr-drawer-popup')).toBeNull();

  await view.rerender(
    <TRDrawer.Root open onOpenChange={onOpenChange}>
      <TRDrawer.Trigger>Open controlled drawer</TRDrawer.Trigger>
      <TRDrawer.Portal>
        <TRDrawer.Viewport>
          <TRDrawer.Popup aria-label="Controlled drawer">
            <TRDrawer.Content>
              <TRDrawer.Close>Close controlled drawer</TRDrawer.Close>
            </TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );
  await expect
    .poll(() => document.querySelector('.tr-drawer-popup')?.hasAttribute('data-open'))
    .toBe(true);
  document.querySelector<HTMLButtonElement>('.tr-drawer-close')?.click();
  expect(onOpenChange.mock.calls.at(-1)?.[0]).toBe(false);
  expect(onOpenChange.mock.calls.at(-1)?.[1]?.reason).toBe('close-press');
  expect(document.querySelector('.tr-drawer-popup')?.hasAttribute('data-open')).toBe(
    true,
  );
});

test('passes typed detached-handle payloads to the drawer', async () => {
  const handle = createDrawerHandle<{ title: string }>();
  await render(
    <>
      <TRDrawer.Trigger handle={handle} payload={{ title: 'Typed rack actions' }}>
        Open detached drawer
      </TRDrawer.Trigger>
      <TRDrawer.Root handle={handle}>
        {({ payload }) => (
          <TRDrawer.Portal>
            <TRDrawer.Viewport>
              <TRDrawer.Popup aria-label={payload?.title}>
                <TRDrawer.Content>{payload?.title}</TRDrawer.Content>
              </TRDrawer.Popup>
            </TRDrawer.Viewport>
          </TRDrawer.Portal>
        )}
      </TRDrawer.Root>
    </>,
  );

  document.querySelector<HTMLButtonElement>('.tr-drawer-trigger')?.click();
  await expect
    .poll(() => document.querySelector('.tr-drawer-popup')?.getAttribute('aria-label'))
    .toBe('Typed rack actions');
});

test('uses a custom portal and can block pointer dismissal without blocking Escape', async () => {
  const portalContainer = document.createElement('div');
  document.body.append(portalContainer);

  await render(
    <TRDrawer.Root defaultOpen disablePointerDismissal>
      <TRDrawer.Portal container={portalContainer}>
        <TRDrawer.Backdrop />
        <TRDrawer.Viewport>
          <TRDrawer.Popup aria-label="Persistent drawer">
            <TRDrawer.Content>Persistent content</TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );

  const popup = portalContainer.querySelector<HTMLElement>('.tr-drawer-popup');
  expect(popup).not.toBeNull();
  portalContainer.querySelector<HTMLElement>('.tr-drawer-backdrop')?.click();
  expect(popup?.hasAttribute('data-open')).toBe(true);
  await userEvent.keyboard('{Escape}');
  await expect.poll(() => popup?.hasAttribute('data-open')).toBe(false);
  portalContainer.remove();
});

test('opens a modal task, dismisses with Escape, and restores focus', async () => {
  const onOpenChange = vi.fn();

  await render(
    <TRDrawer.Root onOpenChange={onOpenChange} swipeDirection="down">
      <TRDrawer.Trigger>Open settings</TRDrawer.Trigger>
      <TRDrawer.Portal>
        <TRDrawer.Backdrop />
        <TRDrawer.Viewport>
          <TRDrawer.Popup>
            <TRDrawer.Content>
              <TRDrawer.Title>Rack settings</TRDrawer.Title>
              <TRDrawer.Description>
                Update deployment preferences.
              </TRDrawer.Description>
              <TRDrawer.Close>Close settings</TRDrawer.Close>
            </TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );

  const trigger = document.querySelector<HTMLButtonElement>('.tr-drawer-trigger');
  trigger?.click();
  await expect
    .poll(() => document.querySelector('.tr-drawer-popup')?.hasAttribute('data-open'))
    .toBe(true);

  const popup = document.querySelector<HTMLElement>('.tr-drawer-popup');
  expect(popup?.getAttribute('role')).toBe('dialog');
  expect(onOpenChange.mock.calls.at(-1)?.[0]).toBe(true);

  await userEvent.keyboard('{Escape}');
  await expect.poll(() => document.activeElement).toBe(trigger);
  await expect.poll(() => popup?.hasAttribute('data-open')).toBe(false);
  expect(onOpenChange.mock.calls.at(-1)?.[0]).toBe(false);
});

test('links its accessible name and closes from the real backdrop', async () => {
  await render(
    <TRDrawer.Root swipeDirection="right">
      <TRDrawer.Trigger>Open deployment</TRDrawer.Trigger>
      <TRDrawer.Portal>
        <TRDrawer.Backdrop />
        <TRDrawer.Viewport>
          <TRDrawer.Popup>
            <TRDrawer.Content>
              <TRDrawer.Title>Deployment</TRDrawer.Title>
              <TRDrawer.Description>Deployment settings.</TRDrawer.Description>
              <TRDrawer.Close>Done</TRDrawer.Close>
            </TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );

  document.querySelector<HTMLButtonElement>('.tr-drawer-trigger')?.click();
  await expect
    .poll(() => document.querySelector('.tr-drawer-popup')?.hasAttribute('data-open'))
    .toBe(true);
  const popup = document.querySelector<HTMLElement>('.tr-drawer-popup');
  expect(popup?.getAttribute('aria-labelledby')).toBeTruthy();
  expect(popup?.getAttribute('aria-describedby')).toBeTruthy();
  document.querySelector<HTMLElement>('.tr-drawer-backdrop')?.click();
  await expect.poll(() => popup?.hasAttribute('data-open')).toBe(false);
});

test('animates the popup and backdrop when opening and closing', async () => {
  await render(
    <TRDrawer.Root swipeDirection="down">
      <TRDrawer.Trigger>Open animated drawer</TRDrawer.Trigger>
      <TRDrawer.Portal>
        <TRDrawer.Backdrop />
        <TRDrawer.Viewport>
          <TRDrawer.Popup>
            <TRDrawer.Content>
              <TRDrawer.Title>Animated drawer</TRDrawer.Title>
              <TRDrawer.Close>Close animated drawer</TRDrawer.Close>
            </TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );

  document.querySelector<HTMLButtonElement>('.tr-drawer-trigger')?.click();
  await expect
    .poll(() =>
      document.querySelector('.tr-drawer-popup')?.hasAttribute('data-starting-style'),
    )
    .toBe(true);
  await expect
    .poll(() => document.querySelector('.tr-drawer-popup')?.hasAttribute('data-open'))
    .toBe(true);

  const popup = document.querySelector<HTMLElement>('.tr-drawer-popup');
  const backdrop = document.querySelector<HTMLElement>('.tr-drawer-backdrop');
  const popupStyle = getComputedStyle(popup as HTMLElement);
  const backdropStyle = getComputedStyle(backdrop as HTMLElement);

  expect(popupStyle.transitionProperty).toContain('transform');
  expect(Number.parseFloat(popupStyle.transitionDuration)).toBeGreaterThan(0);
  expect(backdropStyle.transitionProperty).toContain('opacity');
  expect(Number.parseFloat(backdropStyle.transitionDuration)).toBeGreaterThan(0);

  document.querySelector<HTMLButtonElement>('.tr-drawer-close')?.click();
  await expect
    .poll(() => {
      if (popup?.isConnected !== true || backdrop?.isConnected !== true) return false;
      return (
        popup.hasAttribute('data-ending-style') &&
        getComputedStyle(popup).transform !== 'none' &&
        Number.parseFloat(getComputedStyle(backdrop).opacity) === 0
      );
    })
    .toBe(true);
  await expect.poll(() => popup?.isConnected).toBe(false);
});

// Chromium 159 serializes the computed `flex-start` and `flex-end` keywords as
// `flow-start` and `flow-end`; both resolve to the same flex-container edge.
function flexAlignmentKeyword(value: string) {
  return value.replace(/^flow-/, 'flex-');
}

test.each([
  ['down', 'flex-end', 'center', '0px', '0px'],
  ['up', 'flex-start', 'center', '0px', '0px'],
  ['left', 'stretch', 'flex-start', '0px', '0px'],
  ['right', 'stretch', 'flex-end', '0px', '0px'],
] as const)(
  'anchors %s drawers to the matching viewport edge and squares the attached corners',
  async (direction, alignItems, justifyContent, firstRadius, secondRadius) => {
    const view = await render(
      <TRDrawer.Root defaultOpen swipeDirection={direction}>
        <TRDrawer.Portal>
          <TRDrawer.Viewport>
            <TRDrawer.Popup aria-label={`${direction} drawer`}>
              <TRDrawer.Content>Directional content</TRDrawer.Content>
            </TRDrawer.Popup>
          </TRDrawer.Viewport>
        </TRDrawer.Portal>
      </TRDrawer.Root>,
    );
    const viewport = document.querySelector<HTMLElement>('.tr-drawer-viewport');
    const popup = document.querySelector<HTMLElement>('.tr-drawer-popup');
    await expect.poll(() => popup?.hasAttribute('data-open')).toBe(true);
    expect(
      flexAlignmentKeyword(getComputedStyle(viewport as HTMLElement).alignItems),
    ).toBe(alignItems);
    expect(
      flexAlignmentKeyword(getComputedStyle(viewport as HTMLElement).justifyContent),
    ).toBe(justifyContent);

    const style = getComputedStyle(popup as HTMLElement);
    const attachedRadii =
      direction === 'down'
        ? [style.borderBottomLeftRadius, style.borderBottomRightRadius]
        : direction === 'up'
          ? [style.borderTopLeftRadius, style.borderTopRightRadius]
          : direction === 'left'
            ? [style.borderTopLeftRadius, style.borderBottomLeftRadius]
            : [style.borderTopRightRadius, style.borderBottomRightRadius];
    expect(attachedRadii).toEqual([firstRadius, secondRadius]);
    await view.unmount();
  },
);

test.each(['left', 'right'] as const)(
  'renders the %s drawer as a borderless edge surface',
  async (direction) => {
    const originalTheme = document.documentElement.dataset['theme'];
    document.documentElement.dataset['theme'] = 'tinyrack-light';
    const view = await render(
      <TRDrawer.Root defaultOpen swipeDirection={direction}>
        <TRDrawer.Portal>
          <TRDrawer.Viewport>
            <TRDrawer.Popup aria-label={`${direction} edge drawer`}>
              <TRDrawer.Content>Edge content</TRDrawer.Content>
            </TRDrawer.Popup>
          </TRDrawer.Viewport>
        </TRDrawer.Portal>
      </TRDrawer.Root>,
    );
    const popup = document.querySelector<HTMLElement>('.tr-drawer-popup');
    await expect.poll(() => popup?.hasAttribute('data-open')).toBe(true);

    const style = getComputedStyle(popup as HTMLElement);
    expect([
      style.borderTopWidth,
      style.borderRightWidth,
      style.borderBottomWidth,
      style.borderLeftWidth,
    ]).toEqual(['0px', '0px', '0px', '0px']);
    expect(style.boxShadow).toBe('none');
    await view.unmount();
    if (originalTheme === undefined) {
      delete document.documentElement.dataset['theme'];
    } else {
      document.documentElement.dataset['theme'] = originalTheme;
    }
  },
);

test.each(['up', 'down'] as const)(
  'retains the outlined overlay surface for the %s drawer',
  async (direction) => {
    const originalTheme = document.documentElement.dataset['theme'];
    document.documentElement.dataset['theme'] = 'tinyrack-light';
    const view = await render(
      <TRDrawer.Root defaultOpen swipeDirection={direction}>
        <TRDrawer.Portal>
          <TRDrawer.Viewport>
            <TRDrawer.Popup aria-label={`${direction} overlay drawer`}>
              <TRDrawer.Content>Overlay content</TRDrawer.Content>
            </TRDrawer.Popup>
          </TRDrawer.Viewport>
        </TRDrawer.Portal>
      </TRDrawer.Root>,
    );
    const popup = document.querySelector<HTMLElement>('.tr-drawer-popup');
    await expect.poll(() => popup?.hasAttribute('data-open')).toBe(true);

    const style = getComputedStyle(popup as HTMLElement);
    expect([
      style.borderTopWidth,
      style.borderRightWidth,
      style.borderBottomWidth,
      style.borderLeftWidth,
    ]).toEqual(['1px', '1px', '1px', '1px']);
    await view.unmount();
    if (originalTheme === undefined) {
      delete document.documentElement.dataset['theme'];
    } else {
      document.documentElement.dataset['theme'] = originalTheme;
    }
  },
);

test('covers the reserved scrollbar gutter from the default body portal', async () => {
  const originalScrollbarGutter = document.documentElement.style.scrollbarGutter;
  document.documentElement.style.scrollbarGutter = 'stable';

  const view = await render(
    <>
      <div style={{ height: '200vh' }}>Scrollable page</div>
      <TRDrawer.Root defaultOpen swipeDirection="right">
        <TRDrawer.Portal>
          <TRDrawer.Viewport>
            <TRDrawer.Popup aria-label="Viewport edge drawer">
              <TRDrawer.Content>Edge content</TRDrawer.Content>
            </TRDrawer.Popup>
          </TRDrawer.Viewport>
        </TRDrawer.Portal>
      </TRDrawer.Root>
    </>,
  );
  const viewport = document.querySelector<HTMLElement>('.tr-drawer-viewport');
  const popup = document.querySelector<HTMLElement>('.tr-drawer-popup');
  await expect.poll(() => popup?.hasAttribute('data-open')).toBe(true);

  const viewportRect = (viewport as HTMLElement).getBoundingClientRect();
  const popupRect = (popup as HTMLElement).getBoundingClientRect();
  expect(viewport?.parentElement?.parentElement).toBe(document.body);
  expect(viewportRect.right).toBeCloseTo(window.innerWidth, 0);
  expect(popupRect.right).toBeCloseTo(window.innerWidth, 0);

  await view.unmount();
  document.documentElement.style.scrollbarGutter = originalScrollbarGutter;
});

test('keeps a side drawer within a custom portal container', async () => {
  const portalContainer = document.createElement('div');
  Object.assign(portalContainer.style, {
    height: '320px',
    left: '0',
    position: 'fixed',
    top: '0',
    transform: 'translateZ(0)',
    width: '240px',
  });
  document.body.append(portalContainer);

  const view = await render(
    <TRDrawer.Root defaultOpen modal={false} swipeDirection="right">
      <TRDrawer.Portal container={portalContainer}>
        <TRDrawer.Viewport>
          <TRDrawer.Popup aria-label="Contained edge drawer">
            <TRDrawer.Content>Contained content</TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );
  const viewport = portalContainer.querySelector<HTMLElement>('.tr-drawer-viewport');
  const popup = portalContainer.querySelector<HTMLElement>('.tr-drawer-popup');
  await expect.poll(() => popup?.hasAttribute('data-open')).toBe(true);

  const containerRect = portalContainer.getBoundingClientRect();
  const viewportRect = (viewport as HTMLElement).getBoundingClientRect();
  const popupRect = (popup as HTMLElement).getBoundingClientRect();
  expect(viewportRect.left).toBeCloseTo(containerRect.left, 0);
  expect(viewportRect.right).toBeCloseTo(containerRect.right, 0);
  expect(popupRect.right).toBeCloseTo(containerRect.right, 0);

  await view.unmount();
  portalContainer.remove();
});

test('opens from the edge swipe area and reports swipe as the change reason', async () => {
  const onOpenChange = vi.fn();
  await render(
    <TRDrawer.Root onOpenChange={onOpenChange} swipeDirection="down">
      <TRDrawer.SwipeArea />
      <TRDrawer.Portal>
        <TRDrawer.Backdrop />
        <TRDrawer.Viewport>
          <TRDrawer.Popup aria-label="Swipe drawer">
            <TRDrawer.Content>Swipe content</TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );
  const area = document.querySelector<HTMLElement>('.tr-drawer-swipe-area');
  expect(area?.dataset['swipeDirection']).toBe('up');
  const dispatch = (type: string, clientY: number, buttons: number) =>
    area?.dispatchEvent(
      new PointerEvent(type, {
        bubbles: true,
        buttons,
        cancelable: true,
        clientX: 120,
        clientY,
        pointerId: 1,
        pointerType: 'mouse',
      }),
    );
  dispatch('pointerdown', 800, 1);
  dispatch('pointermove', 700, 1);
  dispatch('pointermove', 600, 1);
  dispatch('pointerup', 650, 0);
  await expect
    .poll(() => document.querySelector('.tr-drawer-popup')?.hasAttribute('data-open'))
    .toBe(true);
  expect(onOpenChange.mock.calls.at(-1)?.[1]?.reason).toBe('swipe');
});

test('keeps inactive provider layers from intercepting controls outside the drawer', async () => {
  const onClick = vi.fn();

  await render(
    <TRDrawer.Provider>
      <div style={{ height: 120, position: 'relative', width: 120 }}>
        <TRDrawer.IndentBackground />
        <TRDrawer.Indent>
          <button type="button" onClick={onClick}>
            Outside action
          </button>
        </TRDrawer.Indent>
      </div>
    </TRDrawer.Provider>,
  );

  await userEvent.click(
    document.querySelector<HTMLButtonElement>('button') as HTMLButtonElement,
  );
  expect(onClick).toHaveBeenCalledOnce();
});

test('keeps a closed swipe area from intercepting controls outside the drawer', async () => {
  const onClick = vi.fn();

  await render(
    <>
      <button
        type="button"
        onClick={onClick}
        style={{ bottom: 0, left: 0, position: 'fixed' }}
      >
        Bottom action
      </button>
      <div style={{ height: 120, position: 'relative', width: 120 }}>
        <TRDrawer.Root swipeDirection="down">
          <TRDrawer.SwipeArea />
        </TRDrawer.Root>
      </div>
    </>,
  );

  await userEvent.click(
    document.querySelector<HTMLButtonElement>('button') as HTMLButtonElement,
  );
  expect(onClick).toHaveBeenCalledOnce();
});

test('23 keeps bottom drawer content scrollable above the safe area', async () => {
  await render(
    <TRDrawer.Root
      defaultOpen
      defaultSnapPoint={1}
      snapPoints={[0.35, 0.7, 1]}
      swipeDirection="down"
    >
      <TRDrawer.Portal>
        <TRDrawer.Backdrop />
        <TRDrawer.Viewport>
          <TRDrawer.Popup>
            <TRDrawer.Content>
              <TRDrawer.Title>Rack settings</TRDrawer.Title>
              <button type="button">Save</button>
              <TRDrawer.Close>Close</TRDrawer.Close>
            </TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );
  const popup = document.querySelector<HTMLElement>('.tr-drawer-popup');
  const content = document.querySelector<HTMLElement>('.tr-drawer-content');

  // `defaultOpen` mounts the popup in place, so this particular case does not
  // animate. Opening the same drawer from its trigger does: the box sits 69px
  // below the viewport when `data-open` first appears. Settling here costs a
  // few frames and keeps the assertion correct if this fixture ever switches to
  // the trigger path.
  const popupRect = await openedRect(popup as HTMLElement);
  expect(popupRect.bottom).toBeLessThanOrEqual(window.innerHeight + subpixel);
  expect(getComputedStyle(content as HTMLElement).overflowY).toBe('auto');
  expect(
    Number.parseFloat(getComputedStyle(content as HTMLElement).paddingBottom),
  ).toBeGreaterThanOrEqual(12);
  const closeRect = await settledRect(
    document.querySelector('.tr-drawer-close') as HTMLElement,
  );
  expect(closeRect.bottom).toBeLessThanOrEqual(window.innerHeight + subpixel);
});

test('24 lands a trigger-opened bottom drawer inside the viewport', async () => {
  await render(
    <TRDrawer.Root swipeDirection="down">
      <TRDrawer.Trigger>Open settings</TRDrawer.Trigger>
      <TRDrawer.Portal>
        <TRDrawer.Backdrop />
        <TRDrawer.Viewport>
          <TRDrawer.Popup>
            <TRDrawer.Content>
              <TRDrawer.Title>Rack settings</TRDrawer.Title>
              <TRDrawer.Close>Close</TRDrawer.Close>
            </TRDrawer.Content>
          </TRDrawer.Popup>
        </TRDrawer.Viewport>
      </TRDrawer.Portal>
    </TRDrawer.Root>,
  );

  document.querySelector<HTMLButtonElement>('.tr-drawer-trigger')?.click();
  await expect.poll(() => document.querySelector('.tr-drawer-popup')).not.toBeNull();
  const popup = document.querySelector<HTMLElement>('.tr-drawer-popup');

  // `data-open` appears while the popup is still travelling: measured from
  // below the fold it reports a bottom edge roughly 69px past the viewport,
  // and `getAnimations()` reports nothing at that instant, so waiting on
  // animations alone would not catch it. Only settling on a stable box does.
  const settled = await openedRect(popup as HTMLElement);
  expect(settled.bottom).toBeLessThanOrEqual(window.innerHeight + subpixel);
  expect(settled.height).toBeGreaterThan(0);
});
