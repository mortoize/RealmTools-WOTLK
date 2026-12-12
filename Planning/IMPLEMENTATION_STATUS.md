# Implementation status: milestone 2

Version 0.1.0-alpha2. The accepted modular Realm Tools plan is partially implemented. The 229 planned native acceptance scenarios are not retrospectively marked passed by the offline unit tests.

| Contract | State |
|---|---|
| One addon / internal modules | Implemented; one root, one TOC, shared services |
| AzerothCore single-flight transport | Implemented; bounded queue/response, strict matching, no retries, unsent stop |
| Name versus native selection | Implemented snapshots and send-time guards; no automatic TargetUnit |
| Full 665 + 43 index | Implemented; unreviewed execution blocked |
| Reviewed GM actions | Item, Level/Talent, Skill/recipes and guarded money plus four basic actions |
| Dungeon Master | Twelve native actions; player gossip/current-run dashboard remains a later milestone |
| Playerbots | Native lifecycle commands, fresh observed bot controls and honest role preview; Class quota execution and automated group assembly pending |
| FastForward | Structured JSON preview/Apply/reserve/Status/Cancel; fresh matching preview; account input and Class dropdown for new-character first login; bounded persistent request-ID recovery and explicit local Forget |
| UI and help | Native ElvUI services; pooled visible controls; HU/EN operating UI; ten manuals |
| Own storage | Schema 1, character-local settings plus ffSerial and at most 32 ABI1 ffJobs tracking records; request/job IDs, owner identity, target GUID, expected profile, timestamps/hash/state; no account names, raw commands/responses or history persisted; newer schemas preserved read-only |
| Inter-addon ownership | No foreign SV writes, inspect, score or native invite takeover |
| Public source structure | README, docs, policies, issue/PR templates, manifests, CI/release workflows; remote publication is separate |
| Native game/performance acceptance | Pending; no live deployment or server mutation in this milestone |

Next milestones preserve the original requirements:

1. Verify the implemented FF workflow with native server responses and actual first-login completion. The native server has no expected-plan-hash precondition; Apply rebuilds the plan. Reservations have no complete equipment preview before first login. Native acceptance remains pending.
2. Existing bot roster detail/strategies and content-specific Class recipes; explicit InspectData/GearLens/MRC adapters before automatic group building.
3. Profession rank catalogue and normal-rank installation without all-recipes side effects; additional GM forms until every actual in-game command is covered.
4. Remaining world/NPC/GO/quest/ticket/account/reload forms, Treasure and Instance limit; native gossip only where actually exposed.
5. Native 3.3.5a test sessions, target/combat/caret/layout checks, server-response fixtures and measured CPU/frame/heap/latency acceptance.

The source-derived native money cap defect is not fixed by this addon. Alpha1 blocks other-player grants and the known self boundary; normal self grants still require send-time checking. Server-side correction remains a separate change.
