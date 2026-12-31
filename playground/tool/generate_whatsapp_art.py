"""Draws the artwork of the WhatsApp demo into assets/whatsapp/:

  WhatsAppDemoIcons.ttf  the demo's icons, drawn below as strokes and shapes
  wallpaper.png          the drawing behind a chat, from Material Symbols
                         (Apache License 2.0)
  tab_updates.png        the Updates tab's icon, with its green dot
  tab_you.png            the You tab's photo, with its green dot
  assistant.png          the flower on the floating button

Usage: python3 generate_whatsapp_art.py <MaterialSymbolsOutlined variable font>
Needs: pip install picosvg fonttools pillow numpy resvg-py
"""
import io
import math
import os
import random
import sys

import resvg_py
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.reverseContourPen import ReverseContourPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path
from fontTools.ttLib import TTFont
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
from picosvg.svg import SVG

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'whatsapp')
INK, GREEN = '#0A0A0A', '#50A768'
UPM, ASCENT, DESCENT = 960, 760, -200

PHONE = ('M83 47 C90 47 95 51 99 57 L126 97 C131 104 131 108 127 114 L113 138 C110 144 111 150 115 157 '
         'C129 181 150 199 168 207 C174 210 179 210 185 207 L211 193 C217 190 221 191 227 194 L261 218 '
         'C270 224 271 231 267 240 C259 260 240 273 217 273 C150 273 46 170 46 100 C46 72 62 47 83 47 Z')

# Android's icons, 10 units a point around 120, 120.
BUBBLE = 'M22 41 H205 Q227 41 227 64 V177 Q227 200 205 200 H60 Q37 200 37 177 V99 C37 84 32 78 25 68 L13 52 Q9 41 22 41 Z'

# name: (code, units per point, points of the font size it is drawn for,
#        middle x, middle y, stroke in units, stroked paths, filled paths)
ICONS = {
    'phone': (0xE001, 10.67, 24, 157, 160, 18, [PHONE], []),
    'communities': (0xE002, 8.727, 24, 159, 130, 15, [
        'M191 83 A31 36 0 1 1 129 83 A31 36 0 1 1 191 83 Z',
        'M97 102 A20 23 0 1 1 57 102 A20 23 0 1 1 97 102 Z',
        'M261 102 A20 23 0 1 1 221 102 A20 23 0 1 1 261 102 Z',
        'M80 205 C84 175 118 153 159 153 C200 153 234 175 238 205 C239 211 236 213 231 213 L87 213 C82 213 79 211 80 205 Z',
        'M56 205 H34 Q27 205 28 198 C32 174 56 154 92 154',
        'M262 205 H284 Q291 205 290 198 C286 174 262 154 226 154'], []),
    'chats': (0xE003, 8.727, 24, 160, 133, 0, [], [
        'M127 35 C186 35 234 73 234 121 C234 169 186 207 127 207 C125 207 123 207 121 207 C102 218 83 227 66 231 '
        'C56 234 48 230 52 222 C57 212 65 202 71 194 C40 179 20 152 20 121 C20 73 68 35 127 35 Z',
        'M193 35 C253 37 300 72 300 121 C300 151 282 176 255 191 C260 203 266 213 270 220 C274 229 268 234 258 231 '
        'C238 226 218 216 196 204 C232 188 251 156 251 121 C251 84 228 52 193 35 Z']),
    'voiceCall': (0xE004, 17.78, 16, 148, 160, 20, ['M183 131 L260 54', 'M192 52 H262 V122'], [
        'M70 45 C85 45 90 50 95 58 L120 97 C125 105 125 110 120 117 L103 142 C115 165 140 190 168 207 L190 190 '
        'C197 185 204 185 211 190 L255 220 C265 227 266 235 262 246 C255 265 235 278 212 278 C130 278 30 180 30 95 '
        'C30 65 45 45 70 45 Z']),
    'photo': (0xE005, 17.78, 16, 163, 161, 0, [], [
        'M65 78 H84 C95 78 101 73 107 66 C116 55 124 50 137 50 H189 C202 50 210 55 219 66 C225 73 231 78 242 78 H261 '
        'C283 78 296 91 296 113 V237 C296 259 283 272 261 272 H65 C43 272 30 259 30 237 V113 C30 91 43 78 65 78 Z '
        'M163 103 A63 63 0 1 0 163 229 A63 63 0 1 0 163 103 Z M163 126 A40 40 0 1 1 163 206 A40 40 0 1 1 163 126 Z']),
    'stickerFilled': (0xE006, 17.78, 16, 141, 186, 0, [], [
        'M110 75 H172 C222 75 251 105 251 150 V158 C251 168 243 172 235 173 C180 177 142 185 134 260 C132 285 125 297 105 297 '
        'C60 297 30 265 30 215 V155 C30 105 60 75 110 75 Z',
        'M251 203 C247 250 207 292 158 296 C154 296 153 293 153 288 C157 230 170 213 225 205 C238 203 251 197 251 203 Z']),
    'ticks': (0xE007, 15, 16, 152, 122, 20, ['M31 139 L85 194 L200 47', 'M140 172 L162 194 L275 47'], []),
    'sticker': (0xE008, 12.63, 24, 157, 153, 17, [
        'M125 47 H190 C240 47 263 78 263 115 V150 C263 170 255 185 243 197 L205 235 C190 250 175 258 155 258 H125 '
        'C75 258 51 230 51 185 V120 C51 75 80 47 125 47 Z',
        'M263 158 C262 167 255 167 245 167 C195 167 170 185 170 240 C170 250 168 257 160 258'], []),
    'camera': (0xE009, 11.43, 24, 162, 137, 17, [
        'M61 68 H95 C104 68 110 64 115 58 L124 48 C128 43 133 42 139 42 H185 C191 42 196 43 200 48 L209 58 C214 64 220 68 229 68 '
        'H263 C277 68 285 76 285 90 V210 C285 224 277 232 263 232 H61 C47 232 39 224 39 210 V90 C39 76 47 68 61 68 Z',
        'M162 97 A50 50 0 1 0 162 197 A50 50 0 1 0 162 97 Z'], ['M238 95 A13 13 0 1 0 238 121 A13 13 0 1 0 238 95 Z']),
    'mic': (0xE00A, 12.8, 24, 117, 165, 17, ['M50 157 C50 197 80 230 117 230 C154 230 184 197 184 157', 'M117 230 V270'], [
        'M117 55 C140 55 158 73 158 96 V164 C158 187 140 205 117 205 C94 205 76 187 76 164 V96 C76 73 94 55 117 55 Z']),
    'forward': (0xE00B, 12, 24, 153, 138, 0, [], [
        'M152 70 C152 60 162 57 169 63 L238 127 C245 134 245 142 238 149 L169 213 C162 219 152 216 152 206 V175 '
        'C120 175 100 180 85 207 C79 218 64 217 64 203 C64 145 100 108 152 103 Z']),
    'plus': (0xE00C, 10, 24, 120, 120, 17, ['M120 33 V207', 'M33 120 H207'], []),
    'play': (0xE00D, 10, 24, 112, 120, 0, [], [
        'M50 40 C50 26 62 20 74 27 L196 104 C208 112 208 128 196 136 L74 213 C62 220 50 214 50 200 Z']),
    # The menu of the list.
    'select': (0xE010, 10, 24, 120, 120, 14, [
        'M197 120 A77 77 0 1 1 43 120 A77 77 0 1 1 197 120 Z', 'M88 122 L111 146 L152 92'], []),
    'readAll': (0xE011, 10, 24, 120, 128, 14, [
        'M60 50 H180 Q206 50 206 76 V138 Q206 164 180 164 H124 L84 200 Q78 205 78 197 V164 H60 Q34 164 34 138 V76 Q34 50 60 50 Z',
        'M92 108 L113 131 L150 82'], []),
    'leave': (0xE012, 10, 24, 122, 120, 14, [
        'M122 45 H72 Q48 45 48 69 V171 Q48 195 72 195 H122', 'M106 120 H200', 'M164 83 L201 120 L164 157'], []),
    # Android's icons, in lines two points wide.
    'chatsAndroid': (0xE013, 10, 24, 118, 120, 0, [], [
        f'{BUBBLE} M85 89 A10 10 0 0 0 85 110 H179 A10 10 0 0 0 179 89 Z M85 129 A10 10 0 0 0 85 150 H143 A10 10 0 0 0 143 129 Z']),
    'newChat': (0xE014, 10, 24, 118, 120, 0, [], [
        f'{BUBBLE} M120 90 V108 H102 A10 10 0 0 0 102 129 H120 V147 A10 10 0 0 0 141 147 V129 H159 A10 10 0 0 0 159 108 H141 V90 '
        'A10 10 0 0 0 120 90 Z']),
    'communitiesAndroid': (0xE018, 10, 24, 120, 120, 21, [
        'M150 80 A30 30 0 1 1 90 80 A30 30 0 1 1 150 80 Z', 'M55 100 A20 20 0 1 1 15 100 A20 20 0 1 1 55 100 Z',
        'M225 100 A20 20 0 1 1 185 100 A20 20 0 1 1 225 100 Z', 'M60 189 V173 C60 152 84 138 120 138 C156 138 180 152 180 173 V189 Z',
        'M31 143 C8 146 -6 156 -6 173 V189 H29', 'M209 143 C232 146 246 156 246 173 V189 H211'], []),
    'callAndroid': (0xE019, 10, 24, 120, 120, 21, [
        'M40 52 C45 131 115 195 188 200', 'M40 52 Q40 40 52 40 H68 Q77 40 78 50 L80 69 Q80 76 75 82 L55 102',
        'M188 200 Q199 200 199 188 V173 Q199 164 189 163 L169 161 Q160 161 154 167 L135 186'], []),
    'cameraAndroid': (0xE01A, 10, 24, 120, 120, 21, [
        'M155 129 A35 35 0 1 1 85 129 A35 35 0 1 1 155 129 Z',
        'M43 59 H63 Q70 59 75 54 L84 44 Q88 41 94 41 H146 Q152 41 156 44 L165 54 Q170 59 177 59 H197 Q211 59 211 73 V185 Q211 199 197 199 '
        'H43 Q29 199 29 185 V73 Q29 59 43 59 Z'], []),
    'searchAndroid': (0xE01B, 10, 24, 120, 120, 21, ['M152 97 A55 55 0 1 1 42 97 A55 55 0 1 1 152 97 Z', 'M136 136 L199 199'], []),
    'archiveAndroid': (0xE01C, 10, 24, 120, 120, 20, [
        'M41 72 V61 Q41 56 43 52 L51 43 Q55 40 60 40 H180 Q185 40 189 43 L197 52 Q199 56 199 61 V72',
        'M41 72 H199 V188 Q199 199 188 199 H52 Q41 199 41 188 Z', 'M120 113 V166', 'M94 143 L120 169 L146 143'], []),
    'ticksAndroid': (0xE01D, 10, 16, 120, 120, 14, ['M48 127 L78 161 L150 78', 'M117 153 L125 161 L192 78'], []),
    'videoAndroid': (0xE01E, 10, 24, 125, 120, 21, [
        'M42 50 H157 Q169 50 169 62 V178 Q169 190 157 190 H42 Q29 190 29 178 V62 Q29 50 42 50 Z'], [
        'M169 110 L213 71 Q221 66 221 76 V164 Q221 174 213 169 L169 130 Z']),
    'stickersAndroid': (0xE01F, 10, 24, 120, 120, 21, [
        'M86 29 H154 Q211 29 211 86 V123 Q211 136 202 144 L149 201 Q140 211 128 211 H86 Q29 211 29 154 V86 Q29 29 86 29 Z',
        'M206 135 H174 Q130 135 130 179 V209'], [
        'M80 134 H151 C137 141 129 153 126 166 C101 168 80 155 71 144 Q67 134 80 134 Z',
        'M100 88 A16 16 0 1 1 68 88 A16 16 0 1 1 100 88 Z', 'M170 88 A16 16 0 1 1 138 88 A16 16 0 1 1 170 88 Z']),
    'clipAndroid': (0xE020, 10, 24, 120, 120, 20, [
        'M173 66 V156 C173 186 149 209 120 209 C90 209 67 186 67 156 V66 C67 47 83 31 102 31 C121 31 138 47 138 66 V152 '
        'C138 162 130 170 120 170 C110 170 102 162 102 152 V66'], []),
    'sendAndroid': (0xE021, 10, 24, 120, 120, 0, [], [
        'M31 59 Q31 38 49 45 L198 109 Q218 120 198 131 L49 195 Q31 202 31 181 V142 L112 120 L31 98 Z']),
    'forwardAndroid': (0xE022, 10, 24, 120, 120, 23, [
        'M33 181 V157 Q33 113 76 113 H155', 'M111 65 L161 113 L111 161', 'M162 65 L210 113 L162 161'], []),
    # Android's tails: a bubble's upper corner is at 12, 6 of the 24 points.
    'tailSentAndroid': (0xE016, 10, 24, 120, 120, 0, [], ['M60 60 H204 Q216 60 208 69 L120 160 H60 Z']),
    'tailReceivedAndroid': (0xE017, 10, 24, 120, 120, 0, [], ['M180 60 H36 Q24 60 32 69 L120 160 H180 Z']),
    # The tails of a bubble. Its lower corner (right for a message sent, left
    # for one received) is at 14, 20 (or 10, 20) of the icon's 24 points.
    'tailSent': (0xE00E, 10, 24, 180, 120, 0, [], [
        'M200 60 C202 105 218 155 254 184 C260 190 256 196 248 195 C200 192 155 178 123 157 L130 60 Z']),
    'tailReceived': (0xE00F, 10, 24, 220, 120, 0, [], [
        'M200 60 C198 105 182 155 146 184 C140 190 144 196 152 195 C200 192 245 178 277 157 L270 60 Z']),
}


# How wide these icons are, in points of their size: a tab's badge sits at the
# icon's edge, and the phone's stands clear of it; the sticker is a character
# before its word.
ROOM = {'phone': 33.5, 'stickerFilled': 13.8}

# Wider than their size, and drawn past it on both sides.
WIDE = {'communitiesAndroid'}


def outlines(stroke, strokes, fills):
    """The icon's shapes as filled outlines, strokes and all."""
    body = ''.join(f'<path d="{d}" fill="none" stroke="black" stroke-width="{stroke}" stroke-linecap="round" '
                   f'stroke-linejoin="round"/>' for d in strokes)
    body += ''.join(f'<path d="{d}" fill="black"/>' for d in fills)
    svg = SVG.fromstring(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 330 330">{body}</svg>').topicosvg()
    return [s.as_path().d for s in svg.shapes()]


def icon_font():
    glyphs, metrics, cmap = {}, {}, {}
    empty = TTGlyphPen(None)
    glyphs['.notdef'], metrics['.notdef'] = empty.glyph(), (UPM, 0)
    icons = {**ICONS, 'updates': (0xE015, 12, 24, 157, 149, 25, updates_android(), [])}
    for name, (code, per_point, size, cx, cy, stroke, strokes, fills) in icons.items():
        k = UPM / size / per_point  # font units for one drawing unit
        pen = TTGlyphPen(None)
        paths = outlines(stroke, strokes, fills)
        # As wide as the font size, or as the icon where that is wider.
        bounds = []
        for d in paths:
            b = BoundsPen(None)
            parse_path(d, b)
            bounds.append(b.bounds)
        reach = max(max(abs(b[0] - cx), abs(b[2] - cx)) for b in bounds) * k
        half = UPM / 2 if name in WIDE else max(ROOM.get(name, size) / size * UPM / 2, reach + 20)
        middle = (ASCENT + DESCENT) / 2
        flip = TransformPen(Cu2QuPen(ReverseContourPen(pen), 0.6), (k, 0, 0, -k, half - cx * k, middle + cy * k))
        for d in paths:
            parse_path(d, flip)
        glyphs[name] = pen.glyph()
        metrics[name] = (round(half * 2), 0)
        cmap[code] = name
    fb = FontBuilder(UPM, isTTF=True)
    fb.setupGlyphOrder(list(glyphs))
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    glyf = fb.font['glyf']
    fb.setupHorizontalMetrics({n: (w, getattr(glyf[n], 'xMin', 0) or 0) for n, (w, _) in metrics.items()})
    fb.setupHorizontalHeader(ascent=ASCENT, descent=DESCENT)
    fb.setupNameTable({'familyName': 'WhatsAppDemoIcons', 'styleName': 'Regular', 'psName': 'WhatsAppDemoIcons',
                       'fullName': 'WhatsAppDemoIcons'})
    fb.setupOS2(sTypoAscender=ASCENT, sTypoDescender=DESCENT, sTypoLineGap=0, usWinAscent=ASCENT, usWinDescent=-DESCENT)
    fb.setupPost()
    fb.save(os.path.join(OUT, 'WhatsAppDemoIcons.ttf'))


def render(svg, width):
    return Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg, width=width)))).convert('RGBA')


def arc(cx, cy, r, a0, a1):
    p = [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in (a0, a1)]
    return f'M{p[0][0]:.2f} {p[0][1]:.2f} A{r} {r} 0 0 1 {p[1][0]:.2f} {p[1][1]:.2f}'


def updates():
    """A ring in a speech bubble of three strokes, around 157, 149."""
    c, r = 157, 114
    x = lambda a: (c + r * math.cos(math.radians(a)), 149 + r * math.sin(math.radians(a)))
    x0, y0 = x(116)
    x1, y1 = x(151)
    tail = (f'{arc(c, 149, r, 58, 116)} L{x0 - 38:.1f} {y0 + 11:.1f} Q{x0 - 57:.1f} {y0 + 14:.1f} {x0 - 54:.1f} {y0 - 4:.1f} '
            f'L{x1:.1f} {y1:.1f} A{r} {r} 0 0 1 {x(213)[0]:.1f} {x(213)[1]:.1f}')
    return [f'M{c + 72} 149 A72 72 0 1 1 {c - 72} 149 A72 72 0 1 1 {c + 72} 149 Z',
            arc(c, 149, r, 239, 291), arc(c, 149, r, 341, 393), tail]


def updates_android():
    """The same on Android, its strokes of one length."""
    c, r = 157, 110
    x = lambda a: f'{c + r * math.cos(math.radians(a)):.1f} {149 + r * math.sin(math.radians(a)):.1f}'
    return [f'M{c + 60} 149 A60 60 0 1 1 {c - 60} 149 A60 60 0 1 1 {c + 60} 149 Z',
            arc(c, 149, r, 240, 301), arc(c, 149, r, 333, 387),
            f'{arc(c, 149, r, 60, 117)} L73 254 Q51 259 54 241 L{x(150)} A{r} {r} 0 0 1 {x(214)}']


def tab_updates():
    # 26 points square.
    paths = ''.join(f'<path d="{d}"/>' for d in updates())
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="27 19 260 260"><mask id="m"><rect width="400" height="400" fill="white"/>'
           f'<circle cx="240" cy="67" r="45" fill="black"/></mask><g mask="url(#m)" fill="none" stroke="{INK}" stroke-width="17" stroke-linecap="round" '
           f'stroke-linejoin="round">{paths}</g><circle cx="240" cy="67" r="29" fill="{GREEN}"/></svg>')
    render(svg, 78).save(os.path.join(OUT, 'tab_updates.png'))


def tab_you(photo):
    # The photo 28 points across, the dot over its upper right.
    k = 12
    im = Image.new('RGBA', (32 * k, 32 * k))
    face = Image.open(photo).convert('RGB').resize((28 * k, 28 * k), Image.LANCZOS)
    mask = Image.new('L', im.size, 0)
    d = ImageDraw.Draw(mask)
    d.ellipse((1 * k, 3 * k, 29 * k, 31 * k), fill=255)
    d.ellipse((17.4 * k, -0.4 * k, 32 * k, 14.2 * k), fill=0)
    layer = Image.new('RGBA', im.size)
    layer.paste(face, (1 * k, 3 * k))
    im = Image.composite(layer, im, mask)
    ImageDraw.Draw(im).ellipse((19 * k, 1.2 * k, 30.4 * k, 12.6 * k), fill=GREEN)
    im.resize((96, 96), Image.LANCZOS).save(os.path.join(OUT, 'tab_you.png'))


def assistant():
    # Seven petals in a ring, each turned the same way, 30 points square.
    petals = ''.join(
        f'<g transform="rotate({360 / 7 * i:.2f} 150 150)"><ellipse cx="150" cy="51" rx="29" ry="45" '
        f'transform="rotate(-38 150 51)"/></g>' for i in range(7))
    svg = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 300"><defs>'
           '<linearGradient id="g" gradientUnits="userSpaceOnUse" x1="170" y1="10" x2="130" y2="290">'
           '<stop offset="0" stop-color="#D560F2"/><stop offset=".5" stop-color="#9A5CF6"/>'
           '<stop offset="1" stop-color="#5146FA"/></linearGradient>'
           f'<mask id="m"><g fill="white">{petals}</g></mask></defs>'
           '<rect width="300" height="300" fill="url(#g)" mask="url(#m)"/></svg>')
    render(svg, 90).save(os.path.join(OUT, 'assistant.png'))


DOODLES = ('cake ice_cream local_pizza icecream lunch_dining local_cafe bakery_dining pedal_bike directions_car '
           'train beach_access headphones guitar_acoustic piano mic palette brush design_services '
           'photo_camera videocam movie theaters sports_esports sports_soccer sports_basketball sports_tennis '
           'cruelty_free potted_plant local_florist park forest eco sunny cloud bedtime ac_unit bolt '
           'home cottage storefront castle lightbulb key lock alarm hourglass_empty watch calendar_month schedule '
           'mail send favorite star mood sentiment_very_satisfied celebration redeem toys extension '
           'menu_book school science biotech calculate explore map luggage backpack anchor '
           'shopping_bag shopping_cart diamond checkroom eyeglasses savings weather_snowy '
           'set_meal nutrition egg_alt ramen_dining wine_bar emoji_food_beverage').split()


# How wide the wallpaper's lines are, in points.
LINE = 1.1


def wallpaper(font_path):
    """Doodles in one line width, thrown at random and never touching."""
    rnd = random.Random(11)
    names = {n: chr(c) for c, n in TTFont(font_path).getBestCmap().items()}
    # Two pixels a point: lines this pale gain nothing from a third.
    k, w, h = 2, 440, 960
    page = Image.new('L', (w * k, h * k), 0)
    # Where a mark stands, itself and what it encloses, a quarter the size.
    q = 4
    taken = Image.new('L', (page.width // q, page.height // q), 0)

    def stamp(mark):
        """The mark's silhouette and the same with a margin around it."""
        edge = 5
        small = mark.resize((max(1, mark.width // q), max(1, mark.height // q)), Image.BOX)
        room = Image.new('L', (small.width + 2 * edge, small.height + 2 * edge), 0)
        room.paste(small.point(lambda v: 255 if v > 4 else 0), (edge, edge))
        ImageDraw.floodfill(room, (0, 0), 128)
        solid = room.point(lambda v: 0 if v == 128 else 255)
        return mark, solid, solid.filter(ImageFilter.MaxFilter(3))

    def put(made, cx, cy):
        mark, solid, grown = made
        x, y = cx // q - solid.width // 2, cy // q - solid.height // 2
        spot = (x, y, x + solid.width, y + solid.height)
        if ImageChops.multiply(grown, taken.crop(spot)).getbbox():
            return False
        taken.paste(ImageChops.lighter(taken.crop(spot), solid), spot[:2])
        x, y = x * q + (solid.width * q - mark.width) // 2, y * q + (solid.height * q - mark.height) // 2
        area = (x, y, x + mark.width, y + mark.height)
        page.paste(ImageChops.lighter(page.crop(area), mark), (x, y))
        return True

    def symbol(name, size, turn):
        font = ImageFont.truetype(font_path, size * k)
        # The font's lines are a 48th of its size at weight 100 and three times
        # that at 400: the weight that draws them LINE points wide.
        weight = 100 + 150 * (LINE * 48 / size - 1)
        font.set_variation_by_axes([0, 0, 48, max(100, min(700, round(weight)))])
        side = round(size * k * 1.5)
        im = Image.new('L', (side, side), 0)
        ImageDraw.Draw(im).text((side / 2, side / 2), names[name], font=font, fill=255, anchor='mm')
        return im.rotate(turn, Image.BICUBIC)

    def small(kind):
        s = 14 * k
        im = Image.new('L', (s * 4, s * 4), 0)
        d = ImageDraw.Draw(im)
        c, lw = s * 2, round(LINE * k * 4)
        if kind == 'ring':
            r = rnd.choice((2.6, 3.4, 4.6)) * k * 4
            d.ellipse((c - r, c - r, c + r, c + r), outline=255, width=lw)
        elif kind == 'spark':
            r, q = 6 * k * 4, 1.7 * k * 4
            pts = []
            for i in range(8):
                a, m = math.pi / 4 * i, r if i % 2 == 0 else q
                pts.append((c + m * math.cos(a), c + m * math.sin(a)))
            d.line(pts + pts[:2], fill=255, width=lw, joint='curve')
        else:
            a, b = 6 * k * 4, 2.2 * k * 4
            d.rounded_rectangle((c - a, c - b, c + a, c + b), b, outline=255, width=lw)
        return im.resize((s, s), Image.LANCZOS).rotate(rnd.uniform(-40, 40) if kind == 'spark' else 0, Image.BICUBIC)

    deck = []
    for size, tries in ((52, 80), (44, 140), (34, 300), (24, 420)):
        for _ in range(tries):
            if not deck:
                deck = [n for n in DOODLES if n in names]
                rnd.shuffle(deck)
            made = stamp(symbol(deck[-1], size + rnd.randint(-3, 3), rnd.uniform(-28, 28)))
            if any(put(made, rnd.randint(0, page.width), rnd.randint(0, page.height)) for _ in range(40)):
                deck.pop()
    for _ in range(900):
        made = stamp(small(rnd.choice(('ring', 'ring', 'spark', 'dash'))))
        any(put(made, rnd.randint(0, page.width), rnd.randint(0, page.height)) for _ in range(40))
    paper = Image.new('RGB', page.size, '#F4F1EC')
    paper.paste(Image.new('RGB', page.size, '#E8E0D4'), (0, 0), page)
    paper.quantize(24, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(
        os.path.join(OUT, 'wallpaper.png'), optimize=True)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    icon_font()
    tab_updates()
    tab_you(os.path.join(OUT, 'you.jpg'))
    assistant()
    if len(sys.argv) > 1:
        wallpaper(sys.argv[1])
