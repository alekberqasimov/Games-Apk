# Fictional career economy v0.9.0
An active shift lasts 480 gameplay seconds. Existing cases can finish after the timer expires; no new stops or dispatch until starting a new shift. The first shift starts automatically. Pay is settled once, then the player starts the next shift through Career.
| Rank | XP | Minimum reputation | Shift salary (game AZN) |
|---|---:|---:|---:|
| Trainee | 0 | 0 | 80 |
| Inspector | 80 | 45 | 100 |
| Senior inspector | 240 | 55 | 130 |
| Sergeant | 500 | 65 | 160 |
| Lieutenant | 900 | 75 | 200 |
| Captain | 1500 | 85 | 250 |

Rank advancement is permanent; salary for current shift is fixed at its start. Correct case gives positive decision score as XP and +1 reputation, dispatch completion +25 XP/+2, successful pursuit +12 XP/+1. Wrong case -5 reputation; failed pursuit/dispatch or wrong classification -3; vehicle contact -2. Reputation bounded 0–100. Quality premium max(0,min(60,4*correct cases+8*completed calls+4*successful pursuits)-6*mistakes). Dispatch rewards earned this shift paid on settlement. Fines never enter wallet. No actual payments, no real wage or police rank structure. New progression begins at zero, older score and history remain if local save is preserved. 12 last shift statements persisted.
