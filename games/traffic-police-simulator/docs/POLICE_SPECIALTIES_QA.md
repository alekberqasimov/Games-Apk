# Renewable police specialization work

The police career tablet still selects a track for the **next** shift. Existing rank, reputation, starting pay, allowance, generic objectives, ordinary dispatcher and all ordinary field/traffic jobs are unchanged. The specialist radio button appears only for an active police specialist, not for ordinary patrol, private driving, a different profession or outside the active shift. Existing unresolved cases are not replaced. Ordinary and profile-compatible calls always use the same open-case, approach and final-action rules.

| Active track | Optional radio action | Profile premium per eligible outcome |
| --- | --- | ---: |
| General patrol | Ordinary requests, no extra button or task restrictions | 0 AZN |
| Traffic inspector | Rotates available roadworks, one-vehicle collision and an actual two-car scene when possible. | 14 AZN per completed qualifying dispatch or verified junction relief |
| Response unit | Rotates actual medical, smoke/fire and driver-assistance scenes. | 18 AZN per completed qualifying dispatch |
| Intercept | Cycles **observed** local speeding or red-light evidence; the player must still request a normal stop. It never selects based on hidden flags or invents a refusal. | 22 AZN per real successful pursuit surrender for a distinct driver |

Profile work remains optional and renewable. Dispatch skips scenarios which cannot be placed in the current city rather than inventing extra vehicles. With a live normal offer the specialist can first accept or decline it using regular controls. Unsuccessful calls, selecting/accepting a call, an unconfirmed regulation and a lost pursuit never add a profile premium. Valid ordinary workflow can also earn the premium when its successful outcome matches the active specialization; how the job was opened does not affect payment.

The profile premium is awarded up to three unique completed results per shift and applied once only in the existing statement, not as cash for requesting or completing a scene. Relevant identity tokens are persisted (dispatch serial, junction ID or driver identity). The upcoming specialized call cursor is saved as well. Old in-progress saves preserve their agreed shift terms and do not receive invented retroactive earnings. The new premium begins on the next new shift. Existing garage inventory and ranking stay unchanged.

## Native QA

In a Godot checkout run each command under a separate disposable profile:

```sh
for mode in 1 2 3 4; do
  XDG_DATA_HOME="$(mktemp -d)" TRAFFIC_QA_PROFILE=isolated \
    godot --headless --path . --script res://tools/police_specialty_smoke.gd -- "$mode"
done
```

- **1:** mobile touch hire, rank gates, next-shift planning and real restart; traffic calls 6→0; route from a verified unblocked real lane moves the patrol car 12 m and the officer walks the last segment; both reports close through normal on-site actions, accrue 28 AZN once and survive restart/settlement.
- **2:** same entry gates; response calls 3→4; real scene handoff and report timers, 36 AZN accrued, retained and applied once. For the second rotation these tests place the officer by the live target rather than re-running a long road journey.
- **3:** hidden refusal alone does not create a radar marker; observed speeding does; a real stop refusal triggers the ordinary chase, an abort pays zero, a physical proximity surrender pays 22 AZN only in the final statement. Ordinary detention checks and handoff are still valid.
- **4:** actual pre-feature ConfigFile round trip keeps existing rank, reputation, pay, garage and ledger; no back-credit; new next shift enables the premium, excludes unrelated events and caps the three true tokens across reload.

Native evidence is local Godot 4.8, not an installed Android package test.
