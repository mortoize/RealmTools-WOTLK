# Existing server compatibility

Realm Tools uses the existing AzerothCore addon whisper command channel and the installed modules' existing commands. It introduces no GM command or server-code dependency. Server permissions and target rules remain authoritative.

FastForward TalentSteps are decoded in order, preserving repeated IDs and final ranks. Business state is validated separately from optional plan details. Optional timestamp/format fields are accepted if supplied; their absence does not block Apply/Prepare. Reservation policy belongs to the native module, maintained separately from this addon.

Client regressions use source-derived JSON format fixtures and sanitized historical blueprint facts. These prove client decoding/workflows, not native server execution or game acceptance. No C++ server implementation or compiler is included in this repository.
