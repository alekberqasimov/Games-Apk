# v1.2.4 — Connected Railway Network & Supply Chains
Owner feedback, 2026-12-13: built facilities must connect to an actual railway and transport gameplay. Prioritize fixing this over adding more objects.

## Verified baseline
Released v1.2.3 source blob 5260d6d2af0f0f923a5922c1bf4c3fc97e11f87d. Eight designated buildings. Freight graph has only yard and mine; nextAuto switches fy/fm. produce() credits wood/stone directly to global inventory, processes steel/cement globally, and applies building bonuses without physical pickup. User reports missing railway access. This is a real design gap. The source-only experimental v1.2.3-dev branch is superseded.

## Acceptance criteria (release gate, not implemented)
1. Every developed plot shows a physical access connection: freight siding/terminal for industry, passenger platform or visible pedestrian/road connection to a real passenger stop for housing, and connected servicing track for depot. Buying/building without access must be clearly marked disconnected; no automatic teleport of new facility output.
2. Build access using planned routes with preview, land/material cost, junction clearance, suitable platform length for maximum train length and continuity of rail mesh/route geometry. Existing building positions and ownership persist. Where direct rail is infeasible, a visible operational feeder transfer may serve residential areas only; industrial sites require rail access. No decorative-only rails.
3. Graph of nodes and edges with route availability, directed movement and documented return paths. Player can select any connected compatible destination. Auto routing chooses reachable pickup/delivery routes. Model the junctions and tail clearance; prevent conflicts at all new shared sections and crossings, including trains entering and leaving stations. Build only with unoccupied affected infrastructure.
4. Local resource stocks and typed freight manifests. Mine -> ore, sawmill -> wood, quarry -> stone. Factory consumes delivered inputs and buffers steel/cement. Warehouse receives deliveries and exposes construction inventory. Cargo moves only with actual loading, route movement, arrival and unloading; finite buffers, capacity, backpressure. Basic legacy production must remain available during migration so players can afford access and cannot become locked out.
5. Passenger demand connected to reachable passenger stops. Depot supplies only after accessible service. Connected/disconnected, waiting cargo, route/ETA, loading/unloading, input/output and blocking reasons shown in UI.
6. Preserve package, original signing certificate, saves 1–5 and previous release. Migrate in a new schema with explicit validation. No resetting player money, ownership, upgrades, routes or inventories. Test route reachability, all eight sites, collision-free traversal with max trains, disconnected stock, delivery conservation, saves/reloads and UI portrait/landscape. Native install still needs owner testing.
7. Do not mark release complete without signed APK and byte-identical ZIP, local integrity checks and verified published exact paths. If previous signer unavailable, keep source candidate separate and provide truthful status. No v1.2.5 before v1.2.4 acceptance.

## Proposed implementation order
A. Route graph, site access and generalized conflict reservation.
B. Manual/automatic physical site journeys and local stock ledger.
C. Integrated production and construction deliveries, passenger/depot connections.
D. Regression, migration, native build, signed APK/ZIP publication.
