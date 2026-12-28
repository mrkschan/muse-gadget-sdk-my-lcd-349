#!/bin/sh
# Copyright (c) Meta Platforms, Inc. and affiliates.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Regenerates TWO fonts in components/muse/fonts/:
#   muse_font_cjk_noto_16.c       — Noto Sans HK Medium, 16 px, 4 bpp
#   muse_font_cjk_unifont_16.c   — GNU Unifont 16.0.04, 16 px, 1 bpp,
#                                   fallback for what Noto lacks
# Te fallback chain in PATCHES/ is unconditional whenever
# CONFIG_MUSE_CJK_FONT_NOTO is on.
# Needs curl, python3, npx and shasum.
#
# 1. Noto (primary, anti-aliased): Noto Sans HK Medium at 16 px, 4 bpp,
#    for CJK punctuation, kana, Big5 Level 1 Traditional hanzi plus an
#    explicit Cantonese supplement (see part 1: the original HKSCS list,
#    plus the characters from the Cantonese passage from
#    https://evchk.fandom.com/zh/wiki/%E9%A6%99%E6%B8%AF%E5%9C%B0%E9%81%93%E4%BF%97%E8%AA%9E),
#    and the fullwidth forms. 5,461 hanzi in the generation list.
#    This is the trimmed Traditional font that replaced the stock
#    GB2312-only Noto Sans SC (6,763 hanzi), whose Traditional-only
#    characters such as 識 寫 幾 萬 個 門 幫 showed as tofu boxes.
#    5,940 glyphs total, glyph bitmap 706,909 bytes, ~754 KB compiled
#    vs ~910 KB stock.
#
# 2. Unifont fallback (1-bit bitmaps, same 16 px cell): ONLY what Noto
#    lacks — nothing already in Noto is duplicated here:
#      - Hanzi: (GB2312 hanzi UNION Shift_JIS kanji) MINUS the Noto
#        hanzi set, plus 暓攋㩄娿 (Cantonese passage characters Noto
#        Sans HK lacks) = 4,842 hanzi
#      - Hangul syllables: KS X 1001 only, decoded via euc_kr
#        = 2,350 syllables (NOT all 11,172 Hangul syllables)
#      - Hangul jamo: 0x1100-0x11FF and 0x3130-0x318F (352 glyphs)
#      - Compatibility ideographs: 0xF900-0xFAFF (512 glyphs)
#      - NOT included: kana, CJK punctuation, fullwidth forms
#        (0x3000-0x30FF, 0xFF00-0xFFEF) — Noto already has them.
#    Total: 8,056 glyphs, glyph bitmap 233,287 bytes, ~298 KB compiled
#    (bitmap + glyph descriptors; same estimator that gives ~1.2 MB
#    for stock Unifont and ~910 KB for stock Noto).
#    Verified present in the fallback: 识 写 个 门 帮, Japanese-only
#    kanji 働 込 峠 辻 栃 畑 匂 凪 噂 澪, Korean 안녕하세요 한국어.
#    Note 几 and 私 日 本 語 話 先 生 are NOT in the fallback — they
#    are already in the Noto font, so they render there, in Noto.
#
# Size math (lcd349, 4 MB app slot = 4,194,304 bytes):
#   stock Noto build, measured 2026-12-11:  total image 3,324,781
#                                            bytes, 869,523 free
#   trimmed Noto instead of stock:         - ~169 KB  (924 -> 754 KB)
#   + Unifont fallback:                    + ~298 KB
#   estimated total image:                 ~3,453,289 bytes
#   estimated free in a 4M slot:           ~741,015 bytes (~724 KiB)
#   For comparison, the full Unifont minus Noto (27,119 glyphs,
#   measured 1,005,146 bytes) would leave only ~38 KB free — too
#   tight. The trimmed fallback is what makes this fit.
#
# Use: this script does NOT run as part of `tools/muse/board.sh build`.
# The build just compiles whatever .c files are already in
# components/muse/fonts/. Run this script once to (re)generate them,
# then build and flash as usual. The C code that chains the fallback
# lives in PATCHES/ (see cjk-fallback-v2/README.md) and is
# unconditional whenever CONFIG_MUSE_CJK_FONT_NOTO is on — there is no
# third Kconfig option to set. Without NOTO, the fallback .c file is
# not compiled in and behaviour is unchanged.
#
# Reproducing / surviving an SDK update:
#   Upstream muse-gadget-sdk will overwrite this file on `git pull`
#   (it is tracked upstream as the GB2312-only version). Keep this
#   copy outside the SDK checkout, and after pulling, copy it back
#   over esp32/tools/muse/gen_cjk_noto_font.sh, then run it from esp32/:
#       cp gen_cjk_noto_font.sh <sdk>/esp32/tools/muse/gen_cjk_noto_font.sh
#       cd <sdk>/esp32 && sh tools/muse/gen_cjk_noto_font.sh
#   Then rebuild: tools/muse/board.sh build <board>
#   and flash:    tools/muse/board.sh flash <board>
#   If upstream changed lv_font_conv, the font size, or the output
#   paths in the meantime, diff this file against the new upstream
#   version first and carry those changes forward.
set -eu

HERE="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# --- 1. Noto Sans HK (primary) -------------------------------------------
OUT="$HERE/components/muse/fonts/muse_font_cjk_noto_16.c"
curl -fsSL -o "$TMP/noto.otf" \
    "https://github.com/notofonts/noto-cjk/raw/main/Sans/SubsetOTF/HK/NotoSansHK-Medium.otf"
HANZI=$(python3 -c '
cps = set()
# Big5 Level 1 only: hi 0xA4-0xC6, the most common Traditional characters
for hi in range(0xA4, 0xC7):
    for lo in list(range(0x40, 0x7F)) + list(range(0x80, 0xFF)):
        try:
            cp = ord(bytes([hi, lo]).decode("big5hkscs"))
        except UnicodeDecodeError:
            pass
        else:
            if 0x4E00 <= cp <= 0x9FFF:
                cps.add(cp)
# Cantonese HKSCS characters, added explicitly (some are already in
# Level 1; the set deduplicates them)
# Cantonese supplement, explicit: the original HKSCS list, plus every
# character from the Cantonese passage from 香港地道俗語,
# from both fonts and that Noto Sans HK has a real glyph for, plus the
# passage characters that were previously only in the Unifont fallback
# and are moved up to Noto here (the fallback set below subtracts this
# same set, so they are not duplicated there). 暓攋㩄娿 from that
# passage are NOT here: Noto Sans HK has no glyph for them, so they
# are added to the Unifont fallback in part 2 instead.
cps.update(ord(c) for c in "嘢咗哋喺嗰啲冇唔係俾"
                           "嘅嚟佢孭鑊…咁餸跴揾屌搵靚揈捹弶枱︰戇嘜嘥冚攞嚡"
                           "睇揸嬲畀炖嗲菇吓屙哿庹")
print(",".join(hex(c) for c in sorted(cps)))')
npx -y lv_font_conv@1.5.3 --font "$TMP/noto.otf" --size 16 --bpp 4 \
    --format lvgl --lv-font-name muse_font_cjk_noto_16 --no-compress \
    -r 0x3000-0x30FF -r 0xFF00-0xFFEF -r "$HANZI" -o "$TMP/font.c"
sed -e 's|#include "lvgl/lvgl.h"|#include "lvgl.h"|' -e "s|$TMP/||g" "$TMP/font.c" > "$OUT"
echo "wrote $OUT"

# --- 2. GNU Unifont fallback (only what Noto lacks) -----------------------
OUT="$HERE/components/muse/fonts/muse_font_cjk_unifont_16.c"
UNIFONT_VERSION=16.0.04
UNIFONT_SHA256=0e3981ab552231b5a2a870f2b61741903a4bf25c23ef5aeb05fdced1b3c7af4d
curl -fsSL -o "$TMP/unifont.otf" \
    "https://unifoundry.com/pub/unifont/unifont-$UNIFONT_VERSION/font-builds/unifont-$UNIFONT_VERSION.otf"
echo "$UNIFONT_SHA256  $TMP/unifont.otf" | shasum -a 256 -c - >/dev/null
FB_RANGES=$(python3 -c '
# Noto hanzi set, exactly as in part 1 above
noto = set()
for hi in range(0xA4, 0xC7):
    for lo in list(range(0x40, 0x7F)) + list(range(0x80, 0xFF)):
        try:
            cp = ord(bytes([hi, lo]).decode("big5hkscs"))
        except UnicodeDecodeError:
            pass
        else:
            if 0x4E00 <= cp <= 0x9FFF:
                noto.add(cp)
# Same Cantonese supplement as part 1 (original list + the
# Cantonese passage characters added to / moved up to
# Noto), so none of them is duplicated in the fallback.
noto.update(ord(c) for c in "嘢咗哋喺嗰啲冇唔係俾"
                            "嘅嚟佢孭鑊…咁餸跴揾屌搵靚揈捹弶枱︰戇嘜嘥冚攞嚡"
                            "睇揸嬲畀炖嗲菇吓屙哿庹")
# GB2312 hanzi (Simplified, incl. characters shared with Traditional)
gb = set()
for hi in range(0xB0, 0xF8):
    for lo in range(0xA1, 0xFF):
        try:
            cp = ord(bytes([hi, lo]).decode("gb2312"))
        except UnicodeDecodeError:
            pass
        else:
            if 0x4E00 <= cp <= 0x9FFF:
                gb.add(cp)
# Shift_JIS kanji (JIS X 0208)
sj = set()
for hi in list(range(0x81, 0xA0)) + list(range(0xE0, 0xFD)):
    for lo in list(range(0x40, 0x7F)) + list(range(0x80, 0xFD)):
        try:
            cp = ord(bytes([hi, lo]).decode("shift_jis"))
        except UnicodeDecodeError:
            pass
        else:
            if 0x4E00 <= cp <= 0x9FFF:
                sj.add(cp)
# Hangul syllables, KS X 1001 only (euc_kr rows 0xB0-0xC8)
hangul = set()
for hi in range(0xB0, 0xC9):
    for lo in range(0xA1, 0xFF):
        try:
            cp = ord(bytes([hi, lo]).decode("euc_kr"))
        except UnicodeDecodeError:
            pass
        else:
            if 0xAC00 <= cp <= 0xD7AF:
                hangul.add(cp)
# Fallback set: hanzi Noto lacks, plus Hangul, jamo, compatibility
# ideographs. No kana / punctuation / fullwidth: Noto already has them.
cps = ((gb | sj) - noto) | hangul
# Cantonese passage characters that Noto Sans HK lacks:
# 暓 U+6693, 攋 U+650B, 㩄 U+3A44 (CJK Extension A), 娿 U+5A3F.
# GNU Unifont has all four, so they live in the fallback.
cps.update(ord(c) for c in "暓攋㩄娿")
cps.update(range(0x1100, 0x1200))   # Hangul jamo
cps.update(range(0x3130, 0x3190))   # Hangul compatibility jamo
cps.update(range(0xF900, 0xFB00))   # CJK compatibility ideographs
# Coalesce into contiguous ranges, one comma-separated -r argument
# (coalesced ranges, ~40 KB — well under the per-argument limit).
ordered = sorted(cps)
ranges = []
start = prev = ordered[0]
for cp in ordered[1:]:
    if cp == prev + 1:
        prev = cp
    else:
        ranges.append((start, prev))
        start = prev = cp
ranges.append((start, prev))
print(",".join((hex(a) + "-" + hex(b)) if a != b else hex(a) for a, b in ranges))')
npx -y lv_font_conv@1.5.3 --font "$TMP/unifont.otf" --size 16 --bpp 1 \
    --format lvgl --lv-font-name muse_font_cjk_unifont_16 --no-compress \
    -r "$FB_RANGES" -o "$TMP/font_unifont.c"
