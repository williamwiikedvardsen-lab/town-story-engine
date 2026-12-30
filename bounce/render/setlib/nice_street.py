"""nice_street: the detailed town street (render/town_kit.py). People at y 0..8 on the pavement, houses behind."""
import town_street


def build(rng, lk):
    town_street.street(rng, lk)
