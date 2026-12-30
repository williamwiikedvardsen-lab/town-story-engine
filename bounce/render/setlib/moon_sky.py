"""moon_sky: high above the clouds at night, nothing below. For Mister Moon with people on his hand: put a
"moonhand:palm" with its palm at z 0 and people stand on it."""
import sets as S
import sky_kit


def build(rng, lk):
    pf = sky_kit.ring_of_clouds(rng, 14, 150, -22, -13, 110, 4, 8)
    pf += [(rng.uniform(-26, 26), rng.uniform(-40, 20), rng.uniform(-22, -16), rng.uniform(3.5, 6)) for _ in range(26)]
    sky_kit.clouds("ms_clouds", pf, 0.05, "#4d5a86")
    S.point((0, 15.0, 9.0), "#fff1dc", 1500.0, 2.0)
    S.point((-14, 10.0, 16.0), "#c3d0ff", 1500.0, 3.0)
