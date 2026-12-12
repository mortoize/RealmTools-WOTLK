# Testing

Python 3.11+ and `python -m pip install -r requirements-dev.txt` are sufficient. Tests explicitly import `lupa.lua51`, not the default modern Lua backend.

```
python Development/regression.py
python Development/publication.py ci
```

An optional `--peer-zip PATH` supplies the reviewed ElvUI installer instead of downloading it. All selected peer hashes are checked. Tests load actual ElvUI HandleButton/HandleEditBox/HandleCheckBox/registration code, native LibStub/CallbackHandler/LibDataBroker, complete Carbonite MinimapDock.lua, complete native RaidCooldowns Invitations.lua and InspectData Core.lua into modelled original-client primitives, then exercise the product's actual TOC-ordered Lua. Optional peers remain absent in tests unless a contract explicitly installs one. This proves producer/consumer composition, missing/incompatible owner behaviour and recovery without requiring matching release labels.

The CI entry validates manifests/TOC/dependencies/own storage and generated native forms, profession ranks, preparation Specs, command catalog and ten manuals. It runs source regressions, deterministic packaging and CRC/SHA/source equality, then repeats the suite against extracted installer files. `Development/Build/source/junit.xml` and `Development/Build/zip/junit.xml` are parsed: nonzero discovery, complete reporting and zero skipped/failed/error cases are mandatory. Build storage and downloaded peers are excluded from public inputs. `Development/Build/ci-results.json` records actual counts, hashes and peer evidence. A tag must match the verified version and payload.

Native acceptance remains separate: real client loading, server addon-channel data, actual RBAC, Item response locale/caps, DM teleport/group lifecycle, bot state, FF response payloads, selected-target changes during queues, font/caret, combat/taint and measured CPU/frame/heap/latency. Do not use live character/account/world mutations as CI side effects. A successful transport handler is not business-result acceptance.

FastForward fixtures transcribe the reviewed fork's Reply/ReplyJob shapes, including string uint64 hashes, zero-hash unbound reservations, cap targets, plans and failed jobs. These are source-derived fixtures, not captured live responses. Tests cover JSON/plan bounds, expiry/profile/GUID correlation, before-wire persistence, plan changes, fresh-VM recovery, first-login binding, cancellation, capacity/privacy, structured preview and actual mode/Class controls. Team tests cover existing members, all supported player Class/role adaptations, Party/Raid conversion, full Raid25 recruitment, Stop/uncertainty/recovery and optional serial FF preparation.

All709native routes have unique schema/index coverage; every nondelegated subform encodes representative typed input to its fixed bounded prefix, and every native form renders through the actual addon UI without network traffic. These assertions establish client form coverage, not every server business precondition. Native gossip tests bind the exact NPC GUID/menu generation and dispatch once. UI tests retain all anchor points and model native descendant frame-level movement, raw input background-parent hierarchy, pooled reparent/hide/focus, small viewport, larger profile font, dropdown values and idle/debounced work. Offline geometry is not glyph/render/caret proof.


R7 adds `test_compact_ui.py`: native GM checkbox both directions (without `.gm` commands), local view denial/read-only storage, one-time geometry migration, Self/Selected/Name without target changes, own native picker value/arrow/scroll/lease dismissal, focus-safe asynchronous data, bounded workspace pooling, precise task search/back navigation, GUID-bound bot selection and local filtering. Launcher tests verify original32px binary/provenance, direct bindings, drag/lock/combat/hide, actual LDB absent/incompatible/return, actual Carbonite register/place/release and independent explicit-recipient botbar. These execute actual peer Lua on documented client primitive models; they are not native pixel/cursor acceptance.
