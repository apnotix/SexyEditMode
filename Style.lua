local lib = LibStub("SexyEditMode-1.0", true)
if not (lib and lib.ui) then return end

-- Gemeinsamer Stil für alle Sexy-Addons: Schrift, Schriftgröße, Fensterrahmen, Icon-Rahmen und Hintergrund. Eingestellt auf der
-- Seite "Gemeinsamer Stil" im Hub (SexyEditMode), gespeichert in SexyEditModeDB.style. Jedes Addon entscheidet per Haken, ob es
-- den Stil nutzt; dann blendet es seine eigenen Einstellungen dafür aus und nimmt die Werte von hier.
--
-- Für Addons:
--   lib:RegisterStyleUser("SexyLoot", { title = "SexyLoot", apply = function() ... end })
--       apply wird aufgerufen, wenn sich der Stil ändert (nur solange das Addon ihn nutzt) und wenn der Haken umgeschaltet wird
--       (dann soll das Addon wieder seine eigenen Werte anwenden).
--   lib:StyleOn("SexyLoot")        -> true, wenn das Addon den gemeinsamen Stil nutzt
--   lib:GetStyle()                 -> { titleFont, titleDelta (Überschriften: Titel im Band, Fenstertitel), textFont (Inhalt; die
--                                       Größe des Inhalts bleibt bei jedem Fenster), border ("tooltip", "line", "thick", "none", "lsm"),
--                                       backdrop (für SetBackdrop), edgeFile, edgeSize, inset, bgFile, borderColor = { r, g, b, a },
--                                       bg = { r, g, b }, opacity, icon = { size, r, g, b, a } }   (icon.size 0 = kein Icon-Rahmen)
--   lib:StyleSpecs("SexyLoot")     -> Einstellungszeilen: Haken "Gemeinsamen Stil nutzen" und, wenn an, ein Knopf zur Stil-Seite
--   lib:StyleHidden("SexyLoot")    -> Funktion für spec.hidden: eigene Einstellung entfällt, solange der gemeinsame Stil gilt
--   lib:StyleBar("SexyLoot")       -> Balkentextur des Stils oder nil; Leisten über lib:ShineBar(bar, { addon = "SexyLoot" }) und
--                                     Texturen über lib:PaintBar(tex, r, g, b, a, "SexyLoot") folgen ihr von selbst

local de = GetLocale() == "deDE"
local function T(d, e) return de and d or e end

local DIR = "Interface\\AddOns\\SexyEditMode\\media\\fonts\\"
local FLAT = "Interface\\Buttons\\WHITE8x8"
local TT_BG = "Interface\\Tooltips\\UI-Tooltip-Background"
local TT_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"

-- Kyrillisch und asiatische Schriftzeichen fehlen in den mitgelieferten Schriften: dort gilt immer die Spielschrift
local loc = GetLocale()
local PLAIN = loc == "ruRU" or loc == "koKR" or loc == "zhCN" or loc == "zhTW"

-- Schriften, Rahmen und Hintergründe kommen aus LibSharedMedia-3.0 (liegt in Libs/): dort stehen die Spielschriften, die
-- Blizzard-Rahmen und -Hintergründe und alles, was andere Addons (z. B. das Paket SharedMedia) anmelden. Unsere eigenen Schriften
-- melden wir dort auch an. Gespeichert wird "lsm:Name"; fehlt der Name später (Addon entfernt), gilt der Standard.
local LSM = LibStub("LibSharedMedia-3.0", true)
if LSM then
	local western = LSM.LOCALE_BIT_western
	LSM:Register("font", "Marcellus", DIR .. "Marcellus-Regular.ttf", western)
	LSM:Register("font", "Inter", DIR .. "Inter.ttf", western)
end

-- Mitgelieferte Schriften (immer in der Auswahl, auch wo LibSharedMedia sie nicht führt); dahinter die aus LibSharedMedia
local OWN_FONTS = {
	{ value = "morpheus", label = T("Morpheus (Standard für Überschriften)", "Morpheus (default for headers)"), path = "Fonts\\MORPHEUS.TTF", lsm = "Morpheus" },
	{ value = "marcellus", label = "Marcellus", path = DIR .. "Marcellus-Regular.ttf", lsm = "Marcellus" },
	{ value = "inter", label = "Inter", path = DIR .. "Inter.ttf", lsm = "Inter" },
}

-- Eigene Rahmen; dahinter folgen die Rahmen aus LibSharedMedia (mit einstellbarer Stärke)
local BORDERS = {
	{ value = "tooltip", label = T("Goldrand (Standard)", "Gold edge (default)"), edgeFile = TT_EDGE, edgeSize = 12, inset = 3 },
	{ value = "line", label = T("Linie, 1 px", "Line, 1 px"), edgeFile = FLAT, edgeSize = 1, inset = 1 },
	{ value = "thick", label = T("Linie, 2 px", "Line, 2 px"), edgeFile = FLAT, edgeSize = 2, inset = 2 },
	{ value = "none", label = T("Kein Rahmen", "No border"), edgeSize = 0, inset = 0 },
}

-- Eigene Hintergründe; dahinter die aus LibSharedMedia. Alle werden mit der Hintergrundfarbe eingefärbt.
local BACKGROUNDS = {
	{ value = "default", label = T("Standard (Tooltip)", "Default (tooltip)"), path = TT_BG },
	{ value = "flat", label = T("Einfarbig", "Solid"), path = FLAT },
}

-- Balkentexturen (Füllung aller Leisten: Würfe, Abklingzeiten, Fortschritt, Zauber); dahinter die aus LibSharedMedia
local BARS = {
	{ value = "sexy", label = T("Sexy (Standard)", "Sexy (default)"), path = lib.BAR_TEXTURE, lsm = "Sexy" },
	{ value = "flat", label = T("Flach", "Flat"), path = FLAT, lsm = "Flat" },
}

local ICONS = {
	{ value = "thin", label = T("Dünn, 1 px", "Thin, 1 px"), size = 1 },
	{ value = "normal", label = T("Mittel, 2 px (Standard)", "Medium, 2 px (default)"), size = 2 },
	{ value = "thick", label = T("Dick, 3 px", "Thick, 3 px"), size = 3 },
	{ value = "none", label = T("Kein Rahmen", "No border"), size = 0 },
}

local DEFAULTS = {
	titleFont = "morpheus", titleSize = 0, textFont = "inter", border = "tooltip", edgeSize = 12, borderColor = { 0.42, 0.34, 0.15 },
	iconBorder = "normal", iconColor = { 0.42, 0.34, 0.15 }, background = "default", barTexture = "sexy", bg = { 0.08, 0.065, 0.05 }, opacity = 0.96,
}

local function IsLSM(value) return type(value) == "string" and value:sub(1, 4) == "lsm:" end

-- Namen einer Medienart aus LibSharedMedia, sortiert, ohne "None"
local function MediaNames(kind)
	local names = {}
	if LSM then
		for name in pairs(LSM:HashTable(kind)) do
			if name ~= "None" then names[#names + 1] = name end
		end
		table.sort(names)
	end
	return names
end

local function MediaPath(kind, value)
	if LSM and IsLSM(value) then return LSM:Fetch(kind, value:sub(5), true) end
end

lib.styleUsers = lib.styleUsers or {}
lib.styleOrder = lib.styleOrder or {}

-- Die gespeicherten Werte; SexyEditModeDB wird nicht zwischengespeichert (beim Laden der Datei gibt es sie noch nicht)
local function DB()
	if type(SexyEditModeDB) ~= "table" then SexyEditModeDB = {} end
	local s = SexyEditModeDB.style
	if type(s) ~= "table" then s = {}; SexyEditModeDB.style = s end
	if type(s.use) ~= "table" then s.use = {} end
	-- erste Fassung: eine Schrift ("sexy" = Marcellus und Inter, oder "lsm:Name" für beides) und eine Größe für alles
	if s.font ~= nil or s.fontSize ~= nil then
		if type(s.font) == "string" and s.font:sub(1, 4) == "lsm:" then
			s.titleFont, s.textFont = s.titleFont or s.font, s.textFont or s.font
		end
		if type(s.fontSize) == "number" then s.titleSize = s.titleSize or s.fontSize end
		s.font, s.fontSize = nil, nil
	end
	-- Mitgelieferte Schriften, die aus der Liste von LibSharedMedia gewählt wurden ("lsm:Morpheus"): die Auswahl führt sie nur als
	-- eigenen Eintrag ("morpheus"), sonst stünde dort der Rohwert
	for _, key in ipairs({ "titleFont", "textFont" }) do
		for _, f in ipairs(OWN_FONTS) do
			if s[key] == "lsm:" .. f.lsm then s[key] = f.value end
		end
	end
	return s
end

local function Get(key)
	local v = DB()[key]
	if v == nil then return DEFAULTS[key] end
	return v
end

local function Find(list, value)
	for _, o in ipairs(list) do
		if o.value == value then return o end
	end
	return list[1]
end

-- Auswahl für Überschrift und Inhalt: die mitgelieferten Schriften, dann alle aus LibSharedMedia (ohne die doppelten eigenen)
local function FontOptions()
	local list, skip = {}, {}
	for _, f in ipairs(OWN_FONTS) do
		list[#list + 1] = { value = f.value, label = f.label, font = not PLAIN and f.path or nil }
		skip[f.lsm] = true
	end
	for _, name in ipairs(MediaNames("font")) do
		if not skip[name] then list[#list + 1] = { value = "lsm:" .. name, label = name, font = LSM:Fetch("font", name, true) } end
	end
	return list
end

local function BorderOptions()
	local list = {}
	for _, o in ipairs(BORDERS) do list[#list + 1] = { value = o.value, label = o.label } end
	for _, name in ipairs(MediaNames("border")) do list[#list + 1] = { value = "lsm:" .. name, label = name } end
	return list
end

local function BarOptions()
	local list, skip = {}, {}
	for _, o in ipairs(BARS) do
		list[#list + 1] = { value = o.value, label = o.label }
		skip[o.lsm] = true   -- SexyInterrupter meldet dieselben zwei Texturen bei LibSharedMedia an
	end
	for _, name in ipairs(MediaNames("statusbar")) do
		if not skip[name] then list[#list + 1] = { value = "lsm:" .. name, label = name } end
	end
	return list
end

local function BackgroundOptions()
	local list = {}
	for _, o in ipairs(BACKGROUNDS) do list[#list + 1] = { value = o.value, label = o.label } end
	for _, name in ipairs(MediaNames("background")) do list[#list + 1] = { value = "lsm:" .. name, label = name } end
	return list
end

-- Lädt der Client die Schrift nicht (Datei fehlt), gilt die Spielschrift
local probe = CreateFont("SexyEditModeStyleProbe")
local function Usable(path)
	if not path or PLAIN then return STANDARD_TEXT_FONT end
	if probe:SetFont(path, 12, "") == false then return STANDARD_TEXT_FONT end
	return path
end

-- Pfad zu einer gespeicherten Schrift ("marcellus", "inter" oder "lsm:Name"); fehlt sie, gilt der Standard dieser Stelle
local function FontPath(key, default)
	if IsLSM(key) then
		local path = MediaPath("font", key)
		if path and probe:SetFont(path, 12, "") ~= false then return path end
		key = default
	end
	return Usable(Find(OWN_FONTS, key).path)
end

function lib:StyleOn(addonId)
	return DB().use[addonId] == true
end

-- Fensterrahmen: value ("tooltip", "line", "thick", "none" oder "lsm"), edgeFile, edgeSize, inset
local function Border()
	local key = Get("border")
	local path = MediaPath("border", key)
	if path then
		local size = Get("edgeSize") or 12
		return "lsm", path, size, math.max(1, math.floor(size / 4 + 0.5))
	end
	local b = Find(BORDERS, key)
	return b.value, b.edgeFile, b.edgeSize, b.inset
end

local function BarTexture()
	local key = Get("barTexture")
	return MediaPath("statusbar", key) or Find(BARS, key).path
end

local function Background()
	local key = Get("background")
	return MediaPath("background", key) or Find(BACKGROUNDS, key).path
end

function lib:GetStyle()
	local titleFont, textFont = FontPath(Get("titleFont"), DEFAULTS.titleFont), FontPath(Get("textFont"), DEFAULTS.textFont)
	local border, edgeFile, edgeSize, inset = Border()
	local bgFile = Background()
	local bc, ic, bg = Get("borderColor"), Get("iconColor"), Get("bg")
	local icon = Find(ICONS, Get("iconBorder"))
	return {
		titleFont = titleFont, titleDelta = Get("titleSize") or 0, textFont = textFont,
		-- backdrop für SetBackdrop; edgeFile/edgeSize/bgFile einzeln für Addons, die Rahmen oder Fläche selbst zeichnen
		border = border, edgeFile = edgeFile, edgeSize = edgeSize, inset = inset, bgFile = bgFile,
		backdrop = { bgFile = bgFile, edgeFile = edgeFile, edgeSize = edgeFile and edgeSize or nil,
			insets = { left = inset, right = inset, top = inset, bottom = inset } },
		borderColor = { bc[1], bc[2], bc[3], border == "none" and 0 or 1 },
		bg = { bg[1], bg[2], bg[3] }, opacity = Get("opacity") or 0.96, barTexture = BarTexture(),
		icon = { size = icon.size, r = ic[1], g = ic[2], b = ic[3], a = 1 },
	}
end

local function Apply(id)
	local u = lib.styleUsers[id]
	if u and u.apply then
		local ok, err = pcall(u.apply)
		-- für /sem style: wie oft angewendet, letzter Fehler
		u.applied = (u.applied or 0) + 1
		u.lastError = not ok and tostring(err) or nil
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end
end

-- Nach einer Änderung des Stils: alle Addons, die ihn nutzen, neu zeichnen
local function Changed()
	for _, id in ipairs(lib.styleOrder) do
		if lib:StyleOn(id) then Apply(id) end
	end
	if lib.RefreshBars then lib:RefreshBars() end   -- Leisten über ShineBar (SexyEditMode.lua)
	lib:RefreshDialog()
end

-- /sem style: Zustand des gemeinsamen Stils im Chat (für die Fehlersuche)
function lib:StyleReport()
	local function Say(text) DEFAULT_CHAT_FRAME:AddMessage("|cffb48cffSexyEditMode|r " .. text) end
	local s = DB()
	Say(T("Gemeinsamer Stil:", "Shared style:") .. (self.stylePage and "" or T(" (Seite noch nicht angelegt)", " (page not created yet)"))
		.. (self.styleLoginApplied and T(", nach dem Laden neu angewendet", ", reapplied after loading") or T(", nach dem Laden NICHT neu angewendet", ", NOT reapplied after loading")))
	for _, id in ipairs(self.styleOrder) do
		local u = self.styleUsers[id]
		Say(("  %s: %s, %d× %s%s"):format(id, self:StyleOn(id) and T("an", "on") or T("aus", "off"), u.applied or 0,
			T("angewendet", "applied"), u.lastError and (" |cffff6060" .. u.lastError .. "|r") or ""))
	end
	for _, key in ipairs({ "titleFont", "titleSize", "textFont", "border", "edgeSize", "background", "iconBorder", "opacity" }) do
		if s[key] ~= nil then Say(("  %s = %s"):format(key, tostring(s[key]))) end
	end
	for _, key in ipairs({ "borderColor", "iconColor", "bg" }) do
		local c = s[key]
		if type(c) == "table" then Say(("  %s = %.2f %.2f %.2f"):format(key, c[1] or 0, c[2] or 0, c[3] or 0)) end
	end
	local st = self:GetStyle()
	Say(("  -> %s %s | %s | %s"):format(tostring(st.titleFont), st.titleDelta, tostring(st.textFont), tostring(st.border)))
end

function lib:SetStyleOn(addonId, on)
	DB().use[addonId] = on and true or nil
	Apply(addonId)
	if self.RefreshBars then self:RefreshBars() end
	self:RebuildDialog()
end

function lib:RegisterStyleUser(addonId, opts)
	if not self.styleUsers[addonId] then table.insert(self.styleOrder, addonId) end
	self.styleUsers[addonId] = opts or {}
	if self.stylePage then self:RebuildDialog() end
end

-- Balkentextur des gemeinsamen Stils, wenn das Addon ihn nutzt (sonst nil: das Addon nimmt seine eigene)
function lib:StyleBar(addonId)
	if not (addonId and self:StyleOn(addonId)) then return nil end
	return BarTexture()
end

function lib:StyleHidden(addonId)
	return function() return lib:StyleOn(addonId) end
end

local function OpenPage()
	if lib.stylePage and lib.HubSelect then lib:HubSelect(lib.stylePage) end
end

function lib:StyleSpecs(addonId)
	return {
		{ type = "check", relayout = true, whole = true,
			name = T("Gemeinsamen Stil nutzen (SexyEditMode)", "Use the shared style (SexyEditMode)"),
			tooltip = T("Schrift, Schriftgröße, Rahmen, Icon-Rahmen und Hintergrund kommen dann für alle Fenster dieses Addons von der Seite „Gemeinsamer Stil“ in SexyEditMode. Die eigenen Einstellungen dafür werden ausgeblendet und bleiben gespeichert.",
				"Font, font size, border, icon border and background of all windows of this addon then come from the page \"Shared style\" in SexyEditMode. The own settings for them are hidden and stay saved."),
			get = function() return lib:StyleOn(addonId) end,
			set = function(v) lib:SetStyleOn(addonId, v) end },
		{ type = "buttonrow", hidden = function() return not lib:StyleOn(addonId) end,
			name = T("Schrift, Rahmen und Hintergrund: gemeinsamer Stil", "Font, border and background: shared style"),
			text = T("Bearbeiten", "Edit"), onClick = OpenPage },
	}
end

-- Die eigenen Fenster (Einstellungsfenster, Edit-Mode-Dialog, Auswahlliste) ------------------------------------------------
-- Haken "Einstellungsfenster" unter "Genutzt von": Rahmen, Hintergrund und Deckkraft gelten sofort, die Schrift für alles, was danach
-- entsteht (Text() und BandTitle lesen lib.ownFonts); schon gebaute Zeilen wechseln die Schrift erst nach /reload. Die Schriftgröße
-- bleibt: die Zeilen des Fensters haben feste Höhen.
local OWN = "SexyEditMode"

function lib:ApplyOwnStyle()
	local s = self:StyleOn(OWN) and self:GetStyle() or nil
	self.ownFonts = s and { title = s.titleFont, text = s.textFont } or nil
	for _, f in ipairs({ self.hub, self.dialog, self.menu }) do
		if f and f.SetBackdrop and f.GetBackdrop then
			-- beim ersten Mal den eigenen Look merken, um ihn ohne Haken wiederherzustellen
			if not f.semOwnLook then
				f.semOwnLook = { backdrop = f:GetBackdrop(), bg = { f:GetBackdropColor() }, edge = { f:GetBackdropBorderColor() } }
			end
			local own = f.semOwnLook
			if s then
				f:SetBackdrop(s.backdrop)
				f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], s.opacity)
				f:SetBackdropBorderColor(s.borderColor[1], s.borderColor[2], s.borderColor[3], s.borderColor[4])
			elseif f.semStyled then
				f:SetBackdrop(own.backdrop)
				f:SetBackdropColor(unpack(own.bg))
				f:SetBackdropBorderColor(unpack(own.edge))
			end
			f.semStyled = s and true or nil
		end
	end
end

-- Seite im Hub ----------------------------------------------------------------------------------------------------------

local function Set(key, value)
	DB()[key] = value
	Changed()
end

local function ColorSpec(key, name)
	return { type = "color", name = name,
		get = function() local c = Get(key); return c[1], c[2], c[3], 1 end,
		set = function(r, g, b) Set(key, { r, g, b }) end }
end

-- Schriftgröße als Unterschied zur Standardgröße des jeweiligen Addons
local function SizeSpec(key)
	return { type = "slider", name = T("Schriftgröße", "Font size"), min = -3, max = 6, step = 1,
		format = function(v) return v == 0 and T("Standard", "Default") or ((v > 0 and "+" or "") .. v) end,
		get = function() return Get(key) end, set = function(v) Set(key, v) end }
end

-- relayout: die Auswahl des Rahmens blendet die Rahmenstärke ein oder aus
local function SelectSpec(key, name, options)
	return { type = "select", name = name, options = options, get = function() return Get(key) end,
		set = function(v) Set(key, v); if key == "border" then lib:RebuildDialog() end end }
end

local function PageSpecs()
	return {
		{ type = "header", name = T("Genutzt von", "Used by"), id = "styleUsers" },
		{ type = "dynamic", build = function()
			local rows = {}
			for _, id in ipairs(lib.styleOrder) do
				local u = lib.styleUsers[id]
				rows[#rows + 1] = { type = "check", key = "styleUse:" .. id, relayout = true, name = u.title or id,
					get = function() return lib:StyleOn(id) end, set = function(v) lib:SetStyleOn(id, v) end }
			end
			if #rows == 0 then
				rows[1] = { type = "divider", key = "styleNone", name = T("Noch kein Addon unterstützt den gemeinsamen Stil.", "No addon supports the shared style yet.") }
			end
			return rows
		end },
		{ type = "header", name = T("Schrift", "Font"), id = "styleFont" },
		{ type = "divider", name = T("Überschriften (Titel der Fenster)", "Headers (window titles)") },
		SelectSpec("titleFont", T("Schriftart", "Font"), FontOptions),
		SizeSpec("titleSize"),
		{ type = "divider", name = T("Inhalt (Zeilen, Namen, Zahlen)", "Content (rows, names, numbers)") },
		SelectSpec("textFont", T("Schriftart", "Font"), FontOptions),
		-- keine Größe: die Fenster sind zu verschieden, jedes behält seine eigene Schriftgröße
		{ type = "header", name = T("Rahmen", "Border"), id = "styleBorder" },
		SelectSpec("border", T("Fensterrahmen", "Window border"), BorderOptions),
		{ type = "slider", name = T("Rahmenstärke", "Border size"), min = 6, max = 32, step = 1,
			hidden = function() return not IsLSM(Get("border")) end,
			format = function(v) return v .. " px" end,
			get = function() return Get("edgeSize") end, set = function(v) Set("edgeSize", v) end },
		ColorSpec("borderColor", T("Randfarbe", "Border color")),
		SelectSpec("iconBorder", T("Icon-Rahmen", "Icon border"), ICONS),
		ColorSpec("iconColor", T("Farbe der Icon-Rahmen", "Icon border color")),
		{ type = "header", name = T("Balken", "Bars"), id = "styleBars" },
		SelectSpec("barTexture", T("Balkentextur", "Bar texture"), BarOptions),
		{ type = "header", name = T("Hintergrund", "Background"), id = "styleBg" },
		SelectSpec("background", T("Hintergrund", "Background"), BackgroundOptions),
		ColorSpec("bg", T("Hintergrundfarbe", "Background color")),
		{ type = "slider", name = T("Deckkraft", "Opacity"), min = 30, max = 100, step = 2,
			format = function(v) return v .. " %" end,
			get = function() return math.floor((Get("opacity") or 0.96) * 100 + 0.5) end,
			set = function(v) Set("opacity", v / 100) end },
		{ type = "button", name = T("Stil auf Standard zurücksetzen", "Reset style to default"), onClick = function()
			local s = DB()
			for k in pairs(DEFAULTS) do s[k] = nil end
			Changed()
			lib:RebuildDialog()
		end },
	}
end

-- Die Seite kommt erst nach dem Laden aller Addons dazu: so steht SexyEditMode in der Leiste hinter den anderen Addons
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
local function AddPage()
	if lib.stylePage then return end
	-- die eigenen Fenster als erster Eintrag unter "Genutzt von"
	if not lib.styleUsers[OWN] then table.insert(lib.styleOrder, 1, OWN) end
	lib.styleUsers[OWN] = { title = T("Einstellungsfenster (SexyEditMode)", "Settings window (SexyEditMode)"),
		apply = function() lib:ApplyOwnStyle() end }
	lib:ApplyOwnStyle()
	lib:RegisterAddon("SexyEditMode", { title = "SexyEditMode" })
	lib.stylePage = lib:RegisterPage({
		name = T("Gemeinsamer Stil", "Shared style"), addon = "SexyEditMode",
		description = T("Schrift, Rahmen und Hintergrund für alle Sexy-Addons, die du oben ankreuzt. Deren eigene Einstellungen dafür sind dann ausgeblendet.",
			"Font, border and background for all Sexy addons you tick above. Their own settings for these are hidden then."),
		settings = PageSpecs(),
	})
end
-- Die Addons wenden den Stil beim eigenen Laden an. Schriften, Rahmen und Hintergründe aus LibSharedMedia, die ein später
-- geladenes Addon anmeldet (SharedMedia u. a.), gibt es dann noch nicht: es galt der Standard, und nach /reload sahen die Fenster
-- wieder normal aus. Darum nach dem Laden aller Addons einmal neu anwenden und danach, sobald LibSharedMedia ein gewähltes
-- Medium nachreicht (gebündelt, höchstens einmal je Frame).
local function UsesMedia(mediatype, key)
	local name = "lsm:" .. tostring(key)
	if mediatype == "font" then return Get("titleFont") == name or Get("textFont") == name end
	if mediatype == "border" then return Get("border") == name end
	if mediatype == "background" then return Get("background") == name end
	if mediatype == "statusbar" then return Get("barTexture") == name end
	return false
end

local reapplyQueued = false
local function QueueReapply()
	if reapplyQueued then return end
	reapplyQueued = true
	C_Timer.After(0, function()
		reapplyQueued = false
		Changed()
	end)
end

if LSM and LSM.RegisterCallback then
	LSM.RegisterCallback(lib, "LibSharedMedia_Registered", function(_, mediatype, key)
		if lib.stylePage and UsesMedia(mediatype, key) then QueueReapply() end
	end)
end

-- einen Frame nach PLAYER_LOGIN: manche Addons (SexyQuestHelper, SexyInterrupter) melden sich erst bei PLAYER_LOGIN an
loader:SetScript("OnEvent", function(self)
	self:UnregisterAllEvents()
	C_Timer.After(0, function()
		AddPage()
		Changed()   -- jetzt sind alle Addons und ihre Medien geladen
		lib.styleLoginApplied = true
	end)
end)
