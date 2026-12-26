'use client';

import {
  type ReactElement,
  type ReactNode,
  useState,
  useSyncExternalStore,
} from 'react';
import { tinyrackMeasurements } from '../../core/tokens.js';
import { TRDrawer } from '../drawer/index.js';
import type { TRPanelWidth } from './popover-popup.js';
import { TRPopoverPopup } from './popover-popup.js';
import { TRPopoverPortal } from './popover-portal.js';
import { TRPopoverPositioner } from './popover-positioner.js';
import { TRPopoverRoot } from './popover-root.js';
import { TRPopoverTitle } from './popover-title.js';
import { TRPopoverTrigger } from './popover-trigger.js';

const compactQuery = `(width < ${tinyrackMeasurements['floating-sheet-breakpoint']})`;

function subscribe(notify: () => void) {
  const query = window.matchMedia(compactQuery);
  query.addEventListener('change', notify);
  return () => query.removeEventListener('change', notify);
}

export type TRAdaptivePanelProps = {
  /** Footer commands. Call `close` once a command completes the panel. */
  actions?: ReactNode | ((close: () => void) => ReactNode);
  align?: 'start' | 'center' | 'end';
  children: ReactNode;
  /** Localized name of the sheet's close button. */
  closeLabel: string;
  defaultOpen?: boolean;
  onOpenChange?: (open: boolean) => void;
  open?: boolean;
  side?: 'top' | 'right' | 'bottom' | 'left';
  title: ReactNode;
  /** The button element that opens the panel. */
  trigger: ReactElement;
  /** Width of the wide popover. A sheet always fills the screen. */
  width?: TRPanelWidth;
};

/**
 * Secondary settings or details of the current page: a popover beside its
 * trigger on wide screens and a bottom sheet on compact ones. Import
 * `drawer.css` together with `popover.css`.
 */
export function TRAdaptivePanel({
  actions,
  align = 'start',
  children,
  closeLabel,
  defaultOpen = false,
  onOpenChange,
  open: controlledOpen,
  side = 'bottom',
  title,
  trigger,
  width = 'small',
}: TRAdaptivePanelProps) {
  const compact = useSyncExternalStore(
    subscribe,
    () => window.matchMedia(compactQuery).matches,
    () => false,
  );
  const [uncontrolledOpen, setUncontrolledOpen] = useState(defaultOpen);
  const open = controlledOpen ?? uncontrolledOpen;
  const change = (next: boolean) => {
    if (controlledOpen === undefined) setUncontrolledOpen(next);
    onOpenChange?.(next);
  };
  const footer = typeof actions === 'function' ? actions(() => change(false)) : actions;
  const body = (
    <>
      <div className="tr-adaptive-panel-content">{children}</div>
      {footer ? <div className="tr-adaptive-panel-actions">{footer}</div> : null}
    </>
  );
  if (compact) {
    return (
      <TRDrawer.Root onOpenChange={change} open={open}>
        <TRDrawer.Trigger className="tr-adaptive-panel-trigger" render={trigger} />
        <TRDrawer.Portal>
          <TRDrawer.Backdrop />
          <TRDrawer.Viewport>
            <TRDrawer.Popup>
              <TRDrawer.Content>
                <TRDrawer.Header closeLabel={closeLabel}>
                  <TRDrawer.Title>{title}</TRDrawer.Title>
                </TRDrawer.Header>
                {body}
              </TRDrawer.Content>
            </TRDrawer.Popup>
          </TRDrawer.Viewport>
        </TRDrawer.Portal>
      </TRDrawer.Root>
    );
  }
  return (
    <TRPopoverRoot onOpenChange={change} open={open}>
      <TRPopoverTrigger render={trigger} />
      <TRPopoverPortal>
        <TRPopoverPositioner align={align} side={side} sideOffset={8}>
          <TRPopoverPopup width={width}>
            <TRPopoverTitle>{title}</TRPopoverTitle>
            {body}
          </TRPopoverPopup>
        </TRPopoverPositioner>
      </TRPopoverPortal>
    </TRPopoverRoot>
  );
}
