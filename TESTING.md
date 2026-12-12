# Testing

Python 3.11+ and `python -m pip install -r requirements-dev.txt` are sufficient. Tests explicitly import `lupa.lua51`, not the default modern Lua backend.

```
python Development/regression.py
python Development/publication.py ci
```

An optional `--peer-zip PATH` supplies the exact reviewed ElvUI installer instead of downloading it. The SHA256 is checked. Tests load its actual HandleButton/HandleEditBox implementations into modelled 3.3.5a client primitives, then exercise the product's actual TOC-ordered Lua. This is source-level producer/consumer evidence, not native WoW rendering.

The CI entry validates manifests/TOC/dependencies/own storage, generated manuals, source regressions, deterministic packaging, CRC/SHA/source equality, then repeats the behaviour suite against extracted installer files. `Development/Build/*/junit.xml` is parsed and nonzero discovery, complete reporting and zero skipped/failed/error cases are mandatory. Build storage and downloaded peers are not public inputs.

Native acceptance remains separate: real client loading, server addon-channel data, actual RBAC, Item response locale/caps, DM teleport/group lifecycle, bot state, FF response payloads, selected-target changes during queues, font/caret, combat/taint and measured CPU/frame/heap/latency. Do not use live character/account/world mutations as CI side effects. A successful transport handler is not business-result acceptance.

FastForward fixtures transcribe the installed fork's Reply/ReplyJob shapes, including string uint64 hashes, zero-hash unbound reservations and failed jobs. These are source-derived fixtures, not captured live responses. M2 covers JSON limits, preview expiry/mismatch, before-wire persistence, native state correlation, plan changes, fresh-VM reload recovery, first-login GUID binding, cancellation, capacity/privacy and the actual mode/Class controls. Native account permissions, inventory/mail/talent effects and first-login completion still require a game session.
