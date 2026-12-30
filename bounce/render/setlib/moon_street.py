"""moon_street: the toy_street town without its moon, for Mister Moon (creature style "moon"); see toy_kit.street."""
import toy_kit


def build(rng, lk):
    toy_kit.street(rng, lk, moon=False)
