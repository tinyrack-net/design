'use client';

import { Popover as BasePopover } from '@base-ui/react/popover';
import type { ComponentProps } from 'react';
import { mergeComponentClassName } from '../../internal/component-class-name.js';

/** Named widths shared with the Flutter popover. */
export type TRPanelWidth = 'small' | 'medium' | 'large';
export type TRPopoverPopupProps = ComponentProps<typeof BasePopover.Popup> & {
  width?: TRPanelWidth;
};

export function TRPopoverPopup({
  className,
  width = 'small',
  ...props
}: TRPopoverPopupProps) {
  return (
    <BasePopover.Popup
      {...props}
      className={mergeComponentClassName('tr-layer tr-popover-popup', className)}
      data-width={width}
    />
  );
}
