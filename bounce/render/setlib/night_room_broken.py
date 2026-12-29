"""night_room_broken: the same bedroom with its back wall smashed open; see toy_kit.room."""
import toy_kit


def build(rng, lk):
    toy_kit.room(rng, lk, broken=True)
