"""sky_town: the town up in the sky (saved set; metadata in sky_town.json).

Two grass islands with a 6-stud gap at x -3..3 (jump across it at y 0), houses and trees on the islands behind,
clouds everywhere and nothing below. Stand on x 4..18 or -18..-4. Looks: day (default), dusk.
"""
import sets as S  # noqa: F401
import sets_school as K
import sky_kit
from sets import Batch, mat


def build(rng, lk):
    dusk = lk.get("name") == "dusk"
    B = Batch("st_islands")
    sky_kit.island(B, -34, -11, -3, 34)
    sky_kit.island(B, 3, -11, 34, 34)
    spots = [(-24, -46, -2, 20), (14, -52, 3, 24), (-62, -70, 8, 26), (52, -80, 12, 28), (-8, -95, 14, 26), (44, -36, -5, 14)]
    for (x, y, z, w) in spots:
        sky_kit.island(B, x - w / 2, y - w * 0.35, x + w / 2, y + w * 0.35, top=z)
    leaf, trunk = mat("st_leaf", "#3f9a3a", 0.9), mat("st_trunk", "#7a4f2c", 0.9)
    walls, roofs = ("#f3e3c3", "#d9e8f5", "#f6cfc0", "#dcefd2"), ("#c8553d", "#3f6fa8", "#7a4aa0", "#d08a2e")

    def house(x, y, z, k, s=1.0):
        B.box((x, y, z + 2.6 * s), (6 * s, 5 * s, 5.2 * s), mat("st_wall%d" % k, walls[k % 4], 0.8))
        B.cone((x, y, z + 5.2 * s), 5.0 * s, 0.2, 3.6 * s, mat("st_roof%d" % k, roofs[k % 4], 0.7), 4)
        B.box((x, y + 2.55 * s, z + 1.5 * s), (1.4 * s, 0.1, 3.0 * s), mat("st_door%d" % k, "#7c4a24", 0.7))
        for dx in (-1.9, 1.9):
            B.box((x + dx * s, y + 2.55 * s, z + 3.0 * s), (1.2 * s, 0.1, 1.3 * s), mat("st_win", "#bfe6ff", 0.3, 0.4))
    for k, (x, y) in enumerate(((-12, -7.5), (-25, -7), (13, -7.5), (26, -7))):
        house(x, y, 0.0, k)
    for k, (x, y, z, w) in enumerate(spots):
        house(x, y, z, k + 4, w / 20)
    for (x, y) in ((-18.5, -6), (19.5, -6.5), (-31, -4), (32, -3), (6, -8.5), (-6, -9)):
        K._round_tree(B, x, y, 1.1, leaf, trunk, rng)
    B.build()
    pf = sky_kit.ring_of_clouds(rng, 48, 130, -14, 22, 60, 4, 9)
    pf += [(rng.uniform(-40, 40), rng.uniform(-60, 34), -rng.uniform(14, 20), rng.uniform(5, 8)) for _ in range(26)]
    sky_kit.clouds("st_clouds", pf, 0.18 if dusk else 0.3, "#ffd9c0" if dusk else "#ffffff")
