# DeepSeek Hub V1

![DeepSeek Hub V1](thumbnail.png)

Open-source auto-game bot for the Roblox game **Conquer The World** (WW2 / Modern / any map). It picks a country, manages economy, army, navy, research and diplomacy, fights wars and reacts to threats on its own.

## Loadscript

```lua
local urls = {
    "https://cdn.jsdelivr.net/gh/roblox234dd-jpg/DeepSeekHub@latest/dist/loader.lua",
    "https://raw.githubusercontent.com/roblox234dd-jpg/DeepSeekHub/main/dist/loader.lua",
    "https://raw.githack.com/roblox234dd-jpg/DeepSeekHub/main/dist/loader.lua",
}
local src
for _, url in ipairs(urls) do
    local ok, res = pcall(function()
        if type(game.HttpGetAsync) == "function" then return game:HttpGetAsync(url) end
        return game:HttpGet(url)
    end)
    if ok and type(res) == "string" and #res > 500 then src = res; break end
    local ok2, res2 = pcall(function()
        local req = (type(request) == "function" and request)
            or (type(http_request) == "function" and http_request)
            or (type(syn) == "table" and syn.request)
        if not req then return nil end
        local r = req({ Url = url, Method = "GET" })
        if type(r) == "table" then return r.Body or r.body end
    end)
    if ok2 and type(res2) == "string" and #res2 > 500 then src = res2; break end
end
if not src then error("DeepSeek Hub: loader download failed - check internet or try another mirror") end
local fn = loadstring or load
if type(fn) ~= "function" then error("DeepSeek Hub: executor has no loadstring/load") end
local chunk, err = fn(src)
if not chunk then error("DeepSeek Hub: " .. tostring(err)) end
chunk()
```

The loader downloads the bot in two ~116 KB parts (`dist/DeepSeekHub.part1.lua` + `part2.lua`), verifies the `DeepSeekHubEnd` marker and only then runs it. If a mobile executor cuts off long HTTP responses, the parts are fetched separately and the full source is assembled before `loadstring`, so the script is no longer truncated.

## Features

- Auto country selection, economy, production and research (saves up for the cheapest available technology)
- Army: recruitment, groups, generals, division movement, attacks and tile capture
- Squad tactics: divisions form kill teams (2-5, Attack Group Size in Military) that gather around one enemy tile and attack it together; targets prefer weak defenders, urban tiles and enemy cities; stacked divisions each receive orders
- Landings send 2-4 divisions together and landed pairs attack as a squad
- Multi-beach landings: loaded transports pick different enemy beaches — enemy cities and capitals are preferred, then shores far from the beaches already chosen, so fleets no longer all land on one coast
- Airforce: researches basic air techs earlier, builds and upgrades airfields, produces planes faster at war and during preparation (Air Share), gives priority to forward airfields near the front and strikes only air regions its planes can reach (units, cities, capitals, transports near our coast) — 70% of planes from up to two airfields per strike, nukes on Bomber II
- Preparation before war (Prepare for War switch in Diplomacy tab): at peace the bot picks a war target (your War Target or the best neighbour), lines about 60% of divisions along the target border and keeps the rest guarding every other front, with more guard posts next to stronger neighbours; builds border forts, forward airfields and ships; war justification starts only when enough divisions actually stand on the target border
- War Target list shows only countries present on the current map; switch Prepare for War off to skip the preparation phase entirely
- War reserve guards all fronts: the stronger the neighbouring countries, the bigger the reserve (20-55% of divisions) and the more guard posts on their borders — guards hold every front and coast instead of all marching to one front
- Divisions move at any time, not only at war: they march to staging posts on the target border or to guard posts on other fronts, stop once in position and stay put instead of shuffling
- Navy: ports, frequent transport use at war (up to 8 divisions embark, faster loading and port exits, bigger transport cap, savings for transports), multi-beach naval invasions, warship fleets hunting enemy fleets
- Landing reaction: an enemy fleet with loaded transports next to our coast makes the nearest healthy divisions rush to defend the beach (`react=coast:<tile>xN` in debug)
- Diplomacy: respects your manual choices — never ends wars you started yourself (no peace offers and no accepted peace deals) and never re-allies countries you rejected or removed from allies (Allow blocked alliances in Config clears the list); Accept Alliances is off by default, requests from the war target or a country being prepared against are ignored and Auto Alliance never befriends the target; peace, war justification and declaration, war target (searchable country list), war preparation (staging on the target border, border forts)
- Stability: Crackdown, propaganda, protection from civil war and safe puppet handling
- English menu with Lucide icons: tabs Auto / General / Economy / Military / Diplomacy / Config / About; collapsible draggable mini bar for phones
- Mobile layout: horizontal tab bar, compact rows, 2-column preset/toggle grids, resize grip in the bottom-right corner, sliders drag without scrolling the page
- Drag the panel only by the grip handle in the top-left corner — titles and buttons no longer move the window
- Auto tab presets: Classic, Normal, Aggressive, Money, Naval — one tap applies all settings; every preset remembers your edits (Reset preset edits in Config restores defaults)
- Module switches: choose what the bot does automatically, including Accept Alliances, Respect My Diplomacy, Auto Defend Coast, Auto Hunt Fleets, Auto Save Research

## Executor compatibility

- Works on PC and mobile executors (Synapse, Wave, Delta, Codex, Arceus X, Fluxus, Solara and similar).
- Mobile startup: no GC scanning on load, waits for game remotes even on slow phones, skips file-based icon extraction on touch devices (uses built-in glyphs), and falls back to CoreGui/gethui if PlayerGui is unavailable.
- If startup fails, an on-screen error window shows the exact Lua error so it can be reported.
- File APIs are optional: config saving uses `writefile`/`readfile` when present and works without them.
- Icons use `getcustomasset` or `getsynasset` on PC; if the executor has no asset API, the menu falls back to built-in text glyphs automatically.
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
