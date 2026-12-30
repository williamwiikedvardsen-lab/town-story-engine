"""nice_street_night: the detailed street at night, windows lit."""
import sets as S
import town_street


def build(rng, lk):
    town_street.street(rng, dict(lk, night=True))
    S.point((-5, 13.0, 9.0), "#ffdcb0", 2600.0, 2.5)
    S.point((9, 6.0, 14.0), "#b6ff9a", 900.0, 2.0)
