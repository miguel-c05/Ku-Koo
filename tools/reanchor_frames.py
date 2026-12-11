"""Recompute the "anchors" metadata of character SpriteFrames (see AnchoredSprite).

Usage (from ku-koo/): python3 ../tools/reanchor_frames.py ./ Assets/Sprites/Characters/*/*_frames.tres
Needs numpy, pillow, scipy. Never edits the images.

Rules: "walk" cycles are anchored on the head (top 15% of the figure), so the head
stays steady; other animations use one anchor per animation (first frame), so painted
motion is kept. Sets whose figure drifts across the canvas keep their existing
feet anchors for non-walk poses. Stray specks are ignored (largest blob only).
"""
import re, sys, numpy as np
from PIL import Image
from scipy import ndimage
ROOT = sys.argv[1]
def meas(path):
    a = np.array(Image.open(ROOT + path[len('res://'):]).convert('RGBA'))[:, :, 3] > 20
    # keep only the figure: the biggest blob (stray specks on the canvases are ignored)
    lab, n = ndimage.label(ndimage.binary_dilation(a, iterations=3))
    big = np.argmax(np.bincount(lab.ravel())[1:]) + 1
    a = a & (lab == big)
    ys, xs = np.nonzero(a); top, bot = ys.min(), ys.max()
    band = a[top:top + int((bot - top) * 0.15)]
    hx = np.nonzero(band)[1].mean()
    return hx, bot, a.shape
def anims(t):
    ids = {i: p for p, i in re.findall(r'path="([^"]+)" id="([^"]+)"', t)}
    out = []
    for m in re.finditer(r'"frames": \[(.*?)\],\s*"loop": \w+,\s*"name": &"(\w+)"', t, re.S):
        out.append((m.group(2), [ids[x] for x in re.findall(r'ExtResource\("([^"]+)"\)', m.group(1))]))
    return out
for f in sys.argv[2:]:
    t = open(f).read()
    old = {p: (float(x), float(y)) for p, x, y in re.findall(r'"(res://[^"]+)": Vector2\(([-\d.]+), ([-\d.]+)\)', t.split('metadata/anchors')[1])}
    A = anims(t)
    paths = sorted({p for _, fr in A for p in fr})
    M = {p: meas(p) for p in paths}
    hx = [M[p][0] for p in paths]
    registered = len({M[p][2] for p in paths}) == 1 and max(hx) - min(hx) < 60
    idle = dict(A).get('idle', A[0][1])[0]
    K = old[idle][0] - M[idle][0]
    new = {}
    def put(anim, p, v):
        v = (round(v[0]), round(v[1]))
        if p in new and new[p] != v:
            new[anim + ':' + p] = v
        else:
            new.setdefault(p, v)
    # walk first so the plain texture key holds the walk value; others may add anim:path keys
    for anim, fr in sorted(A, key=lambda a: a[0] != 'walk'):
        if anim == 'walk' and len(fr) > 1:
            k = K if registered else np.mean([old[p][0] - M[p][0] for p in fr])
            for p in fr: put(anim, p, (M[p][0] + k, M[p][1]))
        elif registered:
            p0 = fr[0]
            for p in fr: put(anim, p, (M[p0][0] + K, M[p0][1]))
        else:
            for p in fr: put(anim, p, old[p])
    s = ', '.join(f'"{p}": Vector2({x}, {y})' for p, (x, y) in new.items())
    t = re.sub(r'metadata/anchors = \{.*\}', lambda _: 'metadata/anchors = {' + s + '}', t)
    open(f, 'w').write(t)
    print(f.split('/')[-1], 'registered' if registered else 'drifting', 'K=%.0f' % K)
    for p, v in new.items(): print('   ', p.split('/')[-1], old.get(p.split(':',1)[-1]) if ':' in p[6:] else old.get(p), '->', v)
