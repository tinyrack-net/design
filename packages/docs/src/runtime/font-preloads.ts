import { createTinyrackFontPreloadLinks } from '@tinyrack/ui/core';
import korean from 'pretendard/dist/web/variable/woff2-dynamic-subset/PretendardVariable.subset.90.woff2?url';
import latin from 'pretendard-jp/dist/web/variable/woff2-dynamic-subset/PretendardJPVariable.subset.117.woff2?url';
import japanese from 'pretendard-jp/dist/web/variable/woff2-dynamic-subset/PretendardJPVariable.subset.118.woff2?url';

// Preload the common Latin, Hangul or kana range; CSS requests the remaining glyphs.
export const getFontPreloadLinks = (language: string) =>
  createTinyrackFontPreloadLinks(language, {
    japanese: [japanese],
    korean: [korean],
    latin: [latin],
  });
