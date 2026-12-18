# RC8 · Lantern Garden

From downtown, take the middle east–west street east. After the first east-side junction, look midway up the next block on the north sidewalk for the named red-brick gate, **Сад фонарей**. A green-ringed amber lantern marks it on the minimap, and the ordinary district line shows the name as you approach. Walk through the center of the gate, turn either way just before the reflecting pool, follow the promenade, and return through the same gate. The west green park remains in its original location.

The garden occupies the former generic office cell at (126, −42), about 273 m from the western hangout. Its pool has a real collision rim and its open-sided rear pavilion preserves headroom. Lilac trees, blue pool inlays, gold lamps and red brick are distinct from the Western Park. The lamps/path accents emit light in their materials; there are no new real-time light nodes. Asset geometry is built and statically batched at the same point as the existing city. Traffic and crossing routes are unchanged; no fleet/pump bay is claimed.

## Resident activity and budget
- Six residents use the garden: a jogger becomes a walker at night, another walks toward the pavilion, a pair converses, one photographs the pool, and a seated guest rests. They stay off roads and don't generate a crime scene or an automatic penalty.
- There remain 48 traffic cars, 70 crossing walkers and **30 regular social rigs in the scene tree**. Six additional logical records keep separate IDs and normal data; the east and west parks load mutually exclusive sets of six scene trees beyond local visibility. Other four groups are unchanged. Inactive rigs are detached and have zero draw or animation load; they do consume static memory. Existing temporary witnesses keep their separate existing budget.
- Original civilian cases and park/hangout checks still use the same candidate pool and persisted identity keys. A routine animation isn't evidence.

## Verified locally
- Native lantern_park_smoke.gd -- --traffic-qa with an isolated profile actually walks about 21 m in from the sidewalk, hits the solid pool rim, takes the side path and walks out. It verifies the minimap/approach name, active day/night movement and grouping, official service/pump spacing, neutral behavior and cap restoration on return to the western park.
- Recheck existing social and district scripts and the full native patrol gate. The frames park_west_low.png, park_lantern_day_low.png and park_lantern_night_low.png render the actual Low scene. This isn't a physical Android frame-rate, thermal or battery check.
