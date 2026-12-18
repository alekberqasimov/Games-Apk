# RC7 · City hangouts

The five existing public zones reuse the same 30 ambient guests. This slice does not add another traffic actor, crossing walker, lamp, police power, penalty, or job. Routine pose is unrelated to a subject's database result. A regular visitor remains just a visitor unless the existing inspection/dispatch rules produce verified evidence.

| Zone | What to look for |
| --- | --- |
| Western Park | A jogger follows a bounded promenade section by day and walks at night; two people turn and gesture to one another; seated/sheltered visitors and a quiet stretching spot are separate. |
| Pier bus stop | Yellow queue bands and blue route panel; waiting figures face the road, some check a handheld object, and the neighboring pair keep their distinct conversation. |
| Amber market | An amber-striped canopy and queue marks; stallholders gesture, visitors turn toward the counter, and one browses the stall at walking speed. |
| Passage | Muted paving and a reading nook; quieter watching, reading and sitting; night behavior does not turn the group into suspects. |
| Fire-station courtyard | A chalk-grid game area with a small resident group, a walker, and distinct bench rest. |

Mobility uses time-bounded steps on each zone's existing pedestrian area and respects solid geometry, the live player and other local actors. Stopping, gathering and dispersing use movement instead of snapping to slots. Duplicate gatherings in the same zone cannot stack, and the normal district controller still enforces its own caps and cooldowns. An orphaned gathering has a local expiration. Extra decoration is statically batched; articulated movement retains its local animation distance.

Native checks: `social_hangouts_smoke.gd -- --traffic-qa` on an isolated XDG profile, then the existing actual-touch `social_city_smoke.gd`, `city_space_smoke.gd`, and the district modes. Coverage includes all five group routines, day/night, collision and displacement, untouched rewards and 48/70/30 populations, event duplicate/expiration, plus the earlier six playable social cases and evidence privacy. The camera's existing live-scene showcase covers each location (frames 52–56). Mobile thermal/runtime and physical-device acceptance are separate.
