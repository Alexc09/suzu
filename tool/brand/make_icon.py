"""Builds Suzu's "Bell on a cord" icon from the design's numbers (tonal-brand.js SuzuBrand.ICONS 'cord').

Writes the Android vector drawables (path data with the band and slit already cut out, since
vector drawables have no masks), the legacy PNG mipmaps, and preview PNGs of every layer, mask,
the themed icon and the notification icon.

usage: uv run --no-project --with skia-python python tool/brand/make_icon.py . <preview folder>
"""
import os
import sys

import skia

REPO, OUT = sys.argv[1], sys.argv[2]
RES = os.path.join(REPO, 'android/app/src/main/res')
BELL = 0xFFFF6200  # Bright orange: the bell and cord
TILE = 0xFFFFFFFF  # white: the background, seen through the band and slit


def f(v):  # the design rounds every number to 2 decimals
    return round(v + 0.0, 2)


# ---- the shape on the 108 grid (tonal-brand.js) ----
CX, CY, R = 54, 64, 19
LR, LW = R * 0.24, R * 0.16
LOOP_CY = f(CY - R - LR * 0.85)
LOOP_TOP = CY - R - LR * 0.85 - LR - LW / 2


def stroke(path, width, cap):
    paint = skia.Paint(Style=skia.Paint.kStroke_Style, StrokeWidth=width, StrokeCap=cap)
    out = skia.Path()
    # a high resolution scale keeps skia's stroke outline close to the true curve
    paint.getFillPath(path, out, None, 64)
    return out


def union(*paths):
    out = paths[0]
    for p in paths[1:]:
        out = skia.Op(out, p, skia.PathOp.kUnion_PathOp)
    return out


def bell_path():
    cord = skia.Path()
    cord.moveTo(54, -4)
    cord.lineTo(54, f(LOOP_TOP + 0.6))
    cord = stroke(cord, 3.2, skia.Paint.kRound_Cap)

    # the loop: a ring, drawn as two exact circles rather than a stroked one
    outer, inner = skia.Path(), skia.Path()
    outer.addCircle(f(CX), LOOP_CY, f(LR) + f(LW) / 2)
    inner.addCircle(f(CX), LOOP_CY, f(LR) - f(LW) / 2)
    loop = skia.Op(outer, inner, skia.PathOp.kDifference_PathOp)

    body = skia.Path()
    body.addCircle(CX, CY, R)

    band = skia.Path()
    band.moveTo(f(CX - R * 0.97), f(CY - R * 0.12))
    band.quadTo(f(CX), f(CY + R * 0.12), f(CX + R * 0.97), f(CY - R * 0.12))
    band = stroke(band, f(R * 0.12), skia.Paint.kButt_Cap)

    y, h, w, hr = CY + R * 0.56, R * 0.42, R * 0.13, R * 0.14
    bar = skia.Path()
    bar.moveTo(f(CX - h), f(y))
    bar.lineTo(f(CX + h), f(y))
    slit = stroke(bar, f(w), skia.Paint.kButt_Cap)
    for x in (CX - h, CX + h):
        dot = skia.Path()
        dot.addCircle(f(x), f(y), f(hr))
        slit = union(slit, dot)

    solid = skia.Op(body, union(band, slit), skia.PathOp.kDifference_PathOp)
    return union(cord, loop, solid)


def svg_data(path, scale=1.0, dx=0.0, dy=0.0):
    """Path data in Android's pathData syntax (absolute commands, 3 decimals)."""
    def p(pt):
        return '%s,%s' % (fmt(pt.x() * scale + dx), fmt(pt.y() * scale + dy))

    def fmt(v):
        s = ('%.3f' % v).rstrip('0').rstrip('.')
        return '0' if s == '-0' else s

    out = []
    it = skia.Path.Iter(path, False)
    while True:
        verb, pts = it.next()
        if verb == skia.Path.kDone_Verb:
            break
        if verb == skia.Path.kMove_Verb:
            out.append('M' + p(pts[0]))
        elif verb == skia.Path.kLine_Verb:
            out.append('L' + p(pts[1]))
        elif verb == skia.Path.kQuad_Verb:
            out.append('Q' + p(pts[1]) + ' ' + p(pts[2]))
        elif verb == skia.Path.kConic_Verb:
            # vector drawables have no conics: turn each into quads
            quads = skia.Path.ConvertConicToQuads(pts[0], pts[1], pts[2], it.conicWeight(), 2)
            for i in range(1, len(quads), 2):
                out.append('Q' + p(quads[i]) + ' ' + p(quads[i + 1]))
        elif verb == skia.Path.kCubic_Verb:
            out.append('C' + p(pts[1]) + ' ' + p(pts[2]) + ' ' + p(pts[3]))
        elif verb == skia.Path.kClose_Verb:
            out.append('Z')
    return ''.join(out)


SHAPE = bell_path()
assert SHAPE.getFillType() == skia.PathFillType.kEvenOdd  # the vectors say evenOdd
NOTIF_SCALE, NOTIF_DX, NOTIF_DY = 0.38, -8.52, -8.9  # small(): matrix(.38 0 0 .38 -8.52 -8.9)

# ---- Android vector drawables ----
HEADER = '<?xml version="1.0" encoding="utf-8"?>\n'
FG_NOTE = ('<!-- Suzu\'s icon, "Bell on a cord": a Bright orange bell with its band and slit cut out, on the 108 dp\n'
           '     adaptive-icon grid. All of the bell is inside the 66 dp safe circle; only the cord runs\n'
           '     past it to the top edge, so the launcher\'s mask cuts it. -->\n')


def vector(size, viewport, data, color, note):
    return (HEADER + note +
            '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
            '    android:width="%sdp"\n    android:height="%sdp"\n'
            '    android:viewportWidth="%s"\n    android:viewportHeight="%s">\n'
            '    <path\n        android:fillColor="%s"\n        android:fillType="evenOdd"\n        android:pathData="%s" />\n'
            '</vector>\n') % (size, size, viewport, viewport, color, data)


def write(rel, text):
    path = os.path.join(RES, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w') as fh:
        fh.write(text)


data108 = svg_data(SHAPE)
write('drawable/ic_launcher_foreground.xml', vector(108, 108, data108, '#FFFF6200', FG_NOTE))
write('drawable/ic_launcher_monochrome.xml', vector(108, 108, data108, '#FFFFFFFF',
      '<!-- The themed icon (Android 13+): the same bell in one colour, band and slit cut out.\n'
      '     Android colours it from the wallpaper. -->\n'))
write('drawable/ic_notification.xml', vector(24, 24, svg_data(SHAPE, NOTIF_SCALE, NOTIF_DX, NOTIF_DY), '#FFFFFFFF',
      '<!-- The notification icon: Suzu\'s bell in white at 0.38 scale on the 24 dp grid; the cord\n'
      '     runs off the top. Used by the music, analysis and chords notifications. -->\n'))
write('values/ic_launcher_colors.xml', HEADER +
      '<resources>\n    <!-- The icon\'s background: white, under the Bright orange bell. -->\n'
      '    <color name="ic_launcher_background">#FFFFFF</color>\n</resources>\n')
write('mipmap-anydpi-v26/ic_launcher.xml', HEADER +
      '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
      '    <background android:drawable="@color/ic_launcher_background" />\n'
      '    <foreground android:drawable="@drawable/ic_launcher_foreground" />\n'
      '    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />\n'
      '</adaptive-icon>\n')


# ---- rendering ----
def squircle():
    import math
    p = skia.Path()
    n = 720
    for i in range(n):
        a = i / n * 2 * math.pi
        c, s = math.cos(a), math.sin(a)
        x = 54 + 36 * math.copysign(abs(c) ** 0.5, c)
        y = 54 + 36 * math.copysign(abs(s) ** 0.5, s)
        (p.moveTo if i == 0 else p.lineTo)(x, y)
    p.close()
    return p


def circle():
    p = skia.Path()
    p.addCircle(54, 54, 36)
    return p


def rounded():
    p = skia.Path()
    p.addRRect(skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(18, 18, 72, 72), 16, 16))
    return p


MASKS = {'circle': circle(), 'squircle': squircle(), 'rounded': rounded()}


def render(px, draw, bg=None):
    surface = skia.Surface(px, px)
    canvas = surface.getCanvas()
    canvas.clear(bg if bg is not None else skia.ColorTRANSPARENT)
    draw(canvas)
    return surface.makeImageSnapshot()


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, skia.kPNG)


def fill(color):
    return skia.Paint(Color=color, AntiAlias=True)


def icon(canvas, px, mask, fg=BELL, bgc=TILE, seen=True):
    """The whole icon through a launcher mask: the 72 dp seen part (18–90) fills px."""
    canvas.save()
    if seen:
        canvas.scale(px / 72, px / 72)
        canvas.translate(-18, -18)
    else:
        canvas.scale(px / 108, px / 108)
    if mask is not None:
        canvas.clipPath(mask, doAntiAlias=True)
    canvas.drawRect(skia.Rect.MakeWH(108, 108), fill(bgc))
    canvas.drawPath(SHAPE, fill(fg))
    canvas.restore()


# legacy mipmaps (API 24–25): a rounded square, 2 dp in from the 48 dp edge, like Android
# Studio's legacy icons
LEGACY = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
for density, px in LEGACY.items():
    inset = px * 2 / 48

    def draw(c, px=px, inset=inset):
        c.translate(inset, inset)
        icon(c, px - 2 * inset, MASKS['rounded'])
    save(render(px, draw), os.path.join(RES, 'mipmap-%s/ic_launcher.png' % density))

# previews
P = 432
GRID = skia.Paint(Style=skia.Paint.kStroke_Style, StrokeWidth=0.5, AntiAlias=True)


def grid(c):
    for color, shape in ((0xFFE5484D, skia.Rect.MakeXYWH(0.25, 0.25, 107.5, 107.5)),
                         (0xFF3B82F6, skia.Rect.MakeXYWH(18, 18, 72, 72))):
        GRID.setColor(color)
        c.drawRect(shape, GRID)
    GRID.setColor(0xFF16A34A)
    c.drawCircle(54, 54, 33, GRID)


def layer(draw_body, bg):
    def d(c):
        c.scale(P / 108, P / 108)
        draw_body(c)
        grid(c)
    return render(P, d, bg)


save(layer(lambda c: c.drawRect(skia.Rect.MakeWH(108, 108), fill(TILE)), 0xFF3A3A3A), os.path.join(OUT, 'layer-background.png'))
save(layer(lambda c: c.drawPath(SHAPE, fill(BELL)), 0xFF3A3A3A), os.path.join(OUT, 'layer-foreground.png'))
save(layer(lambda c: (c.drawRect(skia.Rect.MakeWH(108, 108), fill(TILE)), c.drawPath(SHAPE, fill(BELL))), 0xFF3A3A3A),
     os.path.join(OUT, 'layer-together.png'))
save(layer(lambda c: c.drawPath(SHAPE, fill(0xFF2E3440)), 0xFFFFFFFF), os.path.join(OUT, 'layer-monochrome.png'))
for name, mask in MASKS.items():
    save(render(P, lambda c, m=mask: icon(c, P, m)), os.path.join(OUT, 'mask-%s.png' % name))
# themed icon (Android 13+): the system tints the one-colour layer; example colours as in the design
for tone, bgc, fgc in (('light', 0xFFDCE8F5, 0xFF1F4F7A), ('dark', 0xFF2B2F45, 0xFFD3DBFF)):
    save(render(P, lambda c, b=bgc, g=fgc: icon(c, P, MASKS['circle'], fg=g, bgc=b)),
         os.path.join(OUT, 'themed-%s.png' % tone))


def notif(px, bg):
    def d(c):
        c.scale(px / 24, px / 24)
        c.clipRect(skia.Rect.MakeWH(24, 24))
        c.translate(NOTIF_DX, NOTIF_DY)
        c.scale(NOTIF_SCALE, NOTIF_SCALE)
        c.drawPath(SHAPE, fill(0xFFFFFFFF))
    return render(px, d, bg)


save(notif(192, 0xFF20232B), os.path.join(OUT, 'notification-192.png'))
save(notif(24, 0xFF20232B), os.path.join(OUT, 'notification-24.png'))
save(notif(48, 0xFF20232B), os.path.join(OUT, 'notification-48.png'))
print('foreground path: %d chars, notification path: %d chars' % (len(data108), len(svg_data(SHAPE, NOTIF_SCALE, NOTIF_DX, NOTIF_DY))))
