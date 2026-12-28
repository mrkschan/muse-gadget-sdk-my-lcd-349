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

# Regenerates THREE fonts in components/muse/fonts/:
#   muse_font_cjk_noto_16.c       — Free HK Kai 4700 v1.02, vertically
#                                   stretched Y x 1.20, 16 px, 4 bpp
#   muse_font_cjk_noto_light_16.c — Noto Sans CJK HK Light v2.004,
#                                   16 px, 4 bpp, subset of the 703
#                                   glyphs Free-HK-Kai lacks
#   muse_font_cjk_unifont_16.c   — GNU Unifont 16.0.04, 16 px, 1 bpp,
#                                   fallback for Simplified/Japanese/
#                                   Korean and the rest
# Captions and the last-reply page draw English in Montserrat 14
# (already compiled in, CONFIG_LV_FONT_MONTSERRAT_14) instead of
# unscii-16; see caption_font() in muse_ui.c.
# The fallback chain is unconditional whenever CONFIG_MUSE_CJK_FONT_NOTO
# is on. The file, variable and config names still say "noto" so that
# existing sdkconfigs and the C code keep working unchanged; the
# only Noto font used is the small Light subset below.
# Needs curl, python3 with fontTools (pip3 install fonttools), npx
# and shasum.
#
# 1. Free-HK-Kai (primary, anti-aliased): Free HK Kai 4700 v1.02
#    (自由香港楷書, a Kai-style font from Free Hong Kong Fonts) at
#    16 px, 4 bpp. The requested set is the same as the previous
#    Noto Sans HK primary: CJK punctuation, kana, Big5 Level 1
#    Traditional hanzi plus an explicit Cantonese supplement (the
#    original HKSCS list, plus the characters from the Cantonese
#    passage from
#    https://evchk.fandom.com/zh/wiki/%E9%A6%99%E6%B8%AF%E5%9C%B0%E9%81%93%E4%BF%97%E8%AA%9E),
#    and the fullwidth forms — 5,959 codepoints requested.
#    Free-HK-Kai has 4,819 real hanzi glyphs and covers 4,760 of
#    the 5,421 Big5 Level 1 hanzi, so it covers 5,238 of the
#    requested set; the script reads the font's cmap (stdlib
#    python3) and only asks lv_font_conv for codepoints the font
#    actually has, because lv_font_conv fails on a missing one
#    (first missing: 丰 U+4E30). Five requested codepoints are in
#    the cmap but have empty placeholder glyphs — U+3000
#    ideographic space, U+3097/U+3098 small kana and U+3099/U+309A
#    combining marks — so they are excluded from the primary. The
#    first three (U+3000, U+3099, U+309A) are put in the Noto
#    Light subset below, which has real glyphs for them;
#    U+3097/U+3098 were uncovered in the Noto setup too and stay
#    uncovered. The 700 requested hanzi Free-HK-Kai
#    lacks — including everyday Cantonese 嘢咗哋喺嗰啲嘅嚟佢咁冇;
#    of the Cantonese supplement only 唔係俾枱 are present — also
#    go into the Noto Light subset instead. One requested codepoint
#    is gained over the Noto setup: U+FFA0, which Noto Sans HK
#    lacks and Free-HK-Kai has.
#    Unstretched, Free-HK-Kai glyphs are shorter than the Unifont
#    fallback's in the same 16 px cell (median glyph height 15 px,
#    mean 14.14, vs 16 / 15.37), so the script stretches the
#    outlines vertically by Y x 1.20 before generating: median
#    glyph height becomes 17 px (mean 16.82, max 20), taller than
#    the fallback, at the cost of elongated Kai proportions and
#    more overflow below LVGL's line box. Generating at a larger
#    pixel size instead would widen every character further.
#    Advance width is NOT 16 px: median 16.31 px per character, so
#    CJK lines wrap slightly earlier than with Noto/Unifont.
#    5,238 glyphs total, glyph bitmap 639,164 bytes, ~681 KB
#    compiled vs ~754 KB for the trimmed Noto Sans HK primary it
#    replaces and ~910 KB stock. At 16 px Free-HK-Kai renders much
#    lighter/thinner than Noto Medium, and its metrics differ
#    (line_height 21, base_line 5, vs Noto's 31 / 9).
#    Licence: CC BY 4.0 per the font's name table — attribution to
#    Free Hong Kong Fonts is required; keep this notice with any
#    redistribution of the generated font.
#
# 2. Noto Sans HK Light subset (anti-aliased, 16 px, 4 bpp): ONLY
#    the 703 glyphs the previous Noto primary had that Free-HK-Kai
#    lacks — 700 requested hanzi including everyday Cantonese
#    嘢咗哋喺嗰啲嘅嚟佢咁冇, plus U+3000 and U+3099/U+309A.
#    These used to sit in the 1-bit Unifont fallback, where they
#    rendered visibly heavier than the Kai glyphs beside them;
#    Noto Light at 4 bpp matches the Kai stroke weight much more
#    closely. 703 glyphs, glyph bitmap 83,718 bytes, ~89 KB
#    compiled, median glyph height 15 px, advance 16 px,
#    line_height 16 / base_line 2. Licence: SIL OFL 1.1.
#
# 3. Unifont fallback (1-bit bitmaps, same 16 px cell): ONLY what
#    the primary and the subset lack — nothing already covered is
#    duplicated here:
#      - Hanzi: (GB2312 hanzi UNION Shift_JIS kanji UNION the
#        requested Traditional/Cantonese set) MINUS the Free-HK-Kai
#        primary set MINUS the Noto Light subset, plus 暓攋㩄娿
#        (Cantonese passage characters neither Free-HK-Kai nor
#        Noto Sans HK has) = 4,842 hanzi including one Extension A
#        character — exactly the fallback from the previous Noto
#        setup.
#      - Hangul syllables: KS X 1001 only, decoded via euc_kr
#        = 2,350 syllables (NOT all 11,172 Hangul syllables)
#      - Hangul jamo: 0x1100-0x11FF and 0x3130-0x318F (352 glyphs)
#      - Compatibility ideographs: 0xF900-0xFAFF (512 glyphs)
#      - NOT included: other kana, CJK punctuation, fullwidth forms
#        (0x3000-0x30FF, 0xFF00-0xFFEF) — the primary has them,
#        except 18 codepoints neither Free-HK-Kai nor Noto Sans HK
#        has, which stay uncovered as before.
#    Total: 8,056 glyphs, glyph bitmap 233,287 bytes, ~298 KB
#    compiled.
#    Verified present in the fallback: 识 写 个 门 帮,
#    Japanese-only kanji 働 込 峠 辻 栃 畑 匂 凪 噂 澪,
#    Korean 안녕하세요 한국어.
#    Note 私 日 本 語 話 先 生 and 唔係俾枱 are NOT in the fallback —
#    they are in Free-HK-Kai, so they render there, anti-aliased;
#    嘢咗哋喺嗰啲嘅嚟佢咁冇 are in the Noto Light subset.
#    Primary + subset + fallback together cover the previous
#    Noto + Unifont setup's codepoints plus U+FFA0
#    (5,238 + 703 + 8,056 = 13,997 glyphs vs 5,940 + 8,056 =
#    13,996), with zero overlap, and the Cantonese passage stays
#    covered 966/966.
#
# Size math (lcd349, 4 MB app slot = 4,194,304 bytes):
#   stock Noto build, measured 2026-12-11:  total image 3,324,781
#                                            bytes, 869,523 free
#   Free-HK-Kai primary instead of stock:  - ~243 KB  (924 -> 681 KB)
#   + Noto Light subset:                   + ~89 KB
#   + Unifont fallback:                    + ~298 KB
#   estimated total image:                 ~3,469,000 bytes
#   estimated free in a 4M slot:           ~725,000 bytes (~708 KiB)
#   That is roughly 64 KB larger than the Free-HK-Kai + expanded
#   Unifont setup without the subset, and roughly 16 KB larger
#   than the old Noto + Unifont setup (~3,453,289 bytes
#   estimated). Estimates use bitmap + glyph
#   descriptors, the estimator that gives ~1.2 MB for stock Unifont
#   and ~910 KB for stock Noto; no firmware was built from these
#   fonts when this was written, so the image size is inferred
#   without verification until a build measures it.
#
# Use: this script does NOT run as part of `tools/muse/board.sh build`.
# The build just compiles whatever .c files are already in
# components/muse/fonts/. Run this script once to (re)generate them,
# then build and flash as usual. The C code that chains the fallback
# is unconditional whenever CONFIG_MUSE_CJK_FONT_NOTO is on — there is
# no third Kconfig option to set. Without NOTO, the fallback .c file
# is not compiled in and behaviour is unchanged.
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

# --- Download both source fonts, pinned and checksum-verified ------------
FREEHKKAI_FILE=Free-HK-Kai_4700-v1.02.ttf
FREEHKKAI_SHA256=b83308bfe4772b5c02fb5364cafbcf25288e5904416229c3145e3b4c43dd5a54
curl -fsSL -o "$TMP/free-hk-kai.ttf" \
    "https://freehkfonts.opensource.hk/fonts/$FREEHKKAI_FILE"
echo "$FREEHKKAI_SHA256  $TMP/free-hk-kai.ttf" | shasum -a 256 -c - >/dev/null

# Stretch Free-HK-Kai vertically (Y x 1.20) so its glyphs stand
# taller than the Unifont fallback's in the 16 px cell, without
# changing the advance width. Hinting bytecode is dropped: it was
# written for the unstretched outlines. Needs fontTools
# (pip3 install fonttools).
python3 - "$TMP/free-hk-kai.ttf" "$TMP/free-hk-kai-y120.ttf" <<'PYEOF'
import sys

try:
    from fontTools.ttLib import TTFont
    from fontTools.ttLib.tables._g_l_y_f import GlyphCoordinates
    from fontTools.ttLib.tables.ttProgram import Program
except ImportError:
    sys.exit("fontTools is required: pip3 install fonttools")

FACTOR = 1.20
font = TTFont(sys.argv[1])
glyf = font["glyf"]
for name in font.getGlyphOrder():
    glyph = glyf[name]
    if glyph.isComposite():
        for component in glyph.components:
            component.y = round(component.y * FACTOR)
    elif glyph.numberOfContours > 0:
        coords, endpts, flags = glyph.getCoordinates(glyf)
        glyph.coordinates = GlyphCoordinates(
            [(x, round(y * FACTOR)) for x, y in coords])
        glyph.endPtsOfContours = endpts
        glyph.flags = flags
    if hasattr(glyph, "program") and glyph.program is not None:
        program = Program()
        program.fromBytecode(b"")
        glyph.program = program
    glyph.recalcBounds(glyf)
for table in ("fpgm", "prep", "cvt "):
    if table in font:
        del font[table]
font["hhea"].ascent = round(font["hhea"].ascent * FACTOR)
font["hhea"].descent = round(font["hhea"].descent * FACTOR)
os2 = font["OS/2"]
os2.sTypoAscender = round(os2.sTypoAscender * FACTOR)
os2.sTypoDescender = round(os2.sTypoDescender * FACTOR)
os2.usWinAscent = round(os2.usWinAscent * FACTOR)
os2.usWinDescent = round(os2.usWinDescent * FACTOR)
font["head"].yMax = round(font["head"].yMax * FACTOR)
font["head"].yMin = round(font["head"].yMin * FACTOR)
font.save(sys.argv[2])
PYEOF

NOTO_LIGHT_FILE=NotoSansCJKhk-Light.otf
NOTO_LIGHT_SHA256=c3d2599cdeb07114215c2f1d456d7f4dd437672215f6a5c24a74854045ab7a14
curl -fsSL -o "$TMP/noto-light.otf" \
    "https://raw.githubusercontent.com/notofonts/noto-cjk/main/Sans/OTF/TraditionalChineseHK/$NOTO_LIGHT_FILE"
echo "$NOTO_LIGHT_SHA256  $TMP/noto-light.otf" | shasum -a 256 -c - >/dev/null

UNIFONT_VERSION=16.0.04
UNIFONT_SHA256=0e3981ab552231b5a2a870f2b61741903a4bf25c23ef5aeb05fdced1b3c7af4d
curl -fsSL -o "$TMP/unifont.otf" \
    "https://ftp.gnu.org/gnu/unifont/unifont-$UNIFONT_VERSION/unifont-$UNIFONT_VERSION.otf"
echo "$UNIFONT_SHA256  $TMP/unifont.otf" | shasum -a 256 -c - >/dev/null

# --- Compute the primary and fallback codepoint sets ----------------------
# Writes three files of coalesced lv_font_conv -r ranges. The primary
# set is the requested set intersected with Free-HK-Kai's cmap, minus
# five empty-placeholder glyphs; the subset is the requested glyphs
# Free-HK-Kai lacks, plus three of the placeholders; the fallback is
# everything else the previous Noto + Unifont setup covered.
python3 - "$TMP/free-hk-kai.ttf" "$TMP/primary_ranges.txt" "$TMP/subset_ranges.txt" "$TMP/fallback_ranges.txt" <<'PY'
import struct
import sys

def cmap_codepoints(path):
    """Codepoints with a real glyph, from the font's best cmap subtable
    (format 12 preferred, then format 4). Stdlib only."""
    data = open(path, "rb").read()
    num_tables = struct.unpack_from(">H", data, 4)[0]
    cmap_off = None
    for i in range(num_tables):
        off = 12 + i * 16
        if data[off:off + 4] == b"cmap":
            cmap_off = struct.unpack_from(">I", data, off + 8)[0]
    n = struct.unpack_from(">H", data, cmap_off + 2)[0]
    best = None
    for i in range(n):
        platform, _encoding, sub_off = struct.unpack_from(
            ">HHI", data, cmap_off + 4 + i * 8)
        fmt = struct.unpack_from(">H", data, cmap_off + sub_off)[0]
        if fmt in (4, 12):
            score = (fmt == 12, platform == 3)
            if best is None or score > best[0]:
                best = (score, cmap_off + sub_off, fmt)
    _score, off, fmt = best
    cps = set()
    if fmt == 12:
        ngroups = struct.unpack_from(">I", data, off + 12)[0]
        for i in range(ngroups):
            start, end, glyph = struct.unpack_from(
                ">III", data, off + 16 + i * 12)
            for cp in range(start, end + 1):
                if glyph + (cp - start) != 0:
                    cps.add(cp)
    else:
        seg_count = struct.unpack_from(">H", data, off + 6)[0] // 2
        end_off = off + 14
        start_off = end_off + 2 * seg_count + 2
        delta_off = start_off + 2 * seg_count
        range_off = delta_off + 2 * seg_count
        for i in range(seg_count):
            end = struct.unpack_from(">H", data, end_off + i * 2)[0]
            start = struct.unpack_from(">H", data, start_off + i * 2)[0]
            delta = struct.unpack_from(">h", data, delta_off + i * 2)[0]
            ro = struct.unpack_from(">H", data, range_off + i * 2)[0]
            for cp in range(start, end + 1):
                if cp == 0xFFFF:
                    continue
                if ro == 0:
                    glyph = (cp + delta) % 65536
                else:
                    glyph = struct.unpack_from(
                        ">H", data, range_off + i * 2 + ro + (cp - start) * 2)[0]
                    if glyph:
                        glyph = (glyph + delta) % 65536
                if glyph:
                    cps.add(cp)
    return cps

def decode_set(codec, his, los, lo_cp, hi_cp):
    cps = set()
    for hi in his:
        for lo in los:
            try:
                cp = ord(bytes([hi, lo]).decode(codec))
            except UnicodeDecodeError:
                pass
            else:
                if lo_cp <= cp <= hi_cp:
                    cps.add(cp)
    return cps

# Requested Traditional/Cantonese set, exactly as the previous Noto
# primary: Big5 Level 1 (hi 0xA4-0xC6) plus the Cantonese supplement
# (original HKSCS list + the 香港地道俗語 passage characters).
requested = decode_set("big5hkscs", range(0xA4, 0xC7),
                       list(range(0x40, 0x7F)) + list(range(0x80, 0xFF)),
                       0x4E00, 0x9FFF)
requested.update(ord(c) for c in "嘢咗哋喺嗰啲冇唔係俾"
                                 "嘅嚟佢孭鑊…咁餸跴揾屌搵靚揈捹弶枱︰戇嘜嘥冚攞嚡"
                                 "睇揸嬲畀炖嗲菇吓屙哿庹")

freehkkai = cmap_codepoints(sys.argv[1])
primary = (requested | set(range(0x3000, 0x3100))
           | set(range(0xFF00, 0xFFF0))) & freehkkai
# In the cmap but with empty placeholder glyphs (verified empty
# bounds in the pinned v1.02 file): U+3000 ideographic space,
# U+3097/U+3098 small kana, U+3099/U+309A combining marks.
empty_placeholders = {0x3000, 0x3097, 0x3098, 0x3099, 0x309A}
primary -= empty_placeholders

# Noto Light subset: the requested hanzi Free-HK-Kai lacks, plus
# the three empty-placeholder codepoints the previous Noto primary
# had (U+3097/U+3098 stay uncovered, as they were in the Noto setup).
subset = (requested - primary) | {0x3000, 0x3099, 0x309A}

# Fallback: Simplified (GB2312) + Japanese kanji (Shift_JIS) + the
# requested set, minus anything in the primary or the subset, plus
# Hangul, jamo and compatibility ideographs.
gb = decode_set("gb2312", range(0xB0, 0xF8), range(0xA1, 0xFF),
                0x4E00, 0x9FFF)
sj = decode_set("shift_jis",
                list(range(0x81, 0xA0)) + list(range(0xE0, 0xFD)),
                list(range(0x40, 0x7F)) + list(range(0x80, 0xFD)),
                0x4E00, 0x9FFF)
hangul = decode_set("euc_kr", range(0xB0, 0xC9), range(0xA1, 0xFF),
                    0xAC00, 0xD7AF)
fallback = ((gb | sj | requested) - primary - subset) | hangul
# Cantonese passage characters neither Free-HK-Kai nor Noto Sans HK
# has: 暓 U+6693, 攋 U+650B, 㩄 U+3A44 (CJK Extension A), 娿 U+5A3F.
# GNU Unifont has all four, so they live in the fallback.
fallback.update(ord(c) for c in "暓攋㩄娿")
fallback.update(range(0x1100, 0x1200))   # Hangul jamo
fallback.update(range(0x3130, 0x3190))   # Hangul compatibility jamo
fallback.update(range(0xF900, 0xFB00))   # CJK compatibility ideographs

def write_ranges(path, cps):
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
    with open(path, "w") as f:
        f.write(",".join((hex(a) + "-" + hex(b)) if a != b else hex(a)
                         for a, b in ranges))

write_ranges(sys.argv[2], primary)
write_ranges(sys.argv[3], subset)
write_ranges(sys.argv[4], fallback)
print("primary glyphs: %d, subset glyphs: %d, fallback glyphs: %d"
      % (len(primary), len(subset), len(fallback)))
PY

# --- 1. Free-HK-Kai (primary) -------------------------------------------
# Output file and variable keep the old "noto" name (see header).
OUT="$HERE/components/muse/fonts/muse_font_cjk_noto_16.c"
npx -y lv_font_conv@1.5.3 --font "$TMP/free-hk-kai-y120.ttf" --size 16 --bpp 4 \
    --format lvgl --lv-font-name muse_font_cjk_noto_16 --no-compress \
    -r "$(cat "$TMP/primary_ranges.txt")" -o "$TMP/font.c"
sed -e 's|#include "lvgl/lvgl.h"|#include "lvgl.h"|' -e "s|$TMP/||g" "$TMP/font.c" > "$OUT"
echo "wrote $OUT"

# --- 2. Noto Sans HK Light subset (the 703 glyphs Free-HK-Kai lacks) -------
OUT="$HERE/components/muse/fonts/muse_font_cjk_noto_light_16.c"
npx -y lv_font_conv@1.5.3 --font "$TMP/noto-light.otf" --size 16 --bpp 4 \
    --format lvgl --lv-font-name muse_font_cjk_noto_light_16 --no-compress \
    -r "$(cat "$TMP/subset_ranges.txt")" -o "$TMP/font_noto_light.c"
sed -e 's|#include "lvgl/lvgl.h"|#include "lvgl.h"|' -e "s|$TMP/||g" "$TMP/font_noto_light.c" > "$OUT"
echo "wrote $OUT"

# --- 3. GNU Unifont fallback (Simplified/Japanese/Korean and the rest) ------
OUT="$HERE/components/muse/fonts/muse_font_cjk_unifont_16.c"
npx -y lv_font_conv@1.5.3 --font "$TMP/unifont.otf" --size 16 --bpp 1 \
    --format lvgl --lv-font-name muse_font_cjk_unifont_16 --no-compress \
    -r "$(cat "$TMP/fallback_ranges.txt")" -o "$TMP/font_unifont.c"
sed -e 's|#include "lvgl/lvgl.h"|#include "lvgl.h"|' -e "s|$TMP/||g" "$TMP/font_unifont.c" > "$OUT"
echo "wrote $OUT"
