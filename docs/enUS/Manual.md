# Mortoize's Realm Tools · enUS

## start

Install Mortoizes_RealmTools next to ElvUI in Interface/AddOns. Original WotLK 3.3.5a, build 12340 is required. Open /mrealm, then explicitly check the server modules. Opening the window sends no server request. /mrealm stop cancels only unsent requests.

## gm

Enter an exact character name. Selected-target actions additionally require that same player to be selected in the game. Search Items by name using Enter or Search, or enter an Item ID/link. Give and remove are separate operations. Level setting differs from Level change. Talent points set the free pool. Profession all-recipes teaches ranks and recipes; Set Skill alone does not. Review each modification before sending.

## bots

Playerbots provides a native roster request, addition by name or Class, removal and explicit Follow/Stay/Attack whispers. A whisper requires a recently observed bot in the current group; sending is not acknowledgement. Party 5, Raid 10 and Raid 25 previews include your role. Alpha2 does not automatically build the group or infer existing members' Specs.

## ff

FastForward alpha2: existing-character preview and Apply, new-character reservation, Status and Cancel. For an existing character, enter its name, read Specs, choose the paired role/Spec, request Preview, then review and send Apply within 30 seconds. Class comes from the server. For a new character, select preparation mode, enter the account name and choose Class from the dropdown, then read Specs and reserve. Administrator permission is required; you create the new character yourself and its first login triggers preparation. A complete equipment preview is not available before that login. Accepted/queued/reserved is not completed. The server rebuilds the plan at Apply; a changed plan hash is reported after acceptance and is not a rollback. Status is manual. Saved request IDs survive reload; timeouts are uncertain and are never retried automatically. Cancel requires a freshly verified queued/reserved job. Forget removes only the local record, never the server job. Account names, commands and full responses are RAM-only.

## dm

Dungeon Master Return and Temporary Exit use dm in/out for your current expedition. Exit preserves the run. End Expedition ends the whole run and can wait for loot/rewards. GM travel uses the entered online name. Session inspection/end require an explicit Session ID. Native server permissions decide every request.

## limits

This local alpha has not passed native game, combat, font/caret or performance acceptance. A completed transport handler is not proof of the requested game result. Timeouts are uncertain and are never automatically retried. Money grants are limited to a selected self target below the native cap; other-player grants and the faulty cap boundary are blocked. Only HU/EN operating text is translated; other UI languages fall back to English. Manuals are available in ten languages. Settings and at most 32 job tracking records belong only to this addon and character.
