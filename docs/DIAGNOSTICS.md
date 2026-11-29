# OHA baseline diagnostics v0.0.1

Read-only baseline: original gameplay and FretBots difficulty remain unchanged.
Use Local Host, All Pick, 10 local-dev bots, and enable FretBots normally. Check actual difficulty and ally scale in SETTINGS; spectator-only matches may differ from human matches.

Add Steam launch options `-console -condebug -conclearlog`. Check for OHA_DIAG START, HERO and BOT console records before running a full match. If missing, stop and report. Exit Dota 2 after the match to flush the console log. The expected location is game/dota/console.log (not yet verified on your installation).

In PowerShell from game/dota:
```powershell
Select-String -Path .\console.log -Pattern 'OHA_DIAG\|','Script Runtime Error','Lua Error','stack traceback' | ForEach-Object { $_.Line } | Set-Content -Encoding UTF8 .\oha-diagnostics.txt
```
Upload oha-diagnostics.txt. If errors span multiple lines, retain relevant surrounding console lines after removing personal information.

## v0.0.3 changes
Bot output passes through the upstream print suppression for the diagnostic prefix; samples can originate from ability or laning callbacks. BOT_READY identifies the first sampled callback. TIMER_ERROR includes timer name and error. Verify BOT_READY and BOT entries for all ten heroes, as well as START/HERO/SETTINGS, before a full match. Engine errors may still lack a traceback. Original default difficulty remains 2.

## Record format
All records start OHA_DIAG|0.0.1. Missing values use "-".
- START: time, baseline, difficulty, ally scale.
- SETTINGS: time, difficulty, difficulty scale, ally scale, ally team.
- HERO: time, player id, team, role, is bot, hero, alive, level, HP, max HP, x, y, net worth, GPM, XPM, kills, deaths, assists, last hits, denies.
- HERO_DAMAGE: time, attacker id > victim id, aggregate damage (10-second interval, tracked heroes).
- KILL: time, victim name, victim team, victim id, attacker name, attacker team, attacker id, is hero, is building, is objective.
- END: time, losing team. POST_GAME: time.
- BOT: time, team, player id, hero, role, active mode, active desire, action, x, y, HP, max HP, mana, max mana, level, net worth, last hits, denies, target, nearby allies, nearby enemies, inventory, ultimate cooldowns, sampled mode scores and reasons.
- INIT_ERROR, BOT_ERROR, SERVER_ERROR: diagnostic failures.

Bot snapshots occur every 5 game seconds; server snapshots every 10. Scores are helper outputs and may differ from final mode scores. Gank rejection reasons are instrumented, other internal reasons are not exhaustive. Short actions can be missed. No gameplay orders, random calls or network requests are added. Runtime compatibility, output path, CPU overhead, and mixed-version A/B play remain unverified.
