# DeepSeek Hub V1

![DeepSeek Hub V1](thumbnail.png)

Open-source auto-game bot for the Roblox game **Conquer The World** (WW2 / Modern / any map). It picks a country, manages economy, army, navy, research and diplomacy, fights wars and reacts to threats on its own.

## Loadscript

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/roblox234dd-jpg/DeepSeekHub/main/DeepSeekHub.lua"))()
```

Mirror (jsDelivr CDN), in case raw GitHub is blocked:

```lua
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/roblox234dd-jpg/DeepSeekHub@main/DeepSeekHub.lua"))()
```

## Features

- Auto country selection, economy, production and research (saves up for the cheapest available technology)
- Army: recruitment, groups, generals, division movement, attacks and tile capture
- Squad tactics: divisions form kill teams (2-5, Attack Group Size in Military) that gather around one enemy tile and attack it together; targets prefer weak defenders, urban tiles and enemy cities; stacked divisions each receive orders
- Landings send 2-4 divisions together and landed pairs attack as a squad
- Multi-beach landings: loaded transports pick different enemy beaches — enemy cities and capitals are preferred, then shores far from the beaches already chosen, so fleets no longer all land on one coast
- Airforce: researches basic air techs earlier, builds and upgrades airfields, produces planes faster at war and during preparation (Air Share), gives priority to forward airfields near the front and strikes only air regions its planes can reach (units, cities, capitals, transports near our coast) — 70% of planes from up to two airfields per strike, nukes on Bomber II
- Preparation before war (Prepare for War switch in Diplomacy tab): at peace the bot picks a war target (your War Target or the best neighbour), marches divisions to its border — or to the nearest coast when there is no land border — lines them up along the front, builds border forts, forward airfields and ships; war justification starts only when the army and staging are ready
- War Target list shows only countries present on the current map; switch Prepare for War off to skip the preparation phase entirely
- War reserve guards all fronts: about a quarter of the divisions (at least one) spread along our borders and coasts instead of marching to the front
- Divisions move at any time, not only at war: they march to the prepared front, stop once enough troops are in position and stay put instead of shuffling
- Navy: ports, loading transports, naval invasions, warship fleets hunting enemy fleets
- Landing reaction: an enemy fleet with loaded transports next to our coast makes the nearest healthy divisions rush to defend the beach (`react=coast:<tile>xN` in debug)
- Diplomacy: alliances, peace, war justification and declaration, war target (searchable country list), war preparation (staging on the target border, border forts)
- Stability: Crackdown, propaganda, protection from civil war and safe puppet handling
- English menu with Lucide icons: tabs Auto / General / Economy / Military / Diplomacy / Config / About; collapsible draggable mini bar for phones
- Mobile layout: horizontal tab bar, compact rows, 2-column preset/toggle grids, resize grip in the bottom-right corner, sliders drag without scrolling the page
- Drag the panel only by the grip handle in the top-left corner — titles and buttons no longer move the window
- Auto tab presets: Classic, Normal, Aggressive, Money, Naval — one tap applies all settings; every preset remembers your edits (Reset preset edits in Config restores defaults)
- Module switches: choose what the bot does automatically, including Auto Defend Coast, Auto Hunt Fleets, Auto Save Research

## Executor compatibility

- Works on PC and mobile executors (Synapse, Wave, Delta, Codex, Arceus X, Fluxus, Solara and similar).
- File APIs are optional: config saving uses `writefile`/`readfile` when present and works without them.
- Icons use `getcustomasset` or `getsynasset`; if the executor has no asset API, the menu falls back to built-in text glyphs automatically.
- Waits for `LocalPlayer` and `PlayerGui` on early injection, so it runs even when the executor fires before the character spawns.
- No external dependencies, single file, plain Lua/Luau.

## Settings

- Config is stored in `DeepSeekHubConfig.json` and saved automatically when you change a setting.
- Config tab: Save config / Load config / Reset to preset / Reset preset edits.
- War Target: Diplomacy tab → Attack country → opens a country list with search (or Auto).

## Debug

- `Workspace.AutoGameDebug` — status line (country, money, actions, staging, war, target, react, etc.)
- `Workspace.AutoGamePerf` — per-manager tick time

## License

MIT (see [LICENSE](LICENSE)). Icons by [Lucide](https://lucide.dev), ISC License, free for personal and commercial use.

## Author

roblox234dd-jpg
