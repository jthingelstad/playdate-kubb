# Cut filmed self-test frames into one reel (tools/film.sh runs this).
# The Simulator writes every frame of a scenario run with film=1 as
# <dir>/<scenario>-f00001.png and on, at the scripted input's 50 frames a
# second. REEL lists what plays, in order: (scenario, first, last) plays those
# frames; (scenario, frame, seconds, 'hold') holds one frame as a still.
# Writes <dir>/reel/r00001.png and on; ffmpeg encodes them.
# python3 tools/film.py <dir>
import os
import shutil
import sys

FPS = 50

REEL = [
    ('title', 1, 2.0, 'hold'),
    ('match-opening', 1, 1.8, 'hold'),    # Ash takes the Playdate
    ('match-opening', 2, 1500),           # two timed throws and the hand-off to Birch
    ('title', 1, 1.5, 'hold'),
]

SCENES = sorted({item[0] for item in REEL})


def main(src):
    out = os.path.join(src, 'reel')
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    n = 0

    def put(scene, f):
        nonlocal n
        n += 1
        shutil.copyfile(os.path.join(src, '%s-f%05d.png' % (scene, f)), os.path.join(out, 'r%05d.png' % n))

    for item in REEL:
        if len(item) == 4:
            scene, f, secs, _ = item
            for _ in range(int(secs * FPS)):
                put(scene, f)
        else:
            scene, a, b = item
            have = [int(x[len(scene) + 2:len(scene) + 7]) for x in os.listdir(src)
                    if x.startswith(scene + '-f') and x.endswith('.png')]
            for f in range(a, min(b, max(have)) + 1):
                put(scene, f)
    print('%d frames, %.1f s' % (n, n / FPS))


if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == '--scenes':
        print(' '.join(SCENES))
    else:
        main(sys.argv[1])
