# Changelog

## 0.3.0-alpha2

Fixed the native first-open error found during real-client testing of alpha1: original-WotLK Button:GetFontString() may return nil for an empty button. Buttons, selectors and picker rows now explicitly create and bind their own FontString before styling. Corrected the primitive fixture and added a regression for empty navigation buttons and reuse. The complete compact R7 interface remains available; alpha1 is superseded. Native retesting remains distinct from offline regression.

## 0.3.0-alpha1

Implemented the approved complete compact UI redesign: module tabs and local navigation, real GM-mode visibility checkbox, task-specific target contexts, bounded native dropdown popup, focus-safe data refresh, GUID-bound bot selection and local filtering, independent botbar, Party/Raid plan/member/quota/Spec pages, separate FastForward existing/new/jobs pages and preview tabs, and distinct Dungeon Master player/NPC/GM pages. Added an original full32px minimap icon with direct left-open/right-settings bindings, optional LDB handoff and Carbonite dock ownership preservation. Preserved all709 typed command routes, native owners, execution guards, recovery and private replies. Updated ten manuals and binary-asset packaging. Native rendering, combat and server/performance acceptance remain separate.

## 0.2.0-alpha1

Implemented the full reviewed native surface: 709 typed routes, categorized task search/favorites, dedicated profession ranks (88 verified spells), native privacy handling and related GM workflows. Added serial Party/Raid Class recruitment with reload recovery, template role/Spec preservation, bot observations/controls, world/account tools and explicit native invitation ownership. Added optional new-bot-only FastForward preparation, structured gear/Talent/cap previews, Dungeon Master NPC/global/GM views and the new dm gear route, Treasure and live Instance Tools menus. Added the optional InspectData API3 read-only/queue adapter with separate native GS/GLS. Reworked the window into bounded player/GM and bot subviews, resizing/reflow, history and ten current manuals. Native game/performance acceptance remains separate; known server money and legacy FF boundaries remain explicit.

## 0.1.0-alpha2

Implemented FastForward Apply and new-character reservation with an account text field and Class dropdown. Added strict bounded JSON parsing, fresh matching preview checks, before-send request-ID tracking, manual Status/Cancel, reload recovery and explicit local Forget. The server remains authoritative; changed plans are warnings after acceptance. No automatic retries or background polling. Updated all ten manuals. Complete GM/Playerbots coverage and native acceptance remain pending.

## 0.1.0-alpha1

First local implementation milestone. Added the shared transport/action/target services, reviewed GM workflows, all twelve Dungeon Master command routes, basic Playerbots lifecycle/control and role preview, read-only FastForward workflows, complete static command index, native ElvUI window and configuration help. Added portable Lua 5.1 behaviour checks and ZIP verification. Native acceptance and remaining planned workflows are pending.
