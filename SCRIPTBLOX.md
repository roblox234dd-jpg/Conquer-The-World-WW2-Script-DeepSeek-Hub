# ScriptBlox listing — DeepSeek Hub V1

## Script Title (max 60)
DeepSeek Hub V1 - AutoGame for Conquer The World

## Display Name (max 40)
DeepSeek Hub V1

## Description (max 3500)
See `parts/scriptblox_description.md` (same text as below).

## Script field (paste this)
```lua
local urls = {
    "https://cdn.jsdelivr.net/gh/roblox234dd-jpg/DeepSeekHub@latest/DeepSeekHub.lua",
    "https://raw.githubusercontent.com/roblox234dd-jpg/DeepSeekHub/main/DeepSeekHub.lua",
    "https://raw.githack.com/roblox234dd-jpg/DeepSeekHub/main/DeepSeekHub.lua",
}
local function fetch(url)
    local ok, res = pcall(function()
        if type(game.HttpGetAsync) == "function" then return game:HttpGetAsync(url) end
        return game:HttpGet(url)
    end)
    if ok and type(res) == "string" and #res > 1000 then return res end
    local ok2, res2 = pcall(function()
        local req = (type(request) == "function" and request)
            or (type(http_request) == "function" and http_request)
            or (type(syn) == "table" and syn.request)
        if not req then return nil end
        local r = req({ Url = url, Method = "GET" })
        if type(r) == "table" then return r.Body or r.body end
    end)
    if ok2 and type(res2) == "string" and #res2 > 1000 then return res2 end
    return nil
end
local src
for _, url in ipairs(urls) do src = fetch(url); if src then break end end
if not src then error("DeepSeek Hub: failed to download script (check internet / try another executor)") end
local fn = loadstring or load
if type(fn) ~= "function" then error("DeepSeek Hub: executor has no loadstring/load") end
local chunk, err = fn(src)
if not chunk then error("DeepSeek Hub: " .. tostring(err)) end
chunk()
```

## Thumbnail
`thumbnail.png` — 1280x720 (16:9).

---

# DeepSeek Hub V1 — AutoGame for Conquer The World

Open-source (MIT) auto-game bot for **Conquer The World** (WW2 / Modern / any map). One loadstring, full English menu with Lucide icons, works on PC and mobile executors.

## Features
- **Auto country** — picks a free country and starts playing
- **Economy & production** — budget control, factories, army production, consumer goods
- **Research** — auto-picks techs and raises the profit target to save up for the cheapest available technology
- **Army** — recruitment, army groups, generals, smart division movement: attacks, captures tiles, re-routes mid-move, stages on the border before war
- **Squad tactics** — divisions form kill teams (2-5, Attack Group Size in Military) that gather around one enemy tile and attack it together; targets prefer weak defenders, urban tiles and enemy cities; stacked divisions each get orders
- **Navy & landings** — builds ships, uses transports often at war (up to 8 divisions embark, faster loading and port exits, bigger transport cap, savings for transports), sails and lands on enemy coasts; warships hunt enemy fleets when stronger (1.15x power margin)
- **Multi-beach landings** — loaded transports pick different enemy beaches: enemy cities and capitals first, then shores far from the beaches already chosen, so fleets no longer all land on one coast
- **Airforce** — researches basic air techs earlier, builds and upgrades airfields, produces planes faster at war and during preparation (Air Share), prioritizes forward airfields near the front and strikes only air regions its planes can reach (units, cities, capitals, transports near our coast) — 70% of planes from up to two airfields per strike, nukes on Bomber II
- **Preparation before war** (Prepare for War switch) — at peace the bot picks a target, lines ~60% of divisions on the target border and keeps the rest guarding other fronts (more guards next to stronger neighbours), builds forts, forward airfields and ships; justification starts when enough divisions stand on the target border
- **War Target list** — shows only countries present on the current map
- **War reserve** — stronger neighbours mean a bigger reserve (20-55% of divisions) and more guard posts on their border; guards hold every front and coast
- **Divisions move at any time** — march to staging posts on the target border or guard posts on other fronts, stop once in position
- **Coast defense reaction** — enemy fleet with loaded transports near our coast makes the nearest healthy divisions rush to defend the beach
- **Diplomacy** — respects your manual choices: never ends wars you started yourself and never re-allies countries you rejected or removed from allies (Allow blocked alliances in Config clears the list); Accept Alliances is off by default; justifies and declares wars, breaks free from puppets, protects from civil wars (Crackdown / propaganda)
- **War Target** — Diplomacy tab → "Attack country" → searchable list of countries on the map; justifies war, builds up, stages and attacks when ready
- **Presets** — Classic, Normal, Aggressive, Money, Naval: one tap applies ready settings; every preset remembers your edits (Reset preset edits in Config)
- **Full control** — toggle any module (Auto Army, Auto Navy, Auto Research, Accept Alliances, Auto Defend Coast, Auto Hunt Fleets, Auto Save Research, ...) and tune every slider in the menu
- **Phone friendly UI** — English interface with a collapsible draggable mini bar; mobile layout with horizontal tab bar, compact rows, 2-column grids and a resize grip in the bottom-right corner; drag the panel only by the grip handle so titles and buttons stay clickable
- **Config** — auto-saved to DeepSeekHubConfig.json (when the executor supports file API)

## Loadscript
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/roblox234dd-jpg/DeepSeekHub/main/DeepSeekHub.lua"))()
```
Mirror (jsDelivr):
```lua
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/roblox234dd-jpg/DeepSeekHub@main/DeepSeekHub.lua"))()
```

## Compatibility
Works on PC & mobile executors (Synapse, Wave, Delta, Codex, Arceus X, Fluxus, Solara and similar). No external dependencies, single file, plain Lua/Luau. Mobile startup waits for remotes, skips file icon extraction on touch devices (text glyph fallback) and shows an on-screen error if startup fails. Icons fall back to text glyphs if the executor has no getcustomasset; config works with or without file APIs.

## Links
- GitHub (open source, MIT): https://github.com/roblox234dd-jpg/DeepSeekHub
- Debug: Workspace.AutoGameDebug / Workspace.AutoGamePerf
