'use client';

import { Dialog as BaseDialog } from '@base-ui/react/dialog';
import type { ComponentProps } from 'react';
import { mergeComponentClassName } from '../../internal/component-class-name.js';

/**
 * Named outer sizes, limited by the viewport. `standard` follows its content,
 * `large` keeps one frame while content changes and `full` uses the window.
 */
export type TRDialogSize = 'standard' | 'large' | 'full';

/** Always centered. Use `TRDrawer` for a panel attached to an edge. */
export type TRDialogPopupProps = ComponentProps<typeof BaseDialog.Popup> & {
  size?: TRDialogSize;
};

export function TRDialogPopup({
  className,
  size = 'standard',
  ...props
}: TRDialogPopupProps) {
  return (
    <BaseDialog.Popup
      {...props}
      className={mergeComponentClassName('tr-dialog tr-dialog-box', className)}
      data-size={size}
    />
  );
}
