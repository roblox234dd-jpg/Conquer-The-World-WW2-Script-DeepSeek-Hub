local bases = {
    "https://raw.githubusercontent.com/roblox234dd-jpg/DeepSeekHub/main/",
    "https://cdn.jsdelivr.net/gh/roblox234dd-jpg/DeepSeekHub@latest/",
    "https://raw.githack.com/roblox234dd-jpg/DeepSeekHub/main/",
}
local function fetch(url)
    local ok, res = pcall(function() return game:HttpGet(url) end)
    if ok and type(res) == "string" and #res > 1000 then return res end
    local ok1, res1 = pcall(function() return game:HttpGetAsync(url) end)
    if ok1 and type(res1) == "string" and #res1 > 1000 then return res1 end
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
local function complete(src)
    return type(src) == "string" and #src > 150000 and string.find(src, "DeepSeekHubEnd", 1, true) ~= nil
end
local src
for _, base in ipairs(bases) do
    local a = fetch(base .. "dist/DeepSeekHub.part1.lua")
    local b = fetch(base .. "dist/DeepSeekHub.part2.lua")
    if a and b then
        local full = a .. b
        if complete(full) then src = full; break end
    end
end
if not src then
    for _, base in ipairs(bases) do
        local full = fetch(base .. "dist/DeepSeekHub.min.lua")
        if complete(full) then src = full; break end
    end
end
if not src then
    for _, base in ipairs(bases) do
        local full = fetch(base .. "DeepSeekHub.lua")
        if complete(full) then src = full; break end
    end
end
local function fail(msg)
    warn("[DeepSeek Hub] " .. tostring(msg))
    error(msg)
end
if not src then fail("DeepSeek Hub: download failed or truncated - check internet or try another mirror/executor") end
if type(loadstring) ~= "function" then fail("DeepSeek Hub: executor has no loadstring") end
local chunk, err = loadstring(src)
if not chunk then fail("DeepSeek Hub: " .. tostring(err)) end
local ok, runErr = pcall(chunk)
if not ok then fail("DeepSeek Hub runtime: " .. tostring(runErr)) end
