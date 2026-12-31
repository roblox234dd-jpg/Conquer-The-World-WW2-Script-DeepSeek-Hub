local bases = {
    "https://raw.githubusercontent.com/roblox234dd-jpg/Conquer-The-World-WW2-Script-DeepSeek-Hub/main/",
    "https://github.com/roblox234dd-jpg/Conquer-The-World-WW2-Script-DeepSeek-Hub/raw/main/",
    "https://cdn.jsdelivr.net/gh/roblox234dd-jpg/Conquer-The-World-WW2-Script-DeepSeek-Hub@latest/",
    "https://raw.githack.com/roblox234dd-jpg/Conquer-The-World-WW2-Script-DeepSeek-Hub/main/",
    "https://raw.githubusercontent.com/roblox234dd-jpg/DeepSeekHub/main/",
}
local function guiParent()
    local okP, pg = pcall(function()
        local lp = game:GetService("Players").LocalPlayer
        return lp and lp:FindFirstChild("PlayerGui")
    end)
    if okP and typeof(pg) == "Instance" then return pg end
    local okH, hui = pcall(function()
        if type(gethui) == "function" then return gethui() end
        return nil
    end)
    if okH and typeof(hui) == "Instance" then return hui end
    local okC, cg = pcall(function() return game:GetService("CoreGui") end)
    if okC and typeof(cg) == "Instance" then return cg end
    return nil
end
local function bootUI(text, isError)
    pcall(function()
        local pg = guiParent()
        if not pg then return end
        local sg = pg:FindFirstChild("DeepSeekHubBoot")
        if not sg then
            sg = Instance.new("ScreenGui")
            sg.Name = "DeepSeekHubBoot"
            sg.ResetOnSpawn = false
            sg.IgnoreGuiInset = true
            sg.DisplayOrder = 999998
            pcall(function()
                if type(syn) == "table" and type(syn.protect_gui) == "function" then syn.protect_gui(sg)
                elseif type(protect_gui) == "function" then protect_gui(sg) end
            end)
            sg.Parent = pg
            local f = Instance.new("Frame")
            f.Name = "Box"
            f.Size = UDim2.new(0, 300, 0, 56)
            f.Position = UDim2.new(0.5, -150, 0, 12)
            f.BackgroundColor3 = Color3.fromRGB(11, 14, 21)
            f.BorderSizePixel = 0
            f.Parent = sg
            local c = Instance.new("UICorner")
            c.CornerRadius = UDim.new(0, 10)
            c.Parent = f
            local l = Instance.new("TextLabel")
            l.Name = "Text"
            l.Size = UDim2.new(1, -20, 1, 0)
            l.Position = UDim2.new(0, 10, 0, 0)
            l.BackgroundTransparency = 1
            l.TextColor3 = Color3.fromRGB(230, 236, 255)
            l.Font = Enum.Font.Gotham
            l.TextSize = 13
            l.TextWrapped = true
            l.Text = text or ""
            l.Parent = f
        else
            local box = sg:FindFirstChild("Box")
            local lbl = box and box:FindFirstChild("Text")
            if lbl then
                lbl.Text = text or ""
                lbl.TextColor3 = isError and Color3.fromRGB(255, 140, 140) or Color3.fromRGB(230, 236, 255)
            end
        end
    end)
end
local function fail(msg)
    bootUI(tostring(msg), true)
    warn("[DeepSeek Hub] " .. tostring(msg))
    error(msg)
end
bootUI("DeepSeek Hub: loading...", false)
local function fetch(url)
    local ok, res = pcall(function() return game:HttpGet(url) end)
    if ok and type(res) == "string" and #res > 1000 then return res end
    local ok1, res1 = pcall(function() return game:HttpGetAsync(url) end)
    if ok1 and type(res1) == "string" and #res1 > 1000 then return res1 end
    local ok2, res2 = pcall(function()
        local req = (type(request) == "function" and request)
            or (type(http_request) == "function" and http_request)
            or (type(http) == "table" and type(http.request) == "function" and http.request)
            or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
            or (type(fluxus) == "table" and type(fluxus.request) == "function" and fluxus.request)
            or (type(krnl) == "table" and type(krnl.request) == "function" and krnl.request)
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
if not src then fail("DeepSeek Hub: download failed or truncated - check internet or try another mirror/executor") end
bootUI("DeepSeek Hub: starting...", false)
local compile = loadstring
if type(compile) ~= "function" then compile = load end
if type(compile) ~= "function" then fail("DeepSeek Hub: executor has no loadstring/load") end
local chunk, err = compile(src)
if not chunk then fail("DeepSeek Hub: " .. tostring(err)) end
local ok, runErr = pcall(chunk)
if not ok then fail("DeepSeek Hub runtime: " .. tostring(runErr)) end
