"""moon_street_dark: moon_street in a power cut (street lamps and windows off)."""
import toy_kit


def build(rng, lk):
    toy_kit.street(rng, lk, moon=False, dark=True)
