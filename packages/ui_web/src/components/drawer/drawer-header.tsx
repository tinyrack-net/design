'use client';

import { X } from 'lucide-react';
import type { ComponentProps } from 'react';
import { TRIconButton } from '../icon-button/index.js';
import { TRDrawerClose } from './drawer-close.js';

export type TRDrawerHeaderProps = ComponentProps<'div'> & {
  /** Localized name of the close button. */
  closeLabel: string;
};

/** Title row that always shows how to leave the drawer without swiping. */
export function TRDrawerHeader({
  children,
  className,
  closeLabel,
  ...props
}: TRDrawerHeaderProps) {
  return (
    <div
      {...props}
      className={className ? `tr-drawer-header ${className}` : 'tr-drawer-header'}
    >
      {children}
      <TRDrawerClose
        className="tr-drawer-dismiss"
        render={
          <TRIconButton appearance="ghost" aria-label={closeLabel}>
            <X aria-hidden="true" />
          </TRIconButton>
        }
      />
    </div>
  );
}
