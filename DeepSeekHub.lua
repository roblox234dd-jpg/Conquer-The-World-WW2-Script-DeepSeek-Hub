--[[
  DeepSeek Hub V1 — AutoGame for Conquer The World (WW2 / Modern / any map)
  Full autonomous bot + English "Aurora" UI with Lucide icons.
  Presets: Classic / Aggressive / Money.
  v4.0: war preparation — divisions line up on the target's border while the
        war justification is being prepared (even spread, border forts, army
        production boost); moving divisions are re-routed mid-move when an
        enemy appears nearby or a better target shows up; brand-new English
        interface with free Lucide icons (ISC License).
  v4.1: congestion-free movement — the game only lets a division enter an empty
        tile, so the route search now walks around friendly units, every order
        reserves its destination (no two divisions pick the same tile) and a
        division that is already waiting/blocked is re-routed like a moving one.
  v4.2: budget control — daily profit is kept positive: the Consumer Goods
        share is raised whenever taxes stop covering army/navy upkeep, and the
        army goal is capped by the upkeep the economy can actually pay.
  v4.3: divisions attack enemy-held tiles again (several attackers flank the
        defender; a division at 20 health or less has retreated and waits to
        heal); phone-ready window — collapse to a draggable mini bar, tap to
        expand, touch dragging, layout follows screen rotation.
  v4.4: war allocation — every enemy gets a share of the army proportional
        to its strength (divisions, factories, territory); each enemy has
        its own front field so divisions march to the front they were
        assigned to, and the army goal scales with enemy pressure.
  v4.4.1: smooth movement — colours, passability and free tiles are computed
        once per tick, so the path search no longer calls pcall+ToHex per
        neighbour per enemy (fixes the 2-second lag).
  v4.5: stability guard — Crackdown / Counter-Intelligence are used as soon
        as stability slides or tension builds, PP is reserved for them, no new
        wars while unstable, State Propaganda / Martial Law keep order, and
        puppet prompts only accept countries whose capital we hold (never
        submit to a victor). Tiles are indexed by integers for fast pathing.
  v4.6: naval invasions — a few divisions are sent to a port with free
        transports, hold the port tile, get loaded (one ship per division),
        the loaded fleet exits port and sails; MoveFleet with a sea path that
        ends on an enemy coastal tile lands the troops there (second front).
  v4.7: war target — the Diplomacy tab has an "Attack country" selector
        (Auto or a chosen country). The bot justifies war on it, builds up
        divisions until stronger than the target, stages on its border, and
        declares war only when the justification is ready and the army is
        big enough; random other wars are skipped while a target is set.
  v4.8: research + naval combat — the budget controller saves money for the
        cheapest eligible tech (and destroyers at war) by raising the profit
        target; warship fleets hunt enemy fleets (nearest one we outgun) and
        the battle starts when both fleets share a sea tile.
  v4.9: reactive coast defence + more presets — loaded enemy fleets next
        to our coast make the nearest divisions rush to the beach tile;
        Normal and Naval presets in Auto; reaction toggles for coast
        defence, fleet hunting and research savings.
--]]

-- ============================================================================
-- Services & player
-- ============================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local task = task or { wait = wait, spawn = spawn, delay = delay }
local DSHRemotes, DSHModules, DSHState, DSHUtil, DSHMap, DSHGui = {}, {}, {}, {}, {}, {}
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	for _ = 1, 600 do
		task.wait(0.1)
		LocalPlayer = Players.LocalPlayer
		if LocalPlayer then break end
	end
end
assert(LocalPlayer, "DeepSeek Hub must run on a Roblox client")

local GENV = nil
pcall(function()
	local g = type(getgenv) == "function" and getgenv() or nil
	if type(g) == "table" then GENV = g end
end)
if type(GENV) ~= "table" then GENV = _G end
if type(GENV) ~= "table" then GENV = {} end
local okGen, gen = pcall(function() return (tonumber(GENV.AutoGameGen) or 0) + 1 end)
local MY_GEN = okGen and gen or 1
DeepSeekGenSetOk = pcall(function() GENV.AutoGameGen = MY_GEN end)
local function isCurrentGeneration()
	if DeepSeekGenSetOk == false then return true end
	local ok, cur = pcall(function() return GENV.AutoGameGen end)
	if not ok or cur == nil then return true end
	return cur == MY_GEN
end

function DeepSeekGuiParent()
	local lp = Players.LocalPlayer
	if lp then
		local pg = lp:FindFirstChild("PlayerGui")
		if pg and typeof(pg) == "Instance" then return pg end
	end
	local okH, hui = pcall(function()
		if type(gethui) == "function" then return gethui() end
		return nil
	end)
	if okH and typeof(hui) == "Instance" then return hui end
	local okC, cg = pcall(function() return game:GetService("CoreGui") end)
	if okC and typeof(cg) == "Instance" then return cg end
	return nil
end

function DeepSeekBootUI(text)
	pcall(function()
		local pg = DeepSeekGuiParent()
		if not pg then return end
		local sg = pg:FindFirstChild("DeepSeekHubBoot")
		if not sg then
			sg = Instance.new("ScreenGui")
			sg.Name = "DeepSeekHubBoot"
			sg.ResetOnSpawn = false
			sg.IgnoreGuiInset = true
			sg.DisplayOrder = 999998
			sg.Parent = pg
			local f = Instance.new("Frame")
			f.Name = "Box"
			f.Size = UDim2.new(0, 280, 0, 46)
			f.Position = UDim2.new(0.5, -140, 0, 12)
			f.BackgroundColor3 = Color3.fromRGB(11, 14, 21)
			f.BackgroundTransparency = 0.05
			f.BorderSizePixel = 0
			f.Parent = sg
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 10)
			corner.Parent = f
			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.fromRGB(80, 120, 255)
			stroke.Transparency = 0.3
			stroke.Thickness = 1
			stroke.Parent = f
			local lbl = Instance.new("TextLabel")
			lbl.Name = "Text"
			lbl.Size = UDim2.new(1, -20, 1, 0)
			lbl.Position = UDim2.new(0, 10, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.TextColor3 = Color3.fromRGB(230, 236, 255)
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 13
			lbl.TextWrapped = true
			lbl.Text = text or "DeepSeek Hub: loading..."
			lbl.Parent = f
		else
			local box = sg:FindFirstChild("Box")
			local lbl = box and box:FindFirstChild("Text")
			if lbl then lbl.Text = text or "" end
		end
	end)
end

function DeepSeekHideBoot()
	pcall(function()
		local pg = DeepSeekGuiParent()
		local boot = pg and pg:FindFirstChild("DeepSeekHubBoot")
		if boot then boot:Destroy() end
	end)
end

function DeepSeekTouchOnly()
	local okP, pref = pcall(function() return UserInputService.PreferredInput end)
	if okP and pref ~= nil then
		local okT, isTouch = pcall(function() return pref == Enum.PreferredInput.Touch end)
		if okT and isTouch then return true end
	end
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

function DeepSeekViewportSize()
	local okC, cam = pcall(function() return workspace.CurrentCamera end)
	if okC and cam and cam.ViewportSize.X > 0 and cam.ViewportSize.Y > 0 then return cam.ViewportSize end
	if DeepSeekTouchOnly() then return Vector2.new(720, 1280) end
	return Vector2.new(1280, 720)
end

-- ============================================================================
-- Remotes
-- ============================================================================
function DeepSeekWaitChild(parent, name, tries)
	if not parent then return nil end
	local found = parent:FindFirstChild(name)
	if found then return found end
	local limit = tries or 8
	for _ = 1, limit do
		local ok, res = pcall(function() return parent:WaitForChild(name, 0.5) end)
		if ok and res then return res end
		local again = parent:FindFirstChild(name)
		if again then return again end
		task.wait(0.5)
	end
	return parent:FindFirstChild(name)
end

DeepSeekBootUI("DeepSeek Hub: loading game data...")
local RS = ReplicatedStorage
local Common = DeepSeekWaitChild(RS, "Common")
local Countries = DeepSeekWaitChild(RS, "Countries")
 DSHRemotes.PlayerRemotes = DeepSeekWaitChild(RS, "Player")
 DSHRemotes.ArmyRemotes = DeepSeekWaitChild(RS, "Army")
 DSHRemotes.GovernmentRemotes = DeepSeekWaitChild(RS, "Government")
 DSHRemotes.ResearchRemotes = DeepSeekWaitChild(RS, "Research")
 DSHRemotes.DiplomacyRemotes = DeepSeekWaitChild(RS, "Diplomacy")
 DSHRemotes.CitiesRemotes = DeepSeekWaitChild(RS, "Cities")
 DSHRemotes.PortRemotes = DeepSeekWaitChild(DSHRemotes.CitiesRemotes, "Port")
 DSHRemotes.EconomyRemotes = DeepSeekWaitChild(RS, "Economy")
 DSHRemotes.FleetRemotes = DeepSeekWaitChild(RS, "Fleet")
 DSHRemotes.PlanesRemotes = DeepSeekWaitChild(RS, "Planes")
 DSHRemotes.TileProjectRemotes = DeepSeekWaitChild(RS, "TileProjects")
 DSHRemotes.StrikeRemotes = DeepSeekWaitChild(RS, "Strikes")
 DSHRemotes.ProductionRemotes = DeepSeekWaitChild(RS, "Production")
 DSHRemotes.ServersRemotes = DeepSeekWaitChild(RS, "Servers")
 DSHRemotes.DailyRewardRemotes = DeepSeekWaitChild(RS, "DailyReward")
DeepSeekBootUI("DeepSeek Hub: starting menu...")

local function safeRequire(parent, name)
	if not parent then return nil end
	local module = parent:FindFirstChild(name)
	if not module or not module:IsA("ModuleScript") then return nil end
	local ok, result = pcall(require, module)
	if ok then return result end
	return nil
end

 DSHModules.ResearchCommon = safeRequire(Common, "ResearchCommon")
 DSHModules.NavyCommon = safeRequire(Common, "NavyCommon")
 DSHModules.ArmyCommon = safeRequire(Common, "ArmyCommon")
 DSHModules.DiplomacyCommon = safeRequire(Common, "DiplomacyCommon")
 DSHModules.StabilityCommon = safeRequire(Common, "StabilityCommon")
 DSHModules.CivilWarCommon = safeRequire(Common, "CivilWarCommon")
 DSHModules.PoliciesCommon = safeRequire(Common, "PoliciesCommon")
 DSHModules.StrikesCommon = safeRequire(Common, "StrikesCommon")
 DSHModules.CountryProductionCommon = safeRequire(Common, "CountryProductionCommon")

-- ============================================================================
-- Helpers
-- ============================================================================
 function DSHUtil.jdec(value, fallback)
	if type(value) ~= "string" or value == "" then return fallback end
	local ok, result = pcall(HttpService.JSONDecode, HttpService, value)
	if ok and result ~= nil then return result end
	return fallback
end

 function DSHUtil.getAttr(instance, name, default)
	if not instance then return default end
	local ok, value = pcall(function() return instance:GetAttribute(name) end)
	if ok and value ~= nil then return value end
	return default
end

 function DSHUtil.getChild(parent, name)
	if not parent then return nil end
	return parent:FindFirstChild(name)
end

 function DSHUtil.fire(remote, ...)
	if not remote then return false end
	local ok = pcall(remote.FireServer, remote, ...)
	return ok
end

 function DSHUtil.invoke(remote, ...)
	if not remote then return false, nil end
	local ok, a, b, c = pcall(remote.InvokeServer, remote, ...)
	if ok then return a, b, c end
	return false, tostring(a)
end

 function DSHUtil.now()
	return Workspace:GetServerTimeNow()
end

function DeepSeekWriteFile(path, data)
	local fns = { writefile, write_file }
	for _, fn in ipairs(fns) do
		if type(fn) == "function" then
			local ok = pcall(fn, path, data)
			if ok then return true end
		end
	end
	return false
end

function DeepSeekReadFile(path)
	local fns = { readfile, read_file }
	for _, fn in ipairs(fns) do
		if type(fn) == "function" then
			local ok, data = pcall(fn, path)
			if ok and type(data) == "string" then return data end
		end
	end
	return nil
end

function DeepSeekFileExists(path)
	local fns = { isfile, file_exists }
	for _, fn in ipairs(fns) do
		if type(fn) == "function" then
			local ok, res = pcall(fn, path)
			if ok then return res == true end
		end
	end
	return false
end

function DeepSeekProtectGui(sg)
	pcall(function()
		if type(syn) == "table" and type(syn.protect_gui) == "function" then syn.protect_gui(sg); return end
		if type(protect_gui) == "function" then protect_gui(sg); return end
	end)
end

 DSHState.lastCall = { diplo = { botDeclaredAt = {}, userStartedWars = {}, pendingAllianceRequests = {}, lastAllies = {}, botAllianceAskedAt = {} } }
 function DSHUtil.canCall(key, interval)
	local t = os.clock()
	local prev = DSHState.lastCall[key]
	if prev and (t - prev) < interval then return false end
	DSHState.lastCall[key] = t
	return true
end

-- ============================================================================
-- Config + Presets
-- ============================================================================
local Config = {
	Preset = "Classic",
	PresetValues = {},
	AutoCountry = true,
	AutoProduction = true,
	AutoResearch = true,
	ResearchFocus = true,
	AutoGovernment = true,
	AutoPolicies = true,
	AutoStability = true,
	AutoDiplomacy = true,
	AutoArmy = true,
	AutoArmyGroups = true,
	AutoCities = true,
	AutoOperations = true,
	AutoGenerals = true,
	AutoNavy = true,
	AutoFleets = true,
	AutoAirforce = true,
	AutoTileProjects = true,
	AutoStrikes = true,
	AutoMissiles = true,
	AutoDaily = true,
	AutoAlliance = true,
	AutoAcceptAlliance = false,
	RespectManualDiplomacy = true,
	AllianceBlocklist = {},
	AutoDefendCoast = true,
	AutoHuntFleets = true,
	AutoSaveResearch = true,
	AutoSquads = true,
	SquadSize = 3,
	PrepareWar = true,
	UseCustomProduction = false,
	Aggression = 50,
	ReserveMoney = 25000,
	MoneyMargin = 400,
	ArmyBudgetShare = 50,
	ResearchShare = 50,
	FactoryShare = 50,
	NavyShare = 50,
	AirShare = 50,
	WarTargetThreshold = 50,
	TargetCountry = "",
	ProdInfantry = 30,
	ProdTank = 24,
	ProdAntiTank = 15,
	ProdFuel = 5,
	ProdConsumer = 26,
	RatioInfantry = 50,
	RatioTanks = 30,
	RatioAntiTank = 20,
}

local CONFIG_DEFAULTS = {}
for k, v in pairs(Config) do CONFIG_DEFAULTS[k] = v end

local PRESETS = {
	Classic = {
		Aggression = 50, ReserveMoney = 25000, MoneyMargin = 400, ArmyBudgetShare = 50, ResearchShare = 50,
		FactoryShare = 50, NavyShare = 50, AirShare = 50, WarTargetThreshold = 50,
		ProdInfantry = 30, ProdTank = 24, ProdAntiTank = 15, ProdFuel = 5, ProdConsumer = 26,
		RatioInfantry = 50, RatioTanks = 30, RatioAntiTank = 20,
		AutoAlliance = true, AutoOperations = true, UseCustomProduction = false,
	},
	Aggressive = {
		Aggression = 85, ReserveMoney = 12000, MoneyMargin = 300, ArmyBudgetShare = 80, ResearchShare = 35,
		FactoryShare = 60, NavyShare = 60, AirShare = 70, WarTargetThreshold = 85,
		ProdInfantry = 34, ProdTank = 30, ProdAntiTank = 16, ProdFuel = 7, ProdConsumer = 13,
		RatioInfantry = 45, RatioTanks = 40, RatioAntiTank = 15,
		AutoAlliance = false, AutoOperations = true, UseCustomProduction = true,
	},
	Money = {
		Aggression = 20, ReserveMoney = 120000, MoneyMargin = 1000, ArmyBudgetShare = 25, ResearchShare = 60,
		FactoryShare = 85, NavyShare = 20, AirShare = 20, WarTargetThreshold = 25,
		ProdInfantry = 20, ProdTank = 14, ProdAntiTank = 8, ProdFuel = 3, ProdConsumer = 55,
		RatioInfantry = 60, RatioTanks = 20, RatioAntiTank = 20,
		AutoAlliance = true, AutoOperations = false, UseCustomProduction = true,
	},
	Normal = {
		Aggression = 55, ReserveMoney = 20000, MoneyMargin = 500, ArmyBudgetShare = 60, ResearchShare = 55,
		FactoryShare = 60, NavyShare = 60, AirShare = 50, WarTargetThreshold = 55,
		ProdInfantry = 30, ProdTank = 26, ProdAntiTank = 15, ProdFuel = 5, ProdConsumer = 24,
		RatioInfantry = 50, RatioTanks = 30, RatioAntiTank = 20,
		AutoAlliance = true, AutoOperations = true, UseCustomProduction = false,
	},
	Naval = {
		Aggression = 65, ReserveMoney = 18000, MoneyMargin = 450, ArmyBudgetShare = 50, ResearchShare = 55,
		FactoryShare = 55, NavyShare = 95, AirShare = 40, WarTargetThreshold = 65,
		ProdInfantry = 28, ProdTank = 24, ProdAntiTank = 14, ProdFuel = 6, ProdConsumer = 28,
		RatioInfantry = 52, RatioTanks = 28, RatioAntiTank = 20,
		AutoAlliance = true, AutoOperations = true, UseCustomProduction = false,
	},
}

local function getPresetValues(name)
	local base = PRESETS[name] or PRESETS.Classic
	local result = {}
	for k, v in pairs(base) do result[k] = v end
	local custom = type(Config.PresetValues) == "table" and Config.PresetValues[name] or nil
	if type(custom) == "table" then
		for k, v in pairs(custom) do
			if Config[k] ~= nil and k ~= "Preset" and k ~= "PresetValues" and k ~= "AllianceBlocklist" then result[k] = v end
		end
	end
	return result
end

local function syncPresetOverrides()
	local name = Config.Preset
	local base = type(name) == "string" and PRESETS[name] or nil
	if not base then return end
	if type(Config.PresetValues) ~= "table" then Config.PresetValues = {} end
	local custom = nil
	for k, defaultVal in pairs(CONFIG_DEFAULTS) do
		if k ~= "Preset" and k ~= "PresetValues" and k ~= "TargetCountry" and k ~= "AllianceBlocklist" then
			local expected = base[k]
			if expected == nil then expected = defaultVal end
			local cur = Config[k]
			if cur ~= nil and cur ~= expected then
				if not custom then custom = {} end
				custom[k] = cur
			end
		end
	end
	Config.PresetValues[name] = custom
end

local CONFIG_FILE = "DeepSeekHubConfig.json"
 DSHState.controlRegistry = {}
 DSHState.presetCardRefreshers = {}

local function saveConfig()
	syncPresetOverrides()
	local ok, data = pcall(function() return HttpService:JSONEncode(Config) end)
	if not ok then return false end
	if DeepSeekWriteFile(CONFIG_FILE, data) then
		for _, fn in pairs(DSHState.presetCardRefreshers) do pcall(fn) end
		return true
	end
	return false
end

local function loadConfig()
	if type(readfile) ~= "function" and type(read_file) ~= "function" then return false end
	if type(isfile) == "function" or type(file_exists) == "function" then
		if not DeepSeekFileExists(CONFIG_FILE) then return false end
	end
	local data = DeepSeekReadFile(CONFIG_FILE)
	if type(data) ~= "string" then return false end
	local ok2, tbl = pcall(function() return HttpService:JSONDecode(data) end)
	if ok2 and type(tbl) == "table" then
		local hadRespect = type(tbl.RespectManualDiplomacy) == "boolean"
		for k, v in pairs(tbl) do
			if Config[k] ~= nil then Config[k] = v end
		end
		if not hadRespect then
			Config.AutoAcceptAlliance = false
			Config.RespectManualDiplomacy = true
		end
		if type(Config.AllianceBlocklist) ~= "table" then Config.AllianceBlocklist = {} end
		for _, fn in pairs(DSHState.controlRegistry) do pcall(fn) end
		return true
	end
	return false
end

-- ============================================================================
-- BotStatus
-- ============================================================================
 DSHState.statusLabel = nil
 DSHState.guiRefs = {}
local BotStatus = {
	phase = "starting",
	country = "-",
	lastError = "",
	note = "",
	reaction = "",
	staging = "",
	warPlan = "",
	userWars = "",
	capital = "",
	safeCapital = "",
	actions = 0,
	startedAt = os.time(),
}

 function DSHUtil.fmtShort(n)
	if type(n) ~= "number" then return "—" end
	n = math.floor(n)
	if n >= 1e9 then return string.format("%.2fB", n / 1e9) end
	if n >= 1e6 then return string.format("%.2fM", n / 1e6) end
	if n >= 1e4 then return string.format("%.1fK", n / 1e3) end
	if n >= 1000 then return string.format("%.2fK", n / 1e3) end
	return tostring(n)
end

 function DSHUtil.phaseText(phase)
	if phase == "running" then return "Running" end
	if phase == "starting" then return "Starting…" end
	if phase == "waiting for country" then return "Waiting for country" end
	if phase == "hopping server" then return "Server hopping" end
	if type(phase) == "string" and phase:sub(1, 9) == "selecting" then
		return "Selecting " .. phase:sub(11)
	end
	return tostring(phase or "—")
end

 function DSHUtil.publishStatus()
	local text = string.format(
		"[DeepSeek Hub] %s | %s | money=%s pp=%s mp=%s div=%s | actions=%d%s%s%s%s%s%s%s%s%s%s%s",
		BotStatus.phase, BotStatus.country,
		tostring(BotStatus.money or "-"), tostring(BotStatus.pp or "-"),
		tostring(BotStatus.manpower or "-"), tostring(BotStatus.divisions or "-"),
		BotStatus.actions,
		(BotStatus.staging ~= "" and (" | staging=" .. BotStatus.staging) or ""),
		(BotStatus.warPlan ~= "" and (" | war=" .. BotStatus.warPlan) or ""),
		(BotStatus.note ~= "" and (" | " .. BotStatus.note) or ""),
		(BotStatus.lastError ~= "" and (" | err: " .. BotStatus.lastError) or ""),
		((BotStatus.stability and (BotStatus.stability < 55 or (BotStatus.tension or 0) > 0)) and (" | stab=" .. tostring(BotStatus.stability) .. ((BotStatus.tension or 0) > 0 and ("/tension=" .. tostring(BotStatus.tension)) or "")) or ""),
		((BotStatus.embark and BotStatus.embark ~= "") and (" | embark=" .. BotStatus.embark) or ""),
		((type(Config.TargetCountry) == "string" and Config.TargetCountry ~= "") and (" | target=" .. Config.TargetCountry) or ""),
		((BotStatus.reaction and BotStatus.reaction ~= "") and (" | react=" .. BotStatus.reaction) or ""),
		(BotStatus.userWars ~= "" and (" | yourWar=" .. BotStatus.userWars) or ""),
		(BotStatus.capital ~= "" and (" | cap=" .. BotStatus.capital) or ""),
		(BotStatus.safeCapital ~= "" and (" | safeCap=" .. BotStatus.safeCapital) or "")
	)
	local ok, existing = pcall(function() return Workspace:FindFirstChild("AutoGameDebug") end)
	local sv = ok and existing or nil
	if not sv then
		sv = Instance.new("StringValue")
		sv.Name = "AutoGameDebug"
		pcall(function() sv.Parent = Workspace end)
	end
	pcall(function() sv.Value = text end)

	if DSHState.statusLabel and DSHState.statusLabel.Parent then
		local short = string.format("%s  ·  %d actions", BotStatus.country or "—", BotStatus.actions)
		if BotStatus.staging ~= "" then short = short .. "  ·  Staging: " .. BotStatus.staging end
		if BotStatus.note ~= "" then short = short .. "  ·  " .. BotStatus.note end
		if BotStatus.lastError ~= "" then short = short .. "  ·  " .. BotStatus.lastError end
		pcall(function() DSHState.statusLabel.Text = short end)
	end
	if DSHState.guiRefs.phase and DSHState.guiRefs.phase.Parent then DSHState.guiRefs.phase.Text = DSHUtil.phaseText(BotStatus.phase) end
	if DSHState.guiRefs.country and DSHState.guiRefs.country.Parent then DSHState.guiRefs.country.Text = tostring(BotStatus.country or "—") end
	if DSHState.guiRefs.money and DSHState.guiRefs.money.Parent then DSHState.guiRefs.money.Text = "$" .. DSHUtil.fmtShort(BotStatus.money) end
	if DSHState.guiRefs.pp and DSHState.guiRefs.pp.Parent then DSHState.guiRefs.pp.Text = DSHUtil.fmtShort(BotStatus.pp) end
	if DSHState.guiRefs.divisions and DSHState.guiRefs.divisions.Parent then DSHState.guiRefs.divisions.Text = DSHUtil.fmtShort(BotStatus.divisions) end
	if DSHState.guiRefs.manpower and DSHState.guiRefs.manpower.Parent then DSHState.guiRefs.manpower.Text = DSHUtil.fmtShort(BotStatus.manpower) end
	if DSHState.guiRefs.pillStatus and DSHState.guiRefs.pillStatus.Parent then
		DSHState.guiRefs.pillStatus.Text = string.format("%s · %s", DSHUtil.phaseText(BotStatus.phase), tostring(BotStatus.country or "—"))
	end
	if DSHState.guiRefs.pillDot and DSHState.guiRefs.pillDot.Parent then
		DSHState.guiRefs.pillDot.BackgroundColor3 = BotStatus.phase == "running" and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(109, 139, 255)
	end
end

 function DSHUtil.logError(where, err)
	BotStatus.lastError = string.format("%s: %s", where, tostring(err):sub(1, 160))
end

 function DSHUtil.markAction()
	BotStatus.actions += 1
end

local PerfTimes = {}
 function DSHUtil.safeCall(name, fn, ...)
	local t0 = os.clock()
	local ok, err = pcall(fn, ...)
	PerfTimes[name] = os.clock() - t0
	if not ok then DSHUtil.logError(name, err) end
end

 function DSHUtil.publishPerf(total)
	local parts = {}
	for name, dt in pairs(PerfTimes) do
		if dt >= 0.003 then parts[#parts + 1] = { name = name, dt = dt } end
	end
	table.sort(parts, function(a, b) return a.dt > b.dt end)
	local out = { string.format("total=%.0fms", total * 1000) }
	for i = 1, math.min(#parts, 8) do
		out[#out + 1] = string.format("%s=%.0fms", parts[i].name, parts[i].dt * 1000)
	end
	local sv = Workspace:FindFirstChild("AutoGamePerf")
	if not sv then
		sv = Instance.new("StringValue")
		sv.Name = "AutoGamePerf"
		pcall(function() sv.Parent = Workspace end)
	end
	pcall(function() sv.Value = table.concat(out, " ") end)
	table.clear(PerfTimes)
end

-- ============================================================================
-- World caches
-- ============================================================================
 DSHMap.colorToCountry = {}
 DSHMap.countryByName = {}

 function DSHMap.refreshCountryMaps()
	table.clear(DSHMap.colorToCountry)
	table.clear(DSHMap.countryByName)
	for _, c in ipairs(Countries:GetChildren()) do
		if c:IsA("ObjectValue") then
			DSHMap.countryByName[c.Name] = c
			local color = DSHUtil.getAttr(c, "color")
			if typeof(color) == "Color3" then
				DSHMap.colorToCountry[color:ToHex()] = c.Name
			end
		end
	end
end

DeepSeekCountryAliases = {
	["united kingdom"] = { "britain", "british", "uk", "u.k.", "great britain", "england", "британия", "британская", "англия", "великобритания" },
	["united states"] = { "usa", "u.s.a.", "us", "america", "сша", "америка", "соединенные штаты" },
	["german reich"] = { "germany", "германия", "рейх", "третий рейх" },
	["ussr"] = { "russia", "soviet union", "soviet", "ссср", "россия", "советский союз" },
	["turkey"] = { "turkiye", "türkiye", "турция" },
	["democratic spain"] = { "spain", "испания" },
	["mandate of palestine"] = { "palestine", "палестина" },
	["central arabia"] = { "saudi arabia", "саудовская аравия" },
}

function DeepSeekCountryMatches(name, query)
	if query == nil or query == "" then return true end
	local q = string.lower(tostring(query))
	local n = string.lower(tostring(name))
	if string.find(n, q, 1, true) ~= nil then return true end
	local aliases = DeepSeekCountryAliases[n]
	if aliases then
		for _, a in ipairs(aliases) do
			if string.find(a, q, 1, true) ~= nil or string.find(q, a, 1, true) ~= nil then return true end
		end
	end
	return false
end

function DeepSeekResolveCountry(name)
	if type(name) ~= "string" or name == "" then return nil end
	if DSHMap.countryByName[name] then return name end
	for candidate in pairs(DSHMap.countryByName) do
		if DeepSeekCountryMatches(candidate, name) then return candidate end
	end
	return nil
end

 DSHState.tileHexMemo = setmetatable({}, { __mode = "k" })
 function DSHMap.tileColorHex(tile)
	if not tile then return "" end
	local memo = DSHState.tileHexMemo[tile]
	local color
	if memo then
		color = tile.Color
		if memo.color == color then return memo.hex end
	else
		local ok, c = pcall(function() return tile.Color end)
		if not ok then return "" end
		color = c
	end
	if typeof(color) == "Color3" then
		local hex = color:ToHex()
		DSHState.tileHexMemo[tile] = { color = color, hex = hex }
		return hex
	end
	return ""
end

 function DSHMap.tileCountryName(tile)
	return DSHMap.colorToCountry[DSHMap.tileColorHex(tile)]
end

 DSHState.MapCache = { map = nil, tiles = {}, adj = {}, version = nil }

 function DSHMap.rebuildMapCache()
	local map = Workspace:FindFirstChild("Map")
	if not map or not map:IsA("Model") then DSHState.MapCache.map = nil; return end
	local tiles = {}
	local adj = {}
	local byName = {}
	local sea = {}
	local land = {}
	for _, t in ipairs(map:GetChildren()) do
		if t:IsA("BasePart") then
			tiles[#tiles + 1] = t; byName[t.Name] = t
			if string.match(t.Name, "^Sea") then sea[t] = true else land[#land + 1] = t end
		end
	end
	for _, t in ipairs(tiles) do
		local neighbours = {}
		local raw = DSHUtil.getAttr(t, "TileNeighbours")
		if type(raw) == "string" then
			for name in string.gmatch(raw, "([^,]+)") do
				local other = byName[name] or byName[string.match(name, "^%s*(.-)%s*$")]
				if other then neighbours[#neighbours + 1] = other end
			end
		end
		adj[t] = neighbours
	end
	local idx = {}
	local tileOfIdx = {}
	local nameToIdx = {}
	for i, t in ipairs(tiles) do
		idx[t] = i
		tileOfIdx[i] = t
		nameToIdx[t.Name] = i
	end
	local adjIdx = {}
	for i, t in ipairs(tiles) do
		local list = {}
		for _, n in ipairs(adj[t]) do
			local ni = idx[n]
			if ni then list[#list + 1] = ni end
		end
		adjIdx[i] = list
	end
	local landIdx = {}
	for i, t in ipairs(tiles) do
		if not sea[t] then landIdx[#landIdx + 1] = i end
	end
	DSHState.MapCache.idx = idx; DSHState.MapCache.tileOfIdx = tileOfIdx; DSHState.MapCache.nameToIdx = nameToIdx; DSHState.MapCache.adjIdx = adjIdx; DSHState.MapCache.landIdx = landIdx
	DSHState.MapCache.map = map; DSHState.MapCache.tiles = tiles; DSHState.MapCache.adj = adj; DSHState.MapCache.byName = byName; DSHState.MapCache.sea = sea; DSHState.MapCache.land = land
	DSHState.MapCache.version = DSHUtil.getAttr(Workspace, "landLinksVersion")
end

 function DSHMap.getMapCache()
	local map = Workspace:FindFirstChild("Map")
	if DSHState.MapCache.map ~= map or DSHUtil.getAttr(Workspace, "landLinksVersion") ~= DSHState.MapCache.version then
		DSHMap.rebuildMapCache()
	end
	return DSHState.MapCache
end

 function DSHMap.tileHasModel(tile)
	return tile and tile:FindFirstChildWhichIsA("Model") ~= nil
end

 function DSHMap.getTroopModel(tile)
	return tile and tile:FindFirstChildWhichIsA("Model")
end

-- FIXED: find a specific country's troop model on a tile (skips decor models)
 function DSHMap.findTroopModelByColor(tile, colorHex)
	if not tile then return nil end
	for _, ch in ipairs(tile:GetChildren()) do
		if ch:IsA("Model") then
			local c = DSHUtil.getAttr(ch, "color")
			if typeof(c) == "Color3" and c:ToHex() == colorHex then return ch end
		end
	end
	return nil
end

 function DSHMap.isSea(tile)
	return tile and string.match(tile.Name, "^Sea") ~= nil
end

-- ============================================================================
-- Country selection
-- ============================================================================
 DSHState.lastServerHop = -1000
 DSHState.lastCountryAttempt = -100
 DSHState.selectionCandidate = nil

local function getAvailableCountries()
	local list = {}
	for _, c in ipairs(Countries:GetChildren()) do
		if c:IsA("ObjectValue") and c.Value == nil and DSHUtil.getAttr(c, "isDead") ~= true then
			local score = (DSHUtil.getAttr(c, "tileCount", 0) or 0)
				+ (DSHUtil.getAttr(c, "factories", 0) or 0) * 3
				+ (DSHUtil.getAttr(c, "divisions", 0) or 0) * 5
				+ math.floor(math.max(0, (DSHUtil.getAttr(c, "money", 0) or 0) - 30000) / 5000)
			list[#list + 1] = { obj = c, name = c.Name, score = score }
		end
	end
	table.sort(list, function(a, b) return a.score > b.score end)
	return list
end

local function trySelectCountry()
	if os.clock() - DSHState.lastCountryAttempt < 2 then return end
	DSHState.lastCountryAttempt = os.clock()
	local avail = getAvailableCountries()
	if #avail == 0 then
		if os.clock() - DSHState.lastServerHop > 20 then
			DSHState.lastServerHop = os.clock()
			local ok, servers = pcall(function() return DSHRemotes.ServersRemotes.GetServers:InvokeServer("All", "All") end)
			if ok and type(servers) == "table" then
				local best, bestScore = nil, -1
				for _, s in ipairs(servers) do
					local availCount = tonumber(s.availableCountries) or 0
					local players = tonumber(s.players) or 0
					if availCount >= 5 and players < 14 and s.serverId then
						local score = availCount * 2 - players
						if score > bestScore then best, bestScore = s, score end
					end
				end
				if best then
					BotStatus.phase = "hopping server"
					DSHUtil.publishStatus()
					pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, best.serverId, LocalPlayer) end)
				end
			end
		end
		return
	end
	if DSHState.selectionCandidate and DSHState.selectionCandidate.Parent == Countries and DSHState.selectionCandidate.Value == nil and DSHUtil.getAttr(DSHState.selectionCandidate, "isDead") ~= true then
	else
		DSHState.selectionCandidate = avail[1].obj
	end
	if not DSHState.selectionCandidate then return end
	BotStatus.phase = "selecting " .. DSHState.selectionCandidate.Name
	DSHUtil.publishStatus()
	DSHUtil.fire(DSHRemotes.PlayerRemotes.CountrySelected, DSHState.selectionCandidate.Name)
	DSHUtil.markAction()
	DSHState.selectionCandidate = nil
end

local function getMyCountry()
	local holder = LocalPlayer:FindFirstChild("Country")
	local country = holder and holder.Value
	if country and country:IsA("ObjectValue") and country.Parent == Countries and DSHUtil.getAttr(country, "isDead") ~= true then
		return country
	end
	return nil
end

-- ============================================================================
-- Pathfinding
-- ============================================================================
local function getAllowedColors(country)
	local allowed = {}
	local myColor = DSHUtil.getAttr(country, "color")
	if typeof(myColor) == "Color3" then allowed[myColor:ToHex()] = true end
	local diplomacy = DSHUtil.getChild(country, "Diplomacy")
	if diplomacy then
		for _, folderName in ipairs({ "Enemies", "Allies", "Puppets" }) do
			local folder = DSHUtil.getChild(diplomacy, folderName)
			if folder then
				for _, v in ipairs(folder:GetChildren()) do
					if v:IsA("ObjectValue") and v.Value then
						local c = DSHUtil.getAttr(v.Value, "color")
						if typeof(c) == "Color3" then allowed[c:ToHex()] = true end
					end
				end
			end
		end
	end
	for _, t in ipairs(DSHMap.getMapCache().tiles) do
		local hex = DSHMap.tileColorHex(t)
		if hex ~= "" and DSHMap.colorToCountry[hex] == nil then allowed[hex] = true end
	end
	return allowed
end

local function findNavalPath(fromTile, toTile, allowed)
	if not fromTile or not toTile or fromTile == toTile then return nil end
	local cache = DSHMap.getMapCache()
	if not cache.adj[fromTile] or not cache.adj[toTile] then return nil end
	if not DSHMap.isSea(fromTile) then return nil end
	local prev = { [fromTile] = false }
	local queue = { fromTile }
	local head = 1
	while head <= #queue do
		local current = queue[head]; head += 1
		if current == toTile then
			local path = {}
			local node = toTile
			while node do table.insert(path, 1, node); node = prev[node] end
			return path
		end
		for _, n in ipairs(cache.adj[current] or {}) do
			if prev[n] == nil then
				local isTarget = (n == toTile)
				local passable
				if isTarget then passable = DSHMap.isSea(n) or allowed[DSHMap.tileColorHex(n)] == true
				else passable = DSHMap.isSea(n) end
				if passable then prev[n] = current; queue[#queue + 1] = n end
			end
		end
	end
	return nil
end

-- ============================================================================
-- Diplomacy helpers
-- ============================================================================
local function getDiplomacySets(country)
	local enemies, allies, puppets, truces, justifications = {}, {}, {}, {}, {}
	local diplomacy = DSHUtil.getChild(country, "Diplomacy")
	if not diplomacy then return enemies, allies, puppets, truces, justifications end
	local function collect(folderName, target)
		local folder = DSHUtil.getChild(diplomacy, folderName)
		if not folder then return end
		for _, v in ipairs(folder:GetChildren()) do
			if v:IsA("ObjectValue") then target[v.Name] = v end
		end
	end
	collect("Enemies", enemies); collect("Allies", allies); collect("Puppets", puppets)
	collect("Truces", truces); collect("Justifications", justifications)
	return enemies, allies, puppets, truces, justifications
end

local function countKeys(t)
	local n = 0
	for _ in pairs(t) do n += 1 end
	return n
end

local function enemyNames(country)
	local enemies = getDiplomacySets(country)
	local list = {}
	for name, obj in pairs(enemies) do
		if obj.Value == nil or DSHUtil.getAttr(obj.Value, "isDead") ~= true then list[#list + 1] = name end
	end
	table.sort(list)
	return list
end

local function isFriendlyName(country, name)
	if name == country.Name then return true end
	local _, allies, puppets = getDiplomacySets(country)
	if allies[name] or puppets[name] then return true end
	local other = DSHMap.countryByName[name]
	if other and DSHUtil.getAttr(other, "puppetOf") == country.Name then return true end
	local suzerain = DSHUtil.getAttr(country, "puppetOf")
	if suzerain and (name == suzerain) then return true end
	return false
end

local function getBorderCountries(country)
	local result = {}
	local myColor = DSHUtil.getAttr(country, "color")
	if typeof(myColor) ~= "Color3" then return result end
	local myHex = myColor:ToHex()
	local cache = DSHMap.getMapCache()
	for _, tile in ipairs(cache.tiles) do
		if not DSHMap.isSea(tile) and DSHMap.tileColorHex(tile) == myHex then
			for _, n in ipairs(cache.adj[tile] or {}) do
				if not DSHMap.isSea(n) then
					local other = DSHMap.tileCountryName(n)
					if other and other ~= country.Name then result[other] = true end
				end
			end
		end
	end
	return result
end

local function countryPower(obj)
	if not obj then return 0 end
	return (DSHUtil.getAttr(obj, "divisions", 0) or 0) * 4
		+ (DSHUtil.getAttr(obj, "factories", 0) or 0)
		+ (DSHUtil.getAttr(obj, "tileCount", 0) or 0) / 10
end

local function armyPriority(country)
	local divisions = DSHUtil.getAttr(country, "divisions", 0) or 0
	local factories = DSHUtil.getAttr(country, "factories", 0) or 0
	local desired = math.max(8, math.floor(factories * 0.9 + 4))
	if #enemyNames(country) > 0 then desired = math.max(desired, 12) end
	local target = Config.TargetCountry
	if type(target) == "string" and target ~= "" then
		local obj = DSHMap.countryByName[target]
		local td = obj and tonumber(DSHUtil.getAttr(obj, "divisions", 0)) or 0
		if td > 0 then desired = math.max(desired, math.min(td + 6, 40)) end
	end
	return divisions < desired
end

local pickWarTarget, getPrepareTarget

-- ============================================================================
-- Managers (economy, research, government, diplomacy, army, navy, air)
-- ============================================================================
local PLANE_NAMES = { "CAS I", "CAS II", "Fighter I", "Fighter II", "Bomber I", "Bomber II" }
local MISSILE_NAMES = { "Short-Range Missiles", "Intermediate-Range Missile", "Intercontinental Missile" }

local function hasAnyAirfield(country)
	local cities = DSHUtil.getChild(country, "Cities")
	if not cities then return false end
	for _, city in ipairs(cities:GetChildren()) do
		if city:FindFirstChild("Airfield") then return true end
	end
	return false
end

local function computeProductionWeights(country)
	local items = DSHUtil.getChild(country, "ProductionItems")
	if not items then return {} end
	local weights = {}
	local function addWeight(name, weight)
		local item = items:FindFirstChild(name)
		if item and weight > 0 then weights[item] = (weights[item] or 0) + weight end
	end
	local function stockOf(name)
		local item = items:FindFirstChild(name)
		if not item then return 0 end
		return DSHUtil.getAttr(item, "stock", 0) or 0
	end
	local function fillFactor(item, baseWeight)
		local maxStock = DSHUtil.getAttr(item, "maxStock", math.huge)
		local stock = DSHUtil.getAttr(item, "stock", 0) or 0
		if type(maxStock) == "number" and maxStock < 1e12 then
			if stock >= maxStock - 1e-4 then return 0 end
			return baseWeight * math.clamp(1 - stock / maxStock, 0.15, 1)
		end
		return baseWeight
	end
	for _, name in ipairs({ "Infantry Equipment", "Anti-Tank", "Tank Parts", "Fuel" }) do
		local item = items:FindFirstChild(name)
		if item then
			local base = ({ ["Infantry Equipment"] = 0.30, ["Anti-Tank"] = 0.15, ["Tank Parts"] = 0.24, Fuel = 0.05 })[name]
			addWeight(name, fillFactor(item, base))
		end
	end
	if items:FindFirstChild("Uranium Ore") and stockOf("Uranium Ore") < 70 then addWeight("Uranium Ore", 0.05) end
	if items:FindFirstChild("U-235") and stockOf("U-235") < 120 then addWeight("U-235", 0.05) end
	if items:FindFirstChild("Nuke") and stockOf("Nuke") < 6 then addWeight("Nuke", 0.035) end
	if items:FindFirstChild("Hydrogen Bomb") and stockOf("Hydrogen Bomb") < 2 and stockOf("U-235") >= 150 then addWeight("Hydrogen Bomb", 0.012) end
	if items:FindFirstChild("Drones") and stockOf("Drones") < 15 then addWeight("Drones", 0.05) end
	for _, name in ipairs(MISSILE_NAMES) do
		if items:FindFirstChild(name) and stockOf(name) < 5 then addWeight(name, 0.018) end
	end
	if hasAnyAirfield(country) then
		local atWarNow = #enemyNames(country) > 0
		local prepNow = not atWarNow and getPrepareTarget ~= nil and getPrepareTarget(country) ~= nil
		local planeW = ((atWarNow and 0.06) or (prepNow and 0.045) or 0.03) * math.clamp((Config.AirShare or 50) / 50, 0.25, 2)
		for _, name in ipairs(PLANE_NAMES) do
			if items:FindFirstChild(name) then addWeight(name, planeW) end
		end
	end
	local total = 0
	for _, w in pairs(weights) do total += w end
	if total <= 0.001 then addWeight("Consumer Goods", 1); total = 1 end
	local cg = items:FindFirstChild("Consumer Goods")
	if cg then
		local cgWeight = math.max(0.25, 1 - total)
		weights[cg] = (weights[cg] or 0) + cgWeight
	end
	local sum = 0
	for _, w in pairs(weights) do sum += w end
	if sum > 0 then for item, w in pairs(weights) do weights[item] = w / sum end end

	if Config.UseCustomProduction then
		local custom = {}
		local function addCustom(name, w)
			local item = items:FindFirstChild(name)
			if item and w > 0 then custom[item] = w end
		end
		addCustom("Infantry Equipment", Config.ProdInfantry)
		addCustom("Tank Parts", Config.ProdTank)
		addCustom("Anti-Tank", Config.ProdAntiTank)
		addCustom("Fuel", Config.ProdFuel)
		addCustom("Consumer Goods", Config.ProdConsumer)
		local csum = 0
		for _, w in pairs(custom) do csum += w end
		if csum > 0 then
			weights = {}
			for it, w in pairs(custom) do weights[it] = w / csum end
		end
	end
	return weights
end

-- ============================================================================
-- Budget: keep the daily profit positive. The game charges each division an
-- upkeep (Military Personnel Expenses) plus Navy Expenses, while only Consumer
-- Goods factories generate tax income (~35 per factory). When profit drops
-- below the margin the Consumer Goods share is raised; the army goal is capped
-- by what that share can pay for.
-- ============================================================================
local TAX_PER_CG_FACTORY = 35
local MAX_CG_SHARE = 0.6
 DSHState.budgetState = { lastProfit = nil, lastAt = -100, targetShare = nil }

local function economyInfo(country)
	local eco = DSHUtil.getChild(country, "Economy")
	if not eco then return nil end
	local function num(name)
		local v = eco:FindFirstChild(name)
		if v and (v:IsA("NumberValue") or v:IsA("IntValue")) then return tonumber(v.Value) end
		return nil
	end
	local tax = num("Consumer Goods Tax Income")
	local military = num("Military Personnel Expenses")
	local navy = num("Navy Expenses") or 0
	local profit = DSHUtil.getAttr(eco, "profit", nil)
	if type(profit) ~= "number" then
		if tax and military then profit = tax - military - navy else return nil end
	end
	return { profit = profit, tax = tax or 0, military = military or 0, navy = navy }
end

local getEligibleTechs
 DSHState.cheapestTechCache = { t = -100, country = nil, price = nil }

local function budgetAdjustedWeights(country, weights)
	local items = DSHUtil.getChild(country, "ProductionItems")
	local cg = items and items:FindFirstChild("Consumer Goods")
	if not cg then return weights end
	local info = economyInfo(country)
	if not info then return weights end
	local factories = DSHUtil.getAttr(country, "factories", 0) or 0
	if factories <= 0 then return weights end
	local margin = Config.MoneyMargin or 400
	local money = DSHUtil.getAttr(country, "money", 0) or 0
	if money < 0 then margin += math.min(2500, -money / 40) end
	-- Save up for the next big purchase: the cheapest eligible technology and,
	-- while at war, our first warships. A higher daily profit target raises the
	-- Consumer Goods share so the treasury actually fills up and research runs.
	local needArmy = armyPriority(country)
	local savingsNeed = 0
	if Config.AutoResearch and Config.AutoSaveResearch ~= false and getEligibleTechs and not needArmy then
		local cheapest = nil
		if DSHState.cheapestTechCache.country == country and (os.clock() - DSHState.cheapestTechCache.t) < 3 then
			cheapest = DSHState.cheapestTechCache.price
		else
			local ok, list, _, freeSlots = pcall(getEligibleTechs, country)
			if ok and type(list) == "table" and (freeSlots or 0) > 0 then
				for _, techInfo in ipairs(list) do
					if not techInfo.purchased and (cheapest == nil or techInfo.price < cheapest) then cheapest = techInfo.price end
				end
			end
			DSHState.cheapestTechCache.t = os.clock()
			DSHState.cheapestTechCache.country = country
			DSHState.cheapestTechCache.price = cheapest
		end
		if cheapest then
			local need = cheapest - money
			if need > savingsNeed then savingsNeed = need end
		end
	end
	local atWarNow = #enemyNames(country) > 0
	local prepNavy = not atWarNow and getPrepareTarget ~= nil and getPrepareTarget(country) ~= nil
	if Config.AutoNavy and Config.NavyShare > 0 and (atWarNow or prepNavy) then
		local techs = DSHUtil.getChild(country, "Techs")
		local navy = DSHUtil.getChild(country, "Navy")
		if techs and navy then
			local warships, transports = 0, 0
			local fleetsFolder = navy:FindFirstChild("Fleets")
			if fleetsFolder then
				for _, fo in ipairs(fleetsFolder:GetChildren()) do
					local f = fo:IsA("ObjectValue") and fo.Value
					local ships = f and f:FindFirstChild("Ships")
					if ships then
						for _, ship in ipairs(ships:GetChildren()) do
							if ship:IsA("ObjectValue") then
								local st = tostring(DSHUtil.getAttr(ship, "shipType"))
								if not string.find(st, "Transport") then warships += 1 else transports += 1 end
							end
						end
					end
				end
			end
			local cities = DSHUtil.getChild(country, "Cities")
			if cities then
				for _, city in ipairs(cities:GetChildren()) do
					local port = city:FindFirstChild("Port")
					local docked = port and port:FindFirstChild("DockedShips")
					if docked then
						for _, ship in ipairs(docked:GetChildren()) do
							if ship:IsA("ObjectValue") then
								local st = tostring(DSHUtil.getAttr(ship, "shipType"))
								if not string.find(st, "Transport") then warships += 1 else transports += 1 end
							end
						end
					end
				end
			end
			local dTech = techs:FindFirstChild("Destroyer I")
			if dTech and DSHUtil.getAttr(dTech, "progress", 0) == 1 and warships < 2 then
				local price = DSHUtil.getAttr(dTech, "unitPrice", 0) or 0
				if price <= 0 then price = DSHUtil.getAttr(dTech, "price", 0) or 55000 end
				if DSHModules.NavyCommon and DSHModules.NavyCommon.GetShipPrice then
					local ok2, p = pcall(DSHModules.NavyCommon.GetShipPrice, dTech, navy)
					if ok2 and type(p) == "number" then price = p end
				end
				local need = price + 8000 - money
				if need > savingsNeed then savingsNeed = need end
			end
			local tTech = techs:FindFirstChild("Transport Ship II") or techs:FindFirstChild("Transport Ship I")
			if tTech and DSHUtil.getAttr(tTech, "progress", 0) == 1 and transports < 6 then
				local price = DSHUtil.getAttr(tTech, "unitPrice", 0) or 0
				if price <= 0 then price = DSHUtil.getAttr(tTech, "price", 0) or 30000 end
				if DSHModules.NavyCommon and DSHModules.NavyCommon.GetShipPrice then
					local ok2, p = pcall(DSHModules.NavyCommon.GetShipPrice, tTech, navy)
					if ok2 and type(p) == "number" then price = p end
				end
				local need = price + 6000 - money
				if need > savingsNeed then savingsNeed = need end
			end
		end
	end
	if savingsNeed > 0 then
		local scale = 0.5 + (Config.ResearchShare or 50) / 100
		local capSave = atWarNow and 10000 or 18000
		margin += math.clamp(savingsNeed / 3 * scale, 0, capSave)
	end
	local clock = os.clock()
	local actualShare = DSHUtil.getAttr(cg, "factoriesValue", 0) or 0
	if DSHState.budgetState.targetShare == nil or info.profit ~= DSHState.budgetState.lastProfit or (clock - DSHState.budgetState.lastAt) >= 20 then
		local target = actualShare + (margin - info.profit) / (TAX_PER_CG_FACTORY * factories)
		DSHState.budgetState.targetShare = math.clamp(target, 0.02, MAX_CG_SHARE)
		DSHState.budgetState.lastProfit = info.profit
		DSHState.budgetState.lastAt = clock
	end
	local share = DSHState.budgetState.targetShare
	local othersSum = 0
	for item, w in pairs(weights) do
		if item ~= cg then othersSum += w end
	end
	if Config.ResearchFocus and not needArmy then
		local focusShare = 0.85
		local focusAdjusted = {}
		for item, w in pairs(weights) do
			if item ~= cg then focusAdjusted[item] = othersSum > 0 and (w / othersSum * (1 - focusShare)) or 0 end
		end
		focusAdjusted[cg] = focusShare
		return focusAdjusted
	end
	local adjusted = {}
	for item, w in pairs(weights) do
		if item ~= cg then adjusted[item] = othersSum > 0 and (w / othersSum * (1 - share)) or 0 end
	end
	adjusted[cg] = share
	return adjusted
end

local function affordableDivisions(country)
	local factories = DSHUtil.getAttr(country, "factories", 0) or 0
	if factories <= 0 then return nil end
	local info = economyInfo(country)
	if not info then return nil end
	local divisions = DSHUtil.getAttr(country, "divisions", 0) or 0
	local upkeepPer = 50
	if divisions > 0 and info.military > 0 then
		local per = info.military / divisions
		if per > 1 then upkeepPer = per end
	end
	local cg = country.ProductionItems and country.ProductionItems:FindFirstChild("Consumer Goods")
	local cgFactories = cg and (DSHUtil.getAttr(cg, "factories", 0) or 0) or 0
	local base = math.max(0, info.tax - cgFactories * TAX_PER_CG_FACTORY)
	local maxTax = base + factories * MAX_CG_SHARE * TAX_PER_CG_FACTORY
	local margin = math.max(200, Config.MoneyMargin or 400)
	return math.max(0, math.floor((maxTax - info.navy - margin) / upkeepPer))
end

local function managerProduction(country)
	local items = DSHUtil.getChild(country, "ProductionItems")
	if not items then return end
	local children = items:GetChildren()
	local currentSum = 0
	for _, item in ipairs(children) do currentSum += DSHUtil.getAttr(item, "factoriesValue", 0) or 0 end
	local target = computeProductionWeights(country)
	target = budgetAdjustedWeights(country, target)
	for _, item in ipairs(children) do
		local current = DSHUtil.getAttr(item, "factoriesValue", 0) or 0
		local normalizedCurrent = currentSum > 0 and current / currentSum or 0
		local wanted = target[item] or 0
		if math.abs(normalizedCurrent - wanted) > 0.03 then
			if DSHUtil.canCall("prod_" .. item.Name, 3) then
				DSHUtil.fire(DSHRemotes.ProductionRemotes.SetProductionPercentage, item, wanted)
				DSHUtil.markAction()
			end
		end
	end
end

local function queueCount(instance, queueAttr, startAttr)
	local q = DSHUtil.getAttr(instance, queueAttr)
	if type(q) == "number" then return math.max(0, math.floor(q)) end
	if DSHUtil.getAttr(instance, startAttr) then return 1 end
	return 0
end

local getResearchWish

local function managerCities(country)
	local cities = DSHUtil.getChild(country, "Cities")
	local techs = DSHUtil.getChild(country, "Techs")
	if not cities or not techs then return end
	local money = DSHUtil.getAttr(country, "money", 0) or 0
	local manpower = DSHUtil.getAttr(country, "manpower", 0) or 0
	local queuedFactories = 0
	for _, city in ipairs(cities:GetChildren()) do
		queuedFactories += queueCount(city, "factoryBuildQueue", "factoryBuildStart")
	end
	local countryFactories = DSHUtil.getAttr(country, "factories", 0) or 0
	local factoryPrice = DSHUtil.getAttr(techs, "factoryPrice", 0) or 0
	local factoryPriceMult = DSHUtil.getAttr(techs, "factoryPriceMultiplier", 0) or 0
	local factoryTotalMult = DSHUtil.getAttr(techs, "factoryTotalPriceMultiplier", 0) or 0
	local factoryManpower = DSHUtil.getAttr(techs, "factoryManpowerPrice", 0) or 0
	local defensePrice = DSHUtil.getAttr(techs, "cityDefensesPrice", 0) or 0
	local defensePriceMult = DSHUtil.getAttr(techs, "cityDefensesPriceMultiplier", 0) or 0
	local wish = getResearchWish(country, 250000)
	local reserve = math.max(0, Config.ReserveMoney)

	local bestCity, bestCost = nil, math.huge
	for _, city in ipairs(cities:GetChildren()) do
		local factories = DSHUtil.getAttr(city, "factories", 0) or 0
		local maxFactories = DSHUtil.getAttr(city, "maxFactories", 0) or 0
		local q = queueCount(city, "factoryBuildQueue", "factoryBuildStart")
		if factories + q < maxFactories then
			local cost = factoryPrice * (1 + (factories + q) * factoryPriceMult + (countryFactories + queuedFactories) * factoryTotalMult)
			if cost < bestCost then bestCity, bestCost = city, cost end
		end
	end
	if bestCity and money >= bestCost + reserve + wish and manpower >= factoryManpower + 500 and DSHUtil.canCall("factoryBuy", 1.5) then
		DSHUtil.fire(DSHRemotes.CitiesRemotes.PurchaseFactory, bestCity); DSHUtil.markAction(); money -= bestCost; manpower -= factoryManpower
	end

	local bestDefCity, bestDefCost = nil, math.huge
	for _, city in ipairs(cities:GetChildren()) do
		local defenses = DSHUtil.getAttr(city, "defenses", 0) or 0
		local maxDefenses = DSHUtil.getAttr(city, "maxDefenses", 0) or 0
		local q = queueCount(city, "defenseBuildQueue", "defenseBuildStart")
		if defenses + q < maxDefenses then
			local cost = defensePrice * (1 + (defenses + q) * defensePriceMult)
			if cost < bestDefCost then bestDefCity, bestDefCost = city, cost end
		end
	end
	if bestDefCity and money >= bestDefCost + reserve + wish and DSHUtil.canCall("defenseBuy", 2) then
		DSHUtil.fire(DSHRemotes.CitiesRemotes.PurchaseDefense, bestDefCity); DSHUtil.markAction()
	end
end

local TECH_PRIORITY = {
	"Industry I", "Industry II", "Industry III",
	"Shipyard I", "Shipyard II", "Transport Ship I", "Transport Ship II", "Shipyard III",
	"Infantry Equipment II", "Infantry Equipment III", "Infantry Equipment IV",
	"Tank Parts II", "Tank Parts III", "Tank Parts IV",
	"Tank Turret I", "Tank Turret II", "Tank Turret III", "Tank Turret IV",
	"Anti-Tank I", "Anti-Tank II", "Anti-Tank III",
	"Airfield I", "Fighter I", "CAS I", "Bomber I",
	"Infantry Attack Equipment I", "Infantry Attack Equipment II",
	"Infantry Armor II", "Infantry Armor III", "Infantry Armor IV",
	"Support Equipment I", "Support Equipment II", "Support Equipment III",
	"Housing I", "Housing II", "Housing III",
	"Mechanization I", "Mechanization II", "Mechanization III",
	"Fortifications I", "Fortifications II", "Fortifications III",
	"Anti Air I", "Anti Air II", "Anti Air III",
	"Airfield II", "Airfield III",
	"Fighter II", "CAS II", "Bomber II",
	"Destroyer I", "Destroyer II", "Battleship I", "Battleship II",
	"Submarine I", "Submarine II",
	"Aircraft Carrier I", "Nuclear-Powered Carrier",
	"Coastal Defences", "Naval Mines",
	"Intelligence I", "Intelligence II", "Intelligence III",
	"Bridges", "Railways", "Underground Industry", "Nuclear Protection",
	"Ballistic Missiles I", "Ballistic Missiles II", "Ballistic Missiles III",
	"Uranium Mining", "Uranium Enrichment", "Nuke", "Hydrogen Bomb",
	"Drones I", "Drones II", "Poison Gas", "Gas Masks", "Nuclear Submarine",
}

local function isTechDone(country, name)
	local tech = country.Techs and country.Techs:FindFirstChild(name)
	return tech ~= nil and DSHUtil.getAttr(tech, "progress", 0) == 1
end

local function techRequirementsMet(country, name)
	local info = DSHModules.ResearchCommon and DSHModules.ResearchCommon.techs and DSHModules.ResearchCommon.techs[name]
	if not info then return true end
	for _, req in ipairs(info.required or {}) do
		if not isTechDone(country, req) then return false end
	end
	return true
end

getEligibleTechs = function(country)
	local techs = DSHUtil.getChild(country, "Techs")
	local slots = DSHUtil.getChild(country, "ResearchSlots")
	if not techs or not slots then return {}, {}, 0 end
	local inProgress = {}
	local freeSlots = 0
	for _, slot in ipairs(slots:GetChildren()) do
		if slot:IsA("ObjectValue") and slot.Value then inProgress[slot.Value.Name] = true
		else freeSlots += 1 end
	end
	local list = {}
	if freeSlots <= 0 then return list, inProgress, freeSlots end
	for _, tech in ipairs(techs:GetChildren()) do
		if tech:IsA("ObjectValue") and DSHUtil.getAttr(tech, "progress", 0) < 1 and not inProgress[tech.Name] then
			local name = tech.Name
			if techRequirementsMet(country, name) then
				local blocked = false
				if DSHModules.ResearchCommon then
					if DSHModules.ResearchCommon.GetTechBlockReason then blocked = DSHModules.ResearchCommon.GetTechBlockReason(name) ~= nil end
					if not blocked and DSHModules.ResearchCommon.GetFacilityBlockReason then blocked = DSHModules.ResearchCommon.GetFacilityBlockReason(name, country) ~= nil end
				end
				if not blocked then
					local purchased = DSHUtil.getAttr(tech, "purchased") == true
					local price = DSHUtil.getAttr(tech, "price", 0) or 0
					list[#list + 1] = { tech = tech, name = name, price = price, purchased = purchased }
				end
			end
		end
	end
	return list, inProgress, freeSlots
end

function getResearchWish(country, cap)
	if armyPriority(country) then return 0 end
	local list, _, freeSlots = getEligibleTechs(country)
	if freeSlots <= 0 then return 0 end
	local wish = math.huge
	for _, info in ipairs(list) do
		local cost = info.purchased and 0 or info.price
		if cost < wish then wish = cost end
	end
	if wish == math.huge then return 0 end
	return math.min(wish, cap or 0)
end

local function managerResearch(country)
	local eligible, inProgress, freeSlots = getEligibleTechs(country)
	if freeSlots <= 0 or #eligible == 0 then return end
	local byName = {}
	for _, info in ipairs(eligible) do byName[info.name] = info end
	local ordered = {}
	local used = {}
	for _, name in ipairs(TECH_PRIORITY) do
		local info = byName[name]
		if info and not used[info.tech] then used[info.tech] = true; ordered[#ordered + 1] = info end
	end
	local rest = {}
	for _, info in ipairs(eligible) do if not used[info.tech] then rest[#rest + 1] = info end end
	table.sort(rest, function(a, b)
		if a.price ~= b.price then return a.price < b.price end
		return a.name < b.name
	end)
	for _, info in ipairs(rest) do ordered[#ordered + 1] = info end

	local money = DSHUtil.getAttr(country, "money", 0) or 0
	local reserve = Config.ResearchFocus and 0 or math.floor((100 - Config.ResearchShare) * 2)
	local needArmy = armyPriority(country)
	local canBuyNow = (not needArmy) and DSHUtil.canCall("techBuy", Config.ResearchFocus and 0.1 or 0.3)
	for _, info in ipairs(ordered) do
		if freeSlots <= 0 then break end
		if not info.purchased and canBuyNow then
			if money >= info.price + reserve then
				local ok = DSHUtil.invoke(DSHRemotes.ResearchRemotes.TryPurchaseTech, info.tech)
				if ok then info.purchased = true; money -= info.price end
			end
		end
		if info.purchased and not inProgress[info.name] then
			if DSHUtil.canCall("researchStart_" .. info.name, Config.ResearchFocus and 0.1 or 0.2) then
				DSHUtil.fire(DSHRemotes.ResearchRemotes.StartResearch, info.tech)
				inProgress[info.name] = true
				freeSlots -= 1
				DSHUtil.markAction()
			end
		end
	end
end

local FOCUS_KEYWORDS = {
	"Factory Productivity", "Research Speed", "Consumer Goods Income", "Political Power Gain",
	"Manpower", "Division", "Attack", "Defense", "Stability", "Factory", "Airfield", "Ship",
	"Navy", "Missile", "Nuke", "Uranium", "Cost", "Build Time", "Replenishment", "Bunker",
	"Industry", "Air", "Research", "Trade", "Speed", "Army", "Expenses", "Upkeep",
}

local function focusScore(focus)
	local text = string.lower(focus.Name)
	local lines = DSHUtil.jdec(DSHUtil.getAttr(focus, "effectLines"), nil)
	if type(lines) == "table" then
		for _, line in ipairs(lines) do text = text .. " " .. string.lower(tostring(line)) end
	end
	local tooltip = DSHUtil.getAttr(focus, "tooltipDescription")
	if type(tooltip) == "string" then text = text .. " " .. string.lower(tooltip) end
	local score = 0
	for _, keyword in ipairs(FOCUS_KEYWORDS) do
		if string.find(text, string.lower(keyword), 1, true) then score += 1 end
	end
	if Config.ResearchFocus then
		if string.find(text, "research speed", 1, true) then score += 80
		elseif string.find(text, "research", 1, true) then score += 25 end
	end
	score -= (DSHUtil.getAttr(focus, "ppCost", 0) or 0) / 200
	return score
end

local function stabilityInfo(country)
	local gov = DSHUtil.getChild(country, "Government")
	local stability = DSHUtil.getAttr(gov, "stability", 60) or 60
	local target = DSHUtil.getAttr(gov, "stabilityTarget", stability) or stability
	local tension = 0
	if DSHModules.CivilWarCommon and DSHModules.CivilWarCommon.GetTension then
		local ok, t = pcall(DSHModules.CivilWarCommon.GetTension, country)
		if ok and type(t) == "number" then tension = t end
	end
	local oppSupport = 0
	if DSHModules.StabilityCommon and DSHModules.StabilityCommon.GetStrongestOpposition then
		local ok, _, sup = pcall(DSHModules.StabilityCommon.GetStrongestOpposition, country)
		if ok and type(sup) == "number" then oppSupport = sup end
	end
	local ops = 0
	if DSHModules.StabilityCommon and DSHModules.StabilityCommon.GetForeignOperations then
		local ok, list = pcall(DSHModules.StabilityCommon.GetForeignOperations, country)
		if ok and type(list) == "table" then ops = #list end
	end
	return stability, target, tension, oppSupport, ops
end

-- The country is close to unrest: save PP for Crackdown and stop starting wars.
local function stabilityDanger(country)
	local stability, target, tension, oppSupport, ops = stabilityInfo(country)
	return tension > 0 or stability < 48 or target < 42 or ops > 0 or oppSupport >= 25
end

-- PP kept aside for stability decisions (and for a war of independence when the
-- country is someone's puppet). Discretionary spending uses this reserve.
local function stabilityPPReserve(country)
	local reserve = 25
	if stabilityDanger(country) then reserve = 95 end
	local suzerain = DSHUtil.getAttr(country, "puppetOf")
	if suzerain then
		local needPP = 200
		if DSHModules.DiplomacyCommon and DSHModules.DiplomacyCommon.GetBreakFreeCosts then
			local ok, a = pcall(DSHModules.DiplomacyCommon.GetBreakFreeCosts, country)
			if ok and type(a) == "number" then needPP = a end
		end
		local locked = false
		if DSHModules.DiplomacyCommon and DSHModules.DiplomacyCommon.IsInPuppetIntegrationPeriod then
			local ok, r = pcall(DSHModules.DiplomacyCommon.IsInPuppetIntegrationPeriod, country)
			if ok then locked = r == true end
		end
		if not locked and needPP > reserve then reserve = needPP end
	end
	return reserve
end

local function managerGovernment(country)
	local gov = DSHUtil.getChild(country, "Government")
	if not gov then return end
	local focuses = DSHUtil.getChild(gov, "Focuses")
	if not focuses then return end
	local current = DSHUtil.jdec(DSHUtil.getAttr(gov, "currentFocuses"), {})
	if type(current) ~= "table" then current = {} end
	if #current > 0 then return end
	for _, focus in ipairs(focuses:GetChildren()) do
		local progress = DSHUtil.getAttr(focus, "progress", 0) or 0
		if focus:IsA("ObjectValue") and progress > 0 and progress < 1 then return end
	end
	if not DSHUtil.canCall("focusStart", 4) then return end
	local pp = DSHUtil.getAttr(country, "politicalPower", 0) or 0
	if Config.ResearchFocus then
		local reserve = 10 + stabilityPPReserve(country)
		local function focusReady(f)
			local reqs = DSHUtil.jdec(DSHUtil.getAttr(f, "required"), {})
			for _, reqName in ipairs(reqs) do
				local rf = focuses:FindFirstChild(reqName)
				if not rf or DSHUtil.getAttr(rf, "progress", 0) ~= 1 then return false end
			end
			return true
		end
		local function firstMissing(reqName)
			local rf = focuses:FindFirstChild(reqName)
			if not rf or DSHUtil.getAttr(rf, "progress", 0) == 1 then return nil end
			local reqs = DSHUtil.jdec(DSHUtil.getAttr(rf, "required"), {})
			for _, rn in ipairs(reqs) do
				local sub = firstMissing(rn)
				if sub then return sub end
			end
			return rf
		end
		for _, focus in ipairs(focuses:GetChildren()) do
			if focus:IsA("ObjectValue") and DSHUtil.getAttr(focus, "progress", 0) < 1 then
				local lines = DSHUtil.jdec(DSHUtil.getAttr(focus, "effectLines"), nil)
				local ftext = string.lower(tostring(focus.Name))
				if type(lines) == "table" then for _, line in ipairs(lines) do ftext = ftext .. " " .. string.lower(tostring(line)) end end
				if string.find(ftext, "research speed", 1, true) then
					local target = nil
					local required = DSHUtil.jdec(DSHUtil.getAttr(focus, "required"), {})
					for _, reqName in ipairs(required) do
						target = firstMissing(reqName)
						if target then break end
					end
					target = target or focus
					if focusReady(target) then
						local cost = DSHUtil.getAttr(target, "ppCost", 0) or 0
						if pp >= cost + reserve then DSHUtil.invoke(DSHRemotes.GovernmentRemotes.TryStartFocus, target); DSHUtil.markAction() end
					end
					return
				end
			end
		end
	end
	local best, bestScore = nil, -math.huge
	for _, focus in ipairs(focuses:GetChildren()) do
		if focus:IsA("ObjectValue") and DSHUtil.getAttr(focus, "progress", 0) < 1 then
			local required = DSHUtil.jdec(DSHUtil.getAttr(focus, "required"), {})
			local ok = true
			for _, reqName in ipairs(required) do
				local reqFocus = focuses:FindFirstChild(reqName)
				if not reqFocus or DSHUtil.getAttr(reqFocus, "progress", 0) ~= 1 then ok = false; break end
			end
			local cost = DSHUtil.getAttr(focus, "ppCost", 0) or 0
			if ok and pp >= cost + 10 + stabilityPPReserve(country) then
				local score = focusScore(focus)
				if score > bestScore then best, bestScore = focus, score end
			end
		end
	end
	if best then DSHUtil.invoke(DSHRemotes.GovernmentRemotes.TryStartFocus, best); DSHUtil.markAction() end
end

local function managerPolicies(country)
	if not DSHModules.PoliciesCommon then return end
	local gov = DSHUtil.getChild(country, "Government")
	if not gov then return end
	local pp = DSHUtil.getAttr(country, "politicalPower", 0) or 0
	local stability, target, tension, oppSupport, ops = stabilityInfo(country)
	local enemies = enemyNames(country)
	local atWar = #enemies > 0
	local active = {}
	if DSHModules.PoliciesCommon.GetActiveLaws then
		local ok, laws = pcall(DSHModules.PoliciesCommon.GetActiveLaws, country)
		if ok and type(laws) == "table" then active = laws end
	end
	local reserve = stabilityPPReserve(country)
	local function tryEnact(categoryId, lawId)
		if active[categoryId] == lawId then return end
		if not DSHUtil.canCall("policy_" .. categoryId, 6) then return end
		local blockReason = nil
		if DSHModules.PoliciesCommon.GetEnactBlockReason then
			local ok, reason = pcall(DSHModules.PoliciesCommon.GetEnactBlockReason, country, categoryId, lawId)
			if ok then blockReason = reason end
		end
		if blockReason then return end
		local ok, r = DSHUtil.invoke(DSHRemotes.GovernmentRemotes.TryEnactPolicy, categoryId, lawId)
		if r ~= false then DSHUtil.markAction() end
	end
	local conscription = active.Conscription
	-- Conscription laws cost stability: only escalate when the country is calm.
	if Config.ResearchFocus then
		if conscription ~= "Extensive" and conscription ~= "Total" and stability >= 44 and pp >= 100 + reserve then tryEnact("Conscription", "Extensive")
		elseif conscription ~= "Limited" and conscription ~= "Extensive" and conscription ~= "Total" and pp >= 50 + reserve then tryEnact("Conscription", "Limited") end
	elseif conscription ~= "Total" and atWar and stability >= 52 and pp >= 200 + reserve then tryEnact("Conscription", "Total")
	elseif conscription ~= "Extensive" and conscription ~= "Total" and stability >= 44 and pp >= 100 + reserve then tryEnact("Conscription", "Extensive")
	elseif conscription ~= "Limited" and conscription ~= "Extensive" and conscription ~= "Total" and pp >= 50 + reserve then tryEnact("Conscription", "Limited") end
	if atWar and stability >= 40 then
		if active.Economy ~= "TotalWar" and pp >= 150 + reserve then tryEnact("Economy", "TotalWar")
		elseif active.Economy ~= "War" and active.Economy ~= "TotalWar" and pp >= 75 + reserve then tryEnact("Economy", "War") end
	end
	-- Public order: stability first. Propaganda is cheap (+10 stability); Martial
	-- Law (+25, halves foreign influence) is the emergency brake when unrest
	-- builds and Crackdown is not running.
	if stability < 62 and pp >= 50 + 10 then
		if active.PublicOrder == nil or active.PublicOrder == "FreePress" then tryEnact("PublicOrder", "Propaganda") end
	end
	if (stability < 34 or tension > 0) and pp >= 150 + 10 then
		if active.PublicOrder ~= "MartialLaw" then
			local crackdownActive = DSHModules.StabilityCommon and DSHModules.StabilityCommon.IsDecisionActive and DSHModules.StabilityCommon.IsDecisionActive(country, "Crackdown", DSHUtil.now())
			if not crackdownActive then tryEnact("PublicOrder", "MartialLaw") end
		end
	end
end

local function managerStability(country)
	if not DSHModules.StabilityCommon then return end
	local pp = DSHUtil.getAttr(country, "politicalPower", 0) or 0
	local stability, target, tension, oppSupport, ops = stabilityInfo(country)
	BotStatus.stability = math.floor(stability)
	BotStatus.tension = math.floor(tension)
	local serverNow = DSHUtil.now()
	local crackdownCost = 75
	if DSHModules.StabilityCommon.GetDecisionPPCost then
		local ok, c = pcall(DSHModules.StabilityCommon.GetDecisionPPCost, country, "Crackdown")
		if ok and type(c) == "number" then crackdownCost = c end
	end
	local crackdownActive = DSHModules.StabilityCommon.IsDecisionActive(country, "Crackdown", serverNow)
	-- Crackdown ends every foreign operation against us, blocks uprisings and
	-- adds +15..20 stability for 3 minutes: use it as soon as stability starts
	-- sliding, unrest tension appears or a hostile operation is detected.
	local needCrackdown = tension > 0
		or stability < 46
		or target < 42
		or (oppSupport >= 25 and stability < 55)
		or (ops > 0 and stability < 60)
	if needCrackdown and not crackdownActive and pp >= crackdownCost + 10 then
		if DSHUtil.canCall("decision_crackdown", 5) and DSHModules.StabilityCommon.GetDecisionCooldownLeft(country, "Crackdown", serverNow) <= 0 then
			DSHUtil.invoke(DSHRemotes.GovernmentRemotes.TryStabilityDecision, "Crackdown"); DSHUtil.markAction()
		end
	end
	if ops > 0 and pp >= 40 + 10 then
		if DSHUtil.canCall("decision_counterintel", 5) and not DSHModules.StabilityCommon.IsDecisionActive(country, "CounterIntelligence", serverNow) then
			if DSHModules.StabilityCommon.GetDecisionCooldownLeft(country, "CounterIntelligence", serverNow) <= 0 then
				DSHUtil.invoke(DSHRemotes.GovernmentRemotes.TryStabilityDecision, "CounterIntelligence"); DSHUtil.markAction()
			end
		end
	end
end

local function managerOperations(country)
	if not DSHModules.StabilityCommon or not DSHModules.StabilityCommon.Operations then return end
	if Config.Aggression < 30 and #enemyNames(country) == 0 then return end
	if stabilityDanger(country) then return end
	local pp = DSHUtil.getAttr(country, "politicalPower", 0) or 0
	local money = DSHUtil.getAttr(country, "money", 0) or 0
	local wish = getResearchWish(country, 250000)
	local enemies = enemyNames(country)
	local targets = {}
	for _, name in ipairs(enemies) do
		local obj = DSHMap.countryByName[name]
		if obj and DSHUtil.getAttr(obj, "isDead") ~= true then targets[#targets + 1] = obj end
	end
	if #targets == 0 then
		local border = getBorderCountries(country)
		local best, bestPower = nil, -1
		for name in pairs(border) do
			local obj = DSHMap.countryByName[name]
			if obj and not isFriendlyName(country, name) and DSHUtil.getAttr(obj, "isDead") ~= true and DSHUtil.getAttr(obj, "puppetOf") == nil then
				local power = countryPower(obj)
				if power > bestPower then best, bestPower = obj, power end
			end
		end
		if best then targets[1] = best end
	end
	for _, target in ipairs(targets) do
		if DSHModules.StabilityCommon.GetOperationBlockReason then
			local ok, reason = pcall(DSHModules.StabilityCommon.GetOperationBlockReason, country, target, "Propaganda")
			if ok and reason == nil and pp >= 40 + 15 and money >= 20000 + 30000 + wish and DSHUtil.canCall("op_prop_" .. target.Name, 25) then
				local r = DSHUtil.invoke(DSHRemotes.DiplomacyRemotes.TryStartOperation, target, "Propaganda")
				if r then pp -= 40; money -= 20000; DSHUtil.markAction() end
			end
			ok, reason = pcall(DSHModules.StabilityCommon.GetOperationBlockReason, country, target, "FundParty")
			if ok and reason == nil and pp >= 30 + 15 and money >= 15000 + 30000 + wish and DSHUtil.canCall("op_fund_" .. target.Name, 30) then
				local r = DSHUtil.invoke(DSHRemotes.DiplomacyRemotes.TryStartOperation, target, "FundParty")
				if r then pp -= 30; money -= 15000; DSHUtil.markAction() end
			end
			ok, reason = pcall(DSHModules.StabilityCommon.GetOperationBlockReason, country, target, "Coup")
			if ok and reason == nil and pp >= 150 + 15 and money >= 100000 + 30000 + wish and DSHUtil.canCall("op_coup_" .. target.Name, 40) then
				local r = DSHUtil.invoke(DSHRemotes.DiplomacyRemotes.TryStartOperation, target, "Coup")
				if r then pp -= 150; money -= 100000; DSHUtil.markAction() end
			end
		end
	end
end

local function hasActiveTruce(country, targetName)
	local _, _, _, truces = getDiplomacySets(country)
	local truce = truces[targetName]
	if not truce then return false end
	local expiration = DSHUtil.getAttr(truce, "expirationTime")
	if type(expiration) == "number" and expiration <= DSHUtil.now() then return false end
	return true
end

local function justificationActive(just)
	if not just then return false end
	if DSHUtil.getAttr(just, "completed") ~= true then return true end
	local expiration = DSHUtil.getAttr(just, "expirationTime")
	if type(expiration) == "number" then return expiration > DSHUtil.now() end
	return true
end

-- Countries we are at war with (or ready to justify war on): while at peace, mass troops on their border.
-- Country the user picked in the menu ("War Target"). Empty = automatic.
local function getTargetCountry(country)
	local name = Config.TargetCountry
	if type(name) ~= "string" or name == "" then return nil end
	local obj = DSHMap.countryByName[name]
	if not obj then
		local resolved = DeepSeekResolveCountry(name)
		if resolved then name = resolved; obj = DSHMap.countryByName[name] end
	end
	if not obj or obj == country or DSHUtil.getAttr(obj, "isDead") == true then return nil end
	if (DSHUtil.getAttr(obj, "tileCount", 0) or 0) <= 0 then return nil end
	if isFriendlyName(country, name) then return nil end
	return obj, name
end

local function explicitTargetIsFriendly(country)
	local raw = Config.TargetCountry
	if type(raw) ~= "string" or raw == "" or raw == "Auto" then return false end
	local obj = DSHMap.countryByName[raw]
	if not obj then
		local resolved = DeepSeekResolveCountry(raw)
		if resolved then raw = resolved; obj = DSHMap.countryByName[raw] end
	end
	if not obj or obj == country then return false end
	return isFriendlyName(country, raw)
end

pickWarTarget = function(country)
	local enemies, allies, puppets, _, justifications = getDiplomacySets(country)
	local border = getBorderCountries(country)
	local neighbours = {}
	local rawNeighbours = DSHUtil.getAttr(country, "neighbours")
	if type(rawNeighbours) == "string" then
		local list = DSHUtil.jdec(rawNeighbours, {})
		if type(list) == "table" then for _, name in ipairs(list) do neighbours[name] = true end end
	end
	local myPower = countryPower(country)
	local best, bestScore = nil, -math.huge
	for name, obj in pairs(DSHMap.countryByName) do
		if obj and name ~= country.Name and not allies[name] and not puppets[name] and not enemies[name]
			and not isFriendlyName(country, name) and DSHUtil.getAttr(obj, "isDead") ~= true
			and (DSHUtil.getAttr(obj, "tileCount", 0) or 0) > 0
			and not hasActiveTruce(country, name) and not justificationActive(justifications[name]) then
			local power = countryPower(obj)
			local score = (myPower - power)
			if border[name] then score += 140 elseif neighbours[name] then score += 20 end
			if DSHUtil.getAttr(obj, "puppetOf") ~= nil then score -= 1000 end
			if obj.Value == nil then score += 25 else score -= 40 end
			if power > myPower * 1.35 then score -= 180 end
			if Config.Aggression > 60 then score += (myPower - power) * 0.5 end
			if score > bestScore then best, bestScore = obj, score end
		end
	end
	return best
end

-- Country we are preparing against: the user's War Target when set and alive,
-- otherwise the best automatic war target. Preparation happens at peace:
-- troops march to the front, forts and forward airfields are built, planes and
-- ships are produced, and only then the war justification starts.
 DSHState.prepareTargetCache = { t = -1000, country = nil, obj = nil, name = nil }
getPrepareTarget = function(country)
	if Config.PrepareWar == false then
		return getTargetCountry(country)
	end
	local explicit, explicitName = getTargetCountry(country)
	if not explicit and explicitTargetIsFriendly(country) then
		DSHState.prepareTargetCache.t = os.clock(); DSHState.prepareTargetCache.country = country; DSHState.prepareTargetCache.obj = nil; DSHState.prepareTargetCache.name = nil
		return nil, nil
	end
	local cached = DSHState.prepareTargetCache.obj
	if DSHState.prepareTargetCache.country == country and cached and cached.Parent
		and DSHUtil.getAttr(cached, "isDead") ~= true and (DSHUtil.getAttr(cached, "tileCount", 0) or 0) > 0
		and not isFriendlyName(country, DSHState.prepareTargetCache.name) then
		if not explicit or explicit == cached then
			return cached, DSHState.prepareTargetCache.name
		end
	end
	local obj, name
	if explicit then
		obj, name = explicit, explicitName
	else
		obj = pickWarTarget(country)
		name = obj and obj.Name or nil
	end
	DSHState.prepareTargetCache.t = os.clock()
	DSHState.prepareTargetCache.country = country
	DSHState.prepareTargetCache.obj = obj
	DSHState.prepareTargetCache.name = name
	return obj, name
end

local function getStagingTargets(country)
	local staging, list = {}, {}
	if #enemyNames(country) == 0 then
		local _, _, _, _, justifications = getDiplomacySets(country)
		for name, just in pairs(justifications) do
			local target = DSHMap.countryByName[name]
			if target and DSHUtil.getAttr(target, "isDead") ~= true and not isFriendlyName(country, name) and justificationActive(just) then
				staging[name] = true
				list[#list + 1] = name
			end
		end
		if Config.PrepareWar ~= false then
			local targetObj, targetName = getPrepareTarget(country)
			if targetObj and targetName and not staging[targetName] then
				staging[targetName] = true
				list[#list + 1] = targetName
			end
		end
	else
		local targetObj, targetName = getTargetCountry(country)
		if targetObj and targetName and not staging[targetName] then
			staging[targetName] = true
			list[#list + 1] = targetName
		end
	end
	table.sort(list)
	return staging, list
end

local function isPlannedWarTarget(country, name)
	if not name then return false end
	local explicit = Config.TargetCountry
	if type(explicit) == "string" and explicit ~= "" and explicit ~= "Auto" and explicit == name then return true end
	local _, prepName = getPrepareTarget(country)
	if prepName == name then return true end
	local _, _, _, _, justifications = getDiplomacySets(country)
	return justifications[name] ~= nil
end


local function allianceBlocked(name)
	if Config.RespectManualDiplomacy == false then return false end
	return type(Config.AllianceBlocklist) == "table" and Config.AllianceBlocklist[name] == true
end

local function blockAlliance(name)
	if type(name) ~= "string" or name == "" then return end
	if type(Config.AllianceBlocklist) ~= "table" then Config.AllianceBlocklist = {} end
	if Config.AllianceBlocklist[name] ~= true then
		Config.AllianceBlocklist[name] = true
		saveConfig()
	end
end

local function isUserStartedWar(name)
	return Config.RespectManualDiplomacy ~= false and DSHState.lastCall.diplo.userStartedWars[name] == true
end

local function hasActiveUserWar(country)
	if Config.RespectManualDiplomacy == false or not country then return false end
	local enemies = getDiplomacySets(country)
	for name in pairs(enemies) do
		if not DSHState.lastCall.diplo.botDeclaredAt[name] then DSHState.lastCall.diplo.userStartedWars[name] = true end
	end
	for name in pairs(DSHState.lastCall.diplo.userStartedWars) do
		if enemies[name] then return true end
	end
	return false
end

local function allianceRequestAllowed(country, requester)
	if Config.AutoAcceptAlliance == false then return false end
	if not country or not requester then return false end
	local name = requester.Name
	if not name or name == country.Name then return false end
	if allianceBlocked(name) then return false end
	if isPlannedWarTarget(country, name) then return false end
	local enemies = getDiplomacySets(country)
	if enemies[name] then return false end
	return true
end

 DSHState.prepInfoCache = { t = -1000, country = nil, info = nil }
local function getPreparationInfo(country)
	if DSHState.prepInfoCache.country == country and (os.clock() - DSHState.prepInfoCache.t) < 5 then
		return DSHState.prepInfoCache.info
	end
	local targetObj, targetName = getPrepareTarget(country)
	if not targetObj or not targetName then
		DSHState.prepInfoCache.t = os.clock(); DSHState.prepInfoCache.country = country; DSHState.prepInfoCache.info = nil
		return nil
	end
	local myDiv = DSHUtil.getAttr(country, "divisions", 0) or 0
	local theirDiv = DSHUtil.getAttr(targetObj, "divisions", 0) or 0
	local needDiv = 0
	local myPower = countryPower(country)
	local theirPower = math.max(1, countryPower(targetObj))
	local cache = DSHMap.getMapCache()
	local myColor = DSHUtil.getAttr(country, "color")
	local myHex = typeof(myColor) == "Color3" and myColor:ToHex() or nil
	local targetColor = DSHUtil.getAttr(targetObj, "color")
	local targetHex = typeof(targetColor) == "Color3" and targetColor:ToHex() or nil
	local targetLand = {}
	local capacity = 0
	local total = myDiv
	local staged = 0
	if cache.tiles and myHex then
		local frontier = {}
		for _, tile in ipairs(cache.tiles) do
			if not DSHMap.isSea(tile) then
				local hex = DSHMap.tileColorHex(tile)
				if targetHex and hex == targetHex then targetLand[tile] = true end
				if targetHex and hex == myHex then
					for _, n in ipairs(cache.adj[tile] or {}) do
						if not DSHMap.isSea(n) and DSHMap.tileColorHex(n) == targetHex then frontier[tile] = true; break end
					end
				end
			end
		end
		for tile in pairs(frontier) do
			local ownHere = 0
			local foreignHere = false
			for _, child in ipairs(tile:GetChildren()) do
				if child:IsA("Model") then
					local mc = DSHUtil.getAttr(child, "country")
					local cc = DSHUtil.getAttr(child, "color")
					local chex = typeof(cc) == "Color3" and cc:ToHex() or ""
					if mc == country.Name or chex == myHex then ownHere += 1 else foreignHere = true end
				end
			end
			if ownHere > 0 then
				capacity += 1
			elseif not foreignHere then
				capacity += 1
			end
		end
		local nearFront = {}
		for tile in pairs(frontier) do
			nearFront[tile] = true
			for _, n in ipairs(cache.adj[tile] or {}) do
				if not DSHMap.isSea(n) and DSHMap.tileColorHex(n) == myHex then nearFront[n] = true end
			end
		end
		for tile in pairs(nearFront) do
			for _, child in ipairs(tile:GetChildren()) do
				if child:IsA("Model") then
					local mc = DSHUtil.getAttr(child, "country")
					local cc = DSHUtil.getAttr(child, "color")
					local chex = typeof(cc) == "Color3" and cc:ToHex() or ""
					if mc == country.Name or chex == myHex then staged += 1 end
				end
			end
		end
	end
	local stagedNeed = math.max(1, math.min(math.ceil(total * 0.6), capacity > 0 and capacity or 1))
	local armyReady = true
	local stagedReady = total == 0 or capacity == 0 or staged >= stagedNeed
	local airfieldCount, airReady = 0, false
	local cities = DSHUtil.getChild(country, "Cities")
	local map = cache.map
	if cities and map then
		local targetTiles = {}
		for tile in pairs(targetLand) do targetTiles[#targetTiles + 1] = tile end
		for _, city in ipairs(cities:GetChildren()) do
			local af = city:FindFirstChild("Airfield")
			if af then
				airfieldCount += 1
				if not airReady then
					local t = map:FindFirstChild(tostring(DSHUtil.getAttr(city, "tileName") or ""))
					if t then
						local pos = t.Position
						local best = math.huge
						for _, tt in ipairs(targetTiles) do
							local d = (pos - tt.Position).Magnitude
							if d < best then best = d end
						end
						if best <= 180 then airReady = true end
					end
				end
			end
		end
	end
	local info = {
		obj = targetObj, name = targetName,
		myDiv = myDiv, theirDiv = theirDiv, needDiv = needDiv,
		myPower = myPower, theirPower = theirPower,
		total = total, staged = staged, stagedNeed = stagedNeed,
		armyReady = armyReady, stagedReady = stagedReady,
		airfieldCount = airfieldCount, airReady = airReady,
		ready = armyReady and stagedReady,
	}
	DSHState.prepInfoCache.t = os.clock(); DSHState.prepInfoCache.country = country; DSHState.prepInfoCache.info = info
	return info
end

local function prepNote(info)
	return string.format("preparing vs %s (div %d, staged %d/%d)", info.name, info.myDiv, info.staged, info.stagedNeed)
end

local function managerDiplomacy(country)
	local enemies, allies, puppets, _, justifications = getDiplomacySets(country)
	local nowClock = os.clock()
	for name, t in pairs(DSHState.lastCall.diplo.botDeclaredAt) do
		if not enemies[name] and (nowClock - t) > 10 then DSHState.lastCall.diplo.botDeclaredAt[name] = nil end
	end
	for name in pairs(DSHState.lastCall.diplo.userStartedWars) do
		if not enemies[name] then DSHState.lastCall.diplo.userStartedWars[name] = nil end
	end
	for name in pairs(enemies) do
		if not DSHState.lastCall.diplo.botDeclaredAt[name] then DSHState.lastCall.diplo.userStartedWars[name] = true end
	end
	local uw = {}
	for name in pairs(enemies) do
		if DSHState.lastCall.diplo.userStartedWars[name] then uw[#uw + 1] = name end
	end
	table.sort(uw)
	BotStatus.userWars = table.concat(uw, ",")
	for name in pairs(DSHState.lastCall.diplo.lastAllies) do
		if not allies[name] then
			local obj = DSHMap.countryByName[name]
			if obj and DSHUtil.getAttr(obj, "isDead") ~= true and not enemies[name] and not puppets[name]
				and (DSHUtil.getAttr(obj, "tileCount", 0) or 0) > 0 then
				blockAlliance(name)
			end
		end
	end
	table.clear(DSHState.lastCall.diplo.lastAllies)
	for name in pairs(allies) do DSHState.lastCall.diplo.lastAllies[name] = true end
	local pp = DSHUtil.getAttr(country, "politicalPower", 0) or 0
	local money = DSHUtil.getAttr(country, "money", 0) or 0
	local stability, stabilityTarget, tension, oppSupport, foreignOps = stabilityInfo(country)
	local ppReserve = stabilityPPReserve(country)
	local myPower = countryPower(country)
	local aggression = Config.Aggression
	local maxWars = aggression >= 70 and 4 or (aggression >= 40 and 2 or 1)
	local maxJust = aggression >= 70 and 4 or (aggression >= 40 and 2 or 1)

	local chosenTarget, chosenName = getTargetCountry(country)
	if chosenName and enemies[chosenName] and string.find(BotStatus.note, "preparing vs", 1, true) then
		BotStatus.note = ""
	end
	for name, just in pairs(justifications) do
		local target = DSHMap.countryByName[name]
		if target and DSHUtil.getAttr(target, "isDead") ~= true and not enemies[name] then
			local completed = DSHUtil.getAttr(just, "completed") == true
			local expiration = DSHUtil.getAttr(just, "expirationTime")
			local expired = type(expiration) == "number" and expiration <= DSHUtil.now()
			if completed and not expired and DSHUtil.canCall("declare_" .. name, 3) then
				if stability >= 45 and stabilityTarget >= 40 then
					-- Declare only after preparation: enough divisions and troops
					-- already lined up on the target border.
					local ready = true
					local prep = Config.PrepareWar ~= false and getPreparationInfo(country) or nil
					if prep and prep.name == name then
						ready = prep.ready
						if not ready then BotStatus.note = prepNote(prep) end
					elseif chosenName == name and chosenTarget then
						ready = true
					end
					if ready then
						local ok = DSHUtil.invoke(DSHRemotes.DiplomacyRemotes.TryDeclareWar, target)
						if ok then DSHState.lastCall.diplo.botDeclaredAt[name] = os.clock(); DSHState.lastCall.diplo.userStartedWars[name] = nil; DSHUtil.markAction() end
					end
				end
			end
		end
	end

	local activeJustifications = 0
	for _, just in pairs(justifications) do
		if justificationActive(just) then activeJustifications += 1 end
	end
	local justifyTarget = nil
	if chosenTarget and not enemies[chosenName] and not justifications[chosenName] then
		justifyTarget = chosenTarget
	elseif not chosenTarget then
		if not explicitTargetIsFriendly(country) and #enemyNames(country) < maxWars and activeJustifications < maxJust then
			justifyTarget = getPrepareTarget(country) or pickWarTarget(country)
		end
	end
	if justifyTarget then
		-- War preparation first: no justification until the army is ready and
		-- staged along the future front (can be turned off with Prepare for War).
		local prepared = true
		if Config.PrepareWar ~= false then
			local prep = getPreparationInfo(country)
			if prep and prep.obj == justifyTarget then
				prepared = prep.ready
				if not prepared then BotStatus.note = prepNote(prep)
				elseif string.find(BotStatus.note, "preparing vs", 1, true) then BotStatus.note = "" end
			end
		elseif string.find(BotStatus.note, "preparing vs", 1, true) then
			BotStatus.note = ""
		end
		local minStab = chosenTarget and 45 or 50
		local minTarget = chosenTarget and 40 or 45
		if prepared and stability >= minStab and stabilityTarget >= minTarget and pp >= 60 + ppReserve then
			local cost = 50
			if DSHModules.DiplomacyCommon and DSHModules.DiplomacyCommon.GetJustificationCosts then
				local ok, ppCost = pcall(DSHModules.DiplomacyCommon.GetJustificationCosts, country, justifyTarget)
				if ok and type(ppCost) == "number" then cost = ppCost end
			end
			if pp >= cost + 15 + ppReserve and DSHUtil.canCall("justify_" .. justifyTarget.Name, 5) then
				local ok = DSHUtil.invoke(DSHRemotes.DiplomacyRemotes.TryJustifyWar, justifyTarget)
				if ok then DSHUtil.markAction() end
			end
		end
	end

	local diplomacy = DSHUtil.getChild(country, "Diplomacy")
	local requests = diplomacy and DSHUtil.getChild(diplomacy, "AllianceRequests")
	local currentReq = {}
	if requests then
		for _, v in ipairs(requests:GetChildren()) do
			if v:IsA("ObjectValue") then
				local name = v.Name
				currentReq[name] = true
				local rec = DSHState.lastCall.diplo.pendingAllianceRequests[name]
				if not rec then
					rec = { accepted = false, seenAt = os.clock() }
					DSHState.lastCall.diplo.pendingAllianceRequests[name] = rec
				end
				if Config.AutoAcceptAlliance ~= false and not rec.accepted then
					local requester = v.Value or DSHMap.countryByName[name]
					if requester and allianceRequestAllowed(country, requester) and DSHUtil.canCall("allyreq_" .. name, 5) then
						DSHUtil.fire(DSHRemotes.DiplomacyRemotes.AllianceRequestResponse, requester, true)
						rec.accepted = true
						DSHUtil.markAction()
					end
				end
			end
		end
	end
	for name, rec in pairs(DSHState.lastCall.diplo.pendingAllianceRequests) do
		if not currentReq[name] then
			if not rec.accepted then
				local enemiesNow, alliesNow = getDiplomacySets(country)
				if not alliesNow[name] and not enemiesNow[name] then
					local obj = DSHMap.countryByName[name]
					if obj and DSHUtil.getAttr(obj, "isDead") ~= true then blockAlliance(name) end
				end
			end
			DSHState.lastCall.diplo.pendingAllianceRequests[name] = nil
		end
	end

	if Config.AutoAlliance then
		local allianceCost = DSHUtil.getAttr(DSHUtil.getChild(country, "Government"), "allianceRequestPPCost", 10) or 10
		if pp >= allianceCost + 30 + ppReserve and DSHUtil.canCall("allyRequest", 20) then
			local gov = DSHUtil.getChild(country, "Government")
			local myIdeology = DSHUtil.getAttr(gov, "ideology")
			local candidates = {}
			for name, obj in pairs(DSHMap.countryByName) do
				if name ~= country.Name and not allies[name] and not puppets[name] and not enemies[name]
					and not justifications[name] and DSHUtil.getAttr(obj, "isDead") ~= true and not hasActiveTruce(country, name)
					and not isFriendlyName(country, name) and not isPlannedWarTarget(country, name)
					and not allianceBlocked(name) and DSHState.lastCall.diplo.pendingAllianceRequests[name] == nil
					and not (DSHState.lastCall.diplo.botAllianceAskedAt[name] and (os.clock() - DSHState.lastCall.diplo.botAllianceAskedAt[name]) < 300) then
					local otherGov = DSHUtil.getChild(obj, "Government")
					if DSHUtil.getAttr(otherGov, "ideology") == myIdeology then candidates[#candidates + 1] = obj end
				end
			end
			table.sort(candidates, function(a, b) return countryPower(a) > countryPower(b) end)
			local target = candidates[1]
			if target and DSHUtil.canCall("allyTry_" .. target.Name, 45) then
				local ok = DSHUtil.invoke(DSHRemotes.DiplomacyRemotes.TryRequestAlliance, target)
				if ok then DSHState.lastCall.diplo.botAllianceAskedAt[target.Name] = os.clock() end
			end
		end
	end

	local enemyList = enemyNames(country)
	if #enemyList > 0 and countKeys(allies) > 0 and DSHUtil.canCall("callAllies", 45) then
		local targetObj = DSHMap.countryByName[enemyList[1]]
		if targetObj then DSHUtil.fire(DSHRemotes.DiplomacyRemotes.AllianceCallToWar, targetObj) end
	end

	local wantPeace = stability < 45 or stabilityTarget < 40 or tension > 0 or foreignOps > 0
	for _, name in ipairs(enemyList) do
		local target = DSHMap.countryByName[name]
		if target and not isUserStartedWar(name) and DSHUtil.canCall("peaceOffer_" .. name, 60) then
			local enemyPower = countryPower(target)
			if wantPeace or myPower < enemyPower * 0.55 then
				local treaty = { money = 0, manpower = 0, puppet = false, takeTiles = {}, giveTiles = {}, treatyType = "Peace" }
				DSHUtil.invoke(DSHRemotes.DiplomacyRemotes.TrySendTreaty, target, treaty)
			end
		end
	end

	local suzerain = DSHUtil.getAttr(country, "puppetOf")
	if suzerain and DSHUtil.canCall("breakFree", 15) then
		local locked = false
		if DSHModules.DiplomacyCommon and DSHModules.DiplomacyCommon.IsInPuppetIntegrationPeriod then
			local ok, r = pcall(DSHModules.DiplomacyCommon.IsInPuppetIntegrationPeriod, country)
			if ok then locked = r == true end
		end
		if not locked then
			local needPP, needMoney, needManpower = 0, 0, 0
			if DSHModules.DiplomacyCommon and DSHModules.DiplomacyCommon.GetBreakFreeCosts then
				local ok, a, b, c = pcall(DSHModules.DiplomacyCommon.GetBreakFreeCosts, country)
				if ok then
					needPP = tonumber(a) or 0
					needMoney = tonumber(b) or 0
					needManpower = tonumber(c) or 0
				end
			end
			if pp >= needPP and money >= needMoney and (DSHUtil.getAttr(country, "manpower", 0) or 0) >= needManpower then
				local ok, r = DSHUtil.invoke(DSHRemotes.DiplomacyRemotes.TryBreakFree)
				if ok and r then DSHUtil.markAction() end
			end
		end
	end

	local formables = DSHUtil.getChild(country, "Formables")
	if formables and DSHUtil.canCall("formableCheck", 20) then
		for _, f in ipairs(formables:GetChildren()) do
			if DSHUtil.getAttr(f, "Ready") == true and DSHUtil.getAttr(f, "Formed") ~= true then
				DSHUtil.invoke(DSHRemotes.GovernmentRemotes.TryFormCountry, f.Name); break
			end
		end
	end
	if explicitTargetIsFriendly(country) then
		BotStatus.note = Config.TargetCountry .. " is our ally - cancel the alliance or pick another target"
	end
end

local function classCounts(country)
	local army = DSHUtil.getChild(country, "Army")
	local classes = army and DSHUtil.getChild(army, "Classes")
	local result = {}
	if not classes then return result end
	for _, class in ipairs(classes:GetChildren()) do
		result[class.Name] = {
			obj = class,
			count = DSHUtil.getAttr(class, "count", 0) or 0,
			target = DSHUtil.getAttr(class, "target", 0) or 0,
			baseCost = DSHUtil.getAttr(class, "baseCost", 2000) or 2000,
			costIncrease = DSHUtil.getAttr(class, "costIncrease", 1.15) or 1.15,
		}
	end
	return result
end

local function managerArmyTargets(country)
	local army = DSHUtil.getChild(country, "Army")
	if not army then return end
	local classes = classCounts(country)
	local factories = DSHUtil.getAttr(country, "factories", 0) or 0
	local staging = getStagingTargets(country)
	local warPrep = next(staging) ~= nil and 1.3 or 1
	local goal = math.clamp(math.floor(factories * (0.5 + Config.ArmyBudgetShare / 100 * 1.5) * warPrep), 12, 200)
	local warEnemies = enemyNames(country)
	if #warEnemies > 0 then
		local enemyPower, myPower = 0, math.max(1, countryPower(country))
		for _, name in ipairs(warEnemies) do
			local obj = DSHMap.countryByName[name]
			if obj then enemyPower += math.max(1, countryPower(obj)) end
		end
		local pressure = math.clamp(enemyPower / myPower, 0.7, 1.6)
		goal = math.clamp(math.floor(goal * pressure + 0.5), 12, 200)
	end
	local targetObj = getPrepareTarget(country)
	if targetObj then
		local targetDivs = DSHUtil.getAttr(targetObj, "divisions", 0) or 0
		local need = math.floor(targetDivs * 1.4 + 6 + 0.5)
		if need > goal then goal = need end
		goal = math.clamp(goal, 12, 200)
	end
	local affordable = affordableDivisions(country)
	if affordable then
		goal = math.min(goal, math.max(12, affordable))
	end
	local money = DSHUtil.getAttr(country, "money", 0) or 0
	local manpower = DSHUtil.getAttr(country, "manpower", 0) or 0
	local canAffordManpower = manpower >= 10000
	local divisions = DSHUtil.getAttr(country, "divisions", 0) or 0
	local wish = getResearchWish(country, 250000)
	local ratio = {
		Infantry = Config.RatioInfantry / 100,
		Tanks = Config.RatioTanks / 100,
		AntiTank = Config.RatioAntiTank / 100,
	}
	local raised = 0
	for name, r in pairs(ratio) do
		local info = classes[name]
		if info and raised < 3 then
			local desired = math.min(100, math.floor(goal * r + 0.5))
			local currentTarget = info.target
			local maximum = math.max(info.target, info.count)
			local cost = (1 + (info.costIncrease - 1) * maximum) * info.baseCost
			if currentTarget < desired and money >= cost + 4500 + wish and canAffordManpower then
				if DSHUtil.canCall("armyTarget_" .. name, 2.5) then
					local ok, result = DSHUtil.invoke(DSHRemotes.ArmyRemotes.TryIncreaseTarget, info.obj)
					if ok and result then money -= cost; raised += 1; DSHUtil.markAction() end
				end
			elseif currentTarget > desired + 4 and info.count < currentTarget then
				if DSHUtil.canCall("armyReduce_" .. name, 15) then DSHUtil.fire(DSHRemotes.ArmyRemotes.DescreaseTarget, info.obj) end
			end
		end
	end
	if manpower < 10000 then
		local bonusBase = DSHUtil.getAttr(army, "bonusBasePrice", 4000) or 4000
		local bonusCoef = DSHUtil.getAttr(army, "bonusCoef", 0.4) or 0.4
		local price = (1 + (divisions + manpower / 10000) * bonusCoef) * bonusBase
		if money >= price + 12000 + wish and DSHUtil.canCall("buyManpower", 5) then
			local ok, result = DSHUtil.invoke(DSHRemotes.ArmyRemotes.TryBuyManpower)
			if ok and result then DSHUtil.markAction() end
		end
	end
end

 DSHState.moveFallback = false

local function setupArmyGroups(country)
	local army = DSHUtil.getChild(country, "Army")
	if not army then return end
	local groups = DSHUtil.getChild(army, "Armies")
	if not groups then return end
	local maxArmies = DSHUtil.getAttr(army, "maxArmies", 7) or 7
	local divisions = DSHUtil.getAttr(country, "divisions", 0) or 0
	local desiredGroups = math.clamp(math.ceil(divisions / 10), 1, maxArmies)
	local groupList = {}
	for _, g in ipairs(groups:GetChildren()) do if g:IsA("Folder") then groupList[#groupList + 1] = g end end
	if #groupList < desiredGroups and DSHUtil.canCall("addArmy", 6) then DSHUtil.fire(DSHRemotes.ArmyRemotes.AddArmy); DSHUtil.markAction(); return end
	local enemies = enemyNames(country)
	local atWar = #enemies > 0

	for index, group in ipairs(groupList) do
		local key = group.Name
		if DSHUtil.getAttr(group, "fillNewTroops") ~= true and DSHUtil.canCall("fill_" .. key, 8) then
			DSHUtil.fire(DSHRemotes.ArmyRemotes.SetArmySetting, group, "fillNewTroops", true)
		end
		-- FIXED: the built-in army group AI (Attack + Concentrated) pulled divisions
		-- sideways and back, fighting manual orders. While manual control is active
		-- the groups stay on Defend and all orders come from one brain.
		local wantedDeploy = "Even"
		local wantedCommand = "Defend"
		local wantedTargets = {}
		if DSHState.moveFallback and atWar then
			wantedCommand = "Attack"
			local border = getBorderCountries(country)
			local pool = {}
			for _, name in ipairs(enemies) do
				if border[name] then pool[#pool + 1] = name end
			end
			if #pool == 0 then pool = enemies end
			for i, name in ipairs(pool) do
				if ((i - 1) % math.max(1, #groupList)) == (index - 1) then wantedTargets[#wantedTargets + 1] = name end
			end
			if #wantedTargets == 0 then wantedTargets[1] = pool[((index - 1) % #pool) + 1] end
		end
		if DSHUtil.getAttr(group, "deploy") ~= wantedDeploy and DSHUtil.canCall("deploy_" .. key, 8) then
			DSHUtil.fire(DSHRemotes.ArmyRemotes.SetArmySetting, group, "deploy", wantedDeploy)
		end
		if DSHUtil.getAttr(group, "command") ~= wantedCommand and DSHUtil.canCall("order_" .. key, 8) then
			DSHUtil.fire(DSHRemotes.ArmyRemotes.ChangeArmyOrder, group, wantedCommand)
		end
		local currentTargets = DSHUtil.jdec(DSHUtil.getAttr(group, "targetCountries"), {})
		local same = type(currentTargets) == "table" and #currentTargets == #wantedTargets
		if same then
			for i = 1, #wantedTargets do
				if currentTargets[i] ~= wantedTargets[i] then same = false; break end
			end
		end
		if not same and DSHUtil.canCall("targets_" .. key, 8) then
			DSHUtil.fire(DSHRemotes.ArmyRemotes.ChangeTargetCountries, group, wantedTargets)
		end
	end
end

local function assignTroopsToGroups(country)
	local army = DSHUtil.getChild(country, "Army")
	local groups = army and DSHUtil.getChild(army, "Armies")
	if not groups then return end
	local groupList = {}
	for _, g in ipairs(groups:GetChildren()) do
		if g:IsA("Folder") then
			groupList[#groupList + 1] = {
				obj = g,
				divisions = DSHUtil.getAttr(g, "divisions", 0) or 0,
				max = DSHUtil.getAttr(g, "MaxDivisions", 10) or 10,
			}
		end
	end
	if #groupList == 0 then return end
	local myColor = DSHUtil.getAttr(country, "color")
	if typeof(myColor) ~= "Color3" then return end
	local myHex = myColor:ToHex()
	local cache = DSHMap.getMapCache()
	local assigned = 0
	for _, tile in ipairs(cache.tiles) do
		if assigned >= 6 then break end
		if not DSHMap.isSea(tile) and DSHMap.tileColorHex(tile) == myHex then
			local model = DSHMap.findTroopModelByColor(tile, myHex)
			if model then
				local armyName = DSHUtil.getAttr(model, "army")
				local belongs = false
				if type(armyName) == "string" and armyName ~= "" then belongs = groups:FindFirstChild(armyName) ~= nil end
				if not belongs then
					for _, g in ipairs(groupList) do
						if g.divisions < g.max then
							if DSHUtil.canCall("assign_" .. tile.Name, 10) then
								DSHUtil.fire(DSHRemotes.ArmyRemotes.AddTroopFromTileToArmy, tile, g.obj.Name)
								g.divisions += 1; assigned += 1; DSHUtil.markAction()
							end
							break
						end
					end
				end
			end
		end
	end
end

local function managerGenerals(country)
	if not DSHModules.ArmyCommon or not DSHModules.ArmyCommon.generals then return end
	local army = DSHUtil.getChild(country, "Army")
	if not army then return end
	local pp = DSHUtil.getAttr(country, "politicalPower", 0) or 0
	local bought = DSHUtil.jdec(DSHUtil.getAttr(army, "boughtGenerals"), {})
	if type(bought) ~= "table" then bought = {} end
	local owned = {}
	for _, name in ipairs(bought) do owned[name] = true end
	local groups = DSHUtil.getChild(army, "Armies")
	local groupList = {}
	if groups then
		for _, g in ipairs(groups:GetChildren()) do if g:IsA("Folder") then groupList[#groupList + 1] = g end end
	end
	if #groupList == 0 then return end
	local best, bestScore = nil, -math.huge
	for _, general in ipairs(DSHModules.ArmyCommon.generals) do
		local condition = general.unlockCondition
		local eligible = true
		if condition then
			if condition.condition and condition.condition ~= "None" then eligible = false end
			if condition.countries then
				local found = false
				for _, name in ipairs(condition.countries) do if name == country.Name then found = true; break end end
				if not found then eligible = false end
			end
		end
		if eligible and not owned[general.name] and pp >= (general.cost or 0) + 25 then
			local score = 0
			for _, value in pairs(general.buffs or {}) do score += value end
			score = score * 100 - (general.cost or 0)
			if score > bestScore then best, bestScore = general, score end
		end
	end
	if best and DSHUtil.canCall("unlockGeneral_" .. best.name, 12) then
		local ok = DSHUtil.invoke(DSHRemotes.ArmyRemotes.TryUnlockGeneral, best.name)
		if ok then owned[best.name] = true; DSHUtil.markAction() end
	end
	for _, group in ipairs(groupList) do
		if not DSHUtil.getAttr(group, "general") then
			for name in pairs(owned) do
				if DSHUtil.canCall("setGeneral_" .. group.Name, 10) then DSHUtil.invoke(DSHRemotes.ArmyRemotes.TrySetArmyGroupGeneral, group.Name, name); break end
			end
		end
	end
end

-- ============================================================================
-- Army movement — v4 single-controller AI
--   War:      every division attacks an adjacent enemy tile/unit from ANY tile,
--             otherwise takes one step along a BFS route to the nearest front.
--   Pre-war:  while a war justification is being prepared, divisions march to
--             the border of the future enemy and line up along it (spread
--             evenly across border tiles), so the offensive starts instantly.
--   Moving:   a division that is already on the move is re-routed the moment
--             the plan changes (enemy appeared next to it, weaker target, the
--             front moved) instead of waiting until it reaches the next tile.
-- ============================================================================
local READY_STATES = {
	Idle = true, Ready = true, Defend = true, Defending = true, Guard = true, Guarding = true,
	Stationary = true, Standby = true, Garrison = true, Holding = true, Hold = true,
}
local MOVING_STATES = { Moving = true, Marching = true, Traveling = true, Waiting = true }

local function isReadyUnit(model)
	if not model then return false end
	local hp = DSHUtil.getAttr(model, "health", nil)
	if type(hp) == "number" and hp <= 0 then return false end
	local state = DSHUtil.getAttr(model, "state")
	if state == nil then return false end
	return READY_STATES[state] == true
end

local function isMovingUnit(model)
	if not model then return false end
	local hp = DSHUtil.getAttr(model, "health", nil)
	if type(hp) == "number" and hp <= 0 then return false end
	local state = DSHUtil.getAttr(model, "state")
	return state ~= nil and MOVING_STATES[state] == true
end

local function isOwnModel(model, country, myHex)
	if not model then return false end
	local mc = DSHUtil.getAttr(model, "country")
	if type(mc) == "string" and mc ~= "" then return mc == country.Name end
	local color = DSHUtil.getAttr(model, "color")
	return typeof(color) == "Color3" and color:ToHex() == myHex
end

local function isEnemyModel(model, enemySet)
	if not model then return false end
	local mc = DSHUtil.getAttr(model, "country")
	if type(mc) == "string" and mc ~= "" then return enemySet[mc] == true end
	local color = DSHUtil.getAttr(model, "color")
	if typeof(color) == "Color3" then
		local name = DSHMap.colorToCountry[color:ToHex()]
		if name then return enemySet[name] == true end
	end
	return false
end

local function findEnemyModelOnTile(tile, enemySet)
	if not tile then return nil end
	for _, child in ipairs(tile:GetChildren()) do
		if child:IsA("Model") and isEnemyModel(child, enemySet) then
			return child
		end
	end
	return nil
end

local function combatScore(model)
	if not model then return 0 end
	return (DSHUtil.getAttr(model, "health", 0) or 0) * ((DSHUtil.getAttr(model, "attack", 0) or 0) + (DSHUtil.getAttr(model, "defense", 0) or 0))
end

-- Always attack an adjacent enemy; the score only picks the easiest target.
local function attackScore(attackerModel, defenderModel, tile)
	local urban = DSHUtil.getAttr(tile, "terrain") == "urban"
	if not defenderModel then
		return urban and 1400 or 1200
	end
	local aScore = combatScore(attackerModel)
	local dScore = combatScore(defenderModel)
	local score = 600
	if aScore > 0 and dScore > 0 then
		score += math.clamp(aScore / dScore - 1, -0.8, 3) * 150
	end
	local dHp = tonumber(DSHUtil.getAttr(defenderModel, "health", 100)) or 100
	if dHp <= 60 then score += (60 - dHp) * 6 end
	if urban then score += 60 end
	return score
end

local MOVE_FORMATS = { "path", "step", "namesPath", "namesStep" }
 DSHState.moveFormatIndex = 1
 DSHState.moveFormatFails = 0
local ORDER_COOLDOWN = 2.0
 DSHState.lastTileOrder = setmetatable({}, { __mode = "k" })
 DSHState.lastOrderTarget = setmetatable({}, { __mode = "k" })
 DSHState.pendingOrder = setmetatable({}, { __mode = "k" })
 DSHState.unitWarTarget = setmetatable({}, { __mode = "k" })
 DSHState.unitReserve = setmetatable({}, { __mode = "k" })
 DSHState.guardGoal = setmetatable({}, { __mode = "k" })
 DSHState.guardFrontCache = { t = -1000, key = nil, ids = {}, unitStage = setmetatable({}, { __mode = "k" }) }
 DSHState.guardPostCache = { t = -1000, key = nil, count = 0, ids = {} }
 DSHState.embarkGoal = setmetatable({}, { __mode = "k" })
 DSHState.defendGoal = setmetatable({}, { __mode = "k" })
 DSHState.squadAssign = setmetatable({}, { __mode = "k" })
 DSHState.capitalGuard = setmetatable({}, { __mode = "k" })
 DSHState.lastUnitOrder = setmetatable({}, { __mode = "k" })
 DSHState.pendingUnit = setmetatable({}, { __mode = "k" })
 DSHState.lastEmbarkAssign = -1000

local function sendMoveOrder(tile, target)
	local fmt = MOVE_FORMATS[DSHState.moveFormatIndex]
	if fmt == "path" then
		return DSHUtil.fire(DSHRemotes.PlayerRemotes.MoveTroop, { tile, target }), fmt
	elseif fmt == "step" then
		return DSHUtil.fire(DSHRemotes.PlayerRemotes.MoveTroop, { target }), fmt
	elseif fmt == "namesPath" then
		return DSHUtil.fire(DSHRemotes.PlayerRemotes.MoveTroop, { tile.Name, target.Name }), fmt
	end
	return DSHUtil.fire(DSHRemotes.PlayerRemotes.MoveTroop, { target.Name }), fmt
end

 DSHState.coastalFrontCache = { t = -1000, key = nil, ids = {} }
local function managerArmyMovement(country)
	local enemies = enemyNames(country)
	local atWar = #enemies > 0
	local enemySet = {}
	for _, name in ipairs(enemies) do enemySet[name] = true end
	BotStatus.reaction = ""

	local stagingSet, stagingList = getStagingTargets(country)
	if atWar then
		BotStatus.staging = #stagingList > 0 and table.concat(stagingList, ", ") or ""
	else
		BotStatus.staging = #stagingList > 0 and table.concat(stagingList, ", ") or ""
	end

	local myColor = DSHUtil.getAttr(country, "color")
	if typeof(myColor) ~= "Color3" then return end
	local myHex = myColor:ToHex()
	local cache = DSHMap.getMapCache()
	local clock = os.clock()
	local adjIdx = cache.adjIdx
	local tileOf = cache.tileOfIdx
	local landIdx = cache.landIdx
	local nameToIdx = cache.nameToIdx
	if not adjIdx or not tileOf or not landIdx or not nameToIdx then return end

	-- 1. Passable land: own + allies + puppets + unowned + enemies (stepping into enemy land = attack)
	local passable = { [myHex] = true }
	local enemyObjs, allies, puppets = getDiplomacySets(country)
	local function addColorOf(name, obj)
		local target = (obj and obj.Value) or DSHMap.countryByName[name]
		local c = target and DSHUtil.getAttr(target, "color")
		if typeof(c) == "Color3" then passable[c:ToHex()] = true end
	end
	for name, obj in pairs(allies) do addColorOf(name, obj) end
	for name, obj in pairs(puppets) do addColorOf(name, obj) end
	for _, c in ipairs(Countries:GetChildren()) do
		if c:IsA("ObjectValue") and enemySet[c.Name] then
			local col = DSHUtil.getAttr(c, "color")
			if typeof(col) == "Color3" then passable[col:ToHex()] = true end
		end
	end

	-- 2. One pass over the land tiles: colour, passability, free tiles, our
	-- divisions and the enemy model on each tile. Tiles are addressed by their
	-- integer index in the map cache so every path search below only touches
	-- plain arrays — no Instance hashing, no property reads per neighbour.
	local hexOf, passArr, freeArr = {}, {}, {}
	local ownUnits = {}
	local enemyLand, enemyOfTile, enemyModelOn, enemyNameOn = {}, {}, {}, {}
	local ownCount = {}
	for _, i in ipairs(landIdx) do
		local t = tileOf[i]
		local hex = DSHMap.tileColorHex(t)
		hexOf[i] = hex
		local ok = passable[hex] == true
		if not ok and hex ~= "" and DSHMap.colorToCountry[hex] == nil then
			passable[hex] = true
			ok = true
		end
		if ok then passArr[i] = true end
		local free = true
		local own = 0
		for _, child in ipairs(t:GetChildren()) do
			if child:IsA("Model") then
				free = false
				local mc = DSHUtil.getAttr(child, "country")
				local cc = DSHUtil.getAttr(child, "color")
				local chex = typeof(cc) == "Color3" and cc:ToHex() or ""
				local cname = (type(mc) == "string" and mc ~= "") and mc or (DSHMap.colorToCountry[chex] or "")
				if cname == country.Name or chex == myHex then
					own += 1
					ownUnits[#ownUnits + 1] = { id = i, tile = t, model = child, hp = DSHUtil.getAttr(child, "health", 0) or 0, state = DSHUtil.getAttr(child, "state") }
				elseif enemySet[cname] then
					if not enemyModelOn[i] then enemyModelOn[i] = child; enemyNameOn[i] = cname end
				end
			end
		end
		ownCount[i] = own
		if ok and free then freeArr[i] = true end
		if atWar then
			local owner = DSHMap.colorToCountry[hex]
			if owner and enemySet[owner] then
				enemyLand[i] = true
				enemyOfTile[i] = owner
			elseif enemyModelOn[i] then
				enemyLand[i] = true
				enemyOfTile[i] = enemyNameOn[i]
			end
		end
	end

	-- Capital garrison: never empty the capital while at war. Keep 1 division
	-- at home, or up to 3 when an enemy is next to the capital; these units
	-- stay on/near the capital instead of chasing the front.
	local capitalId, capitalName = nil, nil
	local ownCities = DSHUtil.getChild(country, "Cities")
	if ownCities then
		for _, city in ipairs(ownCities:GetChildren()) do
			if DSHUtil.getAttr(city, "isCapital") == true then
				local tn = DSHUtil.getAttr(city, "tileName")
				if tn ~= nil then
					capitalName = tostring(tn)
					capitalId = nameToIdx[capitalName]
				end
				break
			end
		end
	end
	local capitalThreat = false
	if capitalId then
		for _, n in ipairs(adjIdx[capitalId]) do
			if enemyModelOn[n] or (atWar and enemyLand[n]) then capitalThreat = true; break end
		end
	end
	for model in pairs(DSHState.capitalGuard) do
		if not model.Parent or (DSHUtil.getAttr(model, "health", 100) or 100) <= 0 then DSHState.capitalGuard[model] = nil end
	end
	if capitalId and #ownUnits > 0 then
		local wantCap = 0
		if not atWar and #ownUnits > 0 then
			wantCap = 1
		elseif atWar and capitalThreat and #ownUnits >= 2 then
			wantCap = (#ownUnits >= 8) and 2 or 1
		end
		local capPos = tileOf[capitalId].Position
		local ranked = {}
		for _, u in ipairs(ownUnits) do
			if u.hp > 0 then
				local atCap = u.id == capitalId
				local moving = u.state ~= nil and not READY_STATES[u.state]
				local tt = DSHUtil.getAttr(u.model, "targetTile")
				local headingHome = tt ~= nil and tostring(tt) == capitalName
				local prio = 3
				if atCap and (not moving or headingHome) then prio = 0
				elseif headingHome then prio = 1
				elseif not moving then prio = 2
				elseif atCap then prio = 4 end
				local d = (u.tile.Position - capPos).Magnitude
				if atCap then d = -100 end
				local onOwn = hexOf[u.id] == myHex
				local nearCap = atCap or headingHome or d <= 110
				local allow = nearCap and (onOwn or headingHome)
				if capitalThreat and onOwn and d <= 220 then allow = true end
				if allow then ranked[#ranked + 1] = { u = u, d = d, prio = prio } end
			end
		end
		table.sort(ranked, function(a, b)
			if a.prio ~= b.prio then return a.prio < b.prio end
			if a.d ~= b.d then return a.d < b.d end
			return tostring(a.u.model.Name) < tostring(b.u.model.Name)
		end)
		local pickedCap = {}
		for k = 1, math.min(wantCap, #ranked) do pickedCap[ranked[k].u.model] = true end
		for _, u in ipairs(ownUnits) do DSHState.capitalGuard[u.model] = pickedCap[u.model] == true or nil end
		BotStatus.capital = (capitalName or "?") .. ":" .. tostring(wantCap) .. ":" .. tostring(#ownUnits)
	else
		for _, u in ipairs(ownUnits) do DSHState.capitalGuard[u.model] = nil end
		BotStatus.capital = ""
	end

	-- Safe backup capital: the game has no remote to move the real capital, so
	-- when the capital is threatened pick the own city farthest from enemy
	-- troops as the fallback capital (keeps the real capital guarded, pulls
	-- reserves toward the safe city) and expose it in debug.
	local safeCapName = nil
	if atWar and capitalId then
		local enemyPos = {}
		for i in pairs(enemyModelOn) do
			local t = tileOf[i]
			if t then enemyPos[#enemyPos + 1] = t.Position end
		end
		if #enemyPos > 0 then
			local capPos = tileOf[capitalId].Position
			local capNear = 1e9
			for _, ep in ipairs(enemyPos) do
				local d = (ep - capPos).Magnitude
				if d < capNear then capNear = d end
			end
			if capitalThreat or capNear < 170 then
				local bestD, bestName = -1, nil
				if ownCities then
					for _, city in ipairs(ownCities:GetChildren()) do
						if DSHUtil.getAttr(city, "isCapital") ~= true then
							local tn = DSHUtil.getAttr(city, "tileName")
							local cid = tn and nameToIdx[tostring(tn)]
							if cid and hexOf[cid] == myHex then
								local cp = tileOf[cid].Position
								local minD = 1e9
								for _, ep in ipairs(enemyPos) do
									local d = (ep - cp).Magnitude
									if d < minD then minD = d end
								end
								if minD > bestD then bestD = minD; bestName = tostring(tn) end
							end
						end
					end
				end
				safeCapName = bestName
			end
		end
	end
	BotStatus.safeCapital = safeCapName or ""

	-- Reaction: an enemy fleet with loaded transports next to our coast is
	-- about to land. Rush the nearest healthy divisions to that beach tile.
	local defendTiles = {}
	if atWar and Config.AutoDefendCoast ~= false then
		for _, seaTile in ipairs(cache.tiles) do
			if cache.sea and cache.sea[seaTile] then
				for _, model in ipairs(seaTile:GetChildren()) do
					if model:IsA("Model") then
						local fc = DSHUtil.getAttr(model, "country")
						if type(fc) == "string" and enemySet[fc] then
							local ships = model:FindFirstChild("Ships")
							local loaded = 0
							if ships then
								for _, ship in ipairs(ships:GetChildren()) do
									if ship:IsA("ObjectValue") and (DSHUtil.getAttr(ship, "divisionCapacity", 0) or 0) > 0 then
										local ld = DSHUtil.jdec(DSHUtil.getAttr(ship, "loadedDivisions"), {})
										if type(ld) == "table" and #ld > 0 then loaded += 1 end
									end
								end
							end
							if loaded > 0 then
								local sid = nameToIdx[seaTile.Name]
								if sid then
									for _, n in ipairs(adjIdx[sid]) do
										if hexOf[n] == myHex then
											local t = tileOf[n]
											defendTiles[t.Name] = { tile = t, id = n }
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	for model, tileName in pairs(DSHState.defendGoal) do
		if not model.Parent or (DSHUtil.getAttr(model, "health", 100) or 100) <= 0 or not defendTiles[tileName] then DSHState.defendGoal[model] = nil end
	end
	if next(defendTiles) ~= nil then
		local threats = {}
		for _, d in pairs(defendTiles) do threats[#threats + 1] = d end
		table.sort(threats, function(a, b) return a.tile.Name < b.tile.Name end)
		for _, d in ipairs(threats) do
			local tileName = d.tile.Name
			local assigned = 0
			for _, u in ipairs(ownUnits) do
				if DSHState.defendGoal[u.model] == tileName then assigned += 1 end
			end
			if assigned < 2 then
				local candidates = {}
				for _, u in ipairs(ownUnits) do
					if not DSHState.defendGoal[u.model] and not DSHState.embarkGoal[u.model] and not DSHState.capitalGuard[u.model] and u.hp > 35 then
						local dist = (u.tile.Position - d.tile.Position).Magnitude
						if dist < 90 then candidates[#candidates + 1] = { u = u, d = dist } end
					end
				end
				table.sort(candidates, function(a, b) return a.d < b.d end)
				for _, c in ipairs(candidates) do
					if assigned >= 2 then break end
					DSHState.defendGoal[c.u.model] = tileName
					assigned += 1
				end
			end
			if assigned > 0 then BotStatus.reaction = "coast:" .. tileName .. "x" .. tostring(assigned) end
		end
	end

	-- Naval embark: when at war with a coastal enemy, send a few healthy
	-- divisions to a port that has free transport capacity. They march to the
	-- port tile and hold it until the navy loads them on ships and sails.
	local embarkPorts = {}
	local portNames = {}
	BotStatus.embark = ""
	DSHState.lastCall.embarkPorts = {}
	if atWar then
		local hasCoastalEnemy = false
		for _, i in ipairs(landIdx) do
			if enemyLand[i] then
				for _, n in ipairs(adjIdx[i]) do
					if cache.sea and cache.sea[tileOf[n]] then hasCoastalEnemy = true; break end
				end
				if hasCoastalEnemy then break end
			end
		end
		if hasCoastalEnemy then
			local cities = DSHUtil.getChild(country, "Cities")
			if cities then
				for _, city in ipairs(cities:GetChildren()) do
					if DSHUtil.getAttr(city, "isPort") == true then
						local port = city:FindFirstChild("Port")
						local docked = port and port:FindFirstChild("DockedShips")
						if docked then
							local freeCap, totalCap = 0, 0
							for _, ship in ipairs(docked:GetChildren()) do
								if ship:IsA("ObjectValue") then
									local cap = DSHUtil.getAttr(ship, "divisionCapacity", 0) or 0
									if cap > 0 then
										local ld = DSHUtil.jdec(DSHUtil.getAttr(ship, "loadedDivisions"), {})
										if type(ld) ~= "table" then ld = {} end
										totalCap += cap
										if #ld < cap then freeCap += (cap - #ld) end
									end
								end
							end
							local tileName = DSHUtil.getAttr(city, "tileName")
							local pid = tileName and nameToIdx[tostring(tileName)]
							if pid and totalCap > 0 then
								embarkPorts[#embarkPorts + 1] = { id = pid, name = tostring(tileName), freeCap = freeCap, totalCap = totalCap }
								portNames[tostring(tileName)] = true
							end
						end
					end
				end
			end
		end
	end
	for model, portName in pairs(DSHState.embarkGoal) do
		if not model.Parent or (DSHUtil.getAttr(model, "health", 100) or 100) <= 0 or not portNames[portName] then DSHState.embarkGoal[model] = nil end
	end
	if atWar and #embarkPorts > 0 then
		local reserve = math.max(2, math.floor(#ownUnits * 0.3 + 0.5))
		local available = math.max(0, #ownUnits - reserve)
		local assignedByPort, totalAssigned = {}, 0
		for _, u in ipairs(ownUnits) do
			local pn = DSHState.embarkGoal[u.model]
			if pn then
				assignedByPort[pn] = (assignedByPort[pn] or 0) + 1
				totalAssigned += 1
			end
		end
		table.sort(embarkPorts, function(a, b)
			if a.freeCap ~= b.freeCap then return a.freeCap > b.freeCap end
			return a.name < b.name
		end)
		if totalAssigned < available and clock - DSHState.lastEmbarkAssign >= 1.0 then
			DSHState.lastEmbarkAssign = clock
			for _, p in ipairs(embarkPorts) do
				if p.freeCap > 0 and totalAssigned < available then
					local assigned = assignedByPort[p.name] or 0
					local want = math.min(p.freeCap - assigned, available - totalAssigned, math.max(0, 12 - assigned))
					if want > 0 then
						local portPos = tileOf[p.id].Position
						local candidates = {}
						for _, u in ipairs(ownUnits) do
							if not DSHState.embarkGoal[u.model] and not DSHState.capitalGuard[u.model] and u.hp > 45 and (u.state == "Idle" or u.state == "Moving") then
								candidates[#candidates + 1] = u
							end
						end
						table.sort(candidates, function(a, b)
							local ar, br = DSHState.unitReserve[a.model] == true, DSHState.unitReserve[b.model] == true
							if ar ~= br then return not ar end
							return (a.tile.Position - portPos).Magnitude < (b.tile.Position - portPos).Magnitude
						end)
						local added = 0
						for _, u in ipairs(candidates) do
							if added >= want then break end
							DSHState.embarkGoal[u.model] = p.name
							assigned += 1
							totalAssigned += 1
							added += 1
						end
					end
				end
			end
		end
		if totalAssigned > 0 then
			local names = {}
			for _, p in ipairs(embarkPorts) do
				local c = 0
				for _, u in ipairs(ownUnits) do if DSHState.embarkGoal[u.model] == p.name then c += 1 end end
				if c > 0 then
					names[#names + 1] = tostring(c) .. "->" .. p.name
					DSHState.lastCall.embarkPorts[p.name] = true
				end
			end
			BotStatus.embark = table.concat(names, ",")
		end
	end

	local attackOptions, stagingBorder = {}, {}
	local stagingEnough = false
	local guardPostSet = nil
	local stagePostSet = nil
	local dist, queue = {}, {}
	local freeDist, freeQueue = {}, {}

	local function bfs(outDist, outQueue, through)
		local head = 1
		while head <= #outQueue do
			local cur = outQueue[head]; head += 1
			local d = outDist[cur] + 1
			for _, n in ipairs(adjIdx[cur]) do
				if through[n] and outDist[n] == nil then
					outDist[n] = d
					outQueue[#outQueue + 1] = n
				end
			end
		end
	end

	local function getGuardGroups(guardKey)
		if DSHState.guardFrontCache.key == guardKey and (clock - DSHState.guardFrontCache.t) <= 8 and DSHState.guardFrontCache.groups then
			return DSHState.guardFrontCache.groups
		end
		local byName, groups, coastTiles = {}, {}, {}
		for _, i in ipairs(landIdx) do
			if hexOf[i] == myHex then
				local names, coast = nil, false
				for _, n in ipairs(adjIdx[i]) do
					if cache.sea and cache.sea[tileOf[n]] then
						coast = true
					else
						local h = hexOf[n]
						if h ~= "" and h ~= myHex then
							local owner = DSHMap.colorToCountry[h]
							if owner and owner ~= country.Name then
								names = names or {}
								names[owner] = true
							end
						end
					end
				end
				if names then
					for name in pairs(names) do
						local g = byName[name]
						if not g then g = { name = name, tiles = {}, weight = 0 }; byName[name] = g; groups[#groups + 1] = g end
						g.tiles[#g.tiles + 1] = i
					end
				end
				if coast then coastTiles[#coastTiles + 1] = i end
			end
		end
		local maxW, maxRaw = 0, 0
		for _, g in ipairs(groups) do
			local obj = DSHMap.countryByName[g.name]
			local w = math.max(1, countryPower(obj))
			if enemySet[g.name] then w = w * 1.3 end
			g.power = w
			g.weight = w ^ 1.5
			if g.weight > maxW then maxW = g.weight end
			if w > maxRaw then maxRaw = w end
		end
		if #coastTiles > 0 then
			local cw = maxRaw > 0 and maxRaw * 0.4 or 1
			groups[#groups + 1] = { name = "coast", tiles = coastTiles, power = cw, weight = cw ^ 1.5 }
		end
		DSHState.guardFrontCache.t = clock; DSHState.guardFrontCache.key = guardKey; DSHState.guardFrontCache.groups = groups
		return groups
	end

	local function pickGuardPosts(groups, wantCount, excludeEnemy, excludeName)
		local active, totalW = {}, 0
		for _, g in ipairs(groups) do
			if #g.tiles > 0 and not (excludeEnemy and g.name ~= "coast" and enemySet[g.name]) and g.name ~= excludeName then
				active[#active + 1] = g
				totalW += g.weight
			end
		end
		local posts, postSet = {}, {}
		if #active == 0 or totalW <= 0 or wantCount <= 0 then return posts, postSet end
		local alloc, used = {}, 0
		for _, g in ipairs(active) do
			local k = math.floor(wantCount * g.weight / totalW + 0.5)
			if k < 1 and #active <= wantCount then k = 1 end
			if k > #g.tiles then k = #g.tiles end
			alloc[g] = k
			used += k
		end
		while used > wantCount do
			local bestG, bestK = nil, 0
			for _, g in ipairs(active) do
				local k = alloc[g]
				if k > 1 and k > bestK then bestG, bestK = g, k end
			end
			if not bestG then
				for _, g in ipairs(active) do
					local k = alloc[g]
					if k > 0 and k > bestK then bestG, bestK = g, k end
				end
			end
			if not bestG then break end
			alloc[bestG] = alloc[bestG] - 1
			used -= 1
		end
		while used < wantCount do
			local added = false
			for _, g in ipairs(active) do
				if used >= wantCount then break end
				if alloc[g] < #g.tiles then alloc[g] = alloc[g] + 1; used += 1; added = true end
			end
			if not added then break end
		end
		for _, g in ipairs(active) do
			local k = alloc[g]
			if k > 0 then
				local tiles = g.tiles
				if k >= #tiles then
					for _, id in ipairs(tiles) do
						if not postSet[id] then postSet[id] = true; posts[#posts + 1] = id end
					end
				else
					table.sort(tiles, function(a, b)
						local pa, pb = tileOf[a].Position, tileOf[b].Position
						if pa.X ~= pb.X then return pa.X < pb.X end
						return pa.Z < pb.Z
					end)
					for j = 1, k do
						local idx = math.floor((j - 0.5) * #tiles / k) + 1
						local id = tiles[math.clamp(idx, 1, #tiles)]
						if not postSet[id] then postSet[id] = true; posts[#posts + 1] = id end
					end
				end
			end
		end
		return posts, postSet
	end

	local function allocateGuardCounts(groups, wantCount, excludeEnemy, excludeName)
		local active, totalW = {}, 0
		for _, g in ipairs(groups) do
			if #g.tiles > 0 and not (excludeEnemy and g.name ~= "coast" and enemySet[g.name]) and g.name ~= excludeName then
				active[#active + 1] = g
				totalW += g.weight
			end
		end
		local counts = {}
		if #active == 0 or totalW <= 0 or wantCount <= 0 then return counts, active end
		table.sort(active, function(a, b)
			if a.weight ~= b.weight then return a.weight > b.weight end
			return a.name < b.name
		end)
		local used = 0
		if wantCount >= #active then
			for _, g in ipairs(active) do counts[g.name] = 1 end
			used = #active
		end
		local remain = wantCount - used
		if remain > 0 then
			local given = 0
			for _, g in ipairs(active) do
				local k = math.floor(remain * g.weight / totalW)
				counts[g.name] = (counts[g.name] or 0) + k
				given += k
			end
			local left = remain - given
			for k = 1, left do
				local g = active[((k - 1) % #active) + 1]
				counts[g.name] = counts[g.name] + 1
			end
		end
		return counts, active
	end

	local function assignGuardGroups(counts, active, candidates)
		local fields, sets, fieldsFree = {}, {}, {}
		for _, g in ipairs(active or {}) do
			local c = counts and counts[g.name] or 0
			if c > 0 then
				local set, dist, q = {}, {}, {}
				for _, id in ipairs(g.tiles) do
					set[id] = true
					if dist[id] == nil then dist[id] = 0; q[#q + 1] = id end
				end
				bfs(dist, q, passArr)
				fields[g.name] = dist
				sets[g.name] = set
				local fdist, fq = {}, {}
				for _, id in ipairs(g.tiles) do
					if freeArr[id] and fdist[id] == nil then fdist[id] = 0; fq[#fq + 1] = id end
				end
				if #fq > 0 then bfs(fdist, fq, freeArr) end
				fieldsFree[g.name] = fdist
			end
		end
		DSHState.guardFrontCache.groupFields = fields
		DSHState.guardFrontCache.groupFreeFields = fieldsFree
		DSHState.guardFrontCache.tileSets = sets
		local assignedCount = {}
		for _, u in ipairs(candidates) do
			local prev = DSHState.guardGoal[u.model]
			if prev and (counts[prev] or 0) > 0 and (assignedCount[prev] or 0) < counts[prev] then
				assignedCount[prev] = (assignedCount[prev] or 0) + 1
			else
				DSHState.guardGoal[u.model] = nil
			end
		end
		for _, u in ipairs(candidates) do
			if DSHState.guardGoal[u.model] == nil then
				local bestName, bestD = nil, nil
				for _, g in ipairs(active or {}) do
					local c = counts[g.name] or 0
					if (assignedCount[g.name] or 0) < c then
						local d = fields[g.name] and fields[g.name][u.id] or 1e9
						if bestD == nil or d < bestD then bestD = d; bestName = g.name end
					end
				end
				if bestName then
					DSHState.guardGoal[u.model] = bestName
					assignedCount[bestName] = (assignedCount[bestName] or 0) + 1
				end
			end
		end
	end

	local enemyFields = {}
	local enemyCapitalFields = {}
	local enemyList = {}
	local primaryEnemy = nil

	if atWar then
		-- 3a. Attack positions: passable tiles next to enemy land. The same pass
		-- seeds every enemy front (one pass for all enemies, not one per enemy).
		local seeds = {}
		for _, i in ipairs(landIdx) do
			local opts = nil
			for _, n in ipairs(adjIdx[i]) do
				if enemyLand[n] then
					opts = opts or {}
					opts[#opts + 1] = n
				end
			end
			if opts then
				attackOptions[i] = opts
				if passArr[i] then
					for _, n in ipairs(opts) do
						local nm = enemyOfTile[n]
						if nm then
							local set = seeds[nm]
							if not set then set = {}; seeds[nm] = set end
							set[i] = true
						end
					end
					dist[i] = 0
					queue[#queue + 1] = i
					if freeArr[i] then
						freeDist[i] = 0
						freeQueue[#freeQueue + 1] = i
					end
				end
			end
		end
		bfs(dist, queue, passArr)
		bfs(freeDist, freeQueue, freeArr)

		-- War allocation: every land-reachable enemy gets a share of the army
		-- proportional to its strength (divisions, factories, territory). Each
		-- enemy has its own distance field so its divisions march to its front.
		local enemyPower, powerSum = {}, 0
		for _, name in ipairs(enemies) do
			local seedSet = seeds[name]
			if seedSet then
				enemyList[#enemyList + 1] = name
				local obj = (enemyObjs[name] and enemyObjs[name].Value) or DSHMap.countryByName[name]
				local pw = math.max(1, countryPower(obj))
				enemyPower[name] = pw
				powerSum += pw
				if #enemyList > 1 then
					local eDist, eFree, q, fq = {}, {}, {}, {}
					for seed in pairs(seedSet) do
						eDist[seed] = 0
						q[#q + 1] = seed
						if freeArr[seed] then eFree[seed] = 0; fq[#fq + 1] = seed end
					end
					bfs(eDist, q, passArr)
					bfs(eFree, fq, freeArr)
					enemyFields[name] = { dist = eDist, freeDist = eFree }
				end
			end
		end
		if #enemyList == 1 then
			enemyFields[enemyList[1]] = { dist = dist, freeDist = freeDist }
		end
		local function fieldDist(name, tileId)
			local f = enemyFields[name]
			if f then
				local d = f.freeDist[tileId]
				if d == nil then d = f.dist[tileId] end
				if d == nil then return 1e9 end
				return d
			end
			local d = freeDist[tileId]
			if d == nil then d = dist[tileId] end
			if d == nil then return 1e9 end
			return d
		end
		-- Only land-reachable enemies get attackers. Enemies across the sea
		-- (no land border at all) cannot be attacked by marching divisions, so
		-- they are fought by transports while the army guards every front.
		local reachableEnemies = {}
		for _, name in ipairs(enemyList) do
			for _, u in ipairs(ownUnits) do
				if fieldDist(name, u.id) < 1e8 then
					reachableEnemies[#reachableEnemies + 1] = name
					break
				end
			end
		end
		enemyList = reachableEnemies
		powerSum = 0
		for _, name in ipairs(enemyList) do powerSum += (enemyPower[name] or 1) end
		-- Main objective: enemy capital. Build a distance field to the capital
		-- of every reachable enemy so divisions march straight there instead of
		-- being re-routed to guard posts and random own tiles.
		local enemyCapitalNames = {}
		for _, name in ipairs(enemyList) do
			local obj = (enemyObjs[name] and enemyObjs[name].Value) or DSHMap.countryByName[name]
			local cities = obj and DSHUtil.getChild(obj, "Cities")
			local capId, fallbackId = nil, nil
			if cities then
				for _, city in ipairs(cities:GetChildren()) do
					local tn = DSHUtil.getAttr(city, "tileName")
					local cid = tn and nameToIdx[tostring(tn)]
					if cid and enemyLand[cid] then
						if DSHUtil.getAttr(city, "isCapital") == true then capId = cid; break end
						fallbackId = fallbackId or cid
					end
				end
			end
			capId = capId or fallbackId
			if capId then
				local cd, cf = {}, {}
				cd[capId] = 0
				local cq = { capId }
				bfs(cd, cq, passArr)
				if freeArr[capId] then
					cf[capId] = 0
					local cfq = { capId }
					bfs(cf, cfq, freeArr)
				end
				enemyCapitalFields[name] = { dist = cd, freeDist = cf }
				enemyCapitalNames[name] = tostring(tileOf[capId].Name)
			end
		end
		-- Multiple wars: pick one primary enemy (the easiest nearby one with a
		-- direct land border first) and concentrate the strike force there, while
		-- the rest of the army guards the other fronts.
		local ownBorder = {}
		for _, name in ipairs(enemyList) do
			local cnt = 0
			local set = seeds[name]
			if set then
				for seed in pairs(set) do
					if hexOf[seed] == myHex then cnt += 1 end
				end
			end
			ownBorder[name] = cnt
		end
		primaryEnemy = enemyList[1]
		local explicitPrimary = false
		if type(Config.TargetCountry) == "string" and Config.TargetCountry ~= "" then
			for _, name in ipairs(enemyList) do if name == Config.TargetCountry then primaryEnemy = name; explicitPrimary = true; break end end
		end
		if #enemyList > 1 and not explicitPrimary then
			local bestScore = math.huge
			for _, name in ipairs(enemyList) do
				local obj = (enemyObjs[name] and enemyObjs[name].Value) or DSHMap.countryByName[name]
				local divs = tonumber(DSHUtil.getAttr(obj, "divisions", 1)) or 1
				local tiles = tonumber(DSHUtil.getAttr(obj, "tiles", DSHUtil.getAttr(obj, "tileCount", 1))) or 1
				local factories = tonumber(DSHUtil.getAttr(obj, "factories", 0)) or 0
				local strength = divs * 2 + tiles * 0.25 + factories * 1.5
				local minDist = 1e9
				for _, u in ipairs(ownUnits) do
					local d = fieldDist(name, u.id)
					if d < minDist then minDist = d end
				end
				local score = strength + math.min(minDist, 50) * 0.3
				if (ownBorder[name] or 0) > 0 then score -= 1000 + math.min(ownBorder[name], 50) * 2 end
				if score < bestScore then bestScore = score; primaryEnemy = name end
			end
		end
		local total = #ownUnits
		BotStatus.warPlan = ""
		if total > 0 then
			-- Guards scale with neighbour strength, but the primary enemy does
			-- not inflate the reserve: its front is covered by attackers.
			local guardKey = country.Name .. "|" .. table.concat(enemyList, ",") .. "|" .. tostring(cache.version)
			local groups = getGuardGroups(guardKey)
			local myPower = math.max(1, countryPower(country))
			local maxNeighborPower = 0
			for _, g in ipairs(groups) do
				if g.name ~= "coast" and not enemySet[g.name] and (g.power or 0) > maxNeighborPower then maxNeighborPower = g.power or 0 end
			end
			local ratio = maxNeighborPower / (myPower + maxNeighborPower)
			local guardShare = math.clamp(0.2 + 0.3 * ratio, 0.2, 0.45)
			local embarkedNow = 0
			for _, u in ipairs(ownUnits) do
				if DSHState.embarkGoal[u.model] ~= nil then embarkedNow += 1 end
			end
			local reserveCount = 0
			if #enemyList == 0 then
				reserveCount = math.max(0, total - embarkedNow)
			else
				reserveCount = 0
			end
			local capGuardCount = 0
			for _, u in ipairs(ownUnits) do if DSHState.capitalGuard[u.model] then capGuardCount += 1 end end
			guardPostSet = nil
			local reserveSet = {}
			if reserveCount > 0 then
				local cand = {}
				for _, u in ipairs(ownUnits) do
					if DSHState.embarkGoal[u.model] == nil and not DSHState.capitalGuard[u.model] then
						local wasReserve = DSHState.unitReserve[u.model] == true
						local d = freeDist[u.id] or dist[u.id] or 1e9
						local prio = wasReserve and 3 or 1
						cand[#cand + 1] = { model = u.model, prio = prio, d = d }
					end
				end
				table.sort(cand, function(a, b)
					if a.prio ~= b.prio then return a.prio > b.prio end
					if a.d ~= b.d then return a.d > b.d end
					return tostring(a.model.Name) < tostring(b.model.Name)
				end)
				for k = 1, math.min(reserveCount, #cand) do reserveSet[cand[k].model] = true end
			end
			table.clear(DSHState.unitReserve)
			for m in pairs(reserveSet) do DSHState.unitReserve[m] = true end
			local frontTotal = math.max(0, total - reserveCount - embarkedNow - capGuardCount)
			local quota = {}
			for _, name in ipairs(enemyList) do quota[name] = 0 end
			if frontTotal > 0 and #enemyList > 0 then
				local focusName = primaryEnemy
				if not focusName or quota[focusName] == nil then focusName = enemyList[1] end
				quota[focusName] = frontTotal
			end
			local prevAssign = {}
			for _, u in ipairs(ownUnits) do prevAssign[u.model] = DSHState.unitWarTarget[u.model] end
			table.clear(DSHState.unitWarTarget)
			local counts = {}
			for _, name in ipairs(enemyList) do counts[name] = 0 end
			local assign = {}
			for _, u in ipairs(ownUnits) do
				if not reserveSet[u.model] and not DSHState.capitalGuard[u.model] and DSHState.embarkGoal[u.model] == nil then
					local prev = prevAssign[u.model]
					if prev and counts[prev] ~= nil and counts[prev] < quota[prev] and fieldDist(prev, u.id) < 1e8 then
						assign[u.model] = prev
						counts[prev] += 1
					end
				end
			end
			for _, u in ipairs(ownUnits) do
				if not assign[u.model] and not reserveSet[u.model] and not DSHState.capitalGuard[u.model] and DSHState.embarkGoal[u.model] == nil then
					local bestName, bestD = nil, 1e8
					for _, name in ipairs(enemyList) do
						if counts[name] < quota[name] then
							local d = fieldDist(name, u.id)
							if d < bestD then bestD = d; bestName = name end
						end
					end
					if bestName then
						assign[u.model] = bestName
						counts[bestName] += 1
					end
				end
			end
			local unassigned = 0
			for _, u in ipairs(ownUnits) do
				if not reserveSet[u.model] and not assign[u.model] and DSHState.embarkGoal[u.model] == nil and not DSHState.capitalGuard[u.model] then
					reserveSet[u.model] = true
					unassigned += 1
				end
			end
			if unassigned > 0 then
				table.clear(DSHState.unitReserve)
				for m in pairs(reserveSet) do DSHState.unitReserve[m] = true end
			end
			local finalReserve = 0
			for _ in pairs(reserveSet) do finalReserve += 1 end
			local guardCounts, guardActive = allocateGuardCounts(groups, finalReserve, true)
			local guardCands = {}
			for _, u in ipairs(ownUnits) do
				if reserveSet[u.model] and DSHState.embarkGoal[u.model] == nil then guardCands[#guardCands + 1] = u end
			end
			assignGuardGroups(guardCounts, guardActive, guardCands)
			for m, name in pairs(assign) do DSHState.unitWarTarget[m] = name end
			local plan = {}
			for _, name in ipairs(enemyList) do
				local c = counts[name] or 0
				if c > 0 then plan[#plan + 1] = name .. ":" .. tostring(c) end
			end
			local capName = enemyCapitalNames[primaryEnemy]
			if capName then plan[#plan + 1] = "cap=" .. capName end
			BotStatus.warPlan = table.concat(plan, ",")
		end
	else
		-- 3b. Peace preparation: most divisions line up on the target border,
		-- the rest guard every other front weighted by neighbour strength.
		local guardKey = country.Name .. "|peace|" .. table.concat(stagingList, ",") .. "|" .. tostring(cache.version)
		local groups = getGuardGroups(guardKey)
		local prepObj, prepName = nil, nil
		if Config.PrepareWar ~= false then prepObj, prepName = getPrepareTarget(country) end
		local targetGroup = nil
		if prepName then
			for _, g in ipairs(groups) do
				if g.name == prepName then targetGroup = g; break end
			end
		end
		local totalUnits = #ownUnits
		local stagePosts, stageSet = {}, {}
		if targetGroup and totalUnits > 0 then
			local stageTiles = {}
			for _, id in ipairs(targetGroup.tiles) do
				if freeArr[id] or (ownCount[id] or 0) > 0 then stageTiles[#stageTiles + 1] = id end
			end
			if #stageTiles > 0 then
				local stageGroup = { name = targetGroup.name, tiles = stageTiles, weight = targetGroup.weight }
				local wantStage = math.clamp(math.ceil(totalUnits * 0.6), 1, #stageTiles)
				stagePosts, stageSet = pickGuardPosts({ stageGroup }, wantStage, false)
			end
		end
		stagePostSet = next(stageSet) ~= nil and stageSet or nil
		local stageCount = 0
		for _ in pairs(stageSet) do stageCount += 1 end
		local guardWant = math.max(0, totalUnits - stageCount)
		local guardCounts, guardActive = {}, {}
		if guardWant > 0 then
			local otherGroups = {}
			for _, g in ipairs(groups) do
				if g ~= targetGroup then
					local usable = {}
					for _, id in ipairs(g.tiles) do
						if freeArr[id] or (ownCount[id] or 0) > 0 then usable[#usable + 1] = id end
					end
					if #usable > 0 then
						otherGroups[#otherGroups + 1] = { name = g.name, tiles = usable, weight = g.weight }
					end
				end
			end
			guardCounts, guardActive = allocateGuardCounts(otherGroups, guardWant, false)
		end
		guardPostSet = nil
		local stageDistTmp, stageQueueTmp = {}, {}
		if stagePostSet then
			for gid in pairs(stagePostSet) do
				stageDistTmp[gid] = 0
				stageQueueTmp[#stageQueueTmp + 1] = gid
			end
			bfs(stageDistTmp, stageQueueTmp, passArr)
		end
		local cand = {}
		for _, u in ipairs(ownUnits) do
			local wasStage = DSHState.guardFrontCache.unitStage[u.model] == true
			local onStage = stagePostSet ~= nil and stagePostSet[u.id] == true
			local d = stageDistTmp[u.id] or 1e9
			local prio = 1
			if wasStage and onStage then prio = 4
			elseif wasStage then prio = 3
			elseif onStage then prio = 2 end
			cand[#cand + 1] = { model = u.model, prio = prio, d = d }
		end
		table.sort(cand, function(a, b)
			if a.prio ~= b.prio then return a.prio > b.prio end
			if a.d ~= b.d then return a.d < b.d end
			return tostring(a.model.Name) < tostring(b.model.Name)
		end)
		table.clear(DSHState.guardFrontCache.unitStage)
		for k = 1, math.min(stageCount, #cand) do DSHState.guardFrontCache.unitStage[cand[k].model] = true end
		table.clear(DSHState.unitReserve)
		if guardWant > 0 then
			local guardCands = {}
			for _, u in ipairs(ownUnits) do
				if not DSHState.guardFrontCache.unitStage[u.model] then guardCands[#guardCands + 1] = u end
			end
			assignGuardGroups(guardCounts, guardActive, guardCands)
		else
			table.clear(DSHState.guardFrontCache.groupFields)
			DSHState.guardFrontCache.groupFreeFields = {}
			table.clear(DSHState.guardFrontCache.tileSets)
		end
	end
	if not atWar or #enemyList == 0 then BotStatus.warPlan = "" end

	-- Distance field toward our ports for the divisions assigned to embark.
	local portDist, portFree = nil, nil
	if next(DSHState.embarkGoal) ~= nil and #embarkPorts > 0 then
		portDist, portFree = {}, {}
		local pq, pfq = {}, {}
		for _, p in ipairs(embarkPorts) do
			if portDist[p.id] == nil then
				portDist[p.id] = 0
				pq[#pq + 1] = p.id
				if freeArr[p.id] then portFree[p.id] = 0; pfq[#pfq + 1] = p.id end
			end
		end
		bfs(portDist, pq, passArr)
		bfs(portFree, pfq, freeArr)
	end

	-- Distance field toward the coast tiles threatened by enemy landings.
	local defendDist, defendFree = nil, nil
	if next(DSHState.defendGoal) ~= nil and next(defendTiles) ~= nil then
		defendDist, defendFree = {}, {}
		local dq, dfq = {}, {}
		for _, d in pairs(defendTiles) do
			if defendDist[d.id] == nil then
				defendDist[d.id] = 0
				dq[#dq + 1] = d.id
				if freeArr[d.id] then defendFree[d.id] = 0; dfq[#dfq + 1] = d.id end
			end
		end
		bfs(defendDist, dq, passArr)
		bfs(defendFree, dfq, freeArr)
	end

	-- Distance field toward the guard posts on all our fronts.
	local guardDist, guardFree = nil, nil
	if guardPostSet and next(guardPostSet) ~= nil then
		guardDist, guardFree = {}, {}
		local gq, gfq = {}, {}
		for gid in pairs(guardPostSet) do
			guardDist[gid] = 0
			gq[#gq + 1] = gid
			if freeArr[gid] then guardFree[gid] = 0; gfq[#gfq + 1] = gid end
		end
		bfs(guardDist, gq, passArr)
		bfs(guardFree, gfq, freeArr)
	end

	-- Distance field toward the staging posts on the target border.
	local stageDist, stageFree = nil, nil
	if stagePostSet and next(stagePostSet) ~= nil then
		stageDist, stageFree = {}, {}
		local sq, sfq = {}, {}
		for sid in pairs(stagePostSet) do
			stageDist[sid] = 0
			sq[#sq + 1] = sid
			if freeArr[sid] then stageFree[sid] = 0; sfq[#sfq + 1] = sid end
		end
		bfs(stageDist, sq, passArr)
		bfs(stageFree, sfq, freeArr)
	end

	-- 4. Reservation: moving units keep their target tile, every new order
	-- reserves its own, so two divisions never pick the same tile.
	local claimed = {}
	for _, u in ipairs(ownUnits) do
		if not isReadyUnit(u.model) then
			local tt = DSHUtil.getAttr(u.model, "targetTile")
			if tt ~= nil then
				local tid = nameToIdx[tostring(tt)]
				if tid then claimed[tid] = (claimed[tid] or 0) + 1 end
			end
		end
	end

	-- 5. Flanking: a defender splits its damage between every attacker, so a
	-- tile held by an enemy unit is only attacked when enough healthy neighbours
	-- can hit it together — a lone attacker retreats at 20 health and the
	-- defender heals back to full. A weakened enemy (<= 60 hp) is finished by
	-- one healthy division alone: waiting for a second attacker lets it heal
	-- back to full and retreat out of reach.
	local attackPower = {}
	if atWar then
		for _, u in ipairs(ownUnits) do
			if u.hp > 20.5 and u.state ~= "Attacking" and u.state ~= "Defending" and not DSHState.capitalGuard[u.model] then
				for _, n in ipairs(adjIdx[u.id]) do
					if enemyLand[n] and enemyModelOn[n] then
						local entry = attackPower[n]
						if not entry then entry = { count = 0, power = 0 }; attackPower[n] = entry end
						entry.count += 1
						entry.power += (u.hp - 20)
					end
				end
			end
		end
	end

	-- 5b. Squad planner: divisions are grouped into kill teams that gather around
	-- one enemy tile and attack it together — two divisions beat a single
	-- defender, while a lone attacker would just retreat. Targets prefer weak
	-- defenders, urban tiles and enemy cities.
	local squadSize = math.clamp(math.floor(tonumber(Config.SquadSize) or 3), 1, 5)
	local squadTarget = {}
	local squadTargets = {}
	if atWar and Config.AutoSquads ~= false then
		local priorityTiles = {}
		for name in pairs(enemySet) do
			local obj = (enemyObjs[name] and enemyObjs[name].Value) or DSHMap.countryByName[name]
			local cities = obj and DSHUtil.getChild(obj, "Cities")
			if cities then
				for _, city in ipairs(cities:GetChildren()) do
					local tn = DSHUtil.getAttr(city, "tileName")
					local cid = tn and nameToIdx[tostring(tn)]
					if cid then priorityTiles[cid] = DSHUtil.getAttr(city, "isCapital") == true and 140 or 60 end
				end
			end
		end
		local candidates = {}
		for _, n in ipairs(landIdx) do
			if enemyLand[n] and enemyModelOn[n] then
				local adjPassable = 0
				for _, a in ipairs(adjIdx[n]) do
					if passArr[a] then adjPassable += 1 end
				end
				local defModel = enemyModelOn[n]
				local defHp = tonumber(DSHUtil.getAttr(defModel, "health", 100)) or 100
				local nearest = 1e9
				local tileEnemy = enemyOfTile[n]
				for _, u in ipairs(ownUnits) do
					if u.hp > 30 and not DSHState.capitalGuard[u.model] and not DSHState.defendGoal[u.model] and not DSHState.embarkGoal[u.model] and (DSHState.unitWarTarget[u.model] == nil or DSHState.unitWarTarget[u.model] == tileEnemy) then
						local d = (u.tile.Position - tileOf[n].Position).Magnitude
						if d < nearest then nearest = d end
					end
				end
				if nearest < 1e8 and (adjPassable >= 2 or defHp <= 40 or squadSize <= 1) then
					local score = (adjPassable >= 2) and 120 or -60
					score -= defHp * 0.9
					score += priorityTiles[n] or 0
					if DSHUtil.getAttr(tileOf[n], "terrain") == "urban" then score += 70 end
					score -= nearest * 0.2
					local sticky = 0
					for _, u in ipairs(ownUnits) do
						if DSHState.squadAssign[u.model] == n then sticky += 1 end
					end
					if sticky > 0 then score += 70 + sticky * 25 end
					candidates[#candidates + 1] = { id = n, score = score, defHp = defHp, model = defModel }
				end
			end
		end
		table.sort(candidates, function(a, b) return a.score > b.score end)
		local assigned = {}
		for model in pairs(DSHState.defendGoal) do assigned[model] = true end
		for model in pairs(DSHState.embarkGoal) do assigned[model] = true end
		for model in pairs(DSHState.squadAssign) do
			if not model.Parent or (DSHUtil.getAttr(model, "health", 100) or 100) <= 0 then DSHState.squadAssign[model] = nil end
		end
		local maxTargets = 3
		local picked = 0
		for _, c in ipairs(candidates) do
			if picked >= maxTargets then break end
			local members, used = {}, {}
			local cEnemy = enemyOfTile[c.id]
			for _, u in ipairs(ownUnits) do
				if not assigned[u.model] and not DSHState.capitalGuard[u.model] and not DSHState.unitReserve[u.model] and u.hp > 30 and DSHState.squadAssign[u.model] == c.id and u.state ~= "Attacking" and u.state ~= "Defending" and (DSHState.unitWarTarget[u.model] == nil or DSHState.unitWarTarget[u.model] == cEnemy) then
					local d = (u.tile.Position - tileOf[c.id].Position).Magnitude
					if d < 170 then members[#members + 1] = u; used[u.model] = true end
				end
			end
			if #members < squadSize then
				local units = {}
				for _, u in ipairs(ownUnits) do
					if not assigned[u.model] and not used[u.model] and not DSHState.capitalGuard[u.model] and not DSHState.unitReserve[u.model] and u.hp > 30 and u.state ~= "Attacking" and u.state ~= "Defending" and (DSHState.unitWarTarget[u.model] == nil or DSHState.unitWarTarget[u.model] == cEnemy) then
						local d = (u.tile.Position - tileOf[c.id].Position).Magnitude
						if d < 150 then units[#units + 1] = { u = u, d = d } end
					end
				end
				table.sort(units, function(a, b) return a.d < b.d end)
				for _, e in ipairs(units) do
					if #members >= squadSize then break end
					members[#members + 1] = e.u
					used[e.u.model] = true
				end
			end
			local minMembers = math.min(2, squadSize)
			if #members >= minMembers or (#members >= 1 and c.defHp <= 60) then
				picked += 1
				for _, u in ipairs(members) do
					assigned[u.model] = true
					squadTarget[u.model] = c.id
					DSHState.squadAssign[u.model] = c.id
				end
				squadTargets[c.id] = { id = c.id, members = members, defHp = c.defHp, model = c.model }
			else
				for _, u in ipairs(members) do DSHState.squadAssign[u.model] = nil end
			end
		end
		for _, u in ipairs(ownUnits) do
			if DSHState.squadAssign[u.model] and not squadTarget[u.model] then DSHState.squadAssign[u.model] = nil end
		end
		for tid, entry in pairs(squadTargets) do
			local aDist, aFree, aq, afq = {}, {}, {}, {}
			for _, a in ipairs(adjIdx[tid]) do
				if passArr[a] then
					if aDist[a] == nil then aDist[a] = 0; aq[#aq + 1] = a end
					if freeArr[a] and aFree[a] == nil then aFree[a] = 0; afq[#afq + 1] = a end
				end
			end
			bfs(aDist, aq, passArr)
			bfs(aFree, afq, freeArr)
			entry.dist = aDist
			entry.freeDist = aFree
		end
	end

	local capitalDist, capitalFree = {}, {}
	if capitalId then
		capitalDist[capitalId] = 0
		local cq = { capitalId }
		bfs(capitalDist, cq, passArr)
		if freeArr[capitalId] then
			capitalFree[capitalId] = 0
			local cfq = { capitalId }
			bfs(capitalFree, cfq, freeArr)
		end
	end

	local function stepToField(i, fDist, gDist, targetId)
		if i == targetId then return nil end
		local best, bestKey = nil, nil
		for _, n in ipairs(adjIdx[i]) do
			if freeArr[n] and not claimed[n] then
				local key = nil
				if fDist and fDist[n] ~= nil then
					key = fDist[n]
				elseif gDist and gDist[n] ~= nil and (gDist[i] == nil or gDist[n] < gDist[i]) then
					key = 1000000 + gDist[n]
				end
				if key ~= nil and (bestKey == nil or key < bestKey) then
					bestKey = key
					best = n
				end
			end
		end
		return best
	end

	local function stepToGoal(i, passDist, freeDist)
		if freeDist then
			local best, bestD = nil, nil
			for _, n in ipairs(adjIdx[i]) do
				if freeArr[n] and not claimed[n] then
					local d = freeDist[n]
					if d ~= nil and (bestD == nil or d < bestD) then bestD = d; best = n end
				end
			end
			if best then return best end
		end
		local cur = passDist and passDist[i]
		if cur == nil or cur <= 0 then return nil end
		local best, bestD = nil, cur
		for _, n in ipairs(adjIdx[i]) do
			if freeArr[n] and not claimed[n] then
				local d = passDist[n]
				if d ~= nil and d < bestD then bestD = d; best = n end
			end
		end
		return best
	end

	local function pickTarget(i, unit)
		if DSHState.capitalGuard[unit] then
			if not capitalId or i == capitalId then return nil end
			local step = stepToField(i, capitalFree, capitalDist, capitalId)
			if step then return step end
			return nil
		end
		local defendName = DSHState.defendGoal[unit]
		if defendName then
			local did = nameToIdx[defendName]
			if did then
				if i == did then return nil end
				local step = stepToField(i, defendFree, defendDist, did)
				if step then return step end
				return nil
			end
		end
		local portName = DSHState.embarkGoal[unit]
		if portName then
			local pid = nameToIdx[portName]
			if pid then
				if i == pid then return nil end
				return stepToField(i, portFree, portDist, pid)
			end
		end
		if not atWar then
			if DSHState.guardFrontCache.unitStage[unit] then
				if stagePostSet then
					if stagePostSet[i] then return nil end
					local step = stepToGoal(i, stageDist, stageFree)
					if step then return step end
				end
				return nil
			end
			local goal = DSHState.guardGoal[unit]
			local gs = goal and DSHState.guardFrontCache.tileSets[goal]
			if gs then
				if gs[i] then return nil end
				local gf = DSHState.guardFrontCache.groupFields[goal]
				if gf then
					local gfree = DSHState.guardFrontCache.groupFreeFields and DSHState.guardFrontCache.groupFreeFields[goal]
					local step = stepToGoal(i, gf, gfree)
					if step then return step end
				end
			end
			return nil
		elseif DSHState.unitReserve[unit] then
			local goal = DSHState.guardGoal[unit]
			local gs = goal and DSHState.guardFrontCache.tileSets[goal]
			if gs then
				if gs[i] then return nil end
				local gf = DSHState.guardFrontCache.groupFields[goal]
				if gf then
					local gfree = DSHState.guardFrontCache.groupFreeFields and DSHState.guardFrontCache.groupFreeFields[goal]
					local step = stepToGoal(i, gf, gfree)
					if step then return step end
				end
			end
			return nil
		end
		local squadId = squadTarget[unit]
		local squadEntry = squadId and squadTargets[squadId] or nil
		local squadAdjacent = false
		if squadEntry then
			for _, n in ipairs(adjIdx[i]) do
				if n == squadId then squadAdjacent = true; break end
			end
		end
		if squadAdjacent then
			local unitHp = DSHUtil.getAttr(unit, "health", 100) or 100
			if unitHp > 20.5 then
				local readyCount, readyPower = 0, 0
				local function addAttacker(hp, tileId)
					if hp > 20.5 and tileId then
						for _, n in ipairs(adjIdx[tileId]) do
							if n == squadId then
								readyCount += 1
								readyPower += hp - 20
								return
							end
						end
					end
				end
				for _, m in ipairs(squadEntry.members) do
					if m.Parent then
						local mid = nameToIdx[m.Parent.Name]
						if mid then addAttacker(DSHUtil.getAttr(m, "health", 100) or 100, mid) end
					end
				end
				for _, u in ipairs(ownUnits) do
					if u.model ~= unit and squadTarget[u.model] ~= squadId then
						addAttacker(u.hp, u.id)
					end
				end
				local already = tonumber(DSHUtil.getAttr(squadEntry.model, "attackerCount", 0)) or 0
				local defHp = tonumber(DSHUtil.getAttr(squadEntry.model, "health", 100)) or 100
				local needPower = (defHp - 10) * 1.2 / math.max(1, readyCount)
				local enough = (readyCount >= 1 and (readyPower >= needPower or unitHp >= 40 or defHp <= 45))
					or readyCount >= 2
					or already >= 1
					or defHp <= 60
					or (squadSize <= 1 and readyPower >= (defHp - 10) * 1.5)
				if enough then return squadId end
			end
		end
		local opts = attackOptions[i]
		if opts then
			-- Empty enemy tiles are captured by walking in. A tile held by an
			-- enemy unit is attacked by ordering the move onto it; strong divisions
			-- attack even alone, damaged ones wait for flankers.
			local unitHp = DSHUtil.getAttr(unit, "health", 100) or 100
			local canFight = unitHp > 20.5
			local bestScore, best = -math.huge, nil
			local myEnemy = DSHState.unitWarTarget[unit]
			local function consider(n)
				local defender = enemyModelOn[n]
				local valid = false
				if defender then
					if canFight then
						local entry = attackPower[n]
						local count = entry and entry.count or 0
						local power = entry and entry.power or 0
						local already = tonumber(DSHUtil.getAttr(defender, "attackerCount", 0)) or 0
						local defHp = tonumber(DSHUtil.getAttr(defender, "health", 100)) or 100
						local need = (defHp - 10) * 1.2 / math.max(1, count)
						valid = canFight and (power >= need
							or already >= 1
							or unitHp >= 28
							or count >= 2
							or defHp <= 70)
					end
				else
					valid = not claimed[n]
				end
				if valid then
					local score = attackScore(unit, defender, tileOf[n])
					if score > bestScore then bestScore = score; best = n end
				end
			end
			if myEnemy then
				for _, n in ipairs(opts) do
					if enemyOfTile[n] == myEnemy then consider(n) end
				end
			end
			if best == nil then
				for _, n in ipairs(opts) do
					if enemyOfTile[n] ~= myEnemy then consider(n) end
				end
			end
			if best then return best end
		end
		if squadEntry and not squadAdjacent then
			local step = stepToField(i, squadEntry.freeDist, squadEntry.dist, -1)
			if step then return step end
		end
		if squadAdjacent then return nil end
		if stagingBorder[i] then return nil end
		if stagingEnough then return nil end
		if atWar and DSHState.unitReserve[unit] then return nil end
		local myEnemy = DSHState.unitWarTarget[unit]
		local field = myEnemy and (enemyCapitalFields[myEnemy] or enemyFields[myEnemy]) or nil
		local function stepToward(fDist, gDist)
			local best, bestKey = nil, nil
			for _, n in ipairs(adjIdx[i]) do
				if freeArr[n] and not claimed[n] then
					local key = nil
					if fDist[n] ~= nil then
						key = fDist[n]
					elseif gDist[n] ~= nil and (gDist[i] == nil or gDist[n] < gDist[i]) then
						key = 1000000 + gDist[n]
					end
					if key ~= nil and (bestKey == nil or key < bestKey) then
						bestKey = key
						best = n
					end
				end
			end
			return best
		end
		local step = nil
		if field then step = stepToward(field.freeDist, field.dist) end
		if not step then step = stepToward(freeDist, dist) end
		return step
	end

	-- 6. Orders: ready divisions obey immediately (stacked divisions on one tile
	--    each get an order); moving divisions are re-routed only when the chosen
	--    target changed.
	local anyBusy = false
	for _, u in ipairs(ownUnits) do
		if u.state ~= nil and not READY_STATES[u.state] then anyBusy = true; break end
	end

	local orders = {}
	local movingSeen = {}
	for _, u in ipairs(ownUnits) do
		if isReadyUnit(u.model) then
			orders[#orders + 1] = { i = u.id, unit = u.model, ready = true }
		elseif isMovingUnit(u.model) and not movingSeen[u.id] then
			movingSeen[u.id] = true
			orders[#orders + 1] = { i = u.id, unit = u.model, ready = false }
		end
	end

	local actions = 0
	local maxActions = 48
	for _, order in ipairs(orders) do
		if actions >= maxActions then break end
		local i = order.i
		local tile = tileOf[i]
		local unit = order.unit
		local readyUnit = order.ready and unit or nil
		if not readyUnit and stagingBorder[i] then
			DSHState.pendingOrder[tile] = nil
		else
			local last = readyUnit and DSHState.lastUnitOrder[unit] or DSHState.lastTileOrder[tile]
			if not last or (clock - last) >= ORDER_COOLDOWN then
				if readyUnit then
					local pend = DSHState.pendingUnit[unit]
					if pend then
						local stillIdle = pend.model and pend.model.Parent == tile and isReadyUnit(pend.model)
						if stillIdle then
							if not anyBusy and pend.fmt == MOVE_FORMATS[DSHState.moveFormatIndex] then
								DSHState.moveFormatFails += 1
								if DSHState.moveFormatFails >= 2 then
									DSHState.moveFormatFails = 0
									if DSHState.moveFormatIndex >= #MOVE_FORMATS then
										DSHState.moveFormatIndex = 1
										if not DSHState.moveFallback then
											DSHState.moveFallback = true
											BotStatus.note = "group AI fallback"
										end
									else
										DSHState.moveFormatIndex += 1
										BotStatus.note = "MoveTroop: " .. MOVE_FORMATS[DSHState.moveFormatIndex]
									end
								end
							else
								DSHState.moveFormatFails = 0
							end
						end
						DSHState.pendingUnit[unit] = nil
					end
				end

				local ownClaim = nil
				if not readyUnit then
					local tt = DSHUtil.getAttr(unit, "targetTile")
					if tt ~= nil then
						ownClaim = nameToIdx[tostring(tt)]
						if ownClaim and claimed[ownClaim] then claimed[ownClaim] -= 1 end
					end
				end

				local target = pickTarget(i, unit)
				local keepMove = false
				if not readyUnit then
					local tt = DSHUtil.getAttr(unit, "targetTile")
					local tid = tt ~= nil and nameToIdx[tostring(tt)] or nil
					if tid then
						local defendName = DSHState.defendGoal[unit]
						local portName = DSHState.embarkGoal[unit]
						if defendName then
							local did = nameToIdx[defendName]
							if tid == did then
								keepMove = true
							elseif defendDist then
								local dCur, dTgt = defendDist[i], defendDist[tid]
								if dTgt ~= nil and (dCur == nil or dTgt < dCur) then keepMove = true end
							end
						elseif portName then
							local pid = nameToIdx[portName]
							if tid == pid then
								keepMove = true
							elseif portDist then
								local dCur, dTgt = portDist[i], portDist[tid]
								if dTgt ~= nil and (dCur == nil or dTgt < dCur) then keepMove = true end
							end
						elseif not atWar and DSHState.guardFrontCache.unitStage[unit] and stageDist then
							local dCur, dTgt = stageDist[i], stageDist[tid]
							local fTgt = stageFree and stageFree[tid] or nil
							if (stagePostSet and stagePostSet[tid]) or fTgt ~= nil or (dTgt ~= nil and (dCur == nil or dTgt < dCur)) then keepMove = true end
						elseif not atWar and DSHState.guardGoal[unit] then
							local goal = DSHState.guardGoal[unit]
							local gs = DSHState.guardFrontCache.tileSets[goal]
							local gf = DSHState.guardFrontCache.groupFields[goal]
							local gfree = DSHState.guardFrontCache.groupFreeFields and DSHState.guardFrontCache.groupFreeFields[goal]
							if gs and gs[tid] then keepMove = true
							elseif gfree and gfree[tid] ~= nil then keepMove = true
							elseif gf then
								local dCur, dTgt = gf[i], gf[tid]
								if dTgt ~= nil and (dCur == nil or dTgt < dCur) then keepMove = true end
							end
						elseif atWar and DSHState.unitReserve[unit] and DSHState.guardGoal[unit] then
							local goal = DSHState.guardGoal[unit]
							local gs = DSHState.guardFrontCache.tileSets[goal]
							local gf = DSHState.guardFrontCache.groupFields[goal]
							local gfree = DSHState.guardFrontCache.groupFreeFields and DSHState.guardFrontCache.groupFreeFields[goal]
							if gs and gs[tid] then keepMove = true
							elseif gfree and gfree[tid] ~= nil then keepMove = true
							elseif gf then
								local dCur, dTgt = gf[i], gf[tid]
								if dTgt ~= nil and (dCur == nil or dTgt < dCur) then keepMove = true end
							end
						elseif squadTarget[unit] and squadTargets[squadTarget[unit]] then
							local se = squadTargets[squadTarget[unit]]
							if tid == squadTarget[unit] then keepMove = true
							else
								local fD = se.freeDist or se.dist
								local dCur, dTgt = fD[i], fD[tid]
								if dTgt ~= nil and (dCur == nil or dTgt < dCur) then keepMove = true end
							end
						elseif enemyLand[tid] then
							keepMove = true
						else
							local myEnemy = DSHState.unitWarTarget[unit]
							local field = myEnemy and (enemyCapitalFields[myEnemy] or enemyFields[myEnemy]) or nil
							local fD = field and field.freeDist or freeDist
							local dCur, dTgt = fD[i], fD[tid]
							if dTgt ~= nil and (dCur == nil or dTgt < dCur) then
								keepMove = true
							elseif field and field.dist then
								local gCur, gTgt = field.dist[i], field.dist[tid]
								if gTgt ~= nil and (gCur == nil or gTgt < gCur) then keepMove = true end
							end
						end
					end
				end
				local shouldSend = target ~= nil and not keepMove
				if not readyUnit and target == DSHState.lastOrderTarget[tile] then shouldSend = false end

				if shouldSend then
					local _, fmt = sendMoveOrder(tile, tileOf[target])
					if readyUnit then
						DSHState.lastUnitOrder[unit] = clock
						DSHState.pendingUnit[unit] = { model = readyUnit, target = target, fmt = fmt }
					else
						DSHState.lastTileOrder[tile] = clock
						DSHState.lastOrderTarget[tile] = target
					end
					actions += 1
					DSHUtil.markAction()
				end
				if shouldSend and target ~= nil then
					claimed[target] = (claimed[target] or 0) + 1
				elseif ownClaim then
					claimed[ownClaim] = (claimed[ownClaim] or 0) + 1
				end
			end
		end
	end
end

-- ============================================================================
-- Navy
-- ============================================================================
local function shipRole(shipType)
	if not shipType then return "Other" end
	if string.find(shipType, "Transport") then return "Transport" end
	if string.find(shipType, "Destroyer") then return "Destroyer" end
	if string.find(shipType, "Submarine") then return "Submarine" end
	if string.find(shipType, "Battleship") then return "Battleship" end
	if string.find(shipType, "Carrier") then return "Carrier" end
	return "Other"
end

local function bestShipType(country, role)
	local techs = DSHUtil.getChild(country, "Techs")
	if not techs then return nil end
	local options = {
		Transport = { "Transport Ship II", "Transport Ship I" },
		Destroyer = { "Destroyer II", "Destroyer I" },
		Submarine = { "Nuclear Submarine", "Submarine II", "Submarine I" },
		Battleship = { "Battleship II", "Battleship I" },
		Carrier = { "Aircraft Carrier I" },
	}
	for _, name in ipairs(options[role] or {}) do
		local tech = techs:FindFirstChild(name)
		if tech and DSHUtil.getAttr(tech, "progress", 0) == 1 then return name, tech end
	end
	return nil
end

local function managerNavy(country)
	if Config.NavyShare <= 0 then return end
	local navy = DSHUtil.getChild(country, "Navy")
	local cities = DSHUtil.getChild(country, "Cities")
	local techs = DSHUtil.getChild(country, "Techs")
	if not navy or not cities or not techs then return end
	local money = DSHUtil.getAttr(country, "money", 0) or 0
	local wish = getResearchWish(country, 250000)
	local ports = {}
	for _, city in ipairs(cities:GetChildren()) do
		if DSHUtil.getAttr(city, "isPort") == true and city:FindFirstChild("Port") then ports[#ports + 1] = city end
	end
	if #ports == 0 then return end
	local roleCounts = {}
	local function addRole(shipType) local role = shipRole(shipType); roleCounts[role] = (roleCounts[role] or 0) + 1 end
	for _, city in ipairs(ports) do
		local port = city:FindFirstChild("Port")
		if port then
			for _, folderName in ipairs({ "DockedShips", "BuildQueue" }) do
				local folder = port:FindFirstChild(folderName)
				if folder then for _, ship in ipairs(folder:GetChildren()) do if ship:IsA("ObjectValue") then addRole(DSHUtil.getAttr(ship, "shipType")) end end end
			end
		end
	end
	local fleetsFolder = DSHUtil.getChild(navy, "Fleets")
	if fleetsFolder then
		for _, fleetObj in ipairs(fleetsFolder:GetChildren()) do
			local fleet = fleetObj:IsA("ObjectValue") and fleetObj.Value or nil
			local ships = fleet and fleet:FindFirstChild("Ships")
			if ships then for _, ship in ipairs(ships:GetChildren()) do addRole(DSHUtil.getAttr(ship, "shipType")) end end
		end
	end
	local maxShipyard = DSHUtil.getAttr(techs, "maxShipyardLevel", 6) or 6
	local shipyardPrice = DSHUtil.getAttr(techs, "shipyardPrice", 0) or 0
	local shipyardMult = DSHUtil.getAttr(techs, "shipyardPriceMultiplier", 0) or 0
	for _, city in ipairs(ports) do
		local port = city:FindFirstChild("Port")
		local level = port and (DSHUtil.getAttr(port, "level", 0) or 0) or 99
		if level < maxShipyard then
			local cost = (1 + shipyardMult * level) * shipyardPrice
			if money >= cost + 15000 + wish and DSHUtil.canCall("shipyardUpgrade_" .. city.Name, 8) then
				local ok = DSHUtil.invoke(DSHRemotes.EconomyRemotes.TryUpgradeShipyard, city)
				if ok then DSHUtil.markAction() end
			end
		end
	end
	local atWar = #enemyNames(country) > 0
	local navyMult = 0.5 + Config.NavyShare / 100
	local roleOrder = { "Transport", "Destroyer", "Submarine", "Battleship", "Carrier" }
	local baseCaps = atWar
		and { Transport = 12, Destroyer = 10, Submarine = 5, Battleship = 5, Carrier = 1 }
		or { Transport = 8, Destroyer = 6, Submarine = 3, Battleship = 2, Carrier = 1 }
	for _, role in ipairs(roleOrder) do
		local cap = math.floor((baseCaps[role] or 0) * navyMult + 0.5)
		if role == "Transport" then
			local prepNow = not atWar and getPrepareTarget(country) ~= nil
			if atWar or prepNow then cap = math.max(cap, atWar and 12 or 8) end
		end
		local have = roleCounts[role] or 0
		if have < cap then
			local shipType, tech = bestShipType(country, role)
			if shipType and tech then
				local price = tech:GetAttribute("unitPrice") or tech:GetAttribute("price") or 0
				if DSHModules.NavyCommon and DSHModules.NavyCommon.GetShipPrice then
					local ok, p = pcall(DSHModules.NavyCommon.GetShipPrice, tech, navy)
					if ok and type(p) == "number" then price = p end
				end
				local shipWish = getResearchWish(country, 250000)
				if role == "Transport" then shipWish = math.min(shipWish, 6000) end
				local reserve = math.max(role == "Transport" and 3000 or 4000, Config.ReserveMoney * (role == "Transport" and 0.15 or 0.2)) + shipWish
				if money >= price + reserve then
					if DSHUtil.canCall("shipBuy", 3) then
						for _, city in ipairs(ports) do
							local cport = city:FindFirstChild("Port")
							local buildQueue = cport and cport:FindFirstChild("BuildQueue")
							if buildQueue and #buildQueue:GetChildren() < 2 then
								local ok = DSHUtil.invoke(DSHRemotes.EconomyRemotes.TryPurchaseShip, city.Name, shipType)
								if ok then DSHUtil.markAction(); break end
							end
						end
					end
					break
				end
			end
		end
	end
	local map = DSHMap.getMapCache().map
	local ownHex = DSHUtil.getAttr(country, "color") and DSHUtil.getAttr(country, "color"):ToHex() or ""
	local upgradedShip = false
	for _, city in ipairs(ports) do
		local port = city:FindFirstChild("Port")
		if port then
		local cityTileName = DSHUtil.getAttr(city, "tileName")
		local cityTile = map and cityTileName and map:FindFirstChild(cityTileName)
		local cityTroops = 0
		if cityTile then
			for _, ch in ipairs(cityTile:GetChildren()) do
				if ch:IsA("Model") then
					local c = DSHUtil.getAttr(ch, "color")
					if typeof(c) == "Color3" and c:ToHex() == ownHex then cityTroops += 1 end
				end
			end
		end
		local docked = port:FindFirstChild("DockedShips")
		if docked then
			local loadsLeft = cityTroops
			for _, ship in ipairs(docked:GetChildren()) do
				if ship:IsA("ObjectValue") then
					local capacity = DSHUtil.getAttr(ship, "divisionCapacity", 0) or 0
					local loaded = DSHUtil.jdec(DSHUtil.getAttr(ship, "loadedDivisions"), {})
					if type(loaded) ~= "table" then loaded = {} end
					if capacity > 0 and #loaded < capacity and atWar and loadsLeft > 0 then
						if DSHUtil.canCall("loadShip_" .. ship.Name, 3) then
							DSHUtil.fire(DSHRemotes.PortRemotes.LoadDivisionOnShip, ship)
							DSHUtil.markAction()
							loadsLeft -= 1
						end
					end
				end
			end
			if not upgradedShip then
				for _, ship in ipairs(docked:GetChildren()) do
					if ship:IsA("ObjectValue") and shipRole(DSHUtil.getAttr(ship, "shipType")) == "Transport" then
						local st = DSHUtil.getAttr(ship, "shipType")
						local loaded = DSHUtil.jdec(DSHUtil.getAttr(ship, "loadedDivisions"), {})
						if type(loaded) ~= "table" then loaded = {} end
						if #loaded == 0 and DSHModules.NavyCommon and DSHModules.NavyCommon.GetShipUpgrade and DSHUtil.canCall("upgradeShip_" .. ship.Name, 8) then
							local nextType, cost = DSHModules.NavyCommon.GetShipUpgrade(st, country)
							local nextTech = nextType and techs:FindFirstChild(nextType)
							if nextType and type(cost) == "number" and cost > 0 and nextTech and DSHUtil.getAttr(nextTech, "progress", 0) == 1 then
								local reserve = math.max(3000, Config.ReserveMoney * 0.15) + math.min(getResearchWish(country, 250000), 6000)
								if money >= cost + reserve then
									local ok = DSHUtil.invoke(DSHRemotes.PortRemotes.UpgradeShips, city, { ship })
									if ok then
										DSHUtil.markAction()
										money -= cost
										upgradedShip = true
										break
									end
								end
							end
						end
					end
				end
			end
			local freeDocked, emptyDocked = 0, 0
			for _, ship in ipairs(docked:GetChildren()) do
				if ship:IsA("ObjectValue") then
					local capacity = DSHUtil.getAttr(ship, "divisionCapacity", 0) or 0
					if capacity > 0 then
						local loaded = DSHUtil.jdec(DSHUtil.getAttr(ship, "loadedDivisions"), {})
						if type(loaded) ~= "table" then loaded = {} end
						if #loaded == 0 then emptyDocked += 1 end
						if #loaded < capacity then freeDocked += (capacity - #loaded) end
					end
				end
			end
			if atWar then
				local ships = {}
				local transports = 0
				local warships = 0
				for _, ship in ipairs(docked:GetChildren()) do
					if ship:IsA("ObjectValue") then
						local role = shipRole(DSHUtil.getAttr(ship, "shipType"))
						local capacity = DSHUtil.getAttr(ship, "divisionCapacity", 0) or 0
						local loaded = DSHUtil.jdec(DSHUtil.getAttr(ship, "loadedDivisions"), {})
						if type(loaded) ~= "table" then loaded = {} end
						if capacity > 0 and #loaded > 0 and transports < 5 then ships[#ships + 1] = ship; transports += 1
						elseif role ~= "Transport" and #ships < 6 then ships[#ships + 1] = ship; warships += 1 end
					end
				end
				if #ships >= 1 and (transports >= 1 or warships >= 2) then
					local waitForLoad = false
					local incoming = DSHState.lastCall.embarkPorts and DSHState.lastCall.embarkPorts[tostring(cityTileName or "")] == true
					if freeDocked > 0 and transports >= 1 and (cityTroops > 0 or emptyDocked > 0 or incoming) then
						DSHState.lastCall.exitWaitAt = DSHState.lastCall.exitWaitAt or {}
						local nowT = os.clock()
						local started = DSHState.lastCall.exitWaitAt[city.Name]
						if not started then
							DSHState.lastCall.exitWaitAt[city.Name] = nowT
							waitForLoad = true
						elseif (nowT - started) < 60 then
							waitForLoad = true
						end
					end
					if not waitForLoad and DSHUtil.canCall("exitFleet_" .. city.Name, 10) then
						local ok = DSHUtil.invoke(DSHRemotes.PortRemotes.TryExitPortWithFleet, city, ships)
						if ok then
							DSHUtil.markAction()
							if DSHState.lastCall.exitWaitAt then DSHState.lastCall.exitWaitAt[city.Name] = nil end
						end
					end
				end
			end
		end
		end
	end
end

-- ============================================================================
-- Fleets
-- ============================================================================
 DSHState.lastFleetOrder = setmetatable({}, { __mode = "k" })
local function getOwnFleets(country)
	local result = {}
	local cache = DSHMap.getMapCache()
	for _, tile in ipairs(cache.tiles) do
		if DSHMap.isSea(tile) then
			for _, model in ipairs(tile:GetChildren()) do
				if model:IsA("Model") and DSHUtil.getAttr(model, "country") == country.Name then
					result[#result + 1] = { tile = tile, fleet = model }
				end
			end
		end
	end
	return result
end

local function fleetHasLoadedTransport(fleet)
	local ships = fleet and fleet:FindFirstChild("Ships")
	if not ships then return false end
	for _, ship in ipairs(ships:GetChildren()) do
		if ship:IsA("ObjectValue") then
			local capacity = DSHUtil.getAttr(ship, "divisionCapacity", 0) or 0
			local loaded = DSHUtil.jdec(DSHUtil.getAttr(ship, "loadedDivisions"), {})
			if capacity > 0 and type(loaded) == "table" and #loaded > 0 then return true end
		end
	end
	return false
end

local function fleetPower(fleet)
	local ships = fleet and fleet:FindFirstChild("Ships")
	if not ships then return 0, 0, 0 end
	local power, warships, loaded, transports = 0, 0, 0, 0
	for _, ship in ipairs(ships:GetChildren()) do
		if ship:IsA("ObjectValue") then
			local atk = tonumber(DSHUtil.getAttr(ship, "attack", 0)) or 0
			local hp = tonumber(DSHUtil.getAttr(ship, "health", 0)) or 0
			local maxHp = tonumber(DSHUtil.getAttr(ship, "maxHealth", hp)) or hp
			local role = shipRole(DSHUtil.getAttr(ship, "shipType"))
			if role ~= "Transport" then warships += 1 end
			local cap = DSHUtil.getAttr(ship, "divisionCapacity", 0) or 0
			if cap > 0 then
				transports += 1
				local ld = DSHUtil.jdec(DSHUtil.getAttr(ship, "loadedDivisions"), {})
				if type(ld) == "table" and #ld > 0 then loaded += 1 end
			end
			power += atk * 6 + math.max(hp, maxHp * 0.5)
		end
	end
	return power, warships, loaded, transports
end

local function managerFleets(country)
	if Config.NavyShare < 10 then return end
	local enemies = enemyNames(country)
	if #enemies == 0 then return end
	local enemySet = {}
	for _, name in ipairs(enemies) do enemySet[name] = true end
	local allowed = getAllowedColors(country)
	local cache = DSHMap.getMapCache()
	local fleets = getOwnFleets(country)
	if #fleets == 0 then return end
	local portTiles = {}
	local cities = DSHUtil.getChild(country, "Cities")
	if cities then
		for _, city in ipairs(cities:GetChildren()) do
			if DSHUtil.getAttr(city, "isPort") == true then
				local tn = DSHUtil.getAttr(city, "tileName")
				local pt = tn and cache.map and cache.map:FindFirstChild(tostring(tn))
				if pt then portTiles[#portTiles + 1] = pt end
			end
		end
	end
	local function tileInCombat(tile)
		for _, ch in ipairs(tile:GetChildren()) do
			if ch:IsA("Model") then
				local st = DSHUtil.getAttr(ch, "state")
				if st == "Attacking" or st == "Defending" then return true end
				if (tonumber(DSHUtil.getAttr(ch, "attackerCount", 0)) or 0) > 0 then return true end
			end
		end
		return false
	end
	local landingTargets = {}
	local seaTargets = {}
	local enemyFleets = {}
	for _, tile in ipairs(cache.tiles) do
		if DSHMap.isSea(tile) then
			for _, model in ipairs(tile:GetChildren()) do
				if model:IsA("Model") then
					local fc = DSHUtil.getAttr(model, "country")
					if type(fc) == "string" and enemySet[fc] then
						local power = fleetPower(model)
						enemyFleets[#enemyFleets + 1] = { tile = tile, model = model, power = power }
					end
				end
			end
		else
			local owner = DSHMap.tileCountryName(tile)
			if owner and enemySet[owner] then
				local coastal = false
				for _, n in ipairs(cache.adj[tile] or {}) do
					if DSHMap.isSea(n) then coastal = true; seaTargets[n] = true end
				end
				if coastal and not tileInCombat(tile) then landingTargets[#landingTargets + 1] = tile end
			end
		end
	end
	local seaTargetList = {}
	for seaTile in pairs(seaTargets) do seaTargetList[#seaTargetList + 1] = seaTile end
	if #landingTargets == 0 and #enemyFleets == 0 and #portTiles == 0 then return end
	local cityPriority = {}
	for name in pairs(enemySet) do
		local obj = DSHMap.countryByName[name]
		local cities = obj and DSHUtil.getChild(obj, "Cities")
		if cities then
			for _, city in ipairs(cities:GetChildren()) do
				local tn = DSHUtil.getAttr(city, "tileName")
				local ct = tn and cache.map and cache.map:FindFirstChild(tostring(tn))
				if ct then
					local prio = 80
					if DSHUtil.getAttr(city, "isCapital") == true then prio = 180 end
					if (cityPriority[ct] or 0) < prio then cityPriority[ct] = prio end
				end
			end
		end
	end
	local landingBase = {}
	for _, tile in ipairs(landingTargets) do
		local score = 0
		if DSHUtil.getAttr(tile, "terrain") == "urban" then score += 120 end
		local model = findEnemyModelOnTile(tile, enemySet)
		if model then score -= combatScore(model) * 0.02 + 40 else score += 60 end
		score += cityPriority[tile] or 0
		local nearestCity = math.huge
		for ct in pairs(cityPriority) do
			local d = (tile.Position - ct.Position).Magnitude
			if d < nearestCity then nearestCity = d end
		end
		if nearestCity < math.huge then score -= nearestCity * 0.15 end
		landingBase[tile] = score
	end
	local function landingScore(tile)
		return landingBase[tile] or 0
	end
	local usedLandings = {}
	local clock = os.clock()
	for _, entry in ipairs(fleets) do
		local fleet = entry.fleet
		local currentTile = entry.tile
		local last = DSHState.lastFleetOrder[fleet]
		local fleetState = DSHUtil.getAttr(fleet, "state")
		local currentTargetAttr = DSHUtil.getAttr(fleet, "targetTile")
		local cooldown = (fleetState == "Moving") and 40 or 8
		if last and last.combat then cooldown = 3 end
		if not last or (clock - last.t) > cooldown then
			local power, warships, loaded, transports = fleetPower(fleet)
			local fleetInCombat = false
			for _, other in ipairs(currentTile:GetChildren()) do
				if other:IsA("Model") and other ~= fleet then
					local oc = DSHUtil.getAttr(other, "country")
					if type(oc) == "string" and oc ~= country.Name then fleetInCombat = true; break end
				end
			end
			if fleetInCombat then
				DSHState.lastFleetOrder[fleet] = { t = clock, target = currentTile, combat = true }
			end
			local targetTile = nil
			local path = nil
			if not fleetInCombat then
			if loaded > 0 then
				-- Loaded transports: spread landings across several beaches, preferring
				-- enemy cities/capitals and shores far from the ones already chosen.
				local candidates = {}
				for _, tile in ipairs(landingTargets) do
					if not usedLandings[tile] then candidates[#candidates + 1] = tile end
				end
				if #candidates == 0 then
					for _, tile in ipairs(landingTargets) do candidates[#candidates + 1] = tile end
				end
				local function spreadScore(tile)
					local score = landingScore(tile)
					local nearestUsed = math.huge
					for usedTile in pairs(usedLandings) do
						local d = (tile.Position - usedTile.Position).Magnitude
						if d < nearestUsed then nearestUsed = d end
					end
					if nearestUsed < math.huge then score += math.min(nearestUsed, 600) * 0.08 end
					return score
				end
				table.sort(candidates, function(a, b)
					local sa, sb = spreadScore(a), spreadScore(b)
					if sa ~= sb then return sa > sb end
					return (a.Position - currentTile.Position).Magnitude < (b.Position - currentTile.Position).Magnitude
				end)
				local tries = 0
				for _, tile in ipairs(candidates) do
					tries += 1
					if tries > 30 then break end
					local p = findNavalPath(currentTile, tile, allowed)
					if p and #p >= 2 and #p < 250 then path = p; targetTile = tile; break end
				end
				if targetTile then usedLandings[targetTile] = true end
				if not path then
					local best, bestDist = nil, math.huge
					for _, seaTile in ipairs(seaTargetList) do
						local dist = (seaTile.Position - currentTile.Position).Magnitude
						if dist < bestDist then best, bestDist = seaTile, dist end
					end
					if best and best ~= currentTile then
						local p = findNavalPath(currentTile, best, allowed)
						if p and #p >= 2 and #p < 250 then path = p; targetTile = best end
					end
				end
			elseif loaded == 0 and warships == 0 and transports > 0 and #portTiles > 0 then
				-- Empty transports return to the nearest own port to pick up fresh divisions.
				local nearby = {}
				for _, pt in ipairs(portTiles) do
					nearby[#nearby + 1] = { tile = pt, d = (pt.Position - currentTile.Position).Magnitude }
				end
				table.sort(nearby, function(a, b) return a.d < b.d end)
				local tries = 0
				for _, e in ipairs(nearby) do
					tries += 1
					if tries > 8 then break end
					if tileInCombat(e.tile) then continue end
					local p = findNavalPath(currentTile, e.tile, allowed)
					if p and #p >= 2 and #p < 250 then path = p; targetTile = e.tile; break end
				end
			elseif warships > 0 and #enemyFleets > 0 and Config.AutoHuntFleets ~= false then
				-- Warships hunt enemy fleets: sail to the nearest enemy fleet we
				-- can beat; the game starts the naval battle when fleets share a tile.
				local candidates = {}
				for _, ef in ipairs(enemyFleets) do
					if ef.tile ~= currentTile and power >= ef.power * 1.15 then candidates[#candidates + 1] = ef end
				end
				table.sort(candidates, function(a, b)
					return (a.tile.Position - currentTile.Position).Magnitude < (b.tile.Position - currentTile.Position).Magnitude
				end)
				local tries = 0
				for _, ef in ipairs(candidates) do
					tries += 1
					if tries > 6 then break end
					local p = findNavalPath(currentTile, ef.tile, allowed)
					if p and #p >= 2 and #p < 250 then path = p; targetTile = ef.tile; break end
				end
			end
			end
			if not fleetInCombat and path and targetTile then
				local alreadyMovingThere = fleetState == "Moving" and currentTargetAttr ~= nil and (currentTargetAttr == path[2].Name or currentTargetAttr == targetTile.Name)
				if not alreadyMovingThere then DSHUtil.fire(DSHRemotes.FleetRemotes.MoveFleet, path, fleet); DSHUtil.markAction() end
				DSHState.lastFleetOrder[fleet] = { t = clock, target = targetTile }
			end
		end
	end
end

-- ============================================================================
-- Airforce
-- ============================================================================
 DSHState.lastAirDeploy = -1000
 DSHState.lastAirfieldTry = {}
 DSHState.airTargetCache = { t = -1000, country = nil, key = nil, tiles = {} }
local function managerAirforce(country)
	if Config.AirShare <= 0 then return end
	local cities = DSHUtil.getChild(country, "Cities")
	local techs = DSHUtil.getChild(country, "Techs")
	if not cities or not techs then return end
	local airforce = DSHUtil.getChild(country, "Airforce")
	local money = DSHUtil.getAttr(country, "money", 0) or 0
	local wish = getResearchWish(country, 250000)
	local baseCost = (airforce and DSHUtil.getAttr(airforce, "airfieldBaseUpgradeCost", 15000)) or 15000
	local perLevel = (airforce and DSHUtil.getAttr(airforce, "airfieldUpgradeCostPerLvl", 1000)) or 1000
	local maxLvl = (airforce and DSHUtil.getAttr(airforce, "airfieldUpgradeLimit", DSHUtil.getAttr(airforce, "airfieldMaxLvl", 4))) or 4
	local buildCost = (airforce and DSHUtil.getAttr(airforce, "airfieldCost", 50000)) or 50000
	local ranges = {
		["Fighter I"] = (airforce and DSHUtil.getAttr(airforce, "FighterIRange", 100)) or 100,
		["Fighter II"] = (airforce and DSHUtil.getAttr(airforce, "FighterIIRange", 150)) or 150,
		["CAS I"] = (airforce and DSHUtil.getAttr(airforce, "CASIRange", 100)) or 100,
		["CAS II"] = (airforce and DSHUtil.getAttr(airforce, "CASIIRange", 150)) or 150,
		["Bomber I"] = (airforce and DSHUtil.getAttr(airforce, "BomberIRange", 125)) or 125,
		["Bomber II"] = (airforce and DSHUtil.getAttr(airforce, "BomberIIRange", 175)) or 175,
	}
	local maxRangeCoef = math.max(1, (airforce and DSHUtil.getAttr(airforce, "maxAirfieldRangeCoef", 1)) or 1)
	local cache = DSHMap.getMapCache()
	local map = cache.map
	local airMap = Workspace:FindFirstChild("AirMap")
	local enemies = enemyNames(country)
	local atWar = #enemies > 0
	local prepObj, prepName = nil, nil
	if not atWar then prepObj, prepName = getPrepareTarget(country) end
	local airfields = {}
	local bestCity = nil
	for _, city in ipairs(cities:GetChildren()) do
		local airfield = city:FindFirstChild("Airfield")
		local tileName = DSHUtil.getAttr(city, "tileName")
		local tile = map and tileName and map:FindFirstChild(tostring(tileName)) or nil
		if airfield then
			airfields[#airfields + 1] = { city = city, airfield = airfield, tile = tile }
		elseif bestCity == nil or DSHUtil.getAttr(city, "isCapital") == true then
			bestCity = { city = city, tile = tile }
		end
	end
	local targetSet = {}
	if atWar then
		for _, name in ipairs(enemies) do targetSet[name] = true end
	elseif prepName then
		targetSet[prepName] = true
	end
	local targetKey
	if atWar then
		local names = {}
		for _, name in ipairs(enemies) do names[#names + 1] = name end
		targetKey = "war:" .. table.concat(names, ",")
	else
		targetKey = "prep:" .. tostring(prepName)
	end
	if DSHState.airTargetCache.country ~= country or DSHState.airTargetCache.key ~= targetKey or os.clock() - DSHState.airTargetCache.t > 5 then
		local tiles = {}
		if next(targetSet) ~= nil then
			for _, tile in ipairs(cache.tiles) do
				if not DSHMap.isSea(tile) then
					local owner = DSHMap.tileCountryName(tile)
					if owner and targetSet[owner] then tiles[#tiles + 1] = tile end
				end
			end
		end
		DSHState.airTargetCache.t = os.clock(); DSHState.airTargetCache.country = country; DSHState.airTargetCache.key = targetKey; DSHState.airTargetCache.tiles = tiles
	end
	local targetTiles = DSHState.airTargetCache.tiles
	local function nearestTargetDist(tile)
		if not tile then return math.huge end
		local best = math.huge
		for _, tt in ipairs(targetTiles) do
			local d = (tile.Position - tt.Position).Magnitude
			if d < best then best = d end
		end
		return best
	end
	local function tryBuildAirfield(city)
		local ok = DSHUtil.invoke(DSHRemotes.PlanesRemotes.TryBuildAiport, city)
		if not ok then ok = DSHUtil.invoke(DSHRemotes.PlanesRemotes.TryUpgradeAirfield, city) end
		if not ok then
			for _, rem in ipairs(DSHRemotes.PlanesRemotes:GetChildren()) do
				local lname = string.lower(rem.Name)
				if rem:IsA("RemoteFunction") and (string.find(lname, "airport", 1, true) or string.find(lname, "airfield", 1, true))
					and (string.find(lname, "build", 1, true) or string.find(lname, "construct", 1, true)
					or string.find(lname, "purchase", 1, true) or string.find(lname, "create", 1, true)) then
					ok = DSHUtil.invoke(rem, city)
					if ok then break end
				end
			end
		end
		return ok
	end
	if #airfields == 0 then
		-- No airfield yet: construct the first one in our capital.
		if bestCity and money >= buildCost + 15000 + wish and DSHUtil.canCall("airfieldBuild", 20) then
			if tryBuildAirfield(bestCity.city) then DSHUtil.markAction() end
		end
		return
	end
	local maxReach = 0
	for _, r in pairs(ranges) do if r > maxReach then maxReach = r end end
	maxReach = maxReach * maxRangeCoef
	-- Preparation: build a forward airfield near the front when none is in range.
	if #targetTiles > 0 then
		local hasForward = false
		for _, entry in ipairs(airfields) do
			if entry.tile and nearestTargetDist(entry.tile) <= maxReach then hasForward = true; break end
		end
		if not hasForward and money >= buildCost + 12000 + wish and DSHUtil.canCall("airfieldBuildForward", 20) then
			local bestCityNear, bestDist = nil, math.huge
			for _, city in ipairs(cities:GetChildren()) do
				if not city:FindFirstChild("Airfield") then
					local tileName = DSHUtil.getAttr(city, "tileName")
					local tile = map and tileName and map:FindFirstChild(tostring(tileName)) or nil
					local d = nearestTargetDist(tile)
					if d < bestDist then bestDist = d; bestCityNear = city end
				end
			end
			if bestCityNear and tryBuildAirfield(bestCityNear) then DSHUtil.markAction() end
		end
	end
	for _, entry in ipairs(airfields) do
		entry.dist = #targetTiles > 0 and nearestTargetDist(entry.tile) or 0
	end
	-- Priority goes to the forward airfields (closest to the front), rear ones
	-- stop receiving new planes.
	local byDist = {}
	for _, entry in ipairs(airfields) do byDist[#byDist + 1] = entry end
	table.sort(byDist, function(a, b)
		if a.dist ~= b.dist then return a.dist < b.dist end
		return (DSHUtil.getAttr(a.airfield, "planeCount", 0) or 0) > (DSHUtil.getAttr(b.airfield, "planeCount", 0) or 0)
	end)
	local prioritySet = {}
	if #targetTiles > 0 then
		for idx, entry in ipairs(byDist) do
			if idx <= 4 and entry.dist <= maxReach * 1.5 then prioritySet[entry.city] = true end
		end
		for _, entry in ipairs(airfields) do
			local wantPrio = prioritySet[entry.city] == true
			local hasPrio = (DSHUtil.getAttr(entry.airfield, "priority", 0) or 0) > 0
			if wantPrio ~= hasPrio and DSHUtil.canCall("airfieldPriority_" .. entry.city.Name, 20) then
				DSHUtil.fire(DSHRemotes.PlanesRemotes.SetAirfieldPriority, entry.city, wantPrio)
			end
		end
	else
		for _, entry in ipairs(airfields) do
			if (DSHUtil.getAttr(entry.airfield, "priority", 0) or 0) <= 0 and DSHUtil.canCall("airfieldPriority_" .. entry.city.Name, 20) then
				DSHUtil.fire(DSHRemotes.PlanesRemotes.SetAirfieldPriority, entry.city, true)
			end
		end
	end
	-- Upgrade the forward airfield first (range and capacity).
	local upgradeEntry = byDist[1] or airfields[1]
	local level = DSHUtil.getAttr(upgradeEntry.airfield, "level", 1) or 1
	if level < maxLvl then
		local cost = baseCost + level * perLevel
		if money >= cost + 10000 + wish and DSHUtil.canCall("airfieldUpgrade", 8) then
			DSHUtil.invoke(DSHRemotes.PlanesRemotes.TryUpgradeAirfield, upgradeEntry.city); DSHUtil.markAction()
		end
	end
	local items = DSHUtil.getChild(country, "ProductionItems")
	if items then
		local hStock = DSHUtil.getAttr(items:FindFirstChild("Hydrogen Bomb"), "stock", 0) or 0
		local nStock = DSHUtil.getAttr(items:FindFirstChild("Nuke"), "stock", 0) or 0
		local wanted = nil
		if hStock >= 1 then wanted = "Hydrogen Bomb" elseif nStock >= 1 then wanted = "Nuke" end
		if wanted and DSHUtil.getAttr(country, "warhead") ~= wanted and DSHUtil.canCall("setWarhead", 20) then
			DSHUtil.fire(DSHRemotes.PlanesRemotes.SetWarhead, wanted)
		end
	end
	if not atWar then return end
	if os.clock() - DSHState.lastAirDeploy < 10 then return end
	local enemySet = {}
	for _, name in ipairs(enemies) do enemySet[name] = true end
	local enemyCityPrio = {}
	for name in pairs(enemySet) do
		local obj = DSHMap.countryByName[name]
		local cl = obj and DSHUtil.getChild(obj, "Cities")
		if cl then
			for _, city in ipairs(cl:GetChildren()) do
				local tn = DSHUtil.getAttr(city, "tileName")
				local ct = tn and cache.map and cache.map:FindFirstChild(tostring(tn))
				if ct then
					local prio = 60
					if DSHUtil.getAttr(city, "isCapital") == true then prio = 160 end
					if (enemyCityPrio[ct] or 0) < prio then enemyCityPrio[ct] = prio end
				end
			end
		end
	end
	local myColor = DSHUtil.getAttr(country, "color")
	local myHex = typeof(myColor) == "Color3" and myColor:ToHex() or nil
	-- Score enemy air regions: prefer regions with enemy units, cities/capitals
	-- and enemy transports heading for our coast.
	local regionScore = {}
	local regionTarget = {}
	local regionEnemyTile = {}
	for _, tile in ipairs(cache.tiles) do
		local regionName = DSHUtil.getAttr(tile, "airRegion")
		if regionName then
			local score = 0
			local target = nil
			if not DSHMap.isSea(tile) then
				local owner = DSHMap.tileCountryName(tile)
				if owner and enemySet[owner] then
					score += 12
					local model = findEnemyModelOnTile(tile, enemySet)
					if model then score += 60 + math.min(combatScore(model), 120) * 0.5 end
					if DSHUtil.getAttr(tile, "terrain") == "urban" then score += 80 end
					score += enemyCityPrio[tile] or 0
					if regionEnemyTile[regionName] == nil then regionEnemyTile[regionName] = tile end
					if (enemyCityPrio[tile] or 0) > 0 or score >= 80 then target = tile end
				elseif myHex and DSHMap.tileColorHex(tile) == myHex then
					local model = findEnemyModelOnTile(tile, enemySet)
					if model then score += 55 end
				end
			else
				for _, model in ipairs(tile:GetChildren()) do
					if model:IsA("Model") then
						local fc = DSHUtil.getAttr(model, "country")
						if type(fc) == "string" and enemySet[fc] then
							local _, _, loaded = fleetPower(model)
							if loaded > 0 and myHex then
								for _, n in ipairs(cache.adj[tile] or {}) do
									if not DSHMap.isSea(n) and DSHMap.tileColorHex(n) == myHex then
										score += 110
										target = tile
										break
									end
								end
							end
						end
					end
				end
			end
			if score > 0 then
				regionScore[regionName] = (regionScore[regionName] or 0) + score
				if target and (regionTarget[regionName] == nil or score > regionTarget[regionName].score) then
					regionTarget[regionName] = { tile = target, score = score }
				end
			end
		end
	end
	table.sort(airfields, function(a, b)
		local pa = DSHUtil.getAttr(a.airfield, "planeCount", 0) or 0
		local pb = DSHUtil.getAttr(b.airfield, "planeCount", 0) or 0
		if pa ~= pb then return pa > pb end
		if a.dist ~= b.dist then return a.dist < b.dist end
		return (DSHUtil.getAttr(a.airfield, "level", 1) or 1) > (DSHUtil.getAttr(b.airfield, "level", 1) or 1)
	end)
	local clock = os.clock()
	local deployed, tried = 0, 0
	for _, entry in ipairs(airfields) do
		if deployed >= 2 or tried >= 6 then break end
		local airfield = entry.airfield
		local planeCount = DSHUtil.getAttr(airfield, "planeCount", 0) or 0
		if planeCount > 0 and entry.tile then
			local lastTry = DSHState.lastAirfieldTry[entry.city]
			if not lastTry or clock - lastTry > 12 then
				local data = DSHUtil.jdec(DSHUtil.getAttr(airfield, "planeData"), {})
				if type(data) ~= "table" then data = {} end
				local have = {}
				local any = false
				for _, planeName in ipairs(PLANE_NAMES) do
					local n = tonumber(data[planeName]) or 0
					have[planeName] = n
					if n > 0 then any = true end
				end
				if any then
					local lvl = DSHUtil.getAttr(airfield, "level", 1) or 1
					local levelCoef = 1
					if maxRangeCoef > 1 and maxLvl > 1 then
						levelCoef = 1 + math.clamp((lvl - 1) / (maxLvl - 1), 0, 1) * (maxRangeCoef - 1)
					end
					local bestRegion, bestRegionScore, bestRegionDist = nil, -math.huge, 0
					for regionName, score in pairs(regionScore) do
						local airTile = airMap and airMap:FindFirstChild(regionName)
						if airTile then
							local d = (entry.tile.Position - airTile.Position).Magnitude
							local reach = 0
							for _, planeName in ipairs(PLANE_NAMES) do
								if (have[planeName] or 0) > 0 then
									local r = (ranges[planeName] or 100) * levelCoef
									if r > reach then reach = r end
								end
							end
							if d <= reach + 1 then
								local s = score - d * 0.15
								if s > bestRegionScore then bestRegionScore = s; bestRegion = regionName; bestRegionDist = d end
							end
						end
					end
					if bestRegion then
						local airTile = airMap:FindFirstChild(bestRegion)
						local targetTile = regionTarget[bestRegion] and regionTarget[bestRegion].tile or regionEnemyTile[bestRegion]
						local planeData = {}
						local sendAny = false
						for _, planeName in ipairs(PLANE_NAMES) do
							local n = have[planeName] or 0
							local r = (ranges[planeName] or 100) * levelCoef
							if n > 0 and bestRegionDist <= r + 1 then
								local send = math.max(1, math.floor(n * 0.7 + 0.5))
								planeData[planeName] = send; sendAny = true
							else planeData[planeName] = 0 end
						end
						if sendAny and targetTile then
							local items2 = DSHUtil.getChild(country, "ProductionItems")
							local nStock2 = DSHUtil.getAttr(items2 and items2:FindFirstChild("Nuke"), "stock", 0) or 0
							local bomberII = planeData["Bomber II"] or 0
							local useNuke = nStock2 >= 1 and bomberII > 0
							if useNuke then
								local nukeRange = (ranges["Bomber II"] or 175) * levelCoef
								local tdist = (entry.tile.Position - targetTile.Position).Magnitude
								if DSHMap.isSea(targetTile) or tdist > nukeRange + 1 then
									targetTile = regionEnemyTile[bestRegion]
									useNuke = targetTile ~= nil and not DSHMap.isSea(targetTile) and (entry.tile.Position - targetTile.Position).Magnitude <= nukeRange + 1
								end
							end
							local ok, result
							if useNuke and targetTile then
								planeData["Bomber II"] = math.min(bomberII, 1)
								ok, result = DSHUtil.invoke(DSHRemotes.PlanesRemotes.TryDeployPlanes, entry.city, targetTile, planeData, "nuke")
							elseif airTile then
								ok, result = DSHUtil.invoke(DSHRemotes.PlanesRemotes.TryDeployPlanes, entry.city, airTile, planeData)
							end
							tried += 1
							DSHState.lastAirfieldTry[entry.city] = clock
							if ok then
								DSHState.lastAirDeploy = clock
								deployed += 1
								DSHUtil.markAction()
							end
						end
					end
				end
			end
		end
	end
	if deployed == 0 then DSHState.lastAirDeploy = clock end
end

-- ============================================================================
-- Tile projects
-- ============================================================================
local function isOwnTile(tile, myColorHex)
	return not DSHMap.isSea(tile) and DSHMap.tileColorHex(tile) == myColorHex
end

local function isBorderTile(tile, enemySet, cache)
	for _, n in ipairs(cache.adj[tile] or {}) do
		if not DSHMap.isSea(n) then
			local owner = DSHMap.tileCountryName(n)
			if owner and enemySet[owner] then return true end
		end
	end
	return false
end

local function managerTileProjects(country)
	local techs = DSHUtil.getChild(country, "Techs")
	if not techs then return end
	local myColor = DSHUtil.getAttr(country, "color")
	if typeof(myColor) ~= "Color3" then return end
	local myColorHex = myColor:ToHex()
	local money = DSHUtil.getAttr(country, "money", 0) or 0
	local wish = getResearchWish(country, 250000)
	local enemies = enemyNames(country)
	local enemySet = {}
	for _, name in ipairs(enemies) do enemySet[name] = true end
	local stagingSet = getStagingTargets(country)
	for name in pairs(stagingSet) do enemySet[name] = true end
	local cache = DSHMap.getMapCache()
	local borderTiles = {}
	local interiorTiles = {}
	local coastalTiles = {}
	for _, tile in ipairs(cache.tiles) do
		if isOwnTile(tile, myColorHex) then
			local isBorder = next(enemySet) ~= nil and isBorderTile(tile, enemySet, cache)
			if isBorder then borderTiles[#borderTiles + 1] = tile end
			local coastal = false
			for _, n in ipairs(cache.adj[tile] or {}) do if DSHMap.isSea(n) then coastal = true; break end end
			if coastal then coastalTiles[#coastalTiles + 1] = tile end
			if not isBorder and not coastal and not DSHMap.tileHasModel(tile) then interiorTiles[#interiorTiles + 1] = tile end
		end
	end
	if isTechDone(country, "Industry II") and money >= 100000 + 25000 + wish and DSHUtil.canCall("experimentalFacility", 20) then
		local hasFacility = (DSHUtil.getAttr(country, "experimentalFacilities", 0) or 0) > 0
		if not hasFacility then
			for _, tile in ipairs(cache.tiles) do
				if isOwnTile(tile, myColorHex) then
					if DSHUtil.getAttr(tile, "hasExperimentalFacility") == true or DSHUtil.getAttr(tile, "experimentalFacilityBuildStart") then hasFacility = true; break end
				end
			end
		end
		if not hasFacility then
			for _, tile in ipairs(interiorTiles) do
				local hasOther = DSHUtil.getAttr(tile, "fortLevel", 0) > 0 or DSHUtil.getAttr(tile, "hasMissileSilo") == true or DSHUtil.getAttr(tile, "hasCoastalBattery") == true
				if not hasOther and not DSHUtil.getAttr(tile, "experimentalFacilityBuildStart") then
					DSHUtil.fire(DSHRemotes.TileProjectRemotes.PurchaseExperimentalFacility, tile); DSHUtil.markAction(); money -= 100000; break
				end
			end
		end
	end
	if next(enemySet) ~= nil and DSHUtil.canCall("fortBuy", 2) then
		local fortPrice = DSHUtil.getAttr(techs, "tileFortPrice", 5000) or 5000
		for _, tile in ipairs(borderTiles) do
			local level = DSHUtil.getAttr(tile, "fortLevel", 0) or 0
			local building = DSHUtil.getAttr(tile, "fortBuildStart") or DSHUtil.getAttr(tile, "fortBuildQueue")
			if level < 3 and not building and money >= fortPrice * 2 + 8000 + wish then
				if DSHUtil.canCall("fortTile_" .. tile.Name, 15) then DSHUtil.fire(DSHRemotes.TileProjectRemotes.PurchaseFort, tile); DSHUtil.markAction(); break end
			end
		end
	end
	if isTechDone(country, "Coastal Defences") and money >= 30000 + 15000 + wish and DSHUtil.canCall("coastalBattery", 12) then
		for _, tile in ipairs(coastalTiles) do
			if DSHUtil.getAttr(tile, "hasCoastalBattery") ~= true and not DSHUtil.getAttr(tile, "coastalBatteryBuildStart") then
				DSHUtil.fire(DSHRemotes.TileProjectRemotes.PurchaseCoastalBattery, tile); DSHUtil.markAction(); break
			end
		end
	end
	if isTechDone(country, "Ballistic Missiles I") and money >= 60000 + 25000 + wish and DSHUtil.canCall("missileSilo", 12) then
		for _, tile in ipairs(interiorTiles) do
			if DSHUtil.getAttr(tile, "hasMissileSilo") ~= true and not DSHUtil.getAttr(tile, "missileSiloBuildStart") then
				DSHUtil.fire(DSHRemotes.TileProjectRemotes.PurchaseMissileSilo, tile); DSHUtil.markAction(); money -= 15000; break
			end
		end
	end
	if money >= 250000 + wish and DSHUtil.canCall("infrastructure", 25) then
		if isTechDone(country, "Railways") then
			for _, tile in ipairs(interiorTiles) do
				if DSHUtil.getAttr(tile, "hasRailway") ~= true and not DSHUtil.getAttr(tile, "railwayDoneAt") then
					DSHUtil.fire(DSHRemotes.TileProjectRemotes.PurchaseRailway, tile); DSHUtil.markAction(); break
				end
			end
		end
		if isTechDone(country, "Bridges") then
			for _, tile in ipairs(borderTiles) do
				if not DSHUtil.getAttr(tile, "bridgeBuildStart") then
					DSHUtil.fire(DSHRemotes.TileProjectRemotes.PurchaseBridge, tile); DSHUtil.markAction(); break
				end
			end
		end
	end
end

-- ============================================================================
-- Strikes & Missiles
-- ============================================================================
local function managerStrikes(country)
	if not DSHModules.StrikesCommon then return end
	if Config.Aggression < 40 and #enemyNames(country) == 0 then return end
	local enemies = enemyNames(country)
	if #enemies == 0 then return end
	local enemySet = {}
	for _, name in ipairs(enemies) do enemySet[name] = true end
	local money = DSHUtil.getAttr(country, "money", 0) or 0
	local cache = DSHMap.getMapCache()
	local droneStock = 0
	local items = DSHUtil.getChild(country, "ProductionItems")
	if items and items:FindFirstChild("Drones") then droneStock = DSHUtil.getAttr(items.Drones, "stock", 0) or 0 end
	for _, tile in ipairs(cache.tiles) do
		if not DSHMap.isSea(tile) then
			local owner = DSHMap.tileCountryName(tile)
			if owner and enemySet[owner] then
				local model = findEnemyModelOnTile(tile, enemySet)
				if model and DSHUtil.getAttr(model, "state") ~= nil then
					if droneStock >= 1 and DSHModules.StrikesCommon.GetDroneBlockReason then
						local ok, reason = pcall(DSHModules.StrikesCommon.GetDroneBlockReason, country, tile)
						if ok and reason == nil and DSHUtil.canCall("droneStrike", 12) then
							local res = DSHUtil.invoke(DSHRemotes.StrikeRemotes.UseStrike, tile, "drone")
							if res then droneStock -= 1; DSHUtil.markAction() end
						end
					end
					if DSHModules.StrikesCommon.HasGas and DSHModules.StrikesCommon.HasGas(country) and DSHModules.StrikesCommon.gas and money >= (DSHModules.StrikesCommon.gas.price or 0) + 30000 then
						if DSHModules.StrikesCommon.GetGasBlockReason then
							local ok, reason = pcall(DSHModules.StrikesCommon.GetGasBlockReason, country, tile)
							if ok and reason == nil and DSHUtil.canCall("gasStrike", 25) then
								local res = DSHUtil.invoke(DSHRemotes.StrikeRemotes.UseStrike, tile, "gas")
								if res then DSHUtil.markAction() end
							end
						end
					end
					if DSHUtil.canCall("strikeScan", 3) then break end
				end
			end
		end
	end
end

local function managerMissiles(country)
	if Config.Aggression < 50 then return end
	local enemies = enemyNames(country)
	if #enemies == 0 then return end
	local enemySet = {}
	for _, name in ipairs(enemies) do enemySet[name] = true end
	local myColor = DSHUtil.getAttr(country, "color")
	if typeof(myColor) ~= "Color3" then return end
	local myHex = myColor:ToHex()
	local cache = DSHMap.getMapCache()
	local silos = {}
	for _, tile in ipairs(cache.tiles) do
		if not DSHMap.isSea(tile) and DSHMap.tileColorHex(tile) == myHex and DSHUtil.getAttr(tile, "hasMissileSilo") == true then silos[#silos + 1] = tile end
	end
	if #silos == 0 then return end
	local items = DSHUtil.getChild(country, "ProductionItems")
	if not items then return end
	local target = nil
	for _, tile in ipairs(cache.tiles) do
		if not DSHMap.isSea(tile) then
			local owner = DSHMap.tileCountryName(tile)
			if owner and enemySet[owner] then
				if DSHUtil.getAttr(tile, "terrain") == "urban" then target = tile; break
				elseif not target and findEnemyModelOnTile(tile, enemySet) then target = tile end
			end
		end
	end
	if not target then return end
	local nukeItem = items:FindFirstChild("Nuke")
	if nukeItem and (DSHUtil.getAttr(nukeItem, "stock", 0) or 0) >= 1 and DSHUtil.canCall("nukeLaunch", 25) then
		local ok = DSHUtil.invoke(DSHRemotes.TileProjectRemotes.LaunchMissile, silos, target, "nuke")
		if ok then DSHUtil.markAction() end
		return
	end
	local siloLevel = DSHUtil.getAttr(silos[1], "missileSiloLevel", 1) or 1
	local missileName = nil
	if DSHModules.CountryProductionCommon and DSHModules.CountryProductionCommon.GetMissileItemName then
		missileName = DSHModules.CountryProductionCommon.GetMissileItemName(siloLevel)
	else
		missileName = ({ "Short-Range Missiles", "Intermediate-Range Missile", "Intercontinental Missile" })[math.clamp(math.floor(siloLevel), 1, 3)]
	end
	local missileItem = missileName and items:FindFirstChild(missileName)
	if missileItem and (DSHUtil.getAttr(missileItem, "stock", 0) or 0) >= 1 and DSHUtil.canCall("missileLaunch", 12) then
		local ok = DSHUtil.invoke(DSHRemotes.TileProjectRemotes.LaunchMissile, silos, target, "missile")
		if ok then DSHUtil.markAction() end
	end
end

-- ============================================================================
-- Event handlers
-- ============================================================================
local function capitalTileOf(countryObj)
	if not countryObj then return nil end
	local cities = DSHUtil.getChild(countryObj, "Cities")
	local map = Workspace:FindFirstChild("Map")
	if not cities or not map then return nil end
	for _, city in ipairs(cities:GetChildren()) do
		if DSHUtil.getAttr(city, "isCapital") == true then
			local tn = DSHUtil.getAttr(city, "tileName")
			if tn ~= nil then return map:FindFirstChild(tostring(tn)) end
		end
	end
	return nil
end

local function setupEventHandlers()
	pcall(function()
		DSHRemotes.DiplomacyRemotes.AllianceRequestResponse.OnClientEvent:Connect(function(instance)
			if not instance then return end
			local me = getMyCountry()
			local requester = instance
			pcall(function()
				if requester:IsA("ObjectValue") then requester = requester.Value or DSHMap.countryByName[requester.Name] end
			end)
			if me and requester and allianceRequestAllowed(me, requester) then
				local rname = requester.Name
				if rname and DSHState.lastCall.diplo.pendingAllianceRequests[rname] then DSHState.lastCall.diplo.pendingAllianceRequests[rname].accepted = true end
				DSHUtil.fire(DSHRemotes.DiplomacyRemotes.AllianceRequestResponse, requester, true)
				DSHUtil.markAction()
			end
		end)
	end)
	pcall(function()
		DSHRemotes.DiplomacyRemotes.ShouldPuppet.OnClientEvent:Connect(function(countryObj)
			if not countryObj then return end
			local me = getMyCountry()
			local accept = false
			if me and countryObj ~= me then
				local myColor = DSHUtil.getAttr(me, "color")
				local myHex = typeof(myColor) == "Color3" and myColor:ToHex() or nil
				local myCap = capitalTileOf(me)
				local capSafe = myCap ~= nil and myHex ~= nil and DSHMap.tileColorHex(myCap) == myHex
				local theirCap = capitalTileOf(countryObj)
				local theirColor = DSHUtil.getAttr(countryObj, "color")
				local theirHex = typeof(theirColor) == "Color3" and theirColor:ToHex() or nil
				-- Only puppet a country whose capital we actually hold. If our own
				-- capital fell, the same prompt asks us to submit to the victor —
				-- accepting that hands the whole country over.
				local holdTheirs = theirCap ~= nil and myHex ~= nil and theirHex ~= myHex and DSHMap.tileColorHex(theirCap) == myHex
				accept = capSafe and holdTheirs
			end
			DSHUtil.fire(DSHRemotes.DiplomacyRemotes.ShouldPuppet, countryObj, accept)
			if accept then DSHUtil.markAction() end
		end)
	end)
	pcall(function()
		DSHRemotes.DiplomacyRemotes.TreatyResponse.OnClientEvent:Connect(function(treaty)
			if not treaty then return end
			local accept = false
			local ok, data = pcall(function() return DSHUtil.jdec(treaty:GetAttribute("data"), {}) end)
			if ok and type(data) == "table" then
				local treatyType = data.treatyType
				if treatyType == "Aid" then accept = true
				elseif treatyType == "Demand" then accept = false
				elseif treatyType == "Peace" then
					local money = tonumber(data.money) or 0
					local manpower = tonumber(data.manpower) or 0
					local giveTiles = data.giveTiles or {}
					local takeTiles = data.takeTiles or {}
					local puppet = data.puppet == true
					accept = (not puppet) and #takeTiles == 0 and #giveTiles == 0 and money >= 0 and manpower >= 0
					if accept and Config.RespectManualDiplomacy ~= false then
						local me = getMyCountry()
						if me and hasActiveUserWar(me) then
							accept = false
						else
							local sender = nil
							for _, key in ipairs({ "from", "fromCountry", "sender", "senderName", "country", "fromName" }) do
								local v = data[key]
								if type(v) == "string" and v ~= "" then sender = v; break end
							end
							if not sender and treaty then
								for _, key in ipairs({ "from", "fromCountry", "sender", "senderName", "country", "fromName" }) do
									local v = DSHUtil.getAttr(treaty, key)
									if type(v) == "string" and v ~= "" then sender = v; break end
								end
								if not sender and DSHMap.countryByName[treaty.Name] then sender = treaty.Name end
							end
							if sender and isUserStartedWar(sender) then accept = false end
						end
					end
				end
			end
			DSHUtil.fire(DSHRemotes.DiplomacyRemotes.TreatyResponse, treaty, accept)
			DSHUtil.markAction()
		end)
	end)
	pcall(function()
		DSHRemotes.DiplomacyRemotes.AllianceCallToWar.OnClientEvent:Connect(function(ally, target)
			if target and target.Parent == Countries and DSHUtil.getAttr(target, "isDead") ~= true then
				local ok = DSHUtil.invoke(DSHRemotes.DiplomacyRemotes.TryDeclareWar, target)
				if ok then DSHState.lastCall.diplo.botDeclaredAt[target.Name] = os.clock(); DSHState.lastCall.diplo.userStartedWars[target.Name] = nil end
				DSHUtil.markAction()
			end
		end)
	end)
	pcall(function()
		task.spawn(function()
			task.wait(3)
			if Config.AutoDaily and DSHRemotes.DailyRewardRemotes and DSHRemotes.DailyRewardRemotes:FindFirstChild("Claim") then
				DSHUtil.invoke(DSHRemotes.DailyRewardRemotes.Claim)
			end
		end)
	end)
end

-- Lucide icons (https://lucide.dev) — ISC License, free for commercial use
 DSHGui.ICON_DATA = {
	["factory"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAAkElEQVR4AWP4TyIkUwP7/wn/v/wHgS9AFjthDRPAimFgAmENINNNwSxTsC0ENYAATAiZTVsNIv8XA1m96GxcGmL/v4EGASobh4bdOEicGv4DzYzFwsaqoRfIXgx0NTobpwZccMA0nPp/BitNPQ208gMieeOC8GQP4aJmIFwAnLEgGhBZFBeAZ11CLseAJGsAAL3W3ReeR/B1AAAAAElFTkSuQmCC",
	["handshake"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAABaElEQVR4AWP4TyIkU8MpIESVCPu/9f+X////v/y/7L81shoQkwUogR/s/r8TTLNANKhjUfLyf+Z/caCcyv/G/5/houoQDQ5A5gGoU4T+XwTyLv4XQ3Ke+P/Q/z7/zwPFHSAavIDMHWApQahyISze3QGU8YJoKAQyJ4EFtyMpVwCap4CkYRJQrhCioQHIbADSPED6538RsE1boK7eAmRDNEBVIemFahADagE57Mv//eCAhdkIdQeS66BO+gmEMG+LIfkJ6lOQsgMQ/wOhAFjLfyAJcwgs1IRgYQkSvAMJYSjkAULk0IFpsQCSdyAa/gKZyOEOg6f+nwM7BqIFBP5CNJzDEfYIcRGwv/6DUhOqO1E1wMRFgPaDNICdiu41dMdchofbduTkja4F4ZhiqOu3A0MQLQMha4G4+TJQ+TUgXY4cbvjcDAHnUYMZmzdhbs7+Px2IUWMFI08LwuMa6mZ0iE0QPa4JasALAdGu/HwG0nBoAAAAAElFTkSuQmCC",
	["flag"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAAtklEQVR4AWP4TyJEMCX+d/y/8P/f////r/+f/d+BkIbg/5+ASpHBtf9Z/2WAMuL/C/6/AsJgVA2vgEo2Ac1l+c/03+h/0/+naNr/A1WgaAABZKuZ/of9Xwu29fP/bf99EfK4NKDDUQ3009AGTEsgcP3/nP+uxGhABQ/+NwATCRMwsTgAEw3WpLHxvyM0LTUAlaOCT+iJD9MPrkCHXQeK/gM6tAOY+KHixHoaDoeThlNASJIGoiEAX+G7T/PxGZsAAAAASUVORK5CYII=",
	["circle-dollar-sign"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAABG0lEQVR4AWP4TyJEFxD+n/Z/y//H/0HgMZCVBhTBqYH9f/P/z2ClyOAzUJQdmwb5/xfBCnb+j/uv9p8RCNWArJ1gsYtAWTQN8v+fASWu/7fCcLUVUPQ/UBaqBeYYkOmH//PDlZ0CQhibHygDsgXsMIhQM9h0hHIGsEMQPH6wLc0wDcJgr0Icw/5/wv8vKJ6G2GQF9j4wxECcNLBXIWZNwAglmNNA3k+DaNgCZMZBhUGmm2I4CQTjgCJbIBpA0aRGUIMaOCrBGkCAEauTvgD5sEhjhBiCrgHT0xMwNSA7CTVYTcG2YDgJ2dO4NSB5GjlYT2EEK8xJSMGKHHGoGhCeRok4kpMGGYmP5OQN0UJSBoI4jKQsCoEkFQJEQQBCMwZS34d5NwAAAABJRU5ErkJggg==",
	["users"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAAqUlEQVR4AWP4TyLEJ6n5f93/X0C4DsgiQoPm/w//YeADQgtuDeuACtf+FwPCtUDWOsIafgGViYFZYkDWLxpoIMJJqKFC0NOYCggEKw4noEOCniRNwym4I+EOw+8khAa4zwgmBSiEG4M7WNEh1KG4Iw4TggBJGk4BIVQDxDHIAJfDwBqQvYsRKtg0wAIUa6hg04CIMiyhgk0D2Pe4QgWbBrDvcYUKNg0kQQAV3sWCnpNKSQAAAABJRU5ErkJggg==",
	["save"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAAnElEQVR4AWP4TyIkUwP7/wn/v/zHBn7/X/1fEFPDBKyKYeDifyF0DSDTTYE0CKA6QQKoHEULhIIpxNTAAFSKooWwBoQWsF9QNbzCcP8pJC2rMTUEY2iBaAD5BRRiGBrwQagaemvA9MN/oEgwbg2YyiFacGrA5jQ0ueGjAXfyhomZAskvCA34MxAMTEBowJ1FYeALUAU7QgMJkGQNADuBCKYY3mqGAAAAAElFTkSuQmCC",
	["folder-open"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAA1klEQVR4AWP4TyIkSwP7/wn/v/yHgQ//2wlpmABXDAMt+DWATDeFCzkAef/+2+HTAALIgm0YNn4BuoIdtwbG/x1An6CDCbg1YEJTsC0kaEBSg64h4f8jDMfAwMT/HOgavHAqhmlB03AZyKrC44+vqBrCgfTj/6w4NEgAZb+hargFpJNxejsKKLsNVcMpIGTCqWE2UFUJ8cHK8P8OUJUx8RrkgWo+khJxCUA162EaUFMrNsgK9O7//7kwDZj5ARv4AAxYqAbUHIcdnP1vBrGNcOigQdprAADzw+JrLongfgAAAABJRU5ErkJggg==",
	["flame"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAABM0lEQVR4AWP4TyKkkgb5/xf+nyJeg/j/B/9BQIdYDXvByv//7yNOgxlQ6ev/rkDy439hYjRUA5VOBNLbgfQ8YjTUABV2AWn1/9+ArGTCGhyAyh78ZwSyEsE+SSLs6VtAZdFgVjlYSzkhDSCTD0DZSWAtMdg0sP8/A40sbqCSP3DxVHB4iWNqyAebJQVkSQHpH0g2bgbyWzE1nAVruPm/AYj//1+CpMEJyL+IqeEvWBgCLqJEGTNYDEMDCLD/jwTaEPmfFSUQmLBruAoUNMMSZpDEchVTwwyg8CSsGiYBZWZgatADh40+hnJ9oOh/oCyWiJsOlHiKpkUfKPIfKIMl4hj+c/w/BLZlEtDVTEBoBmSBTD8ElMGqAaQFZAsqmI6sHFta0gN6EBRioJCZgXA7bg0EIAABma6GuI93gAAAAABJRU5ErkJggg==",
	["minus"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAAIElEQVR4AWP4TyIc1TDyNJz6jw+cooKG4RBKoxqoqAEAifRc6wQpzV8AAAAASUVORK5CYII=",
	["zap"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAA40lEQVR4AWP4TyLELaXy/8j//0CsQpwGtf9PgcpB4AgxGiDKD/2XBWshqAGmnPt/GJA+S0gDQjnD/5VAVh5+DcjK+f7/BLIl8WlAVs7wPxHI3oMvWFGVM/zfDeQl4daArpwBGqwQcPS/MqoGVQzlDP97UbRA4wMmCYpVVOXIUBwRH8jWi+NQzg00CsOGoyjW92IofwpLUzBhFTQt6MrVcEUcauhjKMemYQ889LEox9QgCVTy6z8/LuWYGvKAilbiVo6p4SxQWRhu5ZgaQEAWt3JMDaAYBwEcyjE14Mj6+IKVAAQA1lG5ae/QwXAAAAAASUVORK5CYII=",
	["sliders-horizontal"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAAYElEQVR4AWP4TyKkqoZTQEiSBhDAoeEUWBIBICajA7AomRpIdhKVPE1UsGI1FZ8GrO4mFKzYwg1vsBKhgWQnUeBpkoOVoI2ENGD4CVso4UqAeFIrQQ0kO4mKniY5WDEgALbpuyWqmHYLAAAAAElFTkSuQmCC",
	["swords"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAA40lEQVR4AWP4TyIkU8Op/yDw+//q/4IYSgSBor/B8qcQGhDg4n8hFOVCQBEEQNHA8F8CLImsBaL8IlAGpgaqAWQlSBCmAKKFA4knAXYyXMNquASyFqn/P1BEVyM0CCIpQ9XCgSQCDhB016JrQXUYSjzg0oJwGEbE4dYCchjWmMbtMJxJA5sWlf/nILGMquEUUBjdZEQ8n8PUcA6rY1TQEwwhx2D4A9n9yKYhJzocGtDdC9OOZgfCw+ghAvMTzHlQcYSH0cMcFmoIu8E2IzsHHnQYEBGCSIkPKXIwIMI2cgsBEiAA15Pl7RelU3UAAAAASUVORK5CYII=",
	["settings-2"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAAcklEQVR4AWP4TyKkpwbN/+v+/wLCdUAWERo0/3/4DwMf8GmBMdYBFa79LwaEa4GsdYQ1/AIqEwOzxOA2IYNTFGsg2Ukke5rkYCUaUlkDFmfiV44lIPBpwBrUCOlTWCMMEZm/KNZAspOo4GmSgxUrpL0GAIZarDOW770EAAAAAElFTkSuQmCC",
	["info"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAA+UlEQVR4AWP4TyJEFxD+n/Z/y//H/0HgMZCVBhTBqYH9f/P/z2ClyOAzUJQdmwb5/xfBCnb+j/uv9p8RCNWArJ1gsYtAWTQN8v+fASWu/7fCcLUVUPQ/UBaqBeYYkOmH//Nj9Sg/UAZkC9hhEKFmsOnYlUO0gGxphmkQBnsV1TGn/p9BcxjI+8AQA3HSwF5FNRNdAwPY+2kQDVuAzDiCURYHVLUFogEUTWoENaiBoxKsAQQYMZx0Ck2EEawOpwawJC4N2JyEqQHJSdg8jakBydPYghVTA1KwYo84VE+jRBzJSYOMxEdy8oZoISkDQRxGUhaFQJIKAaIgALpryWf0bn0tAAAAAElFTkSuQmCC",
	["crown"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAABSElEQVR4AWP4TyKkkgb1/0+BUJ14DRv/g8BGXBos//f+t0ESNAcq/gKE/4EshKjN/77/VhANr4BSv/4nwKX2AvmtQPgfyIKJJQBV/P//GqLhIdgB//+3gaXcgaw3//mB8A2Q5Q4Wa4OqeAjRMAfIPP//D5Bc9p/j/xkgXQpWVgpknQGKLAPSf4Aq/gNVgjWEApn7/rv+/wA24///5/85wRo4gSyIyAeg7D4gHQrRIAA2geO/LtRxMXCXR4P5D4AyHP9/A1kCsGA9DuT4Ammh/1H/jVGC0fh/5H9BIO0LVHEcEQ8NQO5kvDE8GaiiAaHBCsi9hVfDTaAKYCwgYhrkYQWcyhXAHkdJGquBQmk4NaQBZVejakgBCq3BqWENUDYFVYMcNC5xAzlUDQz/i/5/x6n4O1AWqg5fyGCFFGg4hdcHp6iggVZ+AAC42eHODD7BgwAAAABJRU5ErkJggg==",
	["shield"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAA/klEQVR4AWP4TyLELpzy/w0QphCnQfz/8v8wsPy/GD4NzP9t/0/9/xWo8PP/GCD8DGR9+T/lvw1QBkND8P9XcHM3/FcAiykAWTDwCqgCRQNI+b//F/5P+K+N4gSd/xOBov/AWlA0gAC+0IHLj2qgqYanQAEVnMpVgLJPUTWAEkESTg1J4ASDoiERKHQBp4YLQNlEVA3sYEeVY1VeDnYQO6oGhv8eYI9lYijPAIt7wPjIUplgqbX/peAikv9Xg8WyEKpQTYv8/wko/eP/9P+6/7WAmek7kPfpfxSyGnQHyPxfBc80ILDmvyyqCmyeVAea/er/W6A9mpiyuAISJwQAVRyy685cDqMAAAAASUVORK5CYII=",
	["rotate-ccw"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAA8UlEQVR4AWP4TyIkU8MpIISwuP8n/t/w/8F/ELj3f/X/6P+s2DSAAIgu+f8azEYGT/4HYdcg8P8wmD72P/m/5n9GINT5n/H/ElhsOjYNF4H4+X8PDFdn/v+OrAWhAaRFEqtH7cBaoA5D1gABMO+j2gLyC9j7sFDCr4EB7JdoUuIhA6hhNSkadMDxgiXicEFGWFwhPM1IioZ7QI4OKU5aDeRmkOLpaCD3El4NaMHKCoyW/8DowaUcI+IYgBH/H5gA7LAqx5I0QHA6WAumLVgTH0ILyC8ZwDAhkLwRDgP5hYgMhICswLBYDY4XvFmUBEiyBgCxsLwv7W4NDQAAAABJRU5ErkJggg==",
	["scale"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAA60lEQVR4AWP4TyKkmoZTQEiSBhAgWgPn/xSwhhQgC68G3v9W/9P/L///GawcBD4DeelAUV50DafgSiDgGBKJAGBfoWo48X/p/6z/inA/KAJ5S4GiGBoY/juChRyxehpFDia4ECy4EKsGFDmIENf/b2DBb0AWugY0OYhgIlDgIBD+B7LQNaDJQQQhXIgUugY0OZCQItRCiOWgMEJowJADCTbCvQTyXiOKBgw5EPMBkFn7nw0Ia4GsBygaMORAgmdQ4vMMigYMOZAg+/88YCz+BcJTQBY7igYMOaokbxI0oKdapERHJQ1EQJI1AAAzCfOBr+y+9wAAAABJRU5ErkJggg==",
	["coins"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAABGUlEQVR4AWP4TyLELSXxv/X/+f8gcB7IkiCkIfL/R7BiGPgIFMGjIRKsaNN/x/8sQOgIZIEAWAt2x4BML0ERKwHbAnQYNg2tYNNBrFNA1imoKMiWVuwaQF51hGv4DxV1BHsfqwYQYEFiQ1gsEDYFGsT/t/9f+58fxUnIGtCcFPn/E1jSAMXTIF9g9TQk3Df/NycuWCXBCoqJjziQEzYCadH/U/53wLXgSRowTx4BS3nC4xtn4oMFY/H/k0DWDXiQYoUg4h883FmAyhG+MQAHMhYNyOHuCWS/A7PMgay12DWAPL0ZLtQB9fhmoGg7dg2QcC9FkSgGinwCxj5WDYiIg4X7RkS4Y9eAJ9xxaYCFOyjEQOEuiS9YSYIArBbXK23LYUgAAAAASUVORK5CYII=",
	["x"] = "iVBORw0KGgoAAAANSUhEUgAAABgAAAAYCAQAAABKfvVzAAAAZUlEQVR4AWP4TyIcbhpO/T/3XwhDiRBQ9BR2Def+//9/EU2LEFDkP1AGqwaIJLIWTBE0P6AqwKIc09MIRViVYwslmEKsyrEHK0QLVuVU0UCik0j0NInBSnLEkZw0SE58RMHhoAEAlieC1x8iVWkAAAAASUVORK5CYII=",
}

-- ============================================================================
-- Icons — Lucide (https://lucide.dev), ISC License (free for any use)
-- 24x24 white PNGs embedded as base64 and materialized via getcustomasset.
-- ============================================================================
DSHGui.ICON_DATA.fallback = {
	zap = "⚡", ["sliders-horizontal"] = "⚙", factory = "🏭", swords = "⚔", handshake = "🤝",
	["settings-2"] = "⚙", info = "ℹ", flag = "⚑", ["circle-dollar-sign"] = "$", crown = "♛",
	shield = "🛡", users = "👥", save = "▣", ["folder-open"] = "📁", ["rotate-ccw"] = "↺",
	scale = "⚖", flame = "🔥", coins = "◉", minus = "–", x = "×",
}

DSHGui.ICON_DATA.assetCache = {}

DSHGui.ICON_DATA.b64Alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
DSHGui.ICON_DATA.b64Lookup = {}
for i = 1, #DSHGui.ICON_DATA.b64Alphabet do DSHGui.ICON_DATA.b64Lookup[DSHGui.ICON_DATA.b64Alphabet:sub(i, i)] = i - 1 end

 function DSHGui.decodeBase64(b64)
	local out = {}
	local acc, bits = 0, 0
	for i = 1, #b64 do
		local ch = b64:sub(i, i)
		if ch == "=" then break end
		local v = DSHGui.ICON_DATA.b64Lookup[ch]
		if v then
			acc = acc * 64 + v
			bits += 6
			if bits >= 8 then
				bits -= 8
				local pow = 2 ^ bits
				out[#out + 1] = string.char(math.floor(acc / pow) % 256)
				acc = acc % pow
			end
		end
	end
	return table.concat(out)
end

 function DSHGui.getIconAsset(name)
	if DSHGui.ICON_DATA.assetCache[name] ~= nil then return DSHGui.ICON_DATA.assetCache[name] end
	local url = ""
	local b64 = DSHGui.ICON_DATA[name]
	local assetFn = (type(getcustomasset) == "function" and getcustomasset) or (type(getsynasset) == "function" and getsynasset) or nil
	if b64 and assetFn and type(writefile) == "function" then
		local data = nil
		local function payload()
			if not data then data = DSHGui.decodeBase64(b64) end
			return data
		end
		for _, path in ipairs({ "DeepSeekHubAssets/" .. name .. ".png", "DeepSeekHub_" .. name .. ".png" }) do
			local ok, res = pcall(function()
				if path:find("/") and type(isfolder) == "function" and type(makefolder) == "function" then
					local okF, hasF = pcall(isfolder, "DeepSeekHubAssets")
					if okF and not hasF then pcall(makefolder, "DeepSeekHubAssets") end
				end
				local exists = false
				if type(isfile) == "function" then
					local okE, resE = pcall(isfile, path)
					exists = okE and resE == true
				end
				if not exists then writefile(path, payload()) end
				return assetFn(path)
			end)
			if ok and type(res) == "string" and res ~= "" then url = res; break end
		end
	end
	DSHGui.ICON_DATA.assetCache[name] = url
	return url
end

 function DSHGui.makeIcon(parent, name, size, color, zIndex)
	local holder = Instance.new("Frame")
	holder.Name = "Icon_" .. name
	holder.Size = UDim2.new(0, size, 0, size)
	holder.BackgroundTransparency = 1
	holder.ZIndex = zIndex or 2
	holder.Parent = parent
	local url = DSHGui.getIconAsset(name)
	if url ~= "" then
		local img = Instance.new("ImageLabel")
		img.Name = "Image"
		img.BackgroundTransparency = 1
		img.Image = url
		img.ImageColor3 = color
		img.Size = UDim2.new(1, 0, 1, 0)
		img.ScaleType = Enum.ScaleType.Fit
		img.ZIndex = zIndex or 2
		img.Parent = holder
	else
		local lbl = Instance.new("TextLabel")
		lbl.Name = "Fallback"
		lbl.Text = DSHGui.ICON_DATA.fallback[name] or "•"
		lbl.TextColor3 = color
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = math.max(9, math.floor(size * 0.8))
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.ZIndex = zIndex or 2
		lbl.Parent = holder
	end
	return holder
end

 function DSHGui.setIconColor(holder, color)
	if not holder then return end
	local img = holder:FindFirstChild("Image")
	if img and img:IsA("ImageLabel") then
		img.ImageColor3 = color
		return
	end
	local lbl = holder:FindFirstChild("Fallback")
	if lbl and lbl:IsA("TextLabel") then lbl.TextColor3 = color end
end

-- ============================================================================
-- GUI — DeepSeek Hub v4 (English UI, Lucide icons, responsive)
-- ============================================================================
 DSHGui.Theme = {
	bg         = Color3.fromRGB(11, 14, 21),
	sidebar    = Color3.fromRGB(14, 18, 28),
	card       = Color3.fromRGB(18, 24, 38),
	cardHover  = Color3.fromRGB(24, 32, 50),
	navActive  = Color3.fromRGB(27, 36, 58),
	border     = Color3.fromRGB(32, 43, 63),
	borderSoft = Color3.fromRGB(25, 34, 50),
	accent     = Color3.fromRGB(109, 139, 255),
	accent2    = Color3.fromRGB(157, 180, 255),
	violet     = Color3.fromRGB(167, 139, 250),
	text       = Color3.fromRGB(243, 246, 252),
	subtext    = Color3.fromRGB(154, 167, 189),
	muted      = Color3.fromRGB(100, 113, 138),
	success    = Color3.fromRGB(52, 211, 153),
	danger     = Color3.fromRGB(248, 113, 113),
	track      = Color3.fromRGB(31, 42, 64),
	knob       = Color3.fromRGB(248, 250, 255),
}

 function DSHGui.pickFont(name, fallback)
	local ok, font = pcall(function() return Enum.Font[name] end)
	if ok and font then return font end
	return fallback
end
 DSHGui.FONTS = {
	bold = DSHGui.pickFont("BuilderSansBold", Enum.Font.GothamBold),
	semi = DSHGui.pickFont("BuilderSansSemiBold", Enum.Font.GothamBold),
	med  = DSHGui.pickFont("BuilderSansMedium", Enum.Font.GothamBold),
	reg  = DSHGui.pickFont("BuilderSans", Enum.Font.Gotham),
}

 function DSHGui.makeCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

 function DSHGui.makeStroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.4
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

 function DSHGui.makeGradient(parent, c1, c2, rotation)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c1, c2)
	g.Rotation = rotation or 0
	g.Parent = parent
	return g
end

 function DSHGui.pctText(v)
	return math.floor(v + 0.5) .. "%"
end

local function buildGUI()
	local playerGui = DeepSeekGuiParent()
	if not playerGui then return end
	local old = playerGui:FindFirstChild("DeepSeekHub")
	if old then old:Destroy() end
	DSHState.guiRefs = {}
	table.clear(DSHState.controlRegistry)
	table.clear(DSHState.presetCardRefreshers)

	local viewport = DeepSeekViewportSize()
	local touchOnly = DeepSeekTouchOnly()
	local compact = touchOnly or viewport.X < 700 or viewport.Y < 480
	local function layoutSize(vp)
		local c = touchOnly or vp.X < 700 or vp.Y < 480
		if c then
			return math.clamp(math.min(vp.X - 24, 400), 280, 400), math.clamp(vp.Y - 88, 200, 300)
		end
		return math.clamp(vp.X - 48, 300, 760), math.clamp(vp.Y - 80, 240, 580)
	end
	local w, h = layoutSize(viewport)
	local railW = compact and 0 or 186
	local headerH = compact and 34 or 56
	local statsH = compact and 34 or 62
	local tabBarH = compact and 28 or 0
	local rowPad = compact and 8 or 20

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "DeepSeekHub"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.DisplayOrder = 999999
	DeepSeekProtectGui(screenGui)
	screenGui.Parent = playerGui

	local host = Instance.new("Frame")
	host.Name = "Host"
	host.Size = UDim2.new(0, w, 0, h)
	local hostX = math.max(0, (viewport.X - w) / 2)
	local hostY = math.max(touchOnly and 84 or 0, (viewport.Y - h) / 2)
	if hostY + h > viewport.Y - 8 then hostY = math.max(0, viewport.Y - h - 8) end
	host.Position = UDim2.new(0, hostX, 0, hostY)
	host.BackgroundTransparency = 1
	host.Parent = screenGui

	for i, spec in ipairs({
		{ grow = 18, transp = 0.94, color = DSHGui.Theme.accent },
		{ grow = 8, transp = 0.92, color = DSHGui.Theme.accent2 },
	}) do
		local g = Instance.new("Frame")
		g.Name = "Glow" .. i
		g.Size = UDim2.new(1, spec.grow, 1, spec.grow)
		g.Position = UDim2.new(0, -spec.grow / 2, 0, -spec.grow / 2)
		g.BackgroundColor3 = spec.color
		g.BackgroundTransparency = spec.transp
		g.BorderSizePixel = 0
		g.ZIndex = i
		g.Parent = host
		DSHGui.makeCorner(g, 16 + spec.grow / 2)
	end

	local main = Instance.new("Frame")
	main.Name = "Main"
	main.Size = UDim2.new(1, 0, 1, 0)
	main.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	main.BorderSizePixel = 0
	main.ClipsDescendants = true
	main.ZIndex = 5
	main.Parent = host
	DSHGui.makeCorner(main, 16)
	DSHGui.makeGradient(main, Color3.fromRGB(15, 19, 30), Color3.fromRGB(9, 12, 19), 115)
	DSHGui.makeStroke(main, DSHGui.Theme.border, 1, 0.1)

	-- ========================================================================
	-- Sidebar
	-- ========================================================================
	local sidebar = Instance.new("Frame")
	sidebar.Name = "Sidebar"
	sidebar.Size = UDim2.new(0, railW, 1, 0)
	sidebar.BackgroundColor3 = DSHGui.Theme.sidebar
	sidebar.BackgroundTransparency = 0.2
	sidebar.BorderSizePixel = 0
	sidebar.ZIndex = 7
	sidebar.Parent = main
	sidebar.Visible = not compact

	local sideLine = Instance.new("Frame")
	sideLine.Size = UDim2.new(0, 1, 1, 0)
	sideLine.Position = UDim2.new(1, -1, 0, 0)
	sideLine.BackgroundColor3 = DSHGui.Theme.borderSoft
	sideLine.BorderSizePixel = 0
	sideLine.ZIndex = 8
	sideLine.Parent = sidebar

	local brand = Instance.new("Frame")
	brand.Name = "Brand"
	brand.Size = UDim2.new(1, 0, 0, headerH)
	brand.BackgroundTransparency = 1
	brand.ZIndex = 8
	brand.Parent = sidebar

	local logo = Instance.new("Frame")
	logo.Size = UDim2.new(0, 30, 0, 30)
	logo.Position = compact and UDim2.new(0.5, -15, 0, 13) or UDim2.new(0, 14, 0, 13)
	logo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	logo.BorderSizePixel = 0
	logo.ZIndex = 9
	logo.Parent = brand
	DSHGui.makeCorner(logo, 9)
	DSHGui.makeGradient(logo, DSHGui.Theme.accent, DSHGui.Theme.violet, 45)

	local logoText = Instance.new("TextLabel")
	logoText.Text = "DS"
	logoText.TextColor3 = Color3.fromRGB(255, 255, 255)
	logoText.Font = Enum.Font.GothamBlack
	logoText.TextSize = 13
	logoText.BackgroundTransparency = 1
	logoText.Size = UDim2.new(1, 0, 1, 0)
	logoText.ZIndex = 10
	logoText.Parent = logo

	local brandTitle = Instance.new("TextLabel")
	brandTitle.Text = "DeepSeek Hub"
	brandTitle.TextColor3 = DSHGui.Theme.text
	brandTitle.Font = DSHGui.FONTS.bold
	brandTitle.TextSize = 14
	brandTitle.TextXAlignment = Enum.TextXAlignment.Left
	brandTitle.BackgroundTransparency = 1
	brandTitle.Position = UDim2.new(0, 52, 0, 11)
	brandTitle.Size = UDim2.new(1, -58, 0, 18)
	brandTitle.Visible = not compact
	brandTitle.ZIndex = 9
	brandTitle.Parent = brand

	local brandSub = Instance.new("TextLabel")
	brandSub.Text = "AutoGame  ·  V1"
	brandSub.TextColor3 = DSHGui.Theme.muted
	brandSub.Font = DSHGui.FONTS.reg
	brandSub.TextSize = 10
	brandSub.TextXAlignment = Enum.TextXAlignment.Left
	brandSub.BackgroundTransparency = 1
	brandSub.Position = UDim2.new(0, 52, 0, 29)
	brandSub.Size = UDim2.new(1, -58, 0, 14)
	brandSub.Visible = not compact
	brandSub.ZIndex = 9
	brandSub.Parent = brand

	local nav = Instance.new("ScrollingFrame")
	nav.Name = "Nav"
	nav.Position = UDim2.new(0, 0, 0, headerH)
	nav.Size = UDim2.new(1, 0, 1, -(headerH + 90))
	nav.BackgroundTransparency = 1
	nav.BorderSizePixel = 0
	nav.ScrollBarThickness = 0
	nav.CanvasSize = UDim2.new(0, 0, 0, 0)
	nav.AutomaticCanvasSize = Enum.AutomaticSize.Y
	nav.ZIndex = 8
	nav.Parent = sidebar

	local navLayout = Instance.new("UIListLayout")
	navLayout.Padding = UDim.new(0, 4)
	navLayout.SortOrder = Enum.SortOrder.LayoutOrder
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	navLayout.Parent = nav

	local navPad = Instance.new("UIPadding")
	navPad.PaddingTop = UDim.new(0, 6)
	navPad.PaddingBottom = UDim.new(0, 6)
	navPad.PaddingLeft = UDim.new(0, 8)
	navPad.PaddingRight = UDim.new(0, 8)
	navPad.Parent = nav

	local statusCard = Instance.new("Frame")
	statusCard.Name = "Status"
	statusCard.Size = UDim2.new(1, -16, 0, 74)
	statusCard.Position = UDim2.new(0, 8, 1, -82)
	statusCard.BackgroundColor3 = DSHGui.Theme.card
	statusCard.BackgroundTransparency = 0.15
	statusCard.BorderSizePixel = 0
	statusCard.Visible = not compact
	statusCard.ZIndex = 9
	statusCard.Parent = sidebar
	DSHGui.makeCorner(statusCard, 12)
	DSHGui.makeStroke(statusCard, DSHGui.Theme.borderSoft, 1, 0.25)

	local statusDot = Instance.new("Frame")
	statusDot.Size = UDim2.new(0, 7, 0, 7)
	statusDot.Position = UDim2.new(0, 12, 0, 14)
	statusDot.BackgroundColor3 = DSHGui.Theme.success
	statusDot.BorderSizePixel = 0
	statusDot.ZIndex = 10
	statusDot.Parent = statusCard
	DSHGui.makeCorner(statusDot, 4)

	local phaseLbl = Instance.new("TextLabel")
	phaseLbl.Text = "Starting…"
	phaseLbl.TextColor3 = DSHGui.Theme.text
	phaseLbl.Font = DSHGui.FONTS.semi
	phaseLbl.TextSize = 12
	phaseLbl.TextXAlignment = Enum.TextXAlignment.Left
	phaseLbl.TextTruncate = Enum.TextTruncate.AtEnd
	phaseLbl.BackgroundTransparency = 1
	phaseLbl.Position = UDim2.new(0, 26, 0, 8)
	phaseLbl.Size = UDim2.new(1, -36, 0, 16)
	phaseLbl.ZIndex = 10
	phaseLbl.Parent = statusCard
	DSHState.guiRefs.phase = phaseLbl

	DSHState.statusLabel = Instance.new("TextLabel")
	DSHState.statusLabel.Text = "—"
	DSHState.statusLabel.TextColor3 = DSHGui.Theme.subtext
	DSHState.statusLabel.Font = DSHGui.FONTS.reg
	DSHState.statusLabel.TextSize = 10
	DSHState.statusLabel.TextWrapped = true
	DSHState.statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	DSHState.statusLabel.TextYAlignment = Enum.TextYAlignment.Top
	DSHState.statusLabel.BackgroundTransparency = 1
	DSHState.statusLabel.Position = UDim2.new(0, 12, 0, 29)
	DSHState.statusLabel.Size = UDim2.new(1, -22, 0, 38)
	DSHState.statusLabel.ZIndex = 10
	DSHState.statusLabel.Parent = statusCard

	-- ========================================================================
	-- Main column
	-- ========================================================================
	local mainCol = Instance.new("Frame")
	mainCol.Name = "MainCol"
	mainCol.Position = UDim2.new(0, railW, 0, 0)
	mainCol.Size = UDim2.new(1, -railW, 1, 0)
	mainCol.BackgroundTransparency = 1
	mainCol.ZIndex = 7
	mainCol.Parent = main

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, headerH)
	header.BackgroundTransparency = 1
	header.ZIndex = 8
	header.Parent = mainCol

	local titleX = compact and 58 or 48
	local pageTitle = Instance.new("TextLabel")
	pageTitle.Text = "Automation"
	pageTitle.TextColor3 = DSHGui.Theme.text
	pageTitle.Font = DSHGui.FONTS.bold
	pageTitle.TextSize = compact and 12 or 18
	pageTitle.TextXAlignment = Enum.TextXAlignment.Left
	pageTitle.TextTruncate = Enum.TextTruncate.AtEnd
	pageTitle.BackgroundTransparency = 1
	pageTitle.Position = UDim2.new(0, titleX, 0, compact and 3 or 8)
	pageTitle.Size = UDim2.new(1, -(titleX + (compact and 82 or 130)), 0, compact and 16 or 22)
	pageTitle.ZIndex = 9
	pageTitle.Parent = header

	local pageDesc = Instance.new("TextLabel")
	pageDesc.Text = "Presets and modules"
	pageDesc.TextColor3 = DSHGui.Theme.subtext
	pageDesc.Font = DSHGui.FONTS.reg
	pageDesc.TextSize = compact and 8 or 11
	pageDesc.TextXAlignment = Enum.TextXAlignment.Left
	pageDesc.TextTruncate = Enum.TextTruncate.AtEnd
	pageDesc.BackgroundTransparency = 1
	pageDesc.Position = UDim2.new(0, titleX, 0, compact and 18 or 31)
	pageDesc.Size = UDim2.new(1, -(titleX + (compact and 82 or 130)), 0, 11)
	pageDesc.ZIndex = 9
	pageDesc.Parent = header

	local dragHandle = Instance.new("Frame")
	dragHandle.Name = "DragHandle"
	dragHandle.Size = UDim2.new(0, compact and 22 or 24, 0, compact and 26 or 32)
	dragHandle.Position = UDim2.new(0, compact and 6 or 14, 0, compact and 4 or 10)
	dragHandle.BackgroundColor3 = DSHGui.Theme.card
	dragHandle.BackgroundTransparency = 0.45
	dragHandle.ZIndex = 9
	dragHandle.Parent = header
	DSHGui.makeCorner(dragHandle, 8)
	local grip = Instance.new("TextLabel")
	grip.Text = "\u{2261}"
	grip.TextColor3 = DSHGui.Theme.subtext
	grip.Font = DSHGui.FONTS.bold
	grip.TextSize = compact and 13 or 15
	grip.BackgroundTransparency = 1
	grip.Size = UDim2.new(1, 0, 1, 0)
	grip.ZIndex = 10
	grip.Parent = dragHandle

	if compact then
		local logoMini = Instance.new("Frame")
		logoMini.Size = UDim2.new(0, 20, 0, 20)
		logoMini.Position = UDim2.new(0, 32, 0, 7)
		logoMini.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		logoMini.BorderSizePixel = 0
		logoMini.ZIndex = 9
		logoMini.Parent = header
		DSHGui.makeCorner(logoMini, 7)
		DSHGui.makeGradient(logoMini, DSHGui.Theme.accent, DSHGui.Theme.violet, 45)
		local logoMiniText = Instance.new("TextLabel")
		logoMiniText.Text = "DS"
		logoMiniText.TextColor3 = Color3.fromRGB(255, 255, 255)
		logoMiniText.Font = Enum.Font.GothamBlack
		logoMiniText.TextSize = 8
		logoMiniText.BackgroundTransparency = 1
		logoMiniText.Size = UDim2.new(1, 0, 1, 0)
		logoMiniText.ZIndex = 10
		logoMiniText.Parent = logoMini
	end

	local btnSize = compact and 26 or 30
	local function windowBtn(iconName, hoverColor, posX)
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = false
		b.BackgroundColor3 = DSHGui.Theme.card
		b.BackgroundTransparency = 0.35
		b.Size = UDim2.new(0, btnSize, 0, btnSize)
		b.Position = UDim2.new(1, posX, 0, compact and 4 or 13)
		b.ZIndex = 9
		b.Parent = header
		DSHGui.makeCorner(b, 9)
		local icon = DSHGui.makeIcon(b, iconName, compact and 10 or 16, DSHGui.Theme.subtext, 10)
		icon.Position = UDim2.new(0.5, -(compact and 5 or 8), 0.5, -(compact and 5 or 8))
		b.MouseEnter:Connect(function()
			b.BackgroundColor3 = hoverColor
			b.BackgroundTransparency = 0.15
			DSHGui.setIconColor(icon, DSHGui.Theme.text)
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundColor3 = DSHGui.Theme.card
			b.BackgroundTransparency = 0.35
			DSHGui.setIconColor(icon, DSHGui.Theme.subtext)
		end)
		return b
	end
	local minBtn = windowBtn("minus", DSHGui.Theme.cardHover, compact and -62 or -72)
	local closeBtn = windowBtn("x", Color3.fromRGB(70, 30, 38), compact and -32 or -38)

	-- Live stats strip
	local statsBar = Instance.new("Frame")
	statsBar.Name = "Stats"
	statsBar.Position = UDim2.new(0, 0, 0, headerH + tabBarH)
	statsBar.Size = UDim2.new(1, 0, 0, statsH)
	statsBar.BackgroundTransparency = 1
	statsBar.ZIndex = 8
	statsBar.Parent = mainCol

	local statsList = Instance.new("UIListLayout")
	statsList.FillDirection = Enum.FillDirection.Horizontal
	statsList.Padding = UDim.new(0, compact and 5 or 8)
	statsList.SortOrder = Enum.SortOrder.LayoutOrder
	statsList.VerticalAlignment = Enum.VerticalAlignment.Top
	statsList.Parent = statsBar

	local statsPad = Instance.new("UIPadding")
	statsPad.PaddingLeft = UDim.new(0, rowPad)
	statsPad.PaddingRight = UDim.new(0, rowPad)
	statsPad.PaddingTop = UDim.new(0, 0)
	statsPad.PaddingBottom = UDim.new(0, compact and 2 or 8)
	statsPad.Parent = statsBar

	local statDefs = {
		{ key = "country",   label = "COUNTRY",   icon = "flag",               color = DSHGui.Theme.accent,   compactHidden = true },
		{ key = "money",     label = "MONEY",     icon = "circle-dollar-sign", color = DSHGui.Theme.success },
		{ key = "pp",        label = "POL. POWER", icon = "crown",              color = DSHGui.Theme.violet,   compactHidden = true },
		{ key = "divisions", label = "DIVISIONS", icon = "shield",             color = Color3.fromRGB(251, 146, 60) },
		{ key = "manpower",  label = "MANPOWER",  icon = "users",              color = DSHGui.Theme.accent2 },
	}
	local visibleStats = 0
	for _, def in ipairs(statDefs) do
		if not (compact and def.compactHidden) then visibleStats += 1 end
	end
	local statOrder = 0
	for _, def in ipairs(statDefs) do
		if not (compact and def.compactHidden) then
			statOrder += 1
			local tile = Instance.new("Frame")
			tile.Name = "Stat_" .. def.key
			tile.Size = UDim2.new(1 / visibleStats, -(rowPad * 2 + 8 * (visibleStats - 1)) / visibleStats, 1, 0)
			tile.LayoutOrder = statOrder
			tile.BackgroundColor3 = DSHGui.Theme.card
			tile.BackgroundTransparency = 0.1
			tile.BorderSizePixel = 0
			tile.ZIndex = 9
			tile.Parent = statsBar
			DSHGui.makeCorner(tile, 12)
			DSHGui.makeStroke(tile, DSHGui.Theme.borderSoft, 1, 0.25)

			local icon = DSHGui.makeIcon(tile, def.icon, compact and 10 or 15, def.color, 10)
			icon.Position = UDim2.new(0, compact and 6 or 12, 0, compact and 4 or 11)

			local l = Instance.new("TextLabel")
			l.Text = def.label
			l.TextColor3 = DSHGui.Theme.muted
			l.Font = DSHGui.FONTS.semi
			l.TextSize = compact and 7 or 9
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.BackgroundTransparency = 1
			l.Position = UDim2.new(0, compact and 18 or 34, 0, compact and 4 or 11)
			l.Size = UDim2.new(1, compact and -22 or -42, 0, compact and 10 or 12)
			l.ZIndex = 10
			l.Parent = tile

			local v = Instance.new("TextLabel")
			v.Text = "—"
			v.TextColor3 = DSHGui.Theme.text
			v.Font = DSHGui.FONTS.bold
			v.TextSize = compact and 11 or 17
			v.TextXAlignment = Enum.TextXAlignment.Left
			v.TextTruncate = Enum.TextTruncate.AtEnd
			v.BackgroundTransparency = 1
			v.Position = UDim2.new(0, compact and 6 or 12, 0, compact and 15 or 26)
			v.Size = UDim2.new(1, compact and -10 or -20, 0, compact and 14 or 22)
			v.ZIndex = 10
			v.Parent = tile
			DSHState.guiRefs[def.key] = v
		end
	end

	local compactTabBar = nil
	if compact then
		compactTabBar = Instance.new("ScrollingFrame")
		compactTabBar.Name = "TabBar"
		compactTabBar.Position = UDim2.new(0, 0, 0, headerH)
		compactTabBar.Size = UDim2.new(1, 0, 0, tabBarH)
		compactTabBar.BackgroundTransparency = 1
		compactTabBar.BorderSizePixel = 0
		compactTabBar.ScrollBarThickness = 0
		compactTabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
		compactTabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
		compactTabBar.ScrollingDirection = Enum.ScrollingDirection.X
		compactTabBar.ElasticBehavior = Enum.ElasticBehavior.Never
		compactTabBar.ZIndex = 8
		compactTabBar.Parent = mainCol
		local tbLayout = Instance.new("UIListLayout")
		tbLayout.FillDirection = Enum.FillDirection.Horizontal
		tbLayout.Padding = UDim.new(0, compact and 3 or 4)
		tbLayout.SortOrder = Enum.SortOrder.LayoutOrder
		tbLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		tbLayout.Parent = compactTabBar
		local tbPad = Instance.new("UIPadding")
		tbPad.PaddingLeft = UDim.new(0, compact and 5 or 8)
		tbPad.PaddingRight = UDim.new(0, compact and 5 or 8)
		tbPad.Parent = compactTabBar
	end

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.Position = UDim2.new(0, 0, 0, headerH + tabBarH + statsH)
	content.Size = UDim2.new(1, 0, 1, -(headerH + tabBarH + statsH))
	content.BackgroundTransparency = 1
	content.ZIndex = 8
	content.Parent = mainCol

	-- ========================================================================
	-- Tabs
	-- ========================================================================
	local tabFrames = {}
	local tabButtons = {}
	local tabs = {
		{ name = "Auto",      label = "Automation", icon = "zap",                title = "Automation",    desc = "Presets and modules" },
		{ name = "General",   label = "General",    icon = "sliders-horizontal", title = "General",       desc = "Diplomacy, budget and war targets" },
		{ name = "Economy",   label = "Economy",    icon = "factory",            title = "Economy",       desc = "Industry and production" },
		{ name = "Military",  label = "Military",   icon = "swords",             title = "Military",      desc = "Army composition, navy and air" },
		{ name = "Diplomacy", label = "Diplomacy",  icon = "handshake",          title = "Diplomacy",     desc = "Foreign policy and war preparation" },
		{ name = "Config",    label = "Config",     icon = "settings-2",         title = "Configuration", desc = "Save, load and reset settings" },
		{ name = "About",     label = "About",      icon = "info",               title = "About",         desc = "DeepSeek Hub V1" },
	}

	local function createTabFrame(name)
		local sf = Instance.new("ScrollingFrame")
		sf.Name = name
		sf.Size = UDim2.new(1, 0, 1, 0)
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = 4
		sf.ScrollBarImageColor3 = DSHGui.Theme.accent
		sf.ScrollBarImageTransparency = 0.3
		sf.CanvasSize = UDim2.new(0, 0, 0, 0)
		sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sf.Visible = false
		sf.ZIndex = 9
		sf.Parent = content
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, compact and 5 or 10)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = sf
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, compact and 6 or 14)
		pad.PaddingBottom = UDim.new(0, compact and 8 or 20)
		pad.PaddingLeft = UDim.new(0, compact and 8 or 20)
		pad.PaddingRight = UDim.new(0, compact and 8 or 20)
		pad.Parent = sf
		tabFrames[name] = sf
		return sf
	end

	for _, tab in ipairs(tabs) do createTabFrame(tab.name) end

	local function selectTab(name)
		for n, frame in pairs(tabFrames) do frame.Visible = (n == name) end
		for n, data in pairs(tabButtons) do data.refresh(n == name) end
		for _, tab in ipairs(tabs) do
			if tab.name == name then
				pageTitle.Text = tab.title
				pageDesc.Text = tab.desc
				break
			end
		end
	end

	local tabBtnParent = compact and compactTabBar or nav
	for i, tab in ipairs(tabs) do
		local btn = Instance.new("TextButton")
		btn.Name = tab.name
		btn.Size = compact and UDim2.new(0, 72, 0, 26) or UDim2.new(1, 0, 0, 40)
		btn.BackgroundColor3 = DSHGui.Theme.cardHover
		btn.BackgroundTransparency = 1
		btn.AutoButtonColor = false
		btn.Text = ""
		btn.LayoutOrder = i
		btn.ZIndex = 9
		btn.Parent = tabBtnParent
		DSHGui.makeCorner(btn, compact and 7 or 10)

		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(0, 3, 0, compact and 12 or 18)
		bar.Position = compact and UDim2.new(0.5, -1.5, 1, -2) or UDim2.new(0, -1, 0.5, -9)
		bar.BackgroundColor3 = DSHGui.Theme.accent
		bar.BorderSizePixel = 0
		bar.Visible = false
		bar.ZIndex = 11
		bar.Parent = btn
		DSHGui.makeCorner(bar, 2)

		local icon = DSHGui.makeIcon(btn, tab.icon, compact and 11 or 18, DSHGui.Theme.subtext, 10)
		icon.Position = compact and UDim2.new(0, 6, 0.5, -5) or UDim2.new(0, 11, 0.5, -9)

		local lbl = Instance.new("TextLabel")
		lbl.Text = compact and tab.name or tab.label
		lbl.TextColor3 = DSHGui.Theme.subtext
		lbl.Font = DSHGui.FONTS.med
		lbl.TextSize = compact and 9 or 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.BackgroundTransparency = 1
		lbl.Position = compact and UDim2.new(0, 20, 0, 0) or UDim2.new(0, 38, 0, 0)
		lbl.Size = compact and UDim2.new(1, -22, 1, 0) or UDim2.new(1, -46, 1, 0)
		lbl.Visible = true
		lbl.ZIndex = 10
		lbl.Parent = btn

		local hovered = false
		local isActive = false
		local function refresh(state)
			isActive = state == true
			bar.Visible = isActive
			if isActive then
				btn.BackgroundColor3 = DSHGui.Theme.navActive
				btn.BackgroundTransparency = 0
				lbl.TextColor3 = DSHGui.Theme.text
				DSHGui.setIconColor(icon, DSHGui.Theme.accent2)
			elseif hovered then
				btn.BackgroundColor3 = DSHGui.Theme.cardHover
				btn.BackgroundTransparency = 0.4
				lbl.TextColor3 = DSHGui.Theme.text
				DSHGui.setIconColor(icon, DSHGui.Theme.subtext)
			else
				btn.BackgroundTransparency = 1
				lbl.TextColor3 = DSHGui.Theme.subtext
				DSHGui.setIconColor(icon, DSHGui.Theme.subtext)
			end
		end
		refresh(false)
		btn.MouseEnter:Connect(function() hovered = true; refresh(isActive) end)
		btn.MouseLeave:Connect(function() hovered = false; refresh(isActive) end)
		btn.Activated:Connect(function() selectTab(tab.name) end)
		tabButtons[tab.name] = { btn = btn, refresh = refresh }
	end

	-- ========================================================================
	-- Control builders
	-- ========================================================================
	local function makeSection(parent, titleText, order)
		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, 0, 0, compact and 18 or 26)
		frame.BackgroundTransparency = 1
		frame.LayoutOrder = order
		frame.ZIndex = 10
		frame.Parent = parent
		local lbl = Instance.new("TextLabel")
		lbl.Text = string.upper(titleText)
		lbl.TextColor3 = DSHGui.Theme.muted
		lbl.Font = DSHGui.FONTS.semi
		lbl.TextSize = compact and 8 or 10
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.new(0, 0, 0, 0)
		lbl.Size = UDim2.new(1, 0, 0, 16)
		lbl.ZIndex = 11
		lbl.Parent = frame
		local line = Instance.new("Frame")
		line.Size = UDim2.new(1, 0, 0, 1)
		line.Position = UDim2.new(0, 0, 1, -1)
		line.BackgroundColor3 = DSHGui.Theme.borderSoft
		line.BorderSizePixel = 0
		line.ZIndex = 10
		line.Parent = frame
		return frame
	end

	local function makeToggle(parent, labelText, getter, setter, order)
		local row = Instance.new("TextButton")
		row.Text = ""
		row.AutoButtonColor = false
		row.Size = UDim2.new(1, 0, 0, compact and 30 or 42)
		row.BackgroundColor3 = DSHGui.Theme.card
		row.BackgroundTransparency = 0.1
		row.LayoutOrder = order
		row.ZIndex = 10
		row.Parent = parent
		DSHGui.makeCorner(row, compact and 8 or 10)
		local st = DSHGui.makeStroke(row, DSHGui.Theme.borderSoft, 1, 0.2)

		local lbl = Instance.new("TextLabel")
		lbl.Text = labelText
		lbl.TextColor3 = DSHGui.Theme.text
		lbl.Font = DSHGui.FONTS.med
		lbl.TextSize = compact and 10 or 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.new(0, compact and 8 or 12, 0, 0)
		lbl.Size = UDim2.new(1, compact and -44 or -64, 1, 0)
		lbl.ZIndex = 11
		lbl.Parent = row

		local swW, swH = compact and 28 or 38, compact and 16 or 22
		local knobSize = compact and 12 or 16
		local sw = Instance.new("Frame")
		sw.Size = UDim2.new(0, swW, 0, swH)
		sw.Position = UDim2.new(1, -(swW + 10), 0.5, -swH / 2)
		sw.BackgroundColor3 = DSHGui.Theme.track
		sw.BorderSizePixel = 0
		sw.ZIndex = 11
		sw.Parent = row
		DSHGui.makeCorner(sw, swH / 2)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.new(0, knobSize, 0, knobSize)
		knob.Position = UDim2.new(0, 3, 0.5, -knobSize / 2)
		knob.BackgroundColor3 = DSHGui.Theme.knob
		knob.BorderSizePixel = 0
		knob.ZIndex = 12
		knob.Parent = sw
		DSHGui.makeCorner(knob, knobSize / 2)

		local on = false
		local function apply(animate)
			sw.BackgroundColor3 = on and DSHGui.Theme.accent or DSHGui.Theme.track
			local goal = on and UDim2.new(1, -(knobSize + 3), 0.5, -knobSize / 2) or UDim2.new(0, 3, 0.5, -knobSize / 2)
			if animate then
				TweenService:Create(knob, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = goal }):Play()
			else
				knob.Position = goal
			end
		end
		local function refresh()
			on = getter() and true or false
			apply(false)
		end
		refresh()

		row.Activated:Connect(function()
			on = not (getter() and true or false)
			setter(on)
			apply(true)
			saveConfig()
		end)
		row.MouseEnter:Connect(function()
			row.BackgroundColor3 = DSHGui.Theme.cardHover
			row.BackgroundTransparency = 0.15
			st.Transparency = 0.05
		end)
		row.MouseLeave:Connect(function()
			row.BackgroundColor3 = DSHGui.Theme.card
			row.BackgroundTransparency = 0.1
			st.Transparency = 0.2
		end)
		DSHState.controlRegistry[#DSHState.controlRegistry + 1] = refresh
	end

	local function makeSlider(parent, labelText, minV, maxV, step, getter, setter, order, fmt)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, compact and 38 or 60)
		row.BackgroundColor3 = DSHGui.Theme.card
		row.BackgroundTransparency = 0.1
		row.LayoutOrder = order
		row.ZIndex = 10
		row.Parent = parent
		DSHGui.makeCorner(row, compact and 8 or 10)
		local st = DSHGui.makeStroke(row, DSHGui.Theme.borderSoft, 1, 0.2)

		local lbl = Instance.new("TextLabel")
		lbl.Text = labelText
		lbl.TextColor3 = DSHGui.Theme.text
		lbl.Font = DSHGui.FONTS.med
		lbl.TextSize = compact and 10 or 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.new(0, compact and 10 or 14, 0, compact and 4 or 10)
		lbl.Size = UDim2.new(1, compact and -76 or -110, 0, compact and 14 or 18)
		lbl.ZIndex = 11
		lbl.Parent = row

		local val = Instance.new("TextLabel")
		val.TextColor3 = DSHGui.Theme.accent2
		val.Font = DSHGui.FONTS.semi
		val.TextSize = compact and 9 or 12
		val.TextXAlignment = Enum.TextXAlignment.Right
		val.BackgroundTransparency = 1
		val.Position = UDim2.new(1, compact and -68 or -104, 0, compact and 4 or 10)
		val.Size = UDim2.new(0, compact and 60 or 90, 0, compact and 14 or 18)
		val.ZIndex = 11
		val.Parent = row

		local track = Instance.new("Frame")
		track.Size = UDim2.new(1, compact and -20 or -28, 0, compact and 4 or 5)
		track.Position = UDim2.new(0, compact and 10 or 14, 0, compact and 25 or 40)
		track.BackgroundColor3 = DSHGui.Theme.track
		track.BorderSizePixel = 0
		track.ZIndex = 11
		track.Parent = row
		DSHGui.makeCorner(track, 2.5)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.new(0, 0, 1, 0)
		fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		fill.BorderSizePixel = 0
		fill.ZIndex = 12
		fill.Parent = track
		DSHGui.makeCorner(fill, 2.5)
		DSHGui.makeGradient(fill, DSHGui.Theme.accent, DSHGui.Theme.violet, 0)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.new(0, 14, 0, 14)
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Position = UDim2.new(0, 0, 0.5, 0)
		knob.BackgroundColor3 = DSHGui.Theme.knob
		knob.BorderSizePixel = 0
		knob.ZIndex = 13
		knob.Parent = track
		DSHGui.makeCorner(knob, 7)
		local knobStroke = DSHGui.makeStroke(knob, DSHGui.Theme.accent, 2, 0)

		local function refresh()
			local v = getter()
			local a = math.clamp((v - minV) / math.max(1e-6, (maxV - minV)), 0, 1)
			fill.Size = UDim2.new(a, 0, 1, 0)
			knob.Position = UDim2.new(a, 0, 0.5, 0)
			val.Text = fmt and fmt(v) or tostring(v)
		end
		refresh()

		local scrollParent = parent
		while scrollParent and not scrollParent:IsA("ScrollingFrame") do
			scrollParent = scrollParent.Parent
		end

		local hit = Instance.new("TextButton")
		hit.Text = ""
		hit.AutoButtonColor = false
		hit.BackgroundTransparency = 1
		hit.BorderSizePixel = 0
		hit.Position = UDim2.new(0, 0, 0, compact and 14 or 26)
		hit.Size = UDim2.new(1, 0, 0, compact and 24 or 34)
		hit.ZIndex = 14
		hit.Parent = row

		local dragging = false
		local dragInput = nil
		local lastX = 0
		local function setValue(v)
			setter(v)
			refresh()
		end
		hit.InputBegan:Connect(function(input)
			local ut = input.UserInputType
			if ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.Touch then
				dragging = true
				dragInput = input
				lastX = input.Position.X
				if scrollParent then pcall(function() scrollParent.ScrollingEnabled = false end) end
			end
		end)
		hit.InputChanged:Connect(function(input)
			if not dragging then return end
			local ut = input.UserInputType
			if ut ~= Enum.UserInputType.MouseMovement and ut ~= Enum.UserInputType.Touch then return end
			if dragInput ~= nil and input ~= dragInput then return end
			if ut == Enum.UserInputType.Touch and input.Position.X == lastX then return end
			lastX = input.Position.X
			local abs = track.AbsolutePosition
			local size = track.AbsoluteSize
			local a = math.clamp((lastX - abs.X) / math.max(1, size.X), 0, 1)
			local v = minV + a * (maxV - minV)
			v = math.floor(v / step + 0.5) * step
			setValue(math.clamp(v, minV, maxV))
		end)
		hit.InputEnded:Connect(function(input)
			if not dragging then return end
			local ut = input.UserInputType
			if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
			if dragInput ~= nil and input ~= dragInput then return end
			dragging = false
			dragInput = nil
			if scrollParent then pcall(function() scrollParent.ScrollingEnabled = true end) end
			saveConfig()
		end)
		row.MouseEnter:Connect(function()
			row.BackgroundColor3 = DSHGui.Theme.cardHover
			row.BackgroundTransparency = 0.15
			st.Transparency = 0.05
			knobStroke.Transparency = 0
		end)
		row.MouseLeave:Connect(function()
			row.BackgroundColor3 = DSHGui.Theme.card
			row.BackgroundTransparency = 0.1
			st.Transparency = 0.2
		end)
		DSHState.controlRegistry[#DSHState.controlRegistry + 1] = refresh
	end

	local function makeSelector(parent, labelText, optionsGetter, getter, setter, order)
		local row = Instance.new("TextButton")
		row.Text = ""
		row.Size = UDim2.new(1, 0, 0, compact and 40 or 60)
		row.BackgroundColor3 = DSHGui.Theme.card
		row.BackgroundTransparency = 0.1
		row.AutoButtonColor = false
		row.LayoutOrder = order
		row.ZIndex = 10
		row.Parent = parent
		DSHGui.makeCorner(row, compact and 8 or 10)
		local st = DSHGui.makeStroke(row, DSHGui.Theme.borderSoft, 1, 0.2)

		local lbl = Instance.new("TextLabel")
		lbl.Text = labelText
		lbl.TextColor3 = DSHGui.Theme.text
		lbl.Font = DSHGui.FONTS.med
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.BackgroundTransparency = 1
		lbl.TextSize = compact and 10 or 13
		lbl.Position = UDim2.new(0, compact and 10 or 14, 0, compact and 4 or 8)
		lbl.Size = UDim2.new(1, -24, 0, compact and 14 or 18)
		lbl.ZIndex = 11
		lbl.Parent = row

		local box = Instance.new("Frame")
		box.BackgroundColor3 = DSHGui.Theme.track
		box.BorderSizePixel = 0
		box.Position = UDim2.new(0, compact and 10 or 14, 0, compact and 18 or 31)
		box.Size = UDim2.new(1, compact and -20 or -28, 0, compact and 18 or 22)
		box.ZIndex = 11
		box.Parent = row
		DSHGui.makeCorner(box, 7)

		local val = Instance.new("TextLabel")
		val.TextColor3 = DSHGui.Theme.accent2
		val.Font = DSHGui.FONTS.semi
		val.TextSize = compact and 11 or 13
		val.TextXAlignment = Enum.TextXAlignment.Left
		val.TextTruncate = Enum.TextTruncate.AtEnd
		val.BackgroundTransparency = 1
		val.Position = UDim2.new(0, compact and 8 or 10, 0, 0)
		val.Size = UDim2.new(1, compact and -26 or -32, 1, 0)
		val.ZIndex = 12
		val.Parent = box

		local chevron = Instance.new("TextLabel")
		chevron.Text = "▾"
		chevron.TextColor3 = DSHGui.Theme.subtext
		chevron.Font = DSHGui.FONTS.bold
		chevron.TextSize = compact and 11 or 13
		chevron.TextXAlignment = Enum.TextXAlignment.Center
		chevron.BackgroundTransparency = 1
		chevron.Position = UDim2.new(1, compact and -20 or -24, 0, 0)
		chevron.Size = UDim2.new(0, compact and 16 or 18, 1, 0)
		chevron.ZIndex = 12
		chevron.Parent = box

		local function refresh()
			local cur = getter()
			val.Text = (cur == nil or cur == "") and "Auto" or tostring(cur)
		end
		refresh()

		local picker, pickerRebuild, searchBox = nil, nil, nil
		local function closePicker()
			if picker then picker.Visible = false end
			if searchBox then pcall(function() searchBox:ReleaseFocus() end) end
		end
		local function openPicker()
			if not picker then
				picker = Instance.new("Frame")
				picker.Name = "CountryPicker"
				picker.Size = UDim2.new(1, 0, 1, 0)
				picker.BackgroundTransparency = 1
				picker.ZIndex = 200
				picker.Parent = screenGui

				local dim = Instance.new("TextButton")
				dim.Text = ""
				dim.AutoButtonColor = false
				dim.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
				dim.BackgroundTransparency = 0.45
				dim.BorderSizePixel = 0
				dim.Size = UDim2.new(1, 0, 1, 0)
				dim.ZIndex = 200
				dim.Parent = picker
				dim.Activated:Connect(closePicker)

				local card = Instance.new("Frame")
				card.Active = true
				card.AnchorPoint = Vector2.new(0.5, 0.5)
				card.Position = UDim2.new(0.5, 0, 0.5, 0)
				local cw = compact and math.max(220, math.min(viewport.X - 24, 360)) or 420
				local ch = compact and math.max(200, math.min(viewport.Y - 110, 340)) or 460
				card.Size = UDim2.new(0, math.min(cw, compact and 360 or 420), 0, math.min(ch, compact and 340 or 460))
				if compact then
					card.AnchorPoint = Vector2.new(0.5, 0)
					card.Position = UDim2.new(0.5, 0, 0, 10)
				end
				card.BackgroundColor3 = Color3.fromRGB(15, 19, 30)
				card.BorderSizePixel = 0
				card.ZIndex = 201
				card.Parent = picker
				DSHGui.makeCorner(card, 14)
				DSHGui.makeStroke(card, DSHGui.Theme.border, 1, 0.1)
				DSHGui.makeGradient(card, Color3.fromRGB(17, 22, 35), Color3.fromRGB(9, 12, 19), 115)

				local title = Instance.new("TextLabel")
				title.Text = labelText
				title.Font = DSHGui.FONTS.bold
				title.TextSize = compact and 13 or 15
				title.TextColor3 = DSHGui.Theme.text
				title.TextXAlignment = Enum.TextXAlignment.Left
				title.BackgroundTransparency = 1
				title.Position = UDim2.new(0, compact and 12 or 16, 0, compact and 8 or 12)
				title.Size = UDim2.new(1, -64, 0, compact and 18 or 20)
				title.ZIndex = 202
				title.Parent = card

				local closeB = Instance.new("TextButton")
				closeB.Text = "×"
				closeB.Font = DSHGui.FONTS.bold
				closeB.TextSize = compact and 15 or 18
				closeB.TextColor3 = DSHGui.Theme.subtext
				closeB.BackgroundColor3 = DSHGui.Theme.card
				closeB.BorderSizePixel = 0
				closeB.AutoButtonColor = false
				closeB.Position = UDim2.new(1, compact and -34 or -42, 0, compact and 6 or 10)
				closeB.Size = UDim2.new(0, compact and 26 or 30, 0, compact and 26 or 30)
				closeB.ZIndex = 203
				closeB.Parent = card
				DSHGui.makeCorner(closeB, 8)
				closeB.Activated:Connect(closePicker)

				searchBox = Instance.new("TextBox")
				searchBox.Text = ""
				searchBox.PlaceholderText = "Search country..."
				searchBox.ClearTextOnFocus = false
				searchBox.Font = DSHGui.FONTS.reg
				searchBox.TextSize = compact and 11 or 13
				searchBox.TextColor3 = DSHGui.Theme.text
				searchBox.PlaceholderColor3 = DSHGui.Theme.muted
				searchBox.TextXAlignment = Enum.TextXAlignment.Left
				searchBox.BackgroundColor3 = DSHGui.Theme.track
				searchBox.BorderSizePixel = 0
				searchBox.Position = UDim2.new(0, compact and 12 or 16, 0, compact and 38 or 44)
				searchBox.Size = UDim2.new(1, compact and -24 or -32, 0, compact and 26 or 32)
				searchBox.ZIndex = 203
				searchBox.Parent = card
				DSHGui.makeCorner(searchBox, 8)
				local pad = Instance.new("UIPadding")
				pad.PaddingLeft = UDim.new(0, 10)
				pad.PaddingRight = UDim.new(0, 10)
				pad.Parent = searchBox

				local list = Instance.new("ScrollingFrame")
				list.Position = UDim2.new(0, compact and 12 or 16, 0, compact and 70 or 86)
				list.Size = UDim2.new(1, compact and -24 or -32, 1, compact and -82 or -102)
				list.BackgroundTransparency = 1
				list.BorderSizePixel = 0
				list.ScrollBarThickness = 4
				list.ScrollBarImageColor3 = DSHGui.Theme.accent
				list.AutomaticCanvasSize = Enum.AutomaticSize.Y
				list.CanvasSize = UDim2.new(0, 0, 0, 0)
				list.ZIndex = 203
				list.Parent = card
				local ll = Instance.new("UIListLayout")
				ll.Padding = UDim.new(0, compact and 4 or 6)
				ll.SortOrder = Enum.SortOrder.LayoutOrder
				ll.Parent = list

				local rows = {}
				local function rebuild()
					for _, r in ipairs(rows) do r:Destroy() end
					rows = {}
					local query = string.lower(searchBox.Text or "")
					local options = optionsGetter()
					if type(options) ~= "table" then options = { "Auto" } end
					local cur = getter()
					local curName = (cur == nil or cur == "") and "Auto" or tostring(cur)
					local idx = 0
					for _, name in ipairs(options) do
						if query == "" or DeepSeekCountryMatches(name, query) then
							idx += 1
							local selected = (name == curName)
							local rb = Instance.new("TextButton")
							rb.Text = ""
							rb.LayoutOrder = idx
							rb.Size = UDim2.new(1, -8, 0, compact and 30 or 36)
							rb.BackgroundColor3 = selected and DSHGui.Theme.navActive or DSHGui.Theme.card
							rb.BackgroundTransparency = 0.08
							rb.AutoButtonColor = false
							rb.ZIndex = 204
							rb.Parent = list
							DSHGui.makeCorner(rb, 8)
							local rl = Instance.new("TextLabel")
							rl.Text = name
							rl.Font = selected and DSHGui.FONTS.semi or DSHGui.FONTS.med
							rl.TextSize = compact and 11 or 13
							rl.TextColor3 = selected and DSHGui.Theme.accent2 or DSHGui.Theme.text
							rl.TextXAlignment = Enum.TextXAlignment.Left
							rl.TextTruncate = Enum.TextTruncate.AtEnd
							rl.BackgroundTransparency = 1
							rl.Position = UDim2.new(0, 12, 0, 0)
							rl.Size = UDim2.new(1, -24, 1, 0)
							rl.ZIndex = 205
							rl.Parent = rb
							rb.Activated:Connect(function()
								if name == "Auto" then setter("") else setter(name) end
								refresh()
								saveConfig()
								closePicker()
							end)
							rows[#rows + 1] = rb
						end
					end
					if #rows == 0 then
						local empty = Instance.new("TextLabel")
						empty.Text = "No countries found"
						empty.Font = DSHGui.FONTS.reg
						empty.TextSize = 12
						empty.TextColor3 = DSHGui.Theme.muted
						empty.BackgroundTransparency = 1
						empty.Size = UDim2.new(1, -8, 0, 32)
						empty.LayoutOrder = 1
						empty.ZIndex = 204
						empty.Parent = list
						rows[1] = empty
					end
					pcall(function() list.CanvasPosition = Vector2.new(0, 0) end)
				end
				pickerRebuild = rebuild
				searchBox:GetPropertyChangedSignal("Text"):Connect(function() rebuild() end)
			end
			picker.Parent = screenGui
			picker.Visible = true
			if searchBox then searchBox.Text = "" end
			if pickerRebuild then pickerRebuild() end
			pcall(function() searchBox:CaptureFocus() end)
		end

		row.Activated:Connect(function()
			if picker and picker.Visible then closePicker() else openPicker() end
		end)
		row.MouseEnter:Connect(function()
			row.BackgroundColor3 = DSHGui.Theme.cardHover
			row.BackgroundTransparency = 0.15
			st.Transparency = 0.05
		end)
		row.MouseLeave:Connect(function()
			row.BackgroundColor3 = DSHGui.Theme.card
			row.BackgroundTransparency = 0.1
			st.Transparency = 0.2
		end)
		DSHState.controlRegistry[#DSHState.controlRegistry + 1] = refresh
	end

	local function makeButton(parent, labelText, iconName, primary, onClick, order)
		local b = Instance.new("TextButton")
		b.Text = ""
		b.Size = UDim2.new(1, 0, 0, compact and 30 or 42)
		b.LayoutOrder = order
		b.BackgroundColor3 = primary and Color3.fromRGB(255, 255, 255) or DSHGui.Theme.card
		b.BackgroundTransparency = 0.08
		b.AutoButtonColor = false
		b.ZIndex = 11
		b.Parent = parent
		DSHGui.makeCorner(b, compact and 8 or 10)
		local st = DSHGui.makeStroke(b, primary and DSHGui.Theme.accent or DSHGui.Theme.borderSoft, 1, 0.2)
		if primary then DSHGui.makeGradient(b, DSHGui.Theme.accent, DSHGui.Theme.violet, 20) end

		local iconSize = compact and 11 or 16
		local icon = DSHGui.makeIcon(b, iconName, iconSize, primary and Color3.fromRGB(255, 255, 255) or DSHGui.Theme.subtext, 12)
		icon.Position = UDim2.new(0, compact and 8 or 14, 0.5, -iconSize / 2)

		local lbl = Instance.new("TextLabel")
		lbl.Text = labelText
		lbl.TextColor3 = DSHGui.Theme.text
		lbl.Font = DSHGui.FONTS.semi
		lbl.TextSize = compact and 10 or 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.new(0, compact and 24 or 40, 0, 0)
		lbl.Size = UDim2.new(1, compact and -30 or -52, 1, 0)
		lbl.ZIndex = 12
		lbl.Parent = b

		b.MouseEnter:Connect(function()
			b.BackgroundTransparency = 0
			st.Transparency = 0
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundTransparency = 0.08
			st.Transparency = 0.2
		end)
		b.Activated:Connect(function()
			local msg = onClick()
			if type(msg) == "string" and msg ~= "" then
				lbl.Text = msg
				task.delay(1.3, function()
					if b.Parent then lbl.Text = labelText end
				end)
			end
		end)
		return b
	end

	local function makeInfoCard(parent, iconName, titleText, bodyText, order)
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, 0)
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.BackgroundColor3 = DSHGui.Theme.card
		card.BackgroundTransparency = 0.1
		card.LayoutOrder = order
		card.ZIndex = 10
		card.Parent = parent
		DSHGui.makeCorner(card, 12)
		DSHGui.makeStroke(card, DSHGui.Theme.borderSoft, 1, 0.2)
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, compact and 6 or 14)
		pad.PaddingBottom = UDim.new(0, compact and 6 or 14)
		pad.PaddingLeft = UDim.new(0, compact and 6 or 14)
		pad.PaddingRight = UDim.new(0, compact and 6 or 14)
		pad.Parent = card
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, compact and 4 or 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = card

		local head = Instance.new("Frame")
		head.Size = UDim2.new(1, 0, 0, compact and 16 or 20)
		head.BackgroundTransparency = 1
		head.LayoutOrder = 1
		head.ZIndex = 11
		head.Parent = card

		local icon = DSHGui.makeIcon(head, iconName, compact and 13 or 16, DSHGui.Theme.accent2, 12)
		icon.Position = UDim2.new(0, 0, 0.5, compact and -6.5 or -8)

		local t = Instance.new("TextLabel")
		t.Text = titleText
		t.Font = DSHGui.FONTS.semi
		t.TextSize = compact and 10 or 13
		t.TextColor3 = DSHGui.Theme.text
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.BackgroundTransparency = 1
		t.Position = UDim2.new(0, compact and 20 or 24, 0, 0)
		t.Size = UDim2.new(1, compact and -20 or -24, 1, 0)
		t.ZIndex = 12
		t.Parent = head

		local bodyLbl = Instance.new("TextLabel")
		bodyLbl.Text = bodyText
		bodyLbl.Font = DSHGui.FONTS.reg
		bodyLbl.TextSize = compact and 9 or 12
		bodyLbl.TextColor3 = DSHGui.Theme.subtext
		bodyLbl.TextWrapped = true
		bodyLbl.TextXAlignment = Enum.TextXAlignment.Left
		bodyLbl.TextYAlignment = Enum.TextYAlignment.Top
		bodyLbl.BackgroundTransparency = 1
		bodyLbl.Size = UDim2.new(1, 0, 0, 0)
		bodyLbl.AutomaticSize = Enum.AutomaticSize.Y
		bodyLbl.LayoutOrder = 2
		bodyLbl.ZIndex = 11
		bodyLbl.Parent = card
		return card
	end

	-- ========================================================================
	-- Tab: Automation
	-- ========================================================================
	local autoTab = tabFrames.Auto
	local autoOrder = 0
	local function nextAuto() autoOrder += 1; return autoOrder end

	makeSection(autoTab, "Presets", nextAuto())
	local presetDefs = {
		{ name = "Classic",    title = "Classic",    desc = "Balanced growth",  icon = "scale" },
		{ name = "Normal",     title = "Normal",     desc = "All-round setup",  icon = "sliders-horizontal" },
		{ name = "Aggressive", title = "Aggressive", desc = "Total war",        icon = "flame" },
		{ name = "Money",      title = "Money",      desc = "Economy first",    icon = "coins" },
		{ name = "Naval",      title = "Naval",      desc = "Fleet & landings", icon = "shield" },
	}
	local presetCols = compact and 1 or 2
	local presetH = compact and 36 or 56
	local presetRow = Instance.new("Frame")
	presetRow.BackgroundTransparency = 1
	presetRow.LayoutOrder = nextAuto()
	presetRow.ZIndex = 10
	presetRow.Parent = autoTab
	local presetLayout = Instance.new("UIGridLayout")
	presetLayout.CellSize = UDim2.new(1 / presetCols, -8 * (presetCols - 1) / presetCols, 0, presetH)
	presetLayout.CellPadding = UDim2.new(0, compact and 5 or 8, 0, compact and 5 or 8)
	presetLayout.SortOrder = Enum.SortOrder.LayoutOrder
	presetLayout.Parent = presetRow
	local presetRows = math.ceil(#presetDefs / presetCols)
	presetRow.Size = UDim2.new(1, 0, 0, presetRows * presetH + (presetRows - 1) * (compact and 5 or 8))
	for i, p in ipairs(presetDefs) do
		local b = Instance.new("TextButton")
		b.Text = ""
		b.LayoutOrder = i
		b.BackgroundColor3 = DSHGui.Theme.card
		b.BackgroundTransparency = 0.1
		b.AutoButtonColor = false
		b.ZIndex = 11
		b.Parent = presetRow
		DSHGui.makeCorner(b, compact and 8 or 12)
		local st = DSHGui.makeStroke(b, DSHGui.Theme.borderSoft, 1, 0.2)
		local grad = DSHGui.makeGradient(b, DSHGui.Theme.accent, DSHGui.Theme.violet, 20)
		grad.Enabled = false

		local icon = DSHGui.makeIcon(b, p.icon, compact and 12 or 18, DSHGui.Theme.subtext, 12)
		icon.Position = UDim2.new(0, compact and 8 or 12, 0, compact and 5 or 10)

		local t = Instance.new("TextLabel")
		t.Text = p.title
		t.Font = DSHGui.FONTS.bold
		t.TextSize = compact and 10 or 13
		t.TextColor3 = DSHGui.Theme.text
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.BackgroundTransparency = 1
		t.Position = UDim2.new(0, compact and 26 or 38, 0, compact and 4 or 7)
		t.Size = UDim2.new(1, compact and -32 or -46, 0, compact and 14 or 16)
		t.ZIndex = 12
		t.Parent = b

		local d = Instance.new("TextLabel")
		d.Text = p.desc
		d.Font = DSHGui.FONTS.reg
		d.TextSize = compact and 8 or 10
		d.TextColor3 = DSHGui.Theme.muted
		d.TextXAlignment = Enum.TextXAlignment.Left
		d.TextTruncate = Enum.TextTruncate.AtEnd
		d.BackgroundTransparency = 1
		d.Position = UDim2.new(0, compact and 8 or 12, 0, compact and 20 or 31)
		d.Size = UDim2.new(1, -20, 0, compact and 12 or 14)
		d.ZIndex = 12
		d.Parent = b

		local hovered = false
		local function refresh()
			local active = Config.Preset == p.name
			local custom = type(Config.PresetValues) == "table" and Config.PresetValues[p.name] or nil
			d.Text = (type(custom) == "table" and next(custom) ~= nil) and (p.desc .. " · edited") or p.desc
			grad.Enabled = active
			if active then
				b.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				b.BackgroundTransparency = 0.84
				st.Color = DSHGui.Theme.accent
				st.Transparency = 0.25
				t.TextColor3 = Color3.fromRGB(255, 255, 255)
				d.TextColor3 = DSHGui.Theme.accent2
				DSHGui.setIconColor(icon, Color3.fromRGB(255, 255, 255))
			else
				b.BackgroundColor3 = hovered and DSHGui.Theme.cardHover or DSHGui.Theme.card
				b.BackgroundTransparency = 0.1
				st.Color = DSHGui.Theme.borderSoft
				st.Transparency = 0.2
				t.TextColor3 = DSHGui.Theme.text
				d.TextColor3 = DSHGui.Theme.muted
				DSHGui.setIconColor(icon, DSHGui.Theme.subtext)
			end
		end
		refresh()
		b.MouseEnter:Connect(function() hovered = true; refresh() end)
		b.MouseLeave:Connect(function() hovered = false; refresh() end)
		b.Activated:Connect(function()
			Config.Preset = p.name
			local preset = getPresetValues(p.name)
			for k, v in pairs(preset) do Config[k] = v end
			for _, fn in pairs(DSHState.controlRegistry) do pcall(fn) end
			saveConfig()
		end)
		DSHState.controlRegistry[#DSHState.controlRegistry + 1] = refresh
		DSHState.presetCardRefreshers[#DSHState.presetCardRefreshers + 1] = refresh
	end

	makeInfoCard(autoTab, "sliders-horizontal", "Editable presets", "Tap a preset to apply all of its settings at once. Each preset remembers your edits: change any slider or switch while it is active and the change is saved into that preset — tap the preset again and your customized version comes back. Reset preset edits in Config restores the defaults.", nextAuto())

	makeSection(autoTab, "Modules", nextAuto())
	local gridCols = compact and 1 or 2
	local toggleH = compact and 30 or 42
	local toggleGrid = Instance.new("Frame")
	toggleGrid.BackgroundTransparency = 1
	toggleGrid.LayoutOrder = nextAuto()
	toggleGrid.ZIndex = 10
	toggleGrid.Parent = autoTab
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(1 / gridCols, -8 * (gridCols - 1) / gridCols, 0, toggleH)
	gridLayout.CellPadding = UDim2.new(0, compact and 5 or 8, 0, compact and 5 or 8)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = toggleGrid
	local toggleDefs = {
		{ "Auto Country", "AutoCountry" },
		{ "Auto Production", "AutoProduction" },
		{ "Auto Research", "AutoResearch" },
		{ "Research Focus", "ResearchFocus" },
		{ "Auto Government", "AutoGovernment" },
		{ "Auto Policies", "AutoPolicies" },
		{ "Auto Stability", "AutoStability" },
		{ "Auto Diplomacy", "AutoDiplomacy" },
		{ "Auto Army", "AutoArmy" },
		{ "Auto Army Groups", "AutoArmyGroups" },
		{ "Auto Cities", "AutoCities" },
		{ "Auto Operations", "AutoOperations" },
		{ "Auto Generals", "AutoGenerals" },
		{ "Auto Navy", "AutoNavy" },
		{ "Auto Fleets", "AutoFleets" },
		{ "Auto Airforce", "AutoAirforce" },
		{ "Auto Tile Projects", "AutoTileProjects" },
		{ "Auto Strikes", "AutoStrikes" },
		{ "Auto Missiles", "AutoMissiles" },
		{ "Auto Daily", "AutoDaily" },
		{ "Auto Alliance", "AutoAlliance" },
		{ "Accept Alliances", "AutoAcceptAlliance" },
		{ "Respect My Diplomacy", "RespectManualDiplomacy" },
		{ "Auto Defend Coast", "AutoDefendCoast" },
		{ "Auto Hunt Fleets", "AutoHuntFleets" },
		{ "Auto Save Research", "AutoSaveResearch" },
		{ "Auto Squads", "AutoSquads" },
	}
	local toggleRows = math.ceil(#toggleDefs / gridCols)
	toggleGrid.Size = UDim2.new(1, 0, 0, toggleRows * toggleH + (toggleRows - 1) * 8)
	for i, item in ipairs(toggleDefs) do
		local key = item[2]
		makeToggle(toggleGrid, item[1], function() return Config[key] end, function(v) Config[key] = v end, i)
	end

	-- ========================================================================
	-- Tab: General
	-- ========================================================================
	local genTab = tabFrames.General
	local genOrder = 0
	local function nextGen() genOrder += 1; return genOrder end

	makeSection(genTab, "Diplomacy & Budget", nextGen())
	makeSlider(genTab, "Aggression", 0, 100, 1, function() return Config.Aggression end, function(v) Config.Aggression = v end, nextGen(), function(v) return tostring(math.floor(v + 0.5)) end)
	makeSlider(genTab, "Reserve Money", 0, 200000, 5000, function() return Config.ReserveMoney end, function(v) Config.ReserveMoney = v end, nextGen(), function(v) return "$" .. DSHUtil.fmtShort(v) end)
	makeSlider(genTab, "Target Daily Profit", 0, 5000, 100, function() return Config.MoneyMargin end, function(v) Config.MoneyMargin = v end, nextGen(), function(v) return "+$" .. DSHUtil.fmtShort(v) end)
	makeSlider(genTab, "Army Budget Share", 0, 100, 1, function() return Config.ArmyBudgetShare end, function(v) Config.ArmyBudgetShare = v end, nextGen(), DSHGui.pctText)
	makeSlider(genTab, "Research Share", 0, 100, 1, function() return Config.ResearchShare end, function(v) Config.ResearchShare = v end, nextGen(), DSHGui.pctText)
	makeSlider(genTab, "War Target Threshold", 0, 100, 1, function() return Config.WarTargetThreshold end, function(v) Config.WarTargetThreshold = v end, nextGen(), function(v) return tostring(math.floor(v + 0.5)) end)

	-- ========================================================================
	-- Tab: Economy
	-- ========================================================================
	local ecoTab = tabFrames.Economy
	local ecoOrder = 0
	local function nextEco() ecoOrder += 1; return ecoOrder end

	makeSection(ecoTab, "Industry", nextEco())
	makeSlider(ecoTab, "Factory Share", 0, 100, 1, function() return Config.FactoryShare end, function(v) Config.FactoryShare = v end, nextEco(), DSHGui.pctText)
	makeToggle(ecoTab, "Use Custom Production", function() return Config.UseCustomProduction end, function(v) Config.UseCustomProduction = v end, nextEco())
	makeSlider(ecoTab, "Infantry Equipment", 0, 100, 1, function() return Config.ProdInfantry end, function(v) Config.ProdInfantry = v end, nextEco(), DSHGui.pctText)
	makeSlider(ecoTab, "Tank Parts", 0, 100, 1, function() return Config.ProdTank end, function(v) Config.ProdTank = v end, nextEco(), DSHGui.pctText)
	makeSlider(ecoTab, "Anti-Tank", 0, 100, 1, function() return Config.ProdAntiTank end, function(v) Config.ProdAntiTank = v end, nextEco(), DSHGui.pctText)
	makeSlider(ecoTab, "Fuel", 0, 100, 1, function() return Config.ProdFuel end, function(v) Config.ProdFuel = v end, nextEco(), DSHGui.pctText)
	makeSlider(ecoTab, "Consumer Goods", 0, 100, 1, function() return Config.ProdConsumer end, function(v) Config.ProdConsumer = v end, nextEco(), DSHGui.pctText)

	-- ========================================================================
	-- Tab: Military
	-- ========================================================================
	local milTab = tabFrames.Military
	local milOrder = 0
	local function nextMil() milOrder += 1; return milOrder end

	makeSection(milTab, "Army Composition", nextMil())
	makeSlider(milTab, "Infantry Ratio", 0, 100, 1, function() return Config.RatioInfantry end, function(v) Config.RatioInfantry = v end, nextMil(), DSHGui.pctText)
	makeSlider(milTab, "Tank Ratio", 0, 100, 1, function() return Config.RatioTanks end, function(v) Config.RatioTanks = v end, nextMil(), DSHGui.pctText)
	makeSlider(milTab, "Anti-Tank Ratio", 0, 100, 1, function() return Config.RatioAntiTank end, function(v) Config.RatioAntiTank = v end, nextMil(), DSHGui.pctText)
	makeSlider(milTab, "Attack Group Size", 1, 5, 1, function() return Config.SquadSize end, function(v) Config.SquadSize = v end, nextMil(), function(v) return tostring(math.floor(v + 0.5)) end)
	makeSection(milTab, "Navy & Air", nextMil())
	makeSlider(milTab, "Navy Share", 0, 100, 1, function() return Config.NavyShare end, function(v) Config.NavyShare = v end, nextMil(), DSHGui.pctText)
	makeSlider(milTab, "Air Share", 0, 100, 1, function() return Config.AirShare end, function(v) Config.AirShare = v end, nextMil(), DSHGui.pctText)
	makeInfoCard(milTab, "swords", "Division Behavior", "Every ready division attacks an enemy tile or unit next to it — from any tile it stands on. Without an enemy nearby it takes one step along the shortest land route to the nearest front. A division that is already moving is re-routed the moment an enemy appears next to it or a better target shows up.", nextMil())

	-- ========================================================================
	-- Tab: Diplomacy
	-- ========================================================================
	local dipTab = tabFrames.Diplomacy
	local dipOrder = 0
	local function nextDip() dipOrder += 1; return dipOrder end

	makeSection(dipTab, "War Target", nextDip())
	makeSelector(dipTab, "Attack country", function()
		local options = { "Auto" }
		local me = getMyCountry()
		local list = {}
		local colorCount = {}
		local cache = DSHMap.getMapCache()
		for _, t in ipairs(cache.tiles) do
			if not DSHMap.isSea(t) then
				local h = DSHMap.tileColorHex(t)
				if h ~= "" then colorCount[h] = (colorCount[h] or 0) + 1 end
			end
		end
		for name, obj in pairs(DSHMap.countryByName) do
			if obj and DSHUtil.getAttr(obj, "isDead") ~= true and (not me or name ~= me.Name)
				and (DSHUtil.getAttr(obj, "tileCount", 0) or 0) > 0 then
				local col = DSHUtil.getAttr(obj, "color")
				local hex = typeof(col) == "Color3" and col:ToHex() or nil
				if hex and (colorCount[hex] or 0) > 0 then list[#list + 1] = name end
			end
		end
		table.sort(list)
		for _, name in ipairs(list) do options[#options + 1] = name end
		return options
	end, function() return Config.TargetCountry end, function(v) Config.TargetCountry = v end, nextDip())
	makeToggle(dipTab, "Prepare for War", function() return Config.PrepareWar ~= false end, function(v) Config.PrepareWar = v end, nextDip())
	makeInfoCard(dipTab, "swords", "How the War Target works", "Tap Attack country to open the country list and use the search box to find a country quickly (or leave Auto). The bot justifies war on it, builds up its divisions until the army is stronger than the target, lines divisions up on the target's border and builds forts there. When the justification is ready and the army is big enough it declares war and attacks.", nextDip())
	makeInfoCard(dipTab, "handshake", "Automated Diplomacy", "• Justifies wars and declares them as soon as the justification is ready\n• Respects your manual diplomacy (Respect My Diplomacy): never stops wars you started yourself and never re-allies countries you rejected or removed from allies\n• Accepts alliance offers only when Accept Alliances is on (Auto tab), except from the war target or a country we are preparing against — and never allies the war target automatically\n• Calls allies to war\n• Sends peace offers when losing (only in wars the bot started itself)\n• Forms countries when requirements are met\n• Runs operations: propaganda, party funding, coups", nextDip())
	makeInfoCard(dipTab, "flag", "War Preparation", "With Prepare for War on (Diplomacy tab), the bot picks a target at peace and lines most of the army (about 60%) along the target's border; the rest guard other fronts, with more guards next to stronger neighbours. It builds border forts, forward airfields and ships, and starts the war justification only when enough divisions are actually standing on the target border. With the switch off there is no preparation phase.", nextDip())

	-- ========================================================================
	-- Tab: Config
	-- ========================================================================
	local cfgTab = tabFrames.Config
	local cfgOrder = 0
	local function nextCfg() cfgOrder += 1; return cfgOrder end

	makeSection(cfgTab, "Configuration", nextCfg())
	makeButton(cfgTab, "Save config", "save", true, function()
		if saveConfig() then return "Saved" end
		return "No file access"
	end, nextCfg())
	makeButton(cfgTab, "Load config", "folder-open", false, function()
		if loadConfig() then return "Loaded" end
		return "File not found"
	end, nextCfg())
	makeButton(cfgTab, "Reset to preset", "rotate-ccw", false, function()
		local preset = getPresetValues(Config.Preset)
		for k, v in pairs(preset) do Config[k] = v end
		for _, fn in pairs(DSHState.controlRegistry) do pcall(fn) end
		saveConfig()
		return "Reset done"
	end, nextCfg())
	makeButton(cfgTab, "Reset preset edits", "rotate-ccw", false, function()
		Config.PresetValues = {}
		for k, v in pairs(CONFIG_DEFAULTS) do
			if k ~= "Preset" and k ~= "PresetValues" and k ~= "TargetCountry" and k ~= "AllianceBlocklist" then Config[k] = v end
		end
		local preset = getPresetValues(Config.Preset)
		for k, v in pairs(preset) do Config[k] = v end
		for _, fn in pairs(DSHState.controlRegistry) do pcall(fn) end
		saveConfig()
		return "Presets reset"
	end, nextCfg())
	makeButton(cfgTab, "Allow blocked alliances", "handshake", false, function()
		Config.AllianceBlocklist = {}
		saveConfig()
		return "Allowed"
	end, nextCfg())
	makeInfoCard(cfgTab, "settings-2", "Config File", "Settings are stored in DeepSeekHubConfig.json and loaded automatically on the next launch. Countries you rejected or removed from allies are kept in an alliance blocklist: Respect My Diplomacy (Auto tab) stops the bot from allying them automatically, and Allow blocked alliances clears that list.", nextCfg())

	-- ========================================================================
	-- Tab: About
	-- ========================================================================
	local aboutTab = tabFrames.About
	local aboutOrder = 0
	local function nextAbout() aboutOrder += 1; return aboutOrder end

	makeInfoCard(aboutTab, "info", "DeepSeek Hub V1", "Autonomous assistant for Conquer The World.\n\n• Auto country selection, economy, research, laws and stability\n• Army: recruitment, groups, generals and manual division control\n• Navy, fleets, airforce, strikes and missiles\n• Diplomacy, operations and daily reward", nextAbout())
	makeInfoCard(aboutTab, "zap", "What's new in V1", "• Reactive coast defence: when an enemy fleet with loaded transports reaches our coast, the nearest healthy divisions rush to the beach tile and hold it\n• Auto tab presets are now a grid with five ready-made setups: Classic, Normal (all-round), Aggressive, Money and Naval (fleet & landings) — one tap applies everything\n• Every setting stays editable in the tabs, and new reaction switches let you choose what the bot does automatically: Auto Defend Coast, Auto Hunt Fleets, Auto Save Research\n• Debug string shows react=coast:<tile>x<N> while defenders are responding to a landing\n• Presets are editable: change any slider or switch while a preset is active and that preset remembers it — Reset preset edits in Config restores the defaults\n• War Target is chosen from a country list with search: tap Attack country, type a name, tap the country\n• Mobile layout: horizontal tab bar, compact rows and 2-column grids on phones, resize grip in the bottom-right corner, slider drag no longer scrolls the page\n• Window drag now works only from the grip handle (top-left), so buttons and titles no longer move the panel\n• Squad tactics: divisions form kill teams (2-5, Attack Group Size in Military) that gather around one enemy tile and attack it together; targets prefer weak defenders, urban tiles and enemy cities\n• Stacked divisions each receive orders, naval landings send 2-4 divisions together and landings attack in pairs; Auto Squads toggle in Auto tab\n• Multi-beach landings: loaded transports pick different enemy beaches (enemy cities and capitals first, then shores far from the beaches already chosen) instead of all sailing to one shore\n• Airforce: planes are built faster during war and preparation (Air Share), basic air techs are researched earlier, the first airfield is built automatically, forward airfields near the front get priority and upgrades, and planes strike only air regions their range can reach (enemy units, cities, capitals or transports near our coast) — 70% of planes from up to two airfields per strike, nukes on Bomber II\n• Preparation before war: at peace the bot picks a war target (your War Target or the best neighbour), spreads divisions over all our borders and coasts as guard posts (instead of marching everyone to one front), builds border forts, forward airfields and ships — and starts the war justification only when the army and guard posts are ready\n• Divisions move at any time, not only at war — but only when needed: they march to the prepared front, stop once enough troops are in position and stay put instead of shuffling\n• Prepare for War switch in Diplomacy tab: on = the bot picks a target and prepares (front staging, forts, forward airfields, ships) before justifying war; off = no preparation, war starts without staging\n• War Target list shows only countries present on the current map; targets without a land border are staged on the nearest coast for a naval landing\n• War preparation really stages the army: about 60% of divisions line up on the target's border before the justification starts, while the rest guard every other front — the stronger a neighbour, the more guard posts are placed on its border\n• Alliance requests no longer ruin the war target: offers from the target or a country being justified are ignored, Auto Alliance never targets them, and a new Accept Alliances switch (Auto tab) controls incoming offers\n• Transport ships are used much more often: up to 8 divisions embark, bigger transport cap, savings for transports, faster loading and port exits\n• Respects manual diplomacy: wars you started yourself are never ended by the bot (no peace offers and no accepted peace deals), countries you rejected or removed from allies are not re-allied automatically — Accept Alliances is off by default, Respect My Diplomacy is on, and Allow blocked alliances in Config clears the blocklist", nextAbout())
	makeInfoCard(aboutTab, "shield", "Credits", "Icons by Lucide (lucide.dev) — ISC License, free for personal and commercial use, no attribution required.\n\nDeepSeek Hub V1 · AutoGame for Conquer The World", nextAbout())

	TweenService:Create(statusDot, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.6 }):Play()

	selectTab("Auto")

	-- ========================================================================
	-- Window controls: collapse into a draggable mini bar, expand, drag
	-- (mouse + touch, clamped to the screen on any device)
	-- ========================================================================
	local PILL_W = compact and math.clamp(viewport.X - 24, 150, 190) or math.clamp(viewport.X - 48, 190, 232)
	local PILL_H = compact and 34 or 48
	local pill = Instance.new("Frame")
	pill.Name = "MiniBar"
	pill.Active = true
	pill.Size = UDim2.new(0, PILL_W, 0, PILL_H)
	pill.Position = host.Position
	pill.BackgroundColor3 = Color3.fromRGB(15, 19, 30)
	pill.BackgroundTransparency = 0.04
	pill.BorderSizePixel = 0
	pill.Visible = false
	pill.ZIndex = 50
	pill.Parent = screenGui
	DSHGui.makeCorner(pill, compact and 10 or 14)
	DSHGui.makeStroke(pill, DSHGui.Theme.border, 1, 0.1)
	DSHGui.makeGradient(pill, Color3.fromRGB(15, 19, 30), Color3.fromRGB(9, 12, 19), 115)

	local pillLogo = Instance.new("Frame")
	pillLogo.Size = UDim2.new(0, compact and 22 or 28, 0, compact and 22 or 28)
	pillLogo.Position = UDim2.new(0, compact and 6 or 10, 0.5, compact and -11 or -14)
	pillLogo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	pillLogo.BorderSizePixel = 0
	pillLogo.ZIndex = 51
	pillLogo.Parent = pill
	DSHGui.makeCorner(pillLogo, compact and 7 or 8)
	DSHGui.makeGradient(pillLogo, DSHGui.Theme.accent, DSHGui.Theme.violet, 45)

	local pillLogoText = Instance.new("TextLabel")
	pillLogoText.Text = "DS"
	pillLogoText.TextColor3 = Color3.fromRGB(255, 255, 255)
	pillLogoText.Font = Enum.Font.GothamBlack
	pillLogoText.TextSize = compact and 9 or 12
	pillLogoText.BackgroundTransparency = 1
	pillLogoText.Size = UDim2.new(1, 0, 1, 0)
	pillLogoText.ZIndex = 52
	pillLogoText.Parent = pillLogo

	local pillTitle = Instance.new("TextLabel")
	pillTitle.Text = "DeepSeek Hub"
	pillTitle.TextColor3 = DSHGui.Theme.text
	pillTitle.Font = DSHGui.FONTS.bold
	pillTitle.TextSize = compact and 11 or 13
	pillTitle.TextXAlignment = Enum.TextXAlignment.Left
	pillTitle.Active = true
	pillTitle.BackgroundTransparency = 1
	pillTitle.Position = UDim2.new(0, compact and 34 or 46, 0, compact and 5 or 7)
	pillTitle.Size = UDim2.new(1, compact and -64 or -90, 0, compact and 12 or 16)
	pillTitle.ZIndex = 52
	pillTitle.Parent = pill

	local pillDot = Instance.new("Frame")
	pillDot.Size = UDim2.new(0, compact and 5 or 6, 0, compact and 5 or 6)
	pillDot.Position = UDim2.new(0, compact and 35 or 47, 0, compact and 20 or 31)
	pillDot.BackgroundColor3 = DSHGui.Theme.success
	pillDot.BorderSizePixel = 0
	pillDot.ZIndex = 52
	pillDot.Parent = pill
	DSHGui.makeCorner(pillDot, compact and 2.5 or 3)

	local pillStatus = Instance.new("TextLabel")
	pillStatus.Text = "Running"
	pillStatus.TextColor3 = DSHGui.Theme.subtext
	pillStatus.Font = DSHGui.FONTS.reg
	pillStatus.TextSize = compact and 8 or 10
	pillStatus.TextXAlignment = Enum.TextXAlignment.Left
	pillStatus.TextTruncate = Enum.TextTruncate.AtEnd
	pillStatus.BackgroundTransparency = 1
	pillStatus.Position = UDim2.new(0, compact and 42 or 57, 0, compact and 17 or 25)
	pillStatus.Size = UDim2.new(1, compact and -72 or -100, 0, compact and 10 or 14)
	pillStatus.ZIndex = 52
	pillStatus.Parent = pill
	DSHState.guiRefs.pillStatus = pillStatus
	DSHState.guiRefs.pillDot = pillDot

	local pillHint = Instance.new("TextLabel")
	pillHint.Text = "▲"
	pillHint.TextColor3 = DSHGui.Theme.subtext
	pillHint.Font = Enum.Font.GothamBold
	pillHint.TextSize = compact and 8 or 10
	pillHint.Active = true
	pillHint.BackgroundTransparency = 1
	pillHint.Position = UDim2.new(1, compact and -44 or -56, 0.5, compact and -6 or -8)
	pillHint.Size = UDim2.new(0, compact and 14 or 18, 0, compact and 12 or 16)
	pillHint.ZIndex = 52
	pillHint.Parent = pill

	local pillClose = Instance.new("TextButton")
	pillClose.Text = ""
	pillClose.AutoButtonColor = false
	pillClose.Size = UDim2.new(0, compact and 24 or 28, 0, compact and 24 or 28)
	pillClose.Position = UDim2.new(1, compact and -28 or -34, 0.5, compact and -12 or -14)
	pillClose.BackgroundColor3 = DSHGui.Theme.card
	pillClose.BackgroundTransparency = 0.4
	pillClose.ZIndex = 53
	pillClose.Parent = pill
	DSHGui.makeCorner(pillClose, compact and 7 or 9)
	local pillCloseIcon = DSHGui.makeIcon(pillClose, "x", compact and 10 or 13, DSHGui.Theme.subtext, 54)
	pillCloseIcon.Position = UDim2.new(0.5, compact and -5 or -6.5, 0.5, compact and -5 or -6.5)

	local pillDrag = Instance.new("TextButton")
	pillDrag.Name = "DragArea"
	pillDrag.Text = ""
	pillDrag.AutoButtonColor = false
	pillDrag.Size = UDim2.new(1, compact and -30 or -38, 1, 0)
	pillDrag.BackgroundTransparency = 1
	pillDrag.ZIndex = 55
	pillDrag.Active = true
	pillDrag.Parent = pill

	local minimized = false
	local animToken = 0
	local activeTween = nil
	local function clampToViewport(x, y, hw, hh)
		local margin = touchOnly and 8 or 0
		local top = touchOnly and 84 or 0
		local bottom = touchOnly and 12 or 0
		x = math.clamp(x, margin, math.max(margin, viewport.X - hw - margin))
		y = math.clamp(y, top, math.max(top, viewport.Y - hh - bottom))
		return x, y
	end

	local function setMinimized(state)
		if minimized == state then return end
		minimized = state
		animToken += 1
		local token = animToken
		if activeTween then pcall(function() activeTween:Cancel() end); activeTween = nil end
		local openW, openH = w, h
		if minimized then
			local px, py = clampToViewport(host.Position.X.Offset, host.Position.Y.Offset, PILL_W, PILL_H)
			if touchOnly and px + PILL_W > viewport.X - 56 then px = 8 end
			pill.Position = UDim2.new(0, px, 0, py)
			activeTween = TweenService:Create(host, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, PILL_W, 0, PILL_H),
				Position = UDim2.new(0, px, 0, py),
			})
			activeTween:Play()
			activeTween.Completed:Connect(function()
				if token ~= animToken then return end
				host.Visible = false
				host.Size = UDim2.new(0, openW, 0, openH)
				pill.Visible = true
			end)
		else
			local px, py = pill.Position.X.Offset, pill.Position.Y.Offset
			local ex, ey = clampToViewport(px, py, openW, openH)
			pill.Visible = false
			host.Visible = true
			host.Size = UDim2.new(0, PILL_W, 0, PILL_H)
			host.Position = UDim2.new(0, px, 0, py)
			activeTween = TweenService:Create(host, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.new(0, openW, 0, openH),
				Position = UDim2.new(0, ex, 0, ey),
			})
			activeTween:Play()
		end
	end

	local lastMinToggle = 0
	local function toggleMinimize()
		local now = os.clock()
		if now - lastMinToggle < 0.25 then return end
		lastMinToggle = now
		setMinimized(not minimized)
	end
	minBtn.Activated:Connect(function() setMinimized(true) end)
	closeBtn.Activated:Connect(function() setMinimized(true) end)
	pillClose.Activated:Connect(function()
		screenGui:Destroy()
	end)

	-- Dragging follows the pointer 1:1 (mouse or touch): the moving input object
	-- is captured on the frame and applied from UserInputService.InputChanged, so
	-- the window tracks the finger every frame instead of jumping. A tap without
	-- movement expands the mini bar again.
	local function makeDraggable(handle, target, sizeGetter, onTap)
		handle.Active = true
		local dragging = false
		local dragStart, startPos = nil, nil
		local moved = false
		handle.InputBegan:Connect(function(input)
			local ut = input.UserInputType
			if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = target.Position
		end)
		handle.InputChanged:Connect(function(input)
			if not dragging then return end
			local ut = input.UserInputType
			if ut ~= Enum.UserInputType.MouseMovement and ut ~= Enum.UserInputType.Touch then return end
			local delta = input.Position - dragStart
			if not moved and (math.abs(delta.X) > 4 or math.abs(delta.Y) > 4) then moved = true end
			if moved then
				local sw, sh = sizeGetter()
				local x, y = clampToViewport(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y, sw, sh)
				target.Position = UDim2.new(0, x, 0, y)
			end
		end)
		handle.InputEnded:Connect(function(input)
			if not dragging then return end
			local ut = input.UserInputType
			if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
			dragging = false
			if not moved and onTap then onTap() end
		end)
	end

	local headerDrag = Instance.new("Frame")
	headerDrag.Name = "HeaderDrag"
	headerDrag.Size = UDim2.new(1, -(compact and 68 or 78), 1, 0)
	headerDrag.BackgroundTransparency = 1
	headerDrag.Active = true
	headerDrag.ZIndex = 8
	headerDrag.Parent = header
	makeDraggable(headerDrag, host, function() return w, h end)
	makeDraggable(dragHandle, host, function() return w, h end)
	makeDraggable(pillDrag, pill, function() return PILL_W, PILL_H end, function() setMinimized(false) end)
	local function bindPillActivate(btn)
		if btn and (btn:IsA("TextButton") or btn:IsA("ImageButton")) then
			btn.Activated:Connect(toggleMinimize)
		end
	end
	bindPillActivate(pill)
	bindPillActivate(pillDrag)
	bindPillActivate(pillHint)
	bindPillActivate(pillTitle)
	bindPillActivate(pillLogo)
	bindPillActivate(pillDot)
	local pillTapStart = nil
	pill.InputBegan:Connect(function(input)
		local ut = input.UserInputType
		if ut == Enum.UserInputType.Touch or ut == Enum.UserInputType.MouseButton1 then pillTapStart = input.Position end
	end)
	pill.InputEnded:Connect(function(input)
		if not pillTapStart then return end
		local ut = input.UserInputType
		if ut ~= Enum.UserInputType.Touch and ut ~= Enum.UserInputType.MouseButton1 then return end
		local d = input.Position - pillTapStart
		pillTapStart = nil
		if math.abs(d.X) < 12 and math.abs(d.Y) < 12 then toggleMinimize() end
	end)
	pillDrag.InputBegan:Connect(function(input)
		local ut = input.UserInputType
		if ut == Enum.UserInputType.Touch or ut == Enum.UserInputType.MouseButton1 then pillTapStart = input.Position end
	end)
	pillDrag.InputEnded:Connect(function(input)
		if not pillTapStart then return end
		local ut = input.UserInputType
		if ut ~= Enum.UserInputType.Touch and ut ~= Enum.UserInputType.MouseButton1 then return end
		local d = input.Position - pillTapStart
		pillTapStart = nil
		if math.abs(d.X) < 12 and math.abs(d.Y) < 12 then toggleMinimize() end
	end)

	-- Resize grip in the bottom-right corner (mouse + touch)
	local resizeGrip = Instance.new("TextButton")
	resizeGrip.Name = "ResizeGrip"
	resizeGrip.Text = ""
	resizeGrip.AutoButtonColor = false
	resizeGrip.BackgroundTransparency = 1
	resizeGrip.AnchorPoint = Vector2.new(1, 1)
	resizeGrip.Position = UDim2.new(1, -3, 1, -3)
	resizeGrip.Size = UDim2.new(0, compact and 34 or 24, 0, compact and 34 or 24)
	resizeGrip.ZIndex = 40
	resizeGrip.Parent = main
	local resizeMark = Instance.new("TextLabel")
	resizeMark.Text = "\u{25E2}"
	resizeMark.TextColor3 = DSHGui.Theme.muted
	resizeMark.Font = DSHGui.FONTS.bold
	resizeMark.TextSize = compact and 16 or 13
	resizeMark.TextXAlignment = Enum.TextXAlignment.Right
	resizeMark.TextYAlignment = Enum.TextYAlignment.Bottom
	resizeMark.BackgroundTransparency = 1
	resizeMark.Size = UDim2.new(1, 0, 1, 0)
	resizeMark.ZIndex = 41
	resizeMark.Parent = resizeGrip
	local resizing = false
	local resizeStart, resizeW, resizeH = nil, 0, 0
	resizeGrip.InputBegan:Connect(function(input)
		local ut = input.UserInputType
		if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
		resizing = true
		resizeStart = input.Position
		resizeW, resizeH = w, h
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not resizing then return end
		local ut = input.UserInputType
		if ut ~= Enum.UserInputType.MouseMovement and ut ~= Enum.UserInputType.Touch then return end
		local delta = input.Position - resizeStart
		w = math.clamp(resizeW + delta.X, 300, math.max(300, viewport.X - 8))
		h = math.clamp(resizeH + delta.Y, 220, math.max(220, viewport.Y - 8))
		host.Size = UDim2.new(0, w, 0, h)
		local x, y = clampToViewport(host.Position.X.Offset, host.Position.Y.Offset, w, h)
		host.Position = UDim2.new(0, x, 0, y)
	end)
	UserInputService.InputEnded:Connect(function(input)
		if not resizing then return end
		local ut = input.UserInputType
		if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
		resizing = false
	end)

	-- Rotating a phone or resizing the window keeps the panel inside the screen
	local function recenter()
		local cam = workspace.CurrentCamera
		if not cam or not screenGui.Parent then return end
		local vp = cam.ViewportSize
		if vp.X <= 0 or vp.Y <= 0 then return end
		viewport = vp
		w, h = layoutSize(vp)
		if minimized then
			local x, y = clampToViewport(pill.Position.X.Offset, pill.Position.Y.Offset, PILL_W, PILL_H)
			pill.Position = UDim2.new(0, x, 0, y)
		else
			host.Size = UDim2.new(0, w, 0, h)
			local x, y = clampToViewport(host.Position.X.Offset, host.Position.Y.Offset, w, h)
			host.Position = UDim2.new(0, x, 0, y)
		end
	end
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(recenter)
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		local cam = workspace.CurrentCamera
		if cam then
			cam:GetPropertyChangedSignal("ViewportSize"):Connect(recenter)
			recenter()
		end
	end)
	task.spawn(function()
		for _ = 1, 50 do
			if workspace.CurrentCamera then recenter(); break end
			task.wait(0.1)
		end
	end)
end

-- ============================================================================
-- Main loop
-- ============================================================================
function DeepSeekShowError(message)
	pcall(function()
		local pg = DeepSeekGuiParent()
		if not pg then return end
		local old = pg:FindFirstChild("DeepSeekHubError")
		if old then old:Destroy() end
		local sg = Instance.new("ScreenGui")
		sg.Name = "DeepSeekHubError"
		sg.ResetOnSpawn = false
		sg.DisplayOrder = 200
		sg.Parent = pg
		local f = Instance.new("Frame")
		f.Size = UDim2.new(0, 320, 0, 150)
		f.Position = UDim2.new(0.5, -160, 0.5, -75)
		f.BackgroundColor3 = Color3.fromRGB(24, 14, 16)
		f.BorderSizePixel = 0
		f.Parent = sg
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = f
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -20, 1, -42)
		lbl.Position = UDim2.new(0, 10, 0, 10)
		lbl.BackgroundTransparency = 1
		lbl.TextColor3 = Color3.fromRGB(255, 140, 140)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 12
		lbl.TextWrapped = true
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextYAlignment = Enum.TextYAlignment.Top
		lbl.Text = "DeepSeek Hub failed to start:\n" .. tostring(message)
		lbl.Parent = f
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, 80, 0, 26)
		btn.Position = UDim2.new(1, -90, 1, -34)
		btn.BackgroundColor3 = Color3.fromRGB(60, 30, 36)
		btn.BorderSizePixel = 0
		btn.Text = "Close"
		btn.TextColor3 = Color3.fromRGB(255, 200, 200)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.Parent = f
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 6)
		bc.Parent = btn
		btn.Activated:Connect(function() sg:Destroy() end)
	end)
end

local function main()
	pcall(DSHMap.refreshCountryMaps)
	pcall(setupEventHandlers)
	local okGui, guiErr = pcall(buildGUI)
	if not okGui then
		warn("[DeepSeek Hub] GUI error: " .. tostring(guiErr))
		DeepSeekHideBoot()
		DeepSeekShowError(guiErr)
	else
		DeepSeekHideBoot()
	end
	pcall(loadConfig)
	BotStatus.phase = "running"
	DSHUtil.publishStatus()

	task.spawn(function()
		while isCurrentGeneration() do
			local ok, err = pcall(function()
				local country = getMyCountry()
				if country and Config.AutoResearch then managerResearch(country) end
			end)
			if not ok then DSHUtil.logError("researchFast", err) end
			task.wait(0.15)
		end
	end)

	local tick = 0
	while true do
		if not isCurrentGeneration() then break end
		tick += 1
		local tickStart = os.clock()
		local ok, err = pcall(function()
			local country = getMyCountry()
			if not country then
				if Config.AutoCountry then trySelectCountry() end
				BotStatus.phase = "waiting for country"
				BotStatus.country = "-"
				DSHUtil.publishStatus()
				return
			end
			BotStatus.country = country.Name
			BotStatus.money = DSHUtil.getAttr(country, "money", 0)
			BotStatus.pp = DSHUtil.getAttr(country, "politicalPower", 0)
			BotStatus.manpower = DSHUtil.getAttr(country, "manpower", 0)
			BotStatus.divisions = DSHUtil.getAttr(country, "divisions", 0)
			BotStatus.phase = "running"

			if tick % 30 == 0 then DSHMap.refreshCountryMaps() end

			if Config.AutoProduction then DSHUtil.safeCall("production", managerProduction, country) end
			if Config.AutoResearch then DSHUtil.safeCall("research", managerResearch, country) end
			if Config.AutoStability then DSHUtil.safeCall("stability", managerStability, country) end
			if Config.AutoGovernment then DSHUtil.safeCall("government", managerGovernment, country) end
			if Config.AutoPolicies then DSHUtil.safeCall("policies", managerPolicies, country) end
			if Config.AutoOperations then DSHUtil.safeCall("operations", managerOperations, country) end
			if Config.AutoDiplomacy then DSHUtil.safeCall("diplomacy", managerDiplomacy, country) end
			if Config.AutoArmy then DSHUtil.safeCall("army", managerArmyTargets, country) end
			if Config.AutoArmyGroups then
				DSHUtil.safeCall("armyGroups", setupArmyGroups, country)
				DSHUtil.safeCall("assignTroops", assignTroopsToGroups, country)
			end
			if Config.AutoCities then DSHUtil.safeCall("cities", managerCities, country) end
			if Config.AutoGenerals then DSHUtil.safeCall("generals", managerGenerals, country) end
			if Config.AutoNavy then DSHUtil.safeCall("navy", managerNavy, country) end
			if Config.AutoFleets and DSHUtil.canCall("mgr_fleets", 2) then DSHUtil.safeCall("fleets", managerFleets, country) end
			if Config.AutoAirforce then DSHUtil.safeCall("airforce", managerAirforce, country) end
			if Config.AutoTileProjects and DSHUtil.canCall("mgr_tileProjects", 4) then DSHUtil.safeCall("tileProjects", managerTileProjects, country) end
			if Config.AutoStrikes and DSHUtil.canCall("mgr_strikes", 3) then DSHUtil.safeCall("strikes", managerStrikes, country) end
			if Config.AutoMissiles and DSHUtil.canCall("mgr_missiles", 3) then DSHUtil.safeCall("missiles", managerMissiles, country) end

			DSHUtil.safeCall("armyMovement", managerArmyMovement, country)

			DSHUtil.publishStatus()
		end)
		if not ok then DSHUtil.logError("main", err) end
		DSHUtil.publishPerf(os.clock() - tickStart)
		task.wait(1)
	end
end

-- ============================================================================
-- START
-- ============================================================================
task.spawn(function()
	local ok, err = pcall(main)
	if not ok then
		warn("[DeepSeek Hub] fatal: " .. tostring(err))
	end
end)
--DeepSeekHubEnd