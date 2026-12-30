"""sky_ladder: a long rope ladder hanging from the sky town (saved set; metadata in sky_ladder.json).

Climbers use "flying" / "fly" heights 3..14 beside the ladder (plane y -1, x -1.6..1.6). A sea of clouds hides the
ground; the island's rocky underside hangs above at z 26.
"""
import sky_kit
from sets import Batch, mat


def build(rng, lk):
    B = Batch("sl_ladder")
    rope, wood = mat("sl_rope", "#c9a36a", 0.9), mat("sl_wood", "#8a5a34", 0.8)
    for x in (-1.6, 1.6):
        B.box((x, -1.6, 13.0), (0.2, 0.2, 40.0), rope)
    for k in range(27):
        B.box((0, -1.6, -5.0 + k * 1.4), (3.6, 0.35, 0.28), wood)
    sky_kit.island(B, -26, -20, 26, 14, top=38.0, depth=10.0)
    sky_kit.island(B, -60, -90, -34, -70, top=20.0)
    sky_kit.island(B, 34, -110, 66, -84, top=30.0)
    B.build()
    pf = sky_kit.ring_of_clouds(rng, 24, 120, -5, 24, 60, 4, 8, keep=lambda x, y: y < 0)
    pf += [(rng.uniform(-60, 60), rng.uniform(-70, 40), -rng.uniform(6, 9), rng.uniform(5, 8)) for _ in range(60)]
    sky_kit.clouds("sl_clouds", pf)
