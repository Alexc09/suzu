"""Makes the README's header banners, docs/images/suzu-header-light.png and -dark.png (1280 x 320):
the icon at 160, the wordmark "Suzu" and the tagline, as the brand design draws them.

The icon is drawn from the Android foreground layer's path data, so run make_icon.py first.
Needs Google Chrome (headless) to render the page.

usage: python3 -I tool/brand/make_readme_header.py .
"""
import os
import re
import subprocess
import sys
import tempfile

REPO = os.path.abspath(sys.argv[1])
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
FOREGROUND = os.path.join(REPO, 'android/app/src/main/res/drawable/ic_launcher_foreground.xml')
FONTS = os.path.join(REPO, 'assets/fonts')
OUT = os.path.join(REPO, 'docs/images')
TAGLINE = 'A free music player for the songs you own. Offline, no ads, and it understands your music.'

# light and dark: page gradient, text colour, wordmark colour (the bell colour, darker on light),
# outline (the light one has a thin line, so it shows on a white page)
TONES = {
    'light': ('linear-gradient(120deg, oklch(0.99 0.005 250), oklch(0.95 0.025 250))', 'oklch(0.22 0.02 250)', '#e74b00',
              'inset 0 0 0 1px oklch(0.89 0.012 250)'),
    'dark': ('linear-gradient(120deg, oklch(0.22 0.03 260), oklch(0.15 0.03 280))', 'oklch(0.97 0.01 250)', '#ff6200', 'none'),
}


def squircle():
    import math
    pts = []
    for i in range(144):
        a = i / 144 * 2 * math.pi
        c, s = math.cos(a), math.sin(a)
        pts.append('%.2f %.2f' % (54 + 36 * math.copysign(abs(c) ** 0.5, c), 54 + 36 * math.copysign(abs(s) ** 0.5, s)))
    return 'M' + 'L'.join(pts) + 'Z'


def page(tone, bell_path):
    background, text, wordmark, outline = TONES[tone]
    return '''<!doctype html><html><head><meta charset="utf-8"><style>
@font-face { font-family: Figtree; src: url("file://%(fonts)s/Figtree-Variable.ttf"); font-weight: 300 900; }
@font-face { font-family: RobotoFlex; src: url("file://%(fonts)s/RobotoFlex-Variable.ttf"); font-weight: 100 1000; }
html, body { margin: 0; background: transparent; }
.banner { box-sizing: border-box; display: flex; align-items: center; gap: 36px; width: 1280px; height: 320px;
  padding: 0 7%%; border-radius: 18px; overflow: hidden; background: %(background)s; box-shadow: %(outline)s; color: %(text)s; -webkit-font-smoothing: antialiased; }
.banner svg { flex: none; width: 160px; height: 160px; filter: drop-shadow(0 6px 16px oklch(0.2 0.05 250 / .3)); }
.t { display: grid; gap: 14px; min-width: 0; }
.wm { font: 750 88px/1 Figtree, sans-serif; letter-spacing: -.02em; color: %(wordmark)s; }
p { margin: 0; max-width: 34em; text-wrap: balance; font: 500 21px/1.35 RobotoFlex, sans-serif; opacity: .75; }
</style></head><body><div class="banner">
<svg viewBox="18 18 72 72" role="img" aria-label="Suzu"><defs><clipPath id="m"><path d="%(squircle)s"/></clipPath></defs>
<g clip-path="url(#m)"><rect width="108" height="108" fill="#ff6200"/><path fill="#fff" fill-rule="evenodd" d="%(bell)s"/></g></svg>
<div class="t"><div class="wm">Suzu</div><p>%(tagline)s</p></div></div></body></html>''' % {
        'fonts': FONTS, 'background': background, 'outline': outline, 'text': text, 'wordmark': wordmark,
        'squircle': squircle(), 'bell': bell_path, 'tagline': TAGLINE}


def main():
    bell = re.search(r'android:pathData="([^"]+)"', open(FOREGROUND).read()).group(1)
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for tone in TONES:
            html = os.path.join(tmp, tone + '.html')
            with open(html, 'w') as fh:
                fh.write(page(tone, bell))
            png = os.path.join(OUT, 'suzu-header-%s.png' % tone)
            subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
                            '--default-background-color=00000000', '--force-device-scale-factor=1',
                            '--window-size=1280,320', '--screenshot=' + png, 'file://' + html],
                           check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            print('wrote', png)


main()
