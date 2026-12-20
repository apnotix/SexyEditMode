-- Hub: das gemeinsame Einstellungsfenster aller Sexy-Addons.
--
-- Jedes Addon meldet sich einmal an:
--   LibStub("SexyEditMode-1.0"):RegisterAddon("SexyLoot", { title = "SexyLoot", version = "0.1.24" })
-- und gibt bei seinen :Register-Aufrufen `addon = "SexyLoot"` an (optional `category` für die
-- Zwischenüberschrift in der Seitenleiste und `description` für den Text über den Einstellungen).
-- Ganz links steht eine Leiste mit den Addons (Symbol und Name), daneben das Menü des gewählten Addons (Fenster nach
-- Kategorie gruppiert), rechts die Einstellungen des gewählten Fensters. Oben gibt es eine Suche über alle Addons.
-- Es sind dieselben Zeilen wie im Edit-Mode-Dialog (check, slider, select, ...).
--
-- Öffnen: /sem, Minimap-Knopf (Linksklick), lib:ToggleHub(), lib:OpenHub("SexyLoot").

local lib = LibStub("SexyEditMode-1.0", true)
if not (lib and lib.ui) then return end

local ui = lib.ui
local Backdrop, Text, FlatButton = ui.Backdrop, ui.Text, ui.FlatButton

local de = GetLocale() == "deDE"
local L = {
	title = de and "Sexy Einstellungen" or "Sexy Settings",
	editMode = de and "Fenster entsperren" or "Unlock frames",
	menuLeft = de and "Linksklick: Einstellungen öffnen" or "Left click: open settings",
	menuRight = de and "Rechtsklick: Fenster entsperren" or "Right click: unlock frames",
	empty = de and "Kein Sexy-Addon geladen." or "No Sexy addon loaded.",
	pick = de and "Wähle links ein Fenster." or "Pick a window on the left.",
	on = de and "Ein" or "On",
	off = de and "Aus" or "Off",
	other = de and "Sonstige" or "Other",
	windows = de and "%d Fenster" or "%d windows",
	applied = de and "Änderungen gelten sofort" or "Changes apply immediately",
	minimapTip = de and "Linksklick: Einstellungen" or "Left click: settings",
	minimapTip2 = de and "Rechtsklick: Fenster verschieben" or "Right click: move windows",
	preview = de and "Vorschau" or "Preview",
	general = de and "Allgemein" or "General",
	sampleHint = de and "Klick auf ein Teil des Beispiels springt zu seinen Einstellungen." or "Click a part of the sample to jump to its settings.",
	sampleTip = de and "Klick: zu den Einstellungen springen" or "Click to jump to its settings",
	search = de and "Suchen …" or "Search …",
	results = de and "Suchergebnisse für „%s“" or "Results for “%s”",
	resultCount = de and "%d Treffer" or "%d results",
	noResults = de and "Nichts gefunden." or "Nothing found.",
	minimapShown = de and "Minimap-Knopf eingeblendet" or "minimap button shown",
	minimapHidden = de and "Minimap-Knopf ausgeblendet" or "minimap button hidden",
}

-- Look wie im Mockup A: dunkelbraune Fläche, Goldrand, Titelband, dunkle Seitenleiste, Fußleiste
local C = {
	bg = { 0.08, 0.065, 0.05, 1 },       -- wie die anderen Fenster (Tooltip-Rand, dunkles Braun)
	edge = { 0.42, 0.34, 0.15, 1 },
	band = { 0.15, 0.12, 0.07, 1 },   -- wie das Titelband der Fenster
	side = { 0.114, 0.078, 0.05, 1 },
	line = { 0.24, 0.185, 0.122, 1 },
	gold = { 0.91, 0.76, 0.42 },
	title = { 0.96, 0.89, 0.69 },
	text = { 0.85, 0.80, 0.66 },
	muted = { 0.71, 0.65, 0.53 },
	sel = { 0.227, 0.169, 0.106, 1 },
	field = { 0.07, 0.05, 0.035, 1 },    -- Fläche von Feldern, Kästchen, Knöpfen
	well = { 0.04, 0.03, 0.02, 1 },      -- noch dunkler: Eingabefelder, Schienen
	rail = { 0.082, 0.056, 0.036, 1 },   -- Leiste mit den Addons links
	card = { 0.165, 0.125, 0.086, 1 },   -- Karten (Neuigkeiten)
	head = { 0.91, 0.76, 0.42 },         -- Überschriften, Titel, Addon-Namen (Text)
	mark = { 0.91, 0.76, 0.42 },         -- Häkchen der Kästchen, Regler-Griff
	button = { 0.78, 0.63, 0.28 },       -- Fläche des auffälligen Knopfs (Verschieben)
	buttonText = { 0.1, 0.07, 0.03 },    -- Schrift darauf
}
lib.hubColors = C   -- Style.lua überschreibt sie mit den Farben von Daylight UI ("Daylight UI übernehmen")

local TITLE_FONT = "Fonts\\MORPHEUS.TTF"   -- wie die Titel der Fenster (Spielschrift Morpheus)
local function BandTitle(fs, size)
	lib.Style:SpaceTitle(fs)
	fs:SetFont(lib.ownFonts and lib.ownFonts.title or TITLE_FONT, size, "OUTLINE")   -- Titelschrift des gemeinsamen Stils (Style.lua) oder Morpheus
	fs:SetTextColor(C.head[1], C.head[2], C.head[3])   -- Gold wie in den Fenstertiteln (mit Daylight UI dessen Akzent)
end

local W, H = 980, 660
local RAIL_W = 88       -- Leiste mit den Addons
local RAIL_ITEM_H = 76
local SIDE_W = 200      -- Menü des gewählten Addons
local HEAD_H = 40
local FOOT_H = 56
local PAGE_HEAD = 64
local CONTENT_W = W - RAIL_W - SIDE_W - 58
local ROW_H = 28
local STAGE_W = 380   -- Breite des Vorschau-Felds rechts am Fenster
local STAGE_PAD = 10

lib.addons = lib.addons or {}         -- [id] = { id, title, version, icon }
lib.addonOrder = lib.addonOrder or {}
lib.hubRowCache = lib.hubRowCache or {}

-- Tooltip des Einstellungsfensters: ein eigener Rahmen in den Farben des Fensters (Fläche, Rand, Titel- und Textfarbe), statt des Spiel-Tooltips,
-- der je nach Oberfläche (z. B. Daylight UI) ganz anders aussieht und über dem Fenster an der falschen Stelle sitzt.
-- side "RIGHT": rechts neben dem Element, mittig; "BELOW": unter dem Element, rechtsbündig. lines: Titel, dann weitere Zeilen (gedämpft).
local hubTip
local function Hex(c) return ("|cff%02x%02x%02x"):format(c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5) end
local function HideTip() if hubTip then hubTip:Hide() end end
local function ShowTip(owner, side, ...)
	if not hubTip then
		hubTip = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
		hubTip:SetFrameStrata("TOOLTIP")
		hubTip:EnableMouse(false)
		hubTip.fs = Text(hubTip, "GameFontHighlightSmall", 12)
		hubTip.fs:SetPoint("TOPLEFT", 10, -8)
		hubTip.fs:SetJustifyH("LEFT")
		hubTip.fs:SetWidth(240)
	end
	local lines = { ... }
	local out = {}
	for i, t in ipairs(lines) do
		out[i] = (i == 1 and Hex(C.title) or Hex(C.muted)) .. t .. "|r"
	end
	hubTip.fs:SetText(table.concat(out, "\n"))
	local w = math.min(240, math.ceil(hubTip.fs:GetStringWidth()))
	hubTip.fs:SetWidth(w + 2)
	hubTip:SetSize(w + 22, math.ceil(hubTip.fs:GetStringHeight()) + 16)
	Backdrop(hubTip, C.bg, C.edge)
	hubTip:ClearAllPoints()
	if side == "BELOW" then hubTip:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -6)
	else hubTip:SetPoint("LEFT", owner, "RIGHT", 8, 0) end
	hubTip:Show()
end

-- Anmelden ----------------------------------------------------------------------------

function lib:RegisterAddon(id, opts)
	opts = opts or {}
	local a = self.addons[id]
	if not a then
		a = { id = id }
		self.addons[id] = a
		self.addonOrder[#self.addonOrder + 1] = id
	end
	a.title = opts.title or a.title or id
	a.version = opts.version or a.version
	a.icon = opts.icon or a.icon
	return a
end

-- Fenster nach Addon und Kategorie gruppiert:
-- { { addon = ..., cats = { { name = <Kategorie oder nil>, entries = { ... } }, ... }, count = n }, ... }
local function Groups()
	local list, byId = {}, {}
	local function Group(id)
		if not byId[id] then
			local a = lib.addons[id] or lib:RegisterAddon(id, { title = id == "_other" and L.other or id })
			byId[id] = { addon = a, cats = {}, byCat = {}, count = 0 }
			list[#list + 1] = byId[id]
		end
		return byId[id]
	end
	for _, id in ipairs(lib.addonOrder) do Group(id) end
	for _, e in ipairs(lib.order) do
		local g = Group(e.addon or "_other")
		local key = e.category or ""
		local cat = g.byCat[key]
		if not cat then
			cat = { name = e.category, entries = {} }
			g.byCat[key] = cat
			g.cats[#g.cats + 1] = cat
		end
		table.insert(cat.entries, e)
		g.count = g.count + 1
	end
	return list
end

local function FirstEntry()
	for _, g in ipairs(Groups()) do
		if g.cats[1] then return g.cats[1].entries[1] end
	end
end

-- "SexyLoot: Rollfenster" wird in der Seitenleiste zu "Rollfenster"
local function ShortName(entry, title)
	local name = entry.name or "?"
	for _, prefix in ipairs({ title .. ": ", title .. " " }) do
		if name:sub(1, #prefix) == prefix then return name:sub(#prefix + 1) end
	end
	return name
end

-- Fenster ----------------------------------------------------------------------------

local function Solid(parent, layer, color, sub)
	local t = parent:CreateTexture(nil, layer, nil, sub or 0)
	t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
	return t
end

local function NavItem(parent)
	local b = CreateFrame("Button", nil, parent)
	b.sel = Solid(b, "BACKGROUND", C.sel)
	b.sel:SetAllPoints()
	b.bar = Solid(b, "ARTWORK", { C.gold[1], C.gold[2], C.gold[3], 1 })
	b.bar:SetPoint("TOPLEFT")
	b.bar:SetPoint("BOTTOMLEFT")
	b.bar:SetWidth(3)
	b.hl = Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.05 })
	b.hl:SetAllPoints()
	b.dot = Solid(b, "ARTWORK", { C.muted[1], C.muted[2], C.muted[3], 1 })
	b.dot:SetSize(6, 6)
	b.dot:SetPoint("LEFT", 16, 0)
	b.text = Text(b, "GameFontHighlight")
	b.text:SetPoint("LEFT", 32, 0)
	b.text:SetPoint("RIGHT", -8, 0)
	b.text:SetJustifyH("LEFT")
	b:SetScript("OnClick", function(self)
		if self.entry then lib:HubSelect(self.entry) end
	end)
	lib.Style:Hover(b)   -- Daylight UI übernehmen
	return b
end

local function CreateHub()
	local f = CreateFrame("Frame", "SexyEditModeHub", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	f:SetSize(W, H)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetFrameLevel(50)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	Backdrop(f, C.bg, C.edge)
	f:Hide()
	tinsert(UISpecialFrames, "SexyEditModeHub")

	-- Titelband mit Titel, Fenster-Zähler und Schließen-Knopf
	f.band = Solid(f, "BACKGROUND", C.band, 1)
	f.band:SetPoint("TOPLEFT", 3, -3)
	f.band:SetPoint("TOPRIGHT", -3, -3)
	f.band:SetHeight(HEAD_H - 3)
	f.title = Text(f, "GameFontNormalLarge", 18)
	f.title:SetPoint("LEFT", f.band, "LEFT", 14, 0)
	BandTitle(f.title, 22)
	f.title:SetText(L.title)
	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 1, 1)
	close:SetScale(0.85)
	close:SetFrameLevel(f:GetFrameLevel() + 20)   -- über Titelband und Seitenleiste, sonst fängt ein anderes Fenster den Klick ab
	close:SetScript("OnClick", function() f:Hide() end)
	lib.Style:Close(close, function() f:Hide() end)   -- Daylight UI übernehmen

	-- Suche über alle Addons
	local box = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
	-- beginnt dort, wo rechts der Inhalt anfängt, reicht bis zum Schließen-Knopf ganz rechts, ist 80 % so hoch wie das Band und mittig darin
	box:SetHeight(math.floor((HEAD_H - 3) * 0.8))
	box:SetPoint("LEFT", f.band, "LEFT", RAIL_W + SIDE_W + 19, 0)
	box:SetPoint("RIGHT", close, "LEFT", -12, 0)
	Backdrop(box, C.field, { 0.42, 0.35, 0.24, 1 })
	local edit = CreateFrame("EditBox", nil, box)
	edit:SetPoint("TOPLEFT", 8, 0)
	edit:SetPoint("BOTTOMRIGHT", -22, 0)
	ui.Face(edit, "GameFontHighlight")
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(40)
	local ph = Text(box, "GameFontHighlightSmall", 12)
	ph:SetPoint("LEFT", 8, 0)
	ph:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
	ph:SetText(L.search)
	local clear = CreateFrame("Button", nil, box)
	clear:SetSize(18, 18)
	clear:SetPoint("RIGHT", -2, 0)
	clear.text = Text(clear, "GameFontNormal", 14)
	clear.text:SetPoint("CENTER")
	clear.text:SetText("x")
	clear.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
	clear:Hide()
	clear:SetScript("OnClick", function() edit:SetText(""); edit:ClearFocus() end)
	edit:SetScript("OnTextChanged", function(self)
		local t = self:GetText()
		ph:SetShown(t == "")
		clear:SetShown(t ~= "")
		lib:HubSearch(t)
	end)
	edit:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
	edit:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	f.searchEdit = edit
	-- Suchfeld des Themes (z. B. von Daylight UI) statt des eigenen; folgt einem Themewechsel
	local function ApplySearch()
		local use = lib.Style:Has("Input")
		if use and not f.dlSearch then
			local e = lib.Style:Input(f, { search = true, hint = L.search, maxLetters = 40,
				height = math.floor((HEAD_H - 3) * 0.8), onChange = function(text) lib:HubSearch(text or "") end })
			if e then
				e:SetPoint("LEFT", f.band, "LEFT", RAIL_W + SIDE_W + 19, 0)
				e:SetPoint("RIGHT", close, "LEFT", -12, 0)
				f.dlSearch = e
			end
		end
		local dl = f.dlSearch
		local useDl = use and dl and true or false
		if edit:GetText() ~= "" then edit:SetText("") end
		if dl and dl:GetText() ~= "" then dl:SetText("") end
		box:SetShown(not useDl)
		if dl then dl:SetShown(useDl) end
		f.searchEdit = useDl and dl or edit
	end
	ApplySearch()
	lib.Style:OnRestyle(ApplySearch)

	-- Leiste ganz links: ein Eintrag je Addon mit Symbol und Name
	f.railBg = Solid(f, "BACKGROUND", C.rail, 0)
	f.railBg:SetPoint("TOPLEFT", 3, -HEAD_H - 1)
	f.railBg:SetPoint("BOTTOMLEFT", 3, FOOT_H)
	f.railBg:SetWidth(RAIL_W)
	f.railLine = Solid(f, "ARTWORK", C.line)
	f.railLine:SetPoint("TOPLEFT", f.railBg, "TOPRIGHT")
	f.railLine:SetPoint("BOTTOMLEFT", f.railBg, "BOTTOMRIGHT")
	f.railLine:SetWidth(1)
	f.railItems = {}

	-- Menü daneben: die Fenster des gewählten Addons, nach Kategorie gruppiert
	f.sideBg = Solid(f, "BACKGROUND", C.side, 0)
	f.sideBg:SetPoint("TOPLEFT", f.railBg, "TOPRIGHT", 1, 0)
	f.sideBg:SetPoint("BOTTOMLEFT", f.railBg, "BOTTOMRIGHT", 1, 0)
	f.sideBg:SetWidth(SIDE_W)
	f.sideLine = Solid(f, "ARTWORK", C.line)
	f.sideLine:SetPoint("TOPLEFT", f.sideBg, "TOPRIGHT")
	f.sideLine:SetPoint("BOTTOMLEFT", f.sideBg, "BOTTOMRIGHT")
	f.sideLine:SetWidth(1)

	f.side = CreateFrame("ScrollFrame", nil, f)
	f.side:SetPoint("TOPLEFT", f.sideBg, "TOPLEFT", 0, -8)
	f.side:SetPoint("BOTTOMRIGHT", f.sideBg, "BOTTOMRIGHT", 0, 8)
	f.sideContent = CreateFrame("Frame", nil, f.side)
	f.sideContent:SetSize(SIDE_W, 10)
	f.side:SetScrollChild(f.sideContent)
	f.side:EnableMouseWheel(true)
	f.side:SetScript("OnMouseWheel", function(self, delta)
		local max = math.max(0, f.sideContent:GetHeight() - self:GetHeight())
		self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 30)))
	end)
	f.nav = {}

	-- Inhalt: Seitentitel, Beschreibung, Einstellungen
	f.pageTitle = Text(f, "GameFontNormalLarge", 22)
	f.pageTitle:SetPoint("TOPLEFT", f.sideBg, "TOPRIGHT", 24, -16)
	f.pageTitle:SetTextColor(C.title[1], C.title[2], C.title[3])
	f.pageDesc = Text(f, "GameFontHighlightSmall", 12)
	f.pageDesc:SetPoint("TOPLEFT", f.pageTitle, "BOTTOMLEFT", 0, -6)
	f.pageDesc:SetWidth(CONTENT_W)
	f.pageDesc:SetJustifyH("LEFT")
	f.pageDesc:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
	-- Ein/Aus-Schalter ganz rechts neben dem Titel (Register: power = { get, set, tip }): das Fenster oder die Funktion ganz abschalten
	local pt = CreateFrame("Button", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
	pt:SetSize(46, 22)
	pt:SetPoint("TOPRIGHT", f, "TOPRIGHT", -24, -(HEAD_H + 16))
	pt.knob = Solid(pt, "ARTWORK", { C.gold[1], C.gold[2], C.gold[3], 1 })
	pt.knob:SetSize(16, 16)
	pt.label = Text(pt, "GameFontHighlightSmall", 12)
	pt.label:SetPoint("RIGHT", pt, "LEFT", -8, 0)
	function pt:Update(entry)
		local on = entry and entry.power and entry.power.get() and true or false
		self.entry = entry
		self.knob:ClearAllPoints()
		self.knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
		if self.SetBackdrop then
			if on then Backdrop(self, { 0.1, 0.26, 0.15, 1 }, C.edge) else Backdrop(self, C.field, C.edge) end
		end
		self.knob:SetColorTexture(on and C.gold[1] or C.muted[1], on and C.gold[2] or C.muted[2], on and C.gold[3] or C.muted[3], 1)
		self.label:SetText(on and L.on or L.off)
		self.label:SetTextColor(on and C.gold[1] or C.muted[1], on and C.gold[2] or C.muted[2], on and C.gold[3] or C.muted[3])
	end
	pt:SetScript("OnClick", function(self)
		local e = self.entry
		if not (e and e.power) then return end
		e.power.set(not e.power.get())
		lib:RefreshDialog()
	end)
	pt:SetScript("OnEnter", function(self)
		local e = self.entry
		if not (e and e.power and e.power.tip) then return end
		ShowTip(self, "BELOW", e.power.tip)
	end)
	pt:SetScript("OnLeave", HideTip)
	pt:Hide()
	f.pageToggle = pt
	-- Knopfgruppe unter dem Titel: ein Knopf je Abschnitt (Darstellung, Verhalten, Andocken, ...), darunter nur dessen Einstellungen
	f.groupSel = {}
	f.tabBtns = {}
	f.tabs = CreateFrame("Frame", nil, f)
	f.tabs:SetPoint("TOPLEFT", f.sideBg, "TOPRIGHT", 18, -PAGE_HEAD)
	f.tabs:SetSize(CONTENT_W, 28)
	f.tabs:Hide()
	f.tabsH = 0

	-- Vorschaustreifen: ein Beispiel des gewählten Fensters. Das Addon zeichnet es (Register: sample), jedes Teil hat einen
	-- Klickbereich: Überfahren umrandet es, ein Klick springt zu seinen Einstellungen (siehe lib:RedrawSample).
	local stage = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
	-- gleicher Rahmen wie das Einstellungsfenster, direkt daran (die Ränder überlappen leicht, so wirkt es wie ein Teil davon)
	stage:SetPoint("TOPLEFT", f, "TOPRIGHT", -5, 0)
	stage:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", -5, 0)
	stage:SetWidth(STAGE_W)
	Backdrop(stage, C.bg, C.edge)
	stage:Hide()
	stage.band = Solid(stage, "BACKGROUND", C.band, 1)
	stage.band:SetPoint("TOPLEFT", 3, -3)
	stage.band:SetPoint("TOPRIGHT", -3, -3)
	stage.band:SetHeight(HEAD_H - 3)
	stage.title = Text(stage, "GameFontNormalLarge", 18)
	stage.title:SetPoint("LEFT", stage.band, "LEFT", 14, 0)
	BandTitle(stage.title, 22)
	stage.title:SetText(L.preview)
	stage.hosts = {}   -- je Fenster ein eigener Zeichenbereich samt Speicher (siehe lib:RedrawSample)
	stage.hint = Text(stage, "GameFontHighlightSmall", 11)
	stage.hint:SetPoint("BOTTOM", stage, "BOTTOM", 0, 12)
	stage.hint:SetWidth(STAGE_W - 30)
	stage.hint:SetJustifyH("CENTER")
	stage.hint:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
	stage.hint:SetText(L.sampleHint)
	stage.hint:Hide()
	f.stage = stage

	f.scroll = CreateFrame("ScrollFrame", nil, f)
	f.scroll:SetPoint("TOPLEFT", f.sideBg, "TOPRIGHT", 18, -PAGE_HEAD - 8)
	f.scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, FOOT_H + 8)
	f.content = CreateFrame("Frame", nil, f.scroll)
	f.content:SetSize(CONTENT_W, 10)
	f.scroll:SetScrollChild(f.content)
	-- Welche Einstellung liegt unter der Maus? Dann leuchten ihre Teile in der Vorschau (lib:HubLight). Abgefragt statt über
	-- OnEnter, weil Regler, Auswahl und Knöpfe einer Zeile die Maus selbst fangen.
	local lightWait = 0
	f.scroll:HookScript("OnUpdate", function(self, elapsed)
		lightWait = lightWait + elapsed
		if lightWait < 0.05 then return end
		lightWait = 0
		local spec
		if self:IsMouseOver() and not (f.query and f.query ~= "") then   -- in der Suche gibt es keine Vorschau
			for _, r in ipairs(f.rows or {}) do
				if r:IsVisible() and r.semSpec and r:IsMouseOver() then spec = r.semSpec break end
			end
		end
		if spec ~= f.litSpec then
			f.litSpec = spec
			lib:HubLight(spec)
		end
	end)
	f.scroll:EnableMouseWheel(true)
	f.scroll:SetScript("OnMouseWheel", function(self, delta)
		local max = math.max(0, f.content:GetHeight() - self:GetHeight())
		self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 30)))
	end)
	f.rows = {}

	-- Fußleiste
	f.foot = Solid(f, "BACKGROUND", C.side, 0)
	f.foot:SetPoint("BOTTOMLEFT", 3, 3)
	f.foot:SetPoint("BOTTOMRIGHT", -3, 3)
	f.foot:SetHeight(FOOT_H - 3)
	f.footLine = Solid(f, "ARTWORK", C.line)
	f.footLine:SetPoint("BOTTOMLEFT", f.foot, "TOPLEFT")
	f.footLine:SetPoint("BOTTOMRIGHT", f.foot, "TOPRIGHT")
	f.footLine:SetHeight(1)
	-- Knopf im Look des Titelbands (ui.HeaderButton), Inter 12
	local edit = ui.HeaderButton(f, L.editMode, 200, 34)
	edit:SetPoint("BOTTOMLEFT", 18, 11)
	edit.text:SetFont((lib.ownFonts and lib.ownFonts.text) or ui.TEXT_FONT or STANDARD_TEXT_FONT, 13, "")
	-- auffälliger als die übrigen Knöpfe: goldene Fläche mit dunkler Schrift
	edit.bg:SetColorTexture(C.button[1], C.button[2], C.button[3], 1)   -- Gold, mit Daylight UI dessen Akzent
	edit.text:SetTextColor(C.buttonText[1], C.buttonText[2], C.buttonText[3])
	edit.hl:SetColorTexture(1, 1, 1, 0.22)
	-- Verschiebe-Modus für alle Fenster aller Sexy-Addons (der Filter in der Leiste schränkt bei Bedarf ein)
	edit:SetScript("OnClick", function()
		lib:ToggleEditMode()
	end)
	f.hint = Text(f, "GameFontHighlightSmall")
	f.hint:SetPoint("BOTTOMRIGHT", -18, 21)
	f.hint:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
	f.hint:SetText("")   -- Hinweis "Änderungen gelten sofort" entfällt

	-- kurzes Aufleuchten der Zeile, zu der die Suche gesprungen ist
	f.flashes = {}
	local tick = 0
	f:SetScript("OnUpdate", function(_, dt)
		-- Vorschau mit laufenden Werten (z. B. herunterzählende Balken): die Kopie in festen Abständen nachziehen
		local active = f.stage and f.stage.active
		if active and active.live and active.live.interval then
			tick = tick + dt
			if tick >= active.live.interval then
				tick = 0
				lib:RedrawSample()
			end
		end
		if not next(f.flashes) then return end
		local now = GetTime()
		for frame, t0 in pairs(f.flashes) do
			local p = (now - t0) / 1.6
			if p >= 1 then
				frame.sxFlash:Hide()
				f.flashes[frame] = nil
			else
				frame.sxFlash:SetAlpha(0.3 * (1 - p) * (0.6 + 0.4 * math.abs(math.cos(p * math.pi * 3))))
			end
		end
	end)
	f:SetScript("OnShow", function()
		if lib.ApplyOwnStyle then lib:ApplyOwnStyle() end   -- gemeinsamer Stil (Style.lua), wenn das Einstellungsfenster ihn nutzt
		lib:BuildRail(); lib:BuildNav(); lib:BuildContent(true)
	end)
	f:SetScript("OnHide", function() lib:StopSample() end)
	return f
end

-- Zeilen im neuen Look (Mockup A) -------------------------------------------------------
-- Gleiche Zeilenarten wie im Edit-Mode-Dialog, aber flacher: Beschriftung links, Bedienelement rechts,
-- dünne Trennlinie darunter. Abschnitte (header) sind immer offen; "link"-Zeilen gibt es hier nicht,
-- weil die Seitenleiste schon zu allen Fenstern führt.

local HUBROWS = {}
local ROW_H2 = 42
local LABEL_W = 300

local function Outline(parent, layer)
	local t = Solid(parent, layer or "BACKGROUND", C.edge)   -- Randfarbe der Fenster (mit Daylight UI dessen Kartenrand)
	t:SetPoint("TOPLEFT", -1, 1)
	t:SetPoint("BOTTOMRIGHT", 1, -1)
	return t
end

local function Decorate(row, spec, noLine)
	if not noLine then
		row.line = Solid(row, "BACKGROUND", C.line)
		row.line:SetPoint("BOTTOMLEFT")
		row.line:SetPoint("BOTTOMRIGHT")
		row.line:SetHeight(1)
	end
	row.label = Text(row, "GameFontHighlight", 13)
	row.label:SetPoint("LEFT", 2, 0)
	local parent = row:GetParent()
	row.label:SetWidth(math.floor(((parent and parent:GetWidth()) or 614) * 0.48))
	row.label:SetJustifyH("LEFT")
	row.label:SetTextColor(C.text[1], C.text[2], C.text[3])
	row.label:SetText(spec.name or "")
	if spec.tooltip and row.EnableMouse then
		row:EnableMouse(true)
		row:SetScript("OnEnter", function(self)
			ShowTip(self, "RIGHT", spec.tooltip)
		end)
		row:SetScript("OnLeave", HideTip)
	end
	return row.label
end

function HUBROWS.header(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	row.text = Text(row, "GameFontNormal", 14)
	row.text:SetPoint("BOTTOMLEFT", 2, 8)
	row.text:SetTextColor(C.head[1], C.head[2], C.head[3])
	row.text:SetText(spec.name or "")
	row.line = Solid(row, "BACKGROUND", { C.edge[1], C.edge[2], C.edge[3], 0.55 })
	row.line:SetPoint("BOTTOMLEFT")
	row.line:SetPoint("BOTTOMRIGHT")
	row.line:SetHeight(1)
	return row, 44
end

function HUBROWS.divider(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	if spec.name and spec.name ~= "" then
		row.text = Text(row, "GameFontNormalSmall")
		row.text:SetPoint("BOTTOMLEFT", 2, 6)
		row.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
		row.text:SetText(spec.name)
	end
	row.line = Solid(row, "BACKGROUND", C.line)
	row.line:SetPoint("BOTTOMLEFT")
	row.line:SetPoint("BOTTOMRIGHT")
	row.line:SetHeight(1)
	return row, 30
end

function HUBROWS.check(parent, spec)
	local row = CreateFrame("Button", nil, parent)
	Decorate(row, spec)
	row.hl = Solid(row, "HIGHLIGHT", { 1, 1, 1, 0.04 })
	row.hl:SetAllPoints()
	row.box = CreateFrame("Frame", nil, row)
	row.box:SetSize(22, 22)
	row.box:SetPoint("RIGHT", -4, 0)
	Outline(row.box)
	Solid(row.box, "BORDER", C.field):SetAllPoints()
	row.mark = Solid(row.box, "OVERLAY", { C.mark[1], C.mark[2], C.mark[3], 1 })
	row.mark:SetPoint("TOPLEFT", 4, -4)
	row.mark:SetPoint("BOTTOMRIGHT", -4, 4)
	function row:Update() self.mark:SetShown(spec.get() and true or false) end
	-- Daylight UI übernehmen: Schalter von Daylight UI statt des Hakens (die Zeile bleibt der Klickbereich)
	local sw = lib.Style:Switch(row)
	if sw then
		row.box:Hide()
		sw:SetPoint("RIGHT", -4, 0)
		sw:EnableMouse(false)
		function row:Update() sw.SetOn(spec.get() and true or false) end
	end
	row:SetScript("OnClick", function()
		spec.set(not spec.get())
		if spec.relayout then lib:RebuildDialog() end
		lib:RefreshDialog()
	end)
	row:Update()
	return row, ROW_H2
end

function HUBROWS.slider(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	Decorate(row, spec)
	row.value = Text(row, "GameFontHighlight", 13)
	row.value:SetPoint("RIGHT", -4, 0)
	row.value:SetWidth(52)
	row.value:SetJustifyH("RIGHT")
	row.value:SetTextColor(C.head[1], C.head[2], C.head[3])
	local s = CreateFrame("Slider", nil, row)
	s:SetOrientation("HORIZONTAL")
	s:SetPoint("RIGHT", row.value, "LEFT", -14, 0)
	s:SetSize(200, 16)
	local track = Solid(s, "BACKGROUND", C.well)
	track:SetPoint("LEFT")
	track:SetPoint("RIGHT")
	track:SetHeight(4)
	s:SetThumbTexture("Interface\\Buttons\\WHITE8x8")
	local thumb = s:GetThumbTexture()
	thumb:SetSize(10, 16)
	thumb:SetVertexColor(C.mark[1], C.mark[2], C.mark[3], 1)
	s:SetMinMaxValues(spec.min, spec.max)
	s:SetValueStep(spec.step or 1)
	if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
	-- Daylight UI übernehmen: Spur, Füllung und Knauf von Daylight UI
	local look = lib.Style:SliderLook(s)
	local function Paint(v)
		if look then look.Fill((v - spec.min) / math.max(0.000001, spec.max - spec.min)) end
	end
	if look then
		track:Hide()
		row.value:SetTextColor(C.text[1], C.text[2], C.text[3])
		s:HookScript("OnSizeChanged", function() Paint(s:GetValue()) end)
	end
	local fmt = spec.format or function(v)
		if spec.step and spec.step < 1 then return string.format("%.2f", v) end
		return tostring(math.floor(v + 0.5))
	end
	local updating = false
	function row:Update()
		local v = spec.get() or spec.min
		updating = true
		s:SetValue(v)
		updating = false
		Paint(v)
		self.value:SetText(fmt(v))
	end
	s:SetScript("OnValueChanged", function(_, v)
		if updating then return end
		if spec.step and spec.step > 0 then v = math.floor(v / spec.step + 0.5) * spec.step end
		row.value:SetText(fmt(v))
		Paint(v)
		spec.set(v)
		lib:RedrawSample()   -- das Beispiel folgt dem Regler schon beim Ziehen
	end)
	row:Update()
	return row, ROW_H2
end

-- Auswahl: bis vier Möglichkeiten als Umschalter, sonst ein Knopf mit Liste
function HUBROWS.select(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	Decorate(row, spec)
	local options = spec.options
	if type(options) == "function" then options = options() end
	options = options or {}

	-- Umschalter nur, wenn alle Möglichkeiten nebeneinander passen; sonst Knopf mit Liste
	local fits = #options > 0 and #options <= 4
	if fits then
		local probe = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		probe:SetAlpha(0)
		local total = 0
		for _, o in ipairs(options) do
			probe:SetText(o.label or tostring(o.value))
			total = total + math.max(56, probe:GetStringWidth() + 26)
		end
		fits = total <= 300
	end

	if fits then
		row.segs = {}
		local total = 0
		local group = CreateFrame("Frame", nil, row)
		group:SetHeight(26)
		group:SetPoint("RIGHT", -4, 0)
		local outline = Outline(group)
		for i, o in ipairs(options) do
			-- Daylight UI übernehmen: Reiter von Daylight UI statt der eigenen Umschalter
			local tab = lib.Style:Tab(group, o.label or tostring(o.value))
			local b = tab or CreateFrame("Button", nil, group)
			b:SetHeight(26)
			local w
			if tab then
				outline:Hide()
				if b.FitWidth then b.FitWidth(14, 56) end
				w = b:GetWidth()
			else
				b.bg = Solid(b, "BORDER", C.field)
				b.bg:SetAllPoints()
				b.hl = Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.08 })
				b.hl:SetAllPoints()
				b.text = Text(b, "GameFontHighlightSmall", 12)
				b.text:SetPoint("CENTER")
				b.text:SetText(o.label or tostring(o.value))
				w = math.max(56, b.text:GetStringWidth() + 26)
				b:SetWidth(w)
			end
			b:SetPoint("LEFT", group, "LEFT", total, 0)
			total = total + w
			b:SetScript("OnClick", function()
				spec.set(o.value)
				lib:RefreshDialog()
			end)
			b.value = o.value
			row.segs[i] = b
		end
		group:SetWidth(math.max(1, total))
		function row:Update()
			local cur = spec.get()
			for _, b in ipairs(self.segs) do
				local on = b.value == cur
				if b.Pick then b.Pick(on) else
				b.bg:SetColorTexture(on and C.gold[1] or 0.07, on and C.gold[2] or 0.05, on and C.gold[3] or 0.035, 1)
				b.text:SetTextColor(on and 0.14 or C.text[1], on and 0.1 or C.text[2], on and 0.07 or C.text[3])
				end
			end
		end
	else
		local b = CreateFrame("Button", nil, row)
		b:SetSize(230, 26)
		b:SetPoint("RIGHT", -4, 0)
		b.edge = Outline(b)
		b.bg = Solid(b, "BORDER", C.field)
		b.bg:SetAllPoints()
		b.hl = Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.08 })
		b.hl:SetAllPoints()
		b.text = Text(b, "GameFontHighlightSmall", 12)
		b.text:SetPoint("LEFT", 10, 0)
		b.text:SetPoint("RIGHT", -22, 0)
		b.text:SetJustifyH("LEFT")
		b.text:SetWordWrap(false)
		b.arrow = Text(b, "GameFontNormalSmall")
		b.arrow:SetPoint("RIGHT", -8, 0)
		b.arrow:SetTextColor(C.head[1], C.head[2], C.head[3])
		b.arrow:SetText("v")
		lib.Style:Select(b)   -- Daylight UI übernehmen: Auswahlfeld im Look von Daylight UI
		b:SetScript("OnClick", function(self) ui.OpenSelectMenu(self, spec) end)
		function row:Update()
			local cur = spec.get()
			local label, shown = tostring(cur), nil
			local list = spec.options
			if type(list) == "function" then list = list() end
			for _, o in ipairs(list or {}) do
				if o.value == cur then label, shown = o.label or tostring(o.value), o break end
			end
			b.text:SetText(label)
			ui.ApplyOptionFont(b.text, shown, "GameFontHighlightSmall", 12)
		end
	end
	row:Update()
	return row, ROW_H2
end

-- Theme-Karten: je Theme eine kleine Vorschau (ein Fenster mit Titelband, Zeilen, Pille und Knopf in den Farben des Themes), die gewählte
-- ist umrandet. Ein Klick wählt das Theme (spec.set(id)).
local CARD_W, CARD_H, CARD_GAP, CARD_COLS = 176, 132, 12, 3

local function ThemeCard(parent, opt, spec)
	local def = lib.themes[opt.value]
	local col = lib:ThemeColors(opt.value)
	local card = CreateFrame("Button", nil, parent)
	card:SetSize(CARD_W, CARD_H)
	card.sel = Solid(card, "BACKGROUND", { C.gold[1], C.gold[2], C.gold[3], 1 }, -1)
	card.sel:SetPoint("TOPLEFT", -2, 2)
	card.sel:SetPoint("BOTTOMRIGHT", 2, -2)
	card.sel:Hide()
	-- neutraler Hintergrund und Rand, unabhängig vom gültigen Theme: so sind die Vorschauen aller Themes gleich gut zu erkennen
	card.frame = Solid(card, "BACKGROUND", { 0.30, 0.30, 0.33, 1 }, 0)
	card.frame:SetAllPoints()
	card.fill = Solid(card, "BACKGROUND", { 0.075, 0.075, 0.085, 1 }, 1)
	card.fill:SetPoint("TOPLEFT", 1, -1)
	card.fill:SetPoint("BOTTOMRIGHT", -1, 1)
	card.hl = Solid(card, "HIGHLIGHT", { 1, 1, 1, 0.06 }, 0)
	card.hl:SetAllPoints()

	-- das Beispiel-Fenster
	local w = card:CreateTexture(nil, "ARTWORK", nil, 0)
	w:SetPoint("TOPLEFT", 6, -6)
	w:SetPoint("BOTTOMRIGHT", -6, 26)
	w:SetColorTexture(col.BG[1], col.BG[2], col.BG[3], 1)
	local border = card:CreateTexture(nil, "ARTWORK", nil, -1)
	border:SetPoint("TOPLEFT", w, "TOPLEFT", -1, 1)
	border:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 1, -1)
	local bc = (def and def.previewBorder) or col.EDGE   -- Rand des Fensters (wie im Spiel), nicht die Farbe der Badges
	border:SetColorTexture(bc[1], bc[2], bc[3], 1)
	if def and def.previewGradient then
		local g = card:CreateTexture(nil, "ARTWORK", nil, 0)
		g:SetAllPoints(w)
		g:SetTexture("Interface\\Buttons\\WHITE8x8")
		lib.SetVerticalGradient(g, def.previewGradient.top, def.previewGradient.bottom)
	end
	local band = card:CreateTexture(nil, "ARTWORK", nil, 1)
	band:SetPoint("TOPLEFT", w, "TOPLEFT", 0, 0)
	band:SetPoint("TOPRIGHT", w, "TOPRIGHT", 0, 0)
	band:SetHeight(16)
	band:SetColorTexture(col.BAND[1], col.BAND[2], col.BAND[3], 1)
	local title = Text(card, "GameFontNormalSmall", 10)
	title:SetPoint("LEFT", band, "LEFT", 6, 0)
	title:SetTextColor(col.GOLD[1], col.GOLD[2], col.GOLD[3])
	title:SetText("Quests")
	if def and def.previewLine then
		local line = card:CreateTexture(nil, "OVERLAY", nil, 2)
		line:SetPoint("TOPLEFT", w, "TOPLEFT", 0, 0)
		line:SetPoint("TOPRIGHT", w, "TOPRIGHT", 0, 0)
		line:SetHeight(2)
		line:SetColorTexture(col.ACCENT[1], col.ACCENT[2], col.ACCENT[3], 1)
	end
	if def and def.preview then pcall(def.preview, card, w, band) end
	for i = 1, 2 do
		local row = card:CreateTexture(nil, "ARTWORK", nil, 1)
		row:SetPoint("TOPLEFT", band, "BOTTOMLEFT", 5, -5 - (i - 1) * 21)
		row:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", -5, -5 - (i - 1) * 21)
		row:SetHeight(18)
		row:SetColorTexture(col.ROWBG[1], col.ROWBG[2], col.ROWBG[3], 1)
		local label = Text(card, "GameFontHighlightSmall", 9)
		label:SetPoint("LEFT", row, "LEFT", 5, 0)
		label:SetTextColor(0.9, 0.88, 0.82)
		label:SetText(i == 1 and "Wolves slain" or "Pelt")
		local tone = col.tones[i == 1 and "warn" or "ok"]
		local pill = card:CreateTexture(nil, "ARTWORK", nil, 2)
		pill:SetPoint("RIGHT", row, "RIGHT", -4, 0)
		pill:SetSize(30, 12)
		pill:SetColorTexture(tone.bg[1], tone.bg[2], tone.bg[3], 1)
		local pt = Text(card, "GameFontHighlightSmall", 9)
		pt:SetPoint("CENTER", pill, "CENTER")
		pt:SetTextColor(tone.fg[1], tone.fg[2], tone.fg[3])
		pt:SetText(i == 1 and "5/8" or "1/1")
	end
	local btn = card:CreateTexture(nil, "ARTWORK", nil, 1)
	btn:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 5, 5)
	btn:SetSize(54, 14)
	btn:SetColorTexture(col.BAND[1], col.BAND[2], col.BAND[3], 1)
	local btnEdge = card:CreateTexture(nil, "ARTWORK", nil, 0)
	btnEdge:SetPoint("TOPLEFT", btn, "TOPLEFT", -1, 1)
	btnEdge:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 1, -1)
	btnEdge:SetColorTexture(col.EDGE[1], col.EDGE[2], col.EDGE[3], 1)
	local bt = Text(card, "GameFontHighlightSmall", 9)
	bt:SetPoint("CENTER", btn, "CENTER")
	bt:SetTextColor(col.GOLD[1], col.GOLD[2], col.GOLD[3])
	bt:SetText("Teilen")

	card.name = Text(card, "GameFontHighlight", 12)
	card.name:SetPoint("BOTTOM", card, "BOTTOM", 0, 6)
	card.name:SetTextColor(0.90, 0.90, 0.92)
	card.name:SetText(opt.label or opt.value)
	card.value = opt.value
	card:SetScript("OnClick", function()
		spec.set(opt.value)
		lib:RefreshDialog()
	end)
	return card
end

function HUBROWS.themes(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	row.cards = {}
	function row:Rebuild()
		for _, c in ipairs(self.cards) do c:Hide() end
		wipe(self.cards)
		local options = spec.options
		if type(options) == "function" then options = options() end
		-- immer drei Karten nebeneinander, dann die nächste Reihe darunter
		for i, opt in ipairs(options or {}) do
			local card = ThemeCard(row, opt, spec)
			local col, line = (i - 1) % CARD_COLS, math.floor((i - 1) / CARD_COLS)
			card:SetPoint("TOPLEFT", row, "TOPLEFT", col * (CARD_W + CARD_GAP), -4 - line * (CARD_H + CARD_GAP))
			self.cards[i] = card
		end
		self.lines = math.max(1, math.ceil(#self.cards / CARD_COLS))
	end
	row:Rebuild()
	function row:Update()
		local cur = spec.get()
		for _, c in ipairs(self.cards) do c.sel:SetShown(c.value == cur) end
	end
	row:Update()
	return row, row.lines * (CARD_H + CARD_GAP) + 4
end

function HUBROWS.color(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	Decorate(row, spec)
	-- Daylight UI übernehmen: Farbfeld von Daylight UI (runder Rand, sein Farbwähler)
	local dsw = lib.Style:Swatch(row, function()
		local r, g, bl = spec.get()
		return { r or 1, g or 1, bl or 1 }
	end, function(c)
		local _, _, _, a = spec.get()
		spec.set(c[1], c[2], c[3], c[4] or a or 1)
		lib:RefreshDialog()
	end, spec.hasAlpha)
	if dsw then
		dsw:SetPoint("RIGHT", -4, 0)
		function row:Update() dsw.Refresh() end
		row:Update()
		return row, ROW_H2
	end
	local b = CreateFrame("Button", nil, row)
	b:SetSize(48, 22)
	b:SetPoint("RIGHT", -4, 0)
	Outline(b)
	b.swatch = Solid(b, "BORDER", { 1, 1, 1, 1 })
	b.swatch:SetAllPoints()
	function row:Update()
		local r, g, bl = spec.get()
		b.swatch:SetColorTexture(r or 1, g or 1, bl or 1, 1)
	end
	b:SetScript("OnClick", function()
		local r, g, bl, a = spec.get()
		local function Apply()
			local nr, ng, nb = ColorPickerFrame:GetColorRGB()
			local na = spec.hasAlpha and ColorPickerFrame:GetColorAlpha() or 1
			spec.set(nr, ng, nb, na)
			lib:RefreshDialog()
		end
		ColorPickerFrame:SetupColorPickerAndShow({
			r = r or 1, g = g or 1, b = bl or 1, opacity = a or 1, hasOpacity = spec.hasAlpha and true or false,
			swatchFunc = Apply, opacityFunc = Apply,
			cancelFunc = function()
				spec.set(r or 1, g or 1, bl or 1, a or 1)
				lib:RefreshDialog()
			end,
		})
	end)
	row:Update()
	return row, ROW_H2
end

function HUBROWS.button(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	local b = CreateFrame("Button", nil, row)
	b:SetPoint("LEFT", 2, 0)
	b:SetHeight(28)
	b.edge = Outline(b)
	b.bg = Solid(b, "BORDER", C.field)
	b.bg:SetAllPoints()
	b.hl = Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.08 })
	b.hl:SetAllPoints()
	b.text = Text(b, "GameFontHighlight", 13)
	b.text:SetPoint("CENTER")
	b.text:SetTextColor(C.title[1], C.title[2], C.title[3])
	b.text:SetText(spec.name or "")
	b:SetWidth(math.max(160, b.text:GetStringWidth() + 36))
	lib.Style:Button(b)   -- Daylight UI übernehmen: Knopf im Look und mit der Animation von Daylight UI
	b:SetScript("OnClick", function()
		if spec.onClick then spec.onClick() end
		lib:RefreshDialog()
	end)
	function row:Update() end
	return row, 40
end

-- Verweis auf ein zugehöriges Fenster (nur im kleinen Edit-Mode-Dialog; im Hub führt die Seitenleiste dorthin)
function HUBROWS.link(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	local b = CreateFrame("Button", nil, row)
	b:SetPoint("TOPLEFT", 2, -6)
	b:SetPoint("TOPRIGHT", -4, -6)
	b:SetHeight(28)
	Outline(b)
	Solid(b, "BORDER", C.band):SetAllPoints()
	Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.08 }):SetAllPoints()
	b.text = Text(b, "GameFontNormal", 13)
	b.text:SetPoint("LEFT", 10, 0)
	b.text:SetTextColor(C.head[1], C.head[2], C.head[3])
	b.text:SetText(spec.name or "")
	b.arrow = Text(b, "GameFontNormal", 13)
	b.arrow:SetPoint("RIGHT", -10, 0)
	b.arrow:SetTextColor(C.head[1], C.head[2], C.head[3])
	b.arrow:SetText(">>")
	b:SetScript("OnClick", function()
		local f = spec.frame
		if type(f) == "function" then f = f() end
		local e = f and lib.entries[f]
		if e then lib:Navigate(e) end
	end)
	function row:Update() end
	return row, 40
end

-- Textfeld mit aktuellem Wert: Enter oder Verlassen des Felds übernimmt ihn, Esc verwirft
function HUBROWS.input(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	Decorate(row, spec)
	local box = CreateFrame("EditBox", nil, row)
	box:SetAutoFocus(false)
	ui.Face(box, "GameFontHighlight")
	box:SetHeight(26)
	box:SetPoint("RIGHT", -4, 0)
	box:SetPoint("LEFT", row.label, "RIGHT", 8, 0)
	box:SetTextInsets(8, 8, 0, 0)
	box:SetMaxLetters(spec.maxLetters or 120)
	local boxEdge = Outline(box)
	local boxFill = Solid(box, "BORDER", C.field)
	boxFill:SetAllPoints()
	-- Daylight UI übernehmen: Eingabefeld im Look von Daylight UI
	if lib.Style:InputLook(box) then boxEdge:Hide(); boxFill:Hide() end
	box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEscapePressed", function(self) self.cancel = true; self:ClearFocus() end)
	box:SetScript("OnEditFocusLost", function(self)
		if self.cancel then
			self.cancel = nil
		else
			spec.set(box:GetText() or "")
			lib:RefreshDialog()
		end
		row:Update()
	end)
	function row:Update()
		if not box:HasFocus() then box:SetText(spec.get() or "") end
	end
	row:Update()
	return row, ROW_H2
end

-- Zeile mit Name links und einem Knopf rechts (z. B. Liste mit "Einblenden")
function HUBROWS.buttonrow(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	row.line = Solid(row, "BACKGROUND", C.line)
	row.line:SetPoint("BOTTOMLEFT")
	row.line:SetPoint("BOTTOMRIGHT")
	row.line:SetHeight(1)
	local b = CreateFrame("Button", nil, row)
	b:SetSize(110, 26)
	b:SetPoint("RIGHT", -4, 0)
	b.edge = Outline(b)
	b.bg = Solid(b, "BORDER", C.field)
	b.bg:SetAllPoints()
	b.hl = Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.08 })
	b.hl:SetAllPoints()
	b.text = Text(b, "GameFontHighlight", 13)
	b.text:SetPoint("CENTER")
	b.text:SetTextColor(C.title[1], C.title[2], C.title[3])
	b.text:SetText(spec.text or "")
	lib.Style:Button(b)   -- Daylight UI übernehmen: Knopf im Look und mit der Animation von Daylight UI
	b:SetScript("OnClick", function()
		if spec.onClick then spec.onClick() end
		lib:RefreshDialog()
	end)
	row.label = Text(row, "GameFontHighlight", 13)
	row.label:SetPoint("LEFT", 2, 0)
	row.label:SetPoint("RIGHT", b, "LEFT", -12, 0)
	row.label:SetJustifyH("LEFT")
	row.label:SetWordWrap(false)
	row.label:SetTextColor(C.text[1], C.text[2], C.text[3])
	row.label:SetText(spec.name or "")
	-- Mouseover: spec.onEnter(frame) zeigt z. B. einen Tooltip, spec.onLeave() räumt ihn weg (Standard: GameTooltip ausblenden)
	if spec.onEnter then
		row:EnableMouse(true)
		row:SetScript("OnEnter", function(self) spec.onEnter(self) end)
		row:SetScript("OnLeave", function()
			if spec.onLeave then spec.onLeave() else GameTooltip:Hide() end
		end)
	end
	function row:Update() end
	return row, ROW_H2
end

-- Tastenwahl: der Knopf zeigt die gewählte Taste, ein Klick startet die Abfrage
function HUBROWS.keybind(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	Decorate(row, spec)
	local right = -4
	if spec.onClear then
		local x = CreateFrame("Button", nil, row)
		x:SetSize(26, 26)
		x:SetPoint("RIGHT", -4, 0)
		x.edge = Outline(x)
		x.bg = Solid(x, "BORDER", C.field)
		x.bg:SetAllPoints()
		x.hl = Solid(x, "HIGHLIGHT", { 1, 1, 1, 0.08 })
		x.hl:SetAllPoints()
		x.text = Text(x, "GameFontHighlight", 13)
		x.text:SetPoint("CENTER")
		x.text:SetText("x")
		lib.Style:Button(x)   -- Daylight UI übernehmen
		x:SetScript("OnClick", function()
			spec.onClear()
			lib:RefreshDialog()
		end)
		right = -38
	end
	local b = CreateFrame("Button", nil, row)
	b:SetSize(210, 26)
	b:SetPoint("RIGHT", right, 0)
	b.edge = Outline(b)
	b.bg = Solid(b, "BORDER", C.field)
	b.bg:SetAllPoints()
	b.hl = Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.08 })
	b.hl:SetAllPoints()
	b.text = Text(b, "GameFontHighlight", 13)
	b.text:SetPoint("CENTER")
	lib.Style:Button(b)   -- Daylight UI übernehmen
	b:SetScript("OnClick", function()
		if spec.onClick then spec.onClick() end
		lib:RefreshDialog()
	end)
	function row:Update()
		local waiting = spec.waiting and spec.waiting()
		local key = spec.get and spec.get()
		if waiting then
			b.text:SetText(lib.L.pressKey)
			b.text:SetTextColor(C.head[1], C.head[2], C.head[3])
		elseif key and key ~= "" then
			b.text:SetText(key)
			b.text:SetTextColor(C.head[1], C.head[2], C.head[3])
		else
			b.text:SetText(lib.L.unbound)
			b.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
		end
	end
	row:Update()
	return row, ROW_H2
end

function HUBROWS.edit(parent, spec)
	local row = CreateFrame("Frame", nil, parent)
	row.label = Text(row, "GameFontHighlight", 13)
	row.label:SetPoint("TOPLEFT", 2, -6)
	row.label:SetTextColor(C.text[1], C.text[2], C.text[3])
	row.label:SetText(spec.name or "")
	local box = CreateFrame("EditBox", nil, row)
	box:SetAutoFocus(false)
	ui.Face(box, "GameFontHighlight")
	box:SetSize(320, 26)
	box:SetPoint("TOPLEFT", 2, -26)
	box:SetTextInsets(8, 8, 0, 0)
	box:SetMaxLetters(80)
	local boxEdge = Outline(box)
	local boxFill = Solid(box, "BORDER", C.field)
	boxFill:SetAllPoints()
	if lib.Style:InputLook(box) then boxEdge:Hide(); boxFill:Hide() end   -- Daylight UI übernehmen
	local add = CreateFrame("Button", nil, row)
	add:SetSize(40, 26)
	add:SetPoint("LEFT", box, "RIGHT", 10, 0)
	add.edge = Outline(add)
	add.bg = Solid(add, "BORDER", { ui.GREEN[1], ui.GREEN[2], ui.GREEN[3], 1 })
	add.bg:SetAllPoints()
	add.hl = Solid(add, "HIGHLIGHT", { 1, 1, 1, 0.15 })
	add.hl:SetAllPoints()
	add.text = Text(add, "GameFontHighlight", 14)
	add.text:SetPoint("CENTER")
	add.text:SetText("+")
	lib.Style:Button(add)   -- Daylight UI übernehmen
	local function submit()
		local text = (box:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
		box:ClearFocus()
		if text ~= "" and spec.onSubmit then
			box:SetText("")
			spec.onSubmit(text)
			lib:RebuildDialog()
		end
	end
	box:SetScript("OnEnterPressed", submit)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	add:SetScript("OnClick", submit)
	function row:Update() end
	return row, 64
end

-- Liste mit Details: links die Einträge (z. B. Instanzen), rechts die Zeilen des gewählten Eintrags mit Suche, Hinzufügen und
-- Entfernen. Spezifikation { type = "masterdetail", height, addText, hint, clearText, emptyText, lists, selected, select, items,
-- toggle, remove, add, clear, footer }:
--   lists() -> { { key, name, badge, marker }, ... }     selected() -> key     select(key)
--   items(key) -> { { name, on }, ... }                    toggle(key, name, on)   remove(key, name)
--   add(key, text)   clear(key)   footer(key, shown, total) -> Text
-- Das Eingabefeld filtert die Zeilen beim Tippen; Enter oder der Knopf legt den Text als neue Zeile an.
function HUBROWS.masterdetail(parent, spec)
	local LIST_W, ITEM_H = 190, 28
	local H = spec.height or 340
	local detailW = CONTENT_W - LIST_W - 12
	local row = CreateFrame("Frame", nil, parent)

	local function Box(frame)
		Outline(frame)
		Solid(frame, "BORDER", C.field):SetAllPoints()
	end

	local function Scroller(owner, w, h, x, y)
		local sf = CreateFrame("ScrollFrame", nil, owner)
		sf:SetPoint("TOPLEFT", x, y)
		sf:SetSize(w, h)
		local content = CreateFrame("Frame", nil, sf)
		content:SetSize(w, 1)
		sf:SetScrollChild(content)
		sf:EnableMouseWheel(true)
		sf:SetScript("OnMouseWheel", function(self, delta)
			local max = math.max(0, content:GetHeight() - h)
			self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * ITEM_H * 2)))
		end)
		return sf, content
	end

	-- linke Liste
	local left = CreateFrame("Frame", nil, row)
	left:SetPoint("TOPLEFT", 0, 0)
	left:SetSize(LIST_W, H - 6)
	Box(left)
	local leftScroll, leftContent = Scroller(left, LIST_W - 8, H - 14, 4, -4)
	local leftItems = {}

	-- rechtes Detail
	local right = CreateFrame("Frame", nil, row)
	right:SetPoint("TOPLEFT", LIST_W + 12, 0)
	right:SetSize(detailW, H - 6)
	Box(right)

	local addBtn = ui.HeaderButton(right, spec.addText or "+", 96, 26)
	addBtn:SetPoint("TOPRIGHT", -8, -8)
	local box = CreateFrame("EditBox", nil, right)
	box:SetAutoFocus(false)
	ui.Face(box, "GameFontHighlight")
	box:SetHeight(26)
	box:SetPoint("TOPLEFT", 8, -8)
	box:SetPoint("RIGHT", addBtn, "LEFT", -8, 0)
	box:SetTextInsets(8, 8, 0, 0)
	box:SetMaxLetters(80)
	Outline(box)
	Solid(box, "BORDER", C.well):SetAllPoints()
	local hint = Text(box, "GameFontHighlightSmall", 12)
	hint:SetPoint("LEFT", 8, 0)
	hint:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
	hint:SetText(spec.hint or "")

	local listH = H - 6 - 52 - 44
	local detailScroll, detailContent = Scroller(right, detailW - 16, listH, 8, -44)
	local detailRows = {}
	local empty = Text(right, "GameFontHighlightSmall", 12)
	empty:SetPoint("TOPLEFT", 14, -56)
	empty:SetWidth(detailW - 28)
	empty:SetJustifyH("LEFT")
	empty:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
	empty:SetText(spec.emptyText or "")
	local footer = Text(right, "GameFontHighlightSmall", 12)
	footer:SetPoint("BOTTOMLEFT", 10, 14)
	footer:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
	local clearBtn = ui.HeaderButton(right, spec.clearText or "", 150, 24)
	clearBtn:SetPoint("BOTTOMRIGHT", -8, 8)

	local filter = ""

	local function LeftItem(i)
		local b = leftItems[i]
		if b then return b end
		b = CreateFrame("Button", nil, leftContent)
		b:SetSize(LIST_W - 8, ITEM_H)
		b:SetPoint("TOPLEFT", 0, -(i - 1) * ITEM_H)
		b.bg = Solid(b, "BACKGROUND", C.sel)
		b.bg:SetAllPoints()
		b.bar = Solid(b, "ARTWORK", { C.gold[1], C.gold[2], C.gold[3], 1 })
		b.bar:SetPoint("TOPLEFT")
		b.bar:SetPoint("BOTTOMLEFT")
		b.bar:SetWidth(2)
		Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.05 }):SetAllPoints()
		b.dot = Solid(b, "ARTWORK", { 0.48, 0.88, 0.56, 1 })
		b.dot:SetSize(7, 7)
		b.dot:SetPoint("LEFT", 8, 0)
		b.text = Text(b, "GameFontHighlight", 12)
		b.text:SetPoint("LEFT", 22, 0)
		b.text:SetPoint("RIGHT", -30, 0)
		b.text:SetJustifyH("LEFT")
		b.text:SetWordWrap(false)
		b.badge = Text(b, "GameFontHighlightSmall", 11)
		b.badge:SetPoint("RIGHT", -8, 0)
		b.badge:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
		b:SetScript("OnClick", function(self)
			spec.select(self.key)
			lib:RefreshDialog()
		end)
		leftItems[i] = b
		return b
	end

	local function DetailRow(i)
		local r = detailRows[i]
		if r then return r end
		r = CreateFrame("Button", nil, detailContent)
		r:SetSize(detailW - 16, ITEM_H)
		r:SetPoint("TOPLEFT", 0, -(i - 1) * ITEM_H)
		r.line = Solid(r, "BACKGROUND", { C.line[1], C.line[2], C.line[3], 0.6 })
		r.line:SetPoint("BOTTOMLEFT")
		r.line:SetPoint("BOTTOMRIGHT")
		r.line:SetHeight(1)
		Solid(r, "HIGHLIGHT", { 1, 1, 1, 0.04 }):SetAllPoints()
		r.box = CreateFrame("Frame", nil, r)
		r.box:SetSize(16, 16)
		r.box:SetPoint("LEFT", 4, 0)
		Outline(r.box)
		Solid(r.box, "BORDER", C.field):SetAllPoints()
		r.mark = Solid(r.box, "OVERLAY", { C.mark[1], C.mark[2], C.mark[3], 1 })
		r.mark:SetPoint("TOPLEFT", 3, -3)
		r.mark:SetPoint("BOTTOMRIGHT", -3, 3)
		r.text = Text(r, "GameFontHighlight", 12)
		r.text:SetPoint("LEFT", 30, 0)
		r.text:SetPoint("RIGHT", -30, 0)
		r.text:SetJustifyH("LEFT")
		r.text:SetWordWrap(false)
		r.x = CreateFrame("Button", nil, r)
		r.x:SetSize(22, 22)
		r.x:SetPoint("RIGHT", -2, 0)
		r.x.text = Text(r.x, "GameFontHighlight", 12)
		r.x.text:SetPoint("CENTER")
		r.x.text:SetText("x")
		r.x.text:SetTextColor(0.55, 0.5, 0.42)
		r.x:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 0.55, 0.45) end)
		r.x:SetScript("OnLeave", function(self) self.text:SetTextColor(0.55, 0.5, 0.42) end)
		r.x:SetScript("OnClick", function(self)
			local owner = self:GetParent()
			spec.remove(owner.list, owner.item)
			lib:RefreshDialog()
		end)
		r:SetScript("OnClick", function(self)
			spec.toggle(self.list, self.item, not self.on)
			lib:RefreshDialog()
		end)
		detailRows[i] = r
		return r
	end

	local function Redraw()
		local lists = spec.lists() or {}
		local sel = spec.selected()
		local found
		for _, l in ipairs(lists) do if l.key == sel then found = true end end
		if not found and lists[1] then
			sel = lists[1].key
			spec.select(sel)
		end

		for i, l in ipairs(lists) do
			local b = LeftItem(i)
			b.key = l.key
			b.text:SetText(l.name or "")
			b.badge:SetText(l.badge or "")
			b.dot:SetShown(l.marker and true or false)
			local on = l.key == sel
			b.bg:SetShown(on)
			b.bar:SetShown(on)
			b.text:SetTextColor(on and C.title[1] or C.text[1], on and C.title[2] or C.text[2], on and C.title[3] or C.text[3])
			b:Show()
		end
		for i = #lists + 1, #leftItems do leftItems[i]:Hide() end
		leftContent:SetHeight(math.max(1, #lists * ITEM_H))

		if row.lastSel ~= sel then
			row.lastSel = sel
			detailScroll:SetVerticalScroll(0)
		end

		local items = (found or lists[1]) and spec.items(sel) or {}
		local shown, total = 0, #items
		local needle = filter:lower()
		for _, it in ipairs(items) do
			if needle == "" or it.name:lower():find(needle, 1, true) then
				shown = shown + 1
				local r = DetailRow(shown)
				r.list, r.item, r.on = sel, it.name, it.on and true or false
				r.text:SetText(it.name)
				r.text:SetTextColor(it.on and C.text[1] or 0.5, it.on and C.text[2] or 0.46, it.on and C.text[3] or 0.38)
				r.mark:SetShown(it.on and true or false)
				r:Show()
			end
		end
		for i = shown + 1, #detailRows do detailRows[i]:Hide() end
		detailContent:SetHeight(math.max(1, shown * ITEM_H))

		local none = #lists == 0
		empty:SetShown(none)
		hint:SetText((none and spec.noneHint) or spec.hint or "")
		box:SetEnabled(not none)
		addBtn:SetAlpha(none and 0.4 or 1)
		clearBtn:SetShown(not none)
		footer:SetText((not none and spec.footer) and spec.footer(sel, shown, total) or "")
	end

	local function Add()
		local text = (box:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
		local sel = spec.selected()
		if text ~= "" and sel ~= nil then
			box:SetText("")
			box:ClearFocus()
			spec.add(sel, text)
			filter = ""
			lib:RefreshDialog()
		end
	end
	addBtn:SetScript("OnClick", Add)
	box:SetScript("OnEnterPressed", Add)
	box:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
	box:SetScript("OnTextChanged", function(self)
		local text = self:GetText() or ""
		hint:SetShown(text == "")
		filter = text
		Redraw()
	end)
	clearBtn:SetScript("OnClick", function()
		local sel = spec.selected()
		if sel ~= nil then spec.clear(sel) end
		lib:RefreshDialog()
	end)

	function row:Update() Redraw() end
	return row, H
end

-- X und Y der Position
function HUBROWS.position(parent, spec, entry)
	local row = CreateFrame("Frame", nil, parent)
	Decorate(row, { name = lib.L.position })
	row.boxes = {}
	local function Make(label, key, rightOffset)
		local e = CreateFrame("EditBox", nil, row)
		e:SetSize(72, 26)
		e:SetPoint("RIGHT", rightOffset, 0)
		e:SetAutoFocus(false)
		ui.Face(e, "GameFontHighlight")
		e:SetJustifyH("CENTER")
		Outline(e)
		Solid(e, "BORDER", C.field):SetAllPoints()
		local fs = Text(row, "GameFontNormalSmall")
		fs:SetPoint("RIGHT", e, "LEFT", -8, 0)
		fs:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
		fs:SetText(label)
		e:SetScript("OnEnterPressed", function(self)
			local v = tonumber(self:GetText())
			self:ClearFocus()
			if v then
				entry.db[key] = v
				ui.ApplyPosition(entry)
				if entry.onMoved then entry.onMoved(entry.frame) end
			end
			lib:RefreshDialog()
		end)
		e:SetScript("OnEscapePressed", function(self) self:ClearFocus() lib:RefreshDialog() end)
		row.boxes[key] = e
	end
	Make("Y", "y", -4)
	Make("X", "x", -118)
	function row:Update()
		local x, y = entry.db.x, entry.db.y
		if not (x and y) then x, y = entry.frame:GetLeft(), entry.frame:GetBottom() end
		if not self.boxes.x:HasFocus() then self.boxes.x:SetText(x and string.format("%d", x + 0.5) or "") end
		if not self.boxes.y:HasFocus() then self.boxes.y:SetText(y and string.format("%d", y + 0.5) or "") end
	end
	row:Update()
	return row, ROW_H2
end

lib.ShortName = ShortName   -- für die Tabs im Edit-Mode-Dialog

-- Der kleine Edit-Mode-Dialog übernimmt Zeilen und Farben des Hubs (siehe CreateDialog in SexyEditMode.lua)
lib.HubStyle = { rows = HUBROWS, C = C }
lib.hasMasterDetail = true   -- Zeilenart "masterdetail" gibt es (Addons prüfen das, bevor sie sie benutzen)

-- Leiste, Menü, Suche -----------------------------------------------------------------

local function Plain(text)
	return (tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

local function IconOf(a)
	if a.icon then return a.icon end
	if a.id == "_other" then return "Interface/AddOns/SexyEditMode/icon.tga" end
	return "Interface/AddOns/" .. a.id .. "/icon.tga"
end

-- Kurzname unter dem Symbol: "SexyQuestHelper" -> "QuestHelper"
local function RailName(a)
	return (a.title:gsub("^Sexy", ""))
end

local function SelectedAddonId(self)
	local e = self.hubSelected
	if e then return e.addon or "_other" end
	local g = Groups()[1]
	return g and g.addon.id
end

local function RailItem(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(RAIL_W, RAIL_ITEM_H)
	b.sel = Solid(b, "BACKGROUND", C.sel)
	b.sel:SetAllPoints()
	b.bar = Solid(b, "ARTWORK", { C.gold[1], C.gold[2], C.gold[3], 1 })
	b.bar:SetPoint("TOPLEFT")
	b.bar:SetPoint("BOTTOMLEFT")
	b.bar:SetWidth(3)
	b.hl = Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.05 })
	b.hl:SetAllPoints()
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(40, 40)
	b.icon:SetPoint("TOP", 0, -9)
	b.text = Text(b, "GameFontHighlightSmall", 11)
	b.text:SetPoint("TOP", b.icon, "BOTTOM", 0, -5)
	b.text:SetWidth(RAIL_W - 6)
	b.text:SetJustifyH("CENTER")
	b.text:SetWordWrap(false)
	b:SetScript("OnClick", function(self)
		if self.news then lib:HubShowNews()
		elseif self.profile then lib:HubShowProfiles()
		else lib:HubSelectAddon(self.addonId) end
	end)
	b:SetScript("OnEnter", function(self)
		if not self.title then return end
		ShowTip(self, "RIGHT", self.title)
	end)
	b:SetScript("OnLeave", HideTip)
	lib.Style:Hover(b)   -- Daylight UI übernehmen
	return b
end

function lib:BuildRail()
	local hub = self.hub
	if not hub then return end
	for _, it in ipairs(hub.railItems) do it:Hide(); it:ClearAllPoints() end
	local selId, n = SelectedAddonId(self), 0
	for _, g in ipairs(Groups()) do
		if g.count > 0 then
			n = n + 1
			local it = hub.railItems[n]
			if not it then it = RailItem(hub); hub.railItems[n] = it end
			local a = g.addon
			it:SetPoint("TOPLEFT", hub.railBg, "TOPLEFT", 0, -(6 + (n - 1) * RAIL_ITEM_H))
			it.addonId, it.title = a.id, a.title
			it.icon:SetTexture(IconOf(a))
			it.text:SetText(RailName(a))
			it.profile, it.news = nil, nil
			if it.dot then it.dot:Hide() end
			local on = a.id == selId and not self.hubProfiles
			it.sel:SetShown(on)
			it.bar:SetShown(on)
			local c = on and C.title or C.text
			it.text:SetTextColor(c[1], c[2], c[3])
			it.icon:SetAlpha(on and 1 or 0.8)
			it:Show()
		end
	end
	-- Seite "Profile" (Profiles.lua) als letzter Eintrag
	local pn = n + 1
	local pit = hub.railItems[pn]
	if not pit then pit = RailItem(hub); hub.railItems[pn] = pit end
	pit:SetPoint("TOPLEFT", hub.railBg, "TOPLEFT", 0, -(6 + (pn - 1) * RAIL_ITEM_H))
	pit.addonId, pit.profile, pit.news, pit.title = nil, true, nil, de and "Profile" or "Profiles"
	if pit.dot then pit.dot:Hide() end
	pit.icon:SetTexture("Interface/Icons/INV_Misc_Note_06")
	pit.text:SetText(de and "Profile" or "Profiles")
	local pon = self.hubProfiles == true
	pit.sel:SetShown(pon)
	pit.bar:SetShown(pon)
	local pc = pon and C.title or C.text
	pit.text:SetTextColor(pc[1], pc[2], pc[3])
	pit.icon:SetAlpha(pon and 1 or 0.8)
	pit:Show()
	-- Neuigkeiten (News.lua): Seite im Einstellungsfenster, grüner Punkt bei Ungelesenem
	local nn = n + 2
	local nit = hub.railItems[nn]
	if lib.newsOrder and #lib.newsOrder > 0 then
		if not nit then nit = RailItem(hub); hub.railItems[nn] = nit end
		nit:SetPoint("TOPLEFT", hub.railBg, "TOPLEFT", 0, -(6 + (nn - 1) * RAIL_ITEM_H))
		nit.addonId, nit.profile, nit.news, nit.title = nil, nil, true, de and "Neuigkeiten" or "News"
		nit.icon:SetTexture("Interface/Icons/INV_Misc_Book_09")
		nit.text:SetText(nit.title)
		local non = self.hubProfiles == "news"
		nit.sel:SetShown(non)
		nit.bar:SetShown(non)
		local nc = non and C.title or C.text
		nit.text:SetTextColor(nc[1], nc[2], nc[3])
		nit.icon:SetAlpha(non and 1 or 0.8)
		if not nit.dot then
			nit.dot = nit:CreateTexture(nil, "OVERLAY")
			nit.dot:SetSize(10, 10)
			nit.dot:SetPoint("TOPRIGHT", nit.icon, "TOPRIGHT", 4, 2)
			nit.dot:SetColorTexture(0.48, 0.88, 0.56, 1)
		end
		nit.dot:SetShown(lib:NewsHasNew())
		nit:Show()
	end
	-- Passen nicht alle Einträge in die Leiste (viele Addons), rücken sie zusammen: Höhe je Eintrag und Symbol werden kleiner
	local shown = {}
	for _, it in ipairs(hub.railItems) do
		if it:IsShown() then shown[#shown + 1] = it end
	end
	local avail = hub.railBg:GetHeight()
	if not avail or avail < 1 then avail = H - HEAD_H - 1 - FOOT_H end   -- vor dem ersten Zeichnen kennt die Fläche ihre Höhe noch nicht
	avail = avail - 6
	local h = RAIL_ITEM_H
	if #shown > 0 then h = math.max(40, math.min(RAIL_ITEM_H, math.floor(avail / #shown))) end
	local icon = math.max(22, math.min(40, h - 34))
	local top = math.max(3, math.min(9, math.floor((h - icon - 19) / 2)))
	for i, it in ipairs(shown) do
		it:ClearAllPoints()
		it:SetPoint("TOPLEFT", hub.railBg, "TOPLEFT", 0, -(6 + (i - 1) * h))
		it:SetSize(RAIL_W, h)
		it.icon:SetSize(icon, icon)
		it.icon:ClearAllPoints()
		it.icon:SetPoint("TOP", 0, -top)
	end
end

-- Zeilen eines Fensters im Hub (ohne Verweise auf andere Fenster)
local function EntryFlat(e)
	if not e.hubFlat then
		e.hubFlat = {}
		for _, spec in ipairs(lib:EntrySpecs(e)) do
			if spec.type ~= "link" then e.hubFlat[#e.hubFlat + 1] = spec end
		end
	end
	return e.hubFlat
end

local SEARCHABLE = { check = true, slider = true, select = true, color = true, button = true, buttonrow = true,
	keybind = true, input = true, edit = true, header = true }

function lib:HubSearch(text)
	local hub = self.hub
	text = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if hub then hub.query = text end
	if hub and hub:IsShown() then self:BuildContent(true) end
end

function lib:BuildResults()
	local hub = self.hub
	local tokens = {}
	for w in hub.query:gmatch("%S+") do tokens[#tokens + 1] = w end
	local results = {}
	local function Matches(hay)
		hay = hay:lower()
		for _, t in ipairs(tokens) do
			if not hay:find(t, 1, true) then return false end
		end
		return true
	end
	for _, g in ipairs(Groups()) do
		for _, cat in ipairs(g.cats) do
			for _, e in ipairs(cat.entries) do
				local page = ShortName(e, g.addon.title)
				local where = g.addon.title .. "  ›  " .. page
				if Matches(where) and #results < 80 then
					results[#results + 1] = { entry = e, label = page, where = g.addon.title, page = true }
				end
				for _, spec in ipairs(EntryFlat(e)) do
					if #results >= 80 then break end
					if spec.name and SEARCHABLE[spec.type] and not (spec.hidden and spec.hidden()) and Matches(Plain(spec.name) .. " " .. where) then
						results[#results + 1] = { entry = e, spec = spec, label = Plain(spec.name), where = where }
					end
				end
			end
		end
	end

	hub.pageTitle:SetText(L.results:format(hub.query))
	hub.pageDesc:SetText(#results > 0 and L.resultCount:format(#results) or L.noResults)
	hub.resultItems = hub.resultItems or {}
	for i, r in ipairs(results) do
		local b = hub.resultItems[i]
		if not b then
			b = CreateFrame("Button", nil, hub.content)
			b:SetHeight(42)
			b.hl = Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.06 })
			b.hl:SetAllPoints()
			b.line = Solid(b, "BACKGROUND", C.line)
			b.line:SetPoint("BOTTOMLEFT")
			b.line:SetPoint("BOTTOMRIGHT")
			b.line:SetHeight(1)
			b.name = Text(b, "GameFontHighlight", 13)
			b.name:SetPoint("TOPLEFT", 6, -6)
			b.name:SetPoint("RIGHT", -6, 0)
			b.name:SetJustifyH("LEFT")
			b.name:SetWordWrap(false)
			b.name:SetTextColor(C.title[1], C.title[2], C.title[3])
			b.where = Text(b, "GameFontHighlightSmall", 11)
			b.where:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -3)
			b.where:SetPoint("RIGHT", -6, 0)
			b.where:SetJustifyH("LEFT")
			b.where:SetWordWrap(false)
			b.where:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
			b:SetScript("OnClick", function(self) lib:HubGoto(self.entry, self.spec) end)
			hub.resultItems[i] = b
		end
		b.entry, b.spec = r.entry, r.spec
		b.name:SetText(r.label)
		b.where:SetText(r.where)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", hub.content, "TOPLEFT", 0, -(i - 1) * 42)
		b:SetWidth(CONTENT_W)
		b:Show()
	end
	hub.content:SetHeight(math.max(1, #results * 42))
	hub.scroll:SetVerticalScroll(0)
end

-- Springt zu einem Fenster und, falls angegeben, zu der Einstellung darin (sie leuchtet kurz auf)
function lib:HubGoto(entry, spec)
	local hub = self.hub
	if not hub then return end
	if hub.searchEdit:GetText() ~= "" then hub.searchEdit:SetText("") end
	hub.searchEdit:ClearFocus()
	self:HubSelect(entry)
	if not spec then return end
	self:HubSelectGroupOf(entry, spec, nil)
	C_Timer.After(0.05, function() self:HubFlashSpec(spec) end)
end

-- Abschnitte eines Fensters als Knopfgruppe ---------------------------------------------

-- Die Einstellungen eines Fensters, nach ihren Überschriften (header) in Abschnitte geteilt:
-- { { name, id, specs = { ... } }, ... }. Einstellungen vor der ersten Überschrift bilden "Allgemein"; leere Abschnitte entfallen.
local function EntryGroups(e)
	if not e.hubGroups then
		local groups, cur = {}, nil
		for _, spec in ipairs(EntryFlat(e)) do
			if spec.type == "header" then
				cur = { name = spec.name, id = spec.id, specs = {} }
				groups[#groups + 1] = cur
			else
				if not cur then
					cur = { name = L.general, specs = {} }
					groups[#groups + 1] = cur
				end
				cur.specs[#cur.specs + 1] = spec
			end
		end
		for i = #groups, 1, -1 do
			if #groups[i].specs == 0 then table.remove(groups, i) end
		end
		e.hubGroups = groups
	end
	return e.hubGroups
end

local function TabButton(parent)
	local b = CreateFrame("Button", nil, parent)
	b.bg = Solid(b, "BACKGROUND", C.side)
	b.bg:SetAllPoints()
	b.sel = Solid(b, "BACKGROUND", C.sel, 1)
	b.sel:SetAllPoints()
	b.bar = Solid(b, "ARTWORK", { C.gold[1], C.gold[2], C.gold[3], 1 })
	b.bar:SetPoint("BOTTOMLEFT")
	b.bar:SetPoint("BOTTOMRIGHT")
	b.bar:SetHeight(2)
	b.hl = Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.06 })
	b.hl:SetAllPoints()
	b.text = Text(b, "GameFontHighlight", 13)
	b.text:SetPoint("CENTER")
	b:SetScript("OnClick", function(self)
		local hub, entry = lib.hub, lib.hubSelected
		if hub and entry then
			hub.groupSel[entry] = self.index
			lib:BuildContent(true)
		end
	end)
	lib.Style:Hover(b)   -- Daylight UI übernehmen
	return b
end

-- Zeichnet die Knopfgruppe; setzt hub.tabsH (Höhe, die die Einstellungen darunter nach unten rückt)
function lib:BuildTabs()
	local hub, entry = self.hub, self.hubSelected
	if not hub then return end
	for _, b in ipairs(hub.tabBtns) do b:Hide() end
	hub.tabsH = 0
	local groups = entry and EntryGroups(entry)
	if not groups or #groups < 2 or (hub.query and hub.query ~= "") then
		hub.tabs:Hide()
		return
	end
	local sel = hub.groupSel[entry] or 1
	if sel > #groups then sel = 1 end
	hub.groupSel[entry] = sel
	local x, y, rowH, gap = 0, 0, 28, 4
	for i, g in ipairs(groups) do
		local b = hub.tabBtns[i]
		if not b then
			b = TabButton(hub.tabs)
			hub.tabBtns[i] = b
		end
		b.text:SetText(g.name)
		local w = b.text:GetStringWidth() + 28
		if x + w > CONTENT_W and x > 0 then
			x = 0
			y = y + rowH + gap
		end
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", hub.tabs, "TOPLEFT", x, -y)
		b:SetSize(w, rowH)
		b.index = i
		local on = i == sel
		b.sel:SetShown(on)
		b.bar:SetShown(on)
		local tc = on and C.title or C.text
		b.text:SetTextColor(tc[1], tc[2], tc[3])
		b:Show()
		x = x + w + gap
	end
	hub.tabs:SetHeight(y + rowH)
	hub.tabs:Show()
	hub.tabsH = y + rowH + 10
end

-- Wählt den Abschnitt, in dem eine Einstellung (oder Überschrift) steht; true, wenn gefunden
function lib:HubSelectGroupOf(entry, spec, jump)
	local hub = self.hub
	local groups = EntryGroups(entry)
	for gi, g in ipairs(groups) do
		local found = (spec and spec.type == "header" and (g.id == spec.id and g.name == spec.name))
			or (jump and (g.id == jump or g.name == jump))
		if not found then
			for _, x in ipairs(g.specs) do
				if (spec and x == spec) or (jump and (x.jump == jump or x.id == jump or x.name == jump)) then found = x break end
			end
		end
		if found then
			if #groups >= 2 and hub.groupSel[entry] ~= gi then
				hub.groupSel[entry] = gi
				if self.hubSelected == entry then self:BuildContent(true) end
			end
			return found
		end
	end
end

-- Vorschaustreifen --------------------------------------------------------------------

-- Scrollt zu einer Einstellung und lässt sie kurz aufleuchten (Suche und Vorschau nutzen das)
function lib:HubFlashSpec(spec)
	local hub = self.hub
	local cached = hub and self.hubRowCache[spec.key or spec]
	local frame = cached and cached.frame
	if not (frame and frame:IsShown() and frame:GetTop() and hub.content:GetTop()) then return end
	local maxScroll = math.max(0, hub.content:GetHeight() - hub.scroll:GetHeight())
	local off = hub.content:GetTop() - frame:GetTop()
	hub.scroll:SetVerticalScroll(math.max(0, math.min(maxScroll, off - 12)))
	if not frame.sxFlash then
		frame.sxFlash = frame:CreateTexture(nil, "OVERLAY")
		frame.sxFlash:SetAllPoints()
		frame.sxFlash:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
	end
	frame.sxFlash:SetAlpha(0.3)
	frame.sxFlash:Show()
	hub.flashes[frame] = GetTime()
end

-- Klick auf ein Teil des Beispiels: zur Einstellung mit diesem jump-Wert (spec.jump) bzw. Abschnitt (header id)
function lib:HubJump(entry, jump)
	if not (entry and jump) then return end
	local found = self:HubSelectGroupOf(entry, nil, jump)
	if type(found) == "table" and found.type ~= "header" then
		C_Timer.After(0.05, function() self:HubFlashSpec(found) end)
	end
end

-- Zeichnet das Beispiel des gewählten Fensters. Register(frame, { sample = function(host, cache) ... end }): das Addon
-- zeichnet in host (cache: eigene Tabelle zum Wiederverwenden, der Aufruf kommt nach jeder Änderung) und liefert
-- { w, h, parts = { { name, x, y, w, h, jump, also }, ... } } (Maße ungeskaliert, y von oben). Der Streifen skaliert es passend.
-- jump: die Einstellung, zu der ein Klick führt; also = { weitere }: Einstellungen, für die der Teil beim Überfahren mitleuchtet.
local function SampleEdge(b)
	b.edges = {}
	for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local e = b:CreateTexture(nil, "OVERLAY")
		e:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
		e:SetPoint(p[1]); e:SetPoint(p[2])
		if p[3] then e:SetHeight(2) else e:SetWidth(2) end
		e:Hide()
		b.edges[i] = e
	end
	b.fill = b:CreateTexture(nil, "HIGHLIGHT")
	b.fill:SetAllPoints()
	b.fill:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.12)
	-- leuchtet, solange die Maus links auf einer Einstellung steht, die diesen Teil betrifft (lib:HubLight)
	b.lit = b:CreateTexture(nil, "ARTWORK")
	b.lit:SetAllPoints()
	b.lit:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.18)
	b.lit:Hide()
end

-- Umkehrung der Klickbereiche (wie die Vorschau in Polestar): Steht die Maus links auf einer Einstellung, leuchten rechts alle Teile
-- der Vorschau, die sie betrifft (Teil.jump passt zu jump, id oder name der Einstellung), mit goldenem Rahmen und leichter Fläche.
function lib:HubLight(spec)
	local hub = self.hub
	local host = hub and hub.stage and hub.stage.hosts[self.hubSelected]
	if not host then return end
	-- Schlüssel einzeln eintragen: ipairs({ jump, id, name }) bräche beim ersten fehlenden ab (die meisten Einstellungen haben kein jump)
	local keys = {}
	if spec then
		if spec.jump ~= nil then keys[spec.jump] = true end
		if spec.id ~= nil then keys[spec.id] = true end
		if spec.name ~= nil then keys[spec.name] = true end
	end
	for _, b in ipairs(host.spots) do
		local on = spec ~= nil and b:IsShown() and b.jump ~= nil and keys[b.jump] == true
		-- weitere Einstellungen, zu denen der Teil gehört (part.also): leuchten mit, der Klick führt zur ersten (jump)
		if not on and spec ~= nil and b:IsShown() and b.also then
			for _, k in ipairs(b.also) do
				if keys[k] then on = true break end
			end
		end
		b.lit:SetShown(on)
		local edge = on or b:IsMouseOver()
		for _, e in ipairs(b.edges) do e:SetShown(edge) end
	end
end

-- Vorschau mit dem echten Fenster ------------------------------------------------------
-- Register(frame, { live = { frame = <Frame oder Funktion>, enter = function() ... end, leave = function() ... end,
--   parts = function(rel, w, h) ... end }):
-- Das echte Fenster bleibt, wo es ist und verändert sich nie sichtbar: enter() lässt es für einen Moment Beispieldaten zeigen
-- (z. B. die Vorschau des Moduls), die Kopie seines Aussehens (Clone.lua) wird gezogen, leave() setzt es sofort zurück.
-- parts liefert die Klickbereiche; rel(region) misst einen echten Teil relativ zum Fenster.
local function LiveSample(entry)
	local live = entry.live
	return function(host, c)
		local frame = type(live.frame) == "function" and live.frame() or live.frame
		if not frame then return end
		entry.liveState = c
		c.clone = c.clone or lib:NewClone()
		-- Das echte Fenster zeigt nur für diesen Moment Beispieldaten: enter(), Kopie ziehen, messen, leave() - alles in
		-- einem Zug, ohne dass dazwischen etwas gezeichnet wird. Im Spiel verändert sich das echte Fenster daher nie.
		if live.enter then live.enter() end
		local ok, res = pcall(function()
			local root = lib:SyncClone(c.clone, frame, host)
			if not root then return end
			local s = frame:GetScale()
			local w, h = (frame:GetWidth() or 100) * s, (frame:GetHeight() or 60) * s
			local function rel(region)
				if not (region and region.IsShown and region:IsShown()) then return end
				local fl, ft = frame:GetLeft(), frame:GetTop()
				local l, t, r, b = region:GetLeft(), region:GetTop(), region:GetRight(), region:GetBottom()
				if not (fl and ft and l and t and r and b) then return end
				return (l - fl) * s, (ft - t) * s, (r - l) * s, (t - b) * s
			end
			local parts = live.parts and live.parts(rel, w, h) or {}
			table.insert(parts, 1, { name = entry.name, x = 0, y = 0, w = w, h = h, jump = "_pos" })
			return { w = w, h = h, parts = parts }
		end)
		if live.leave then pcall(live.leave) end
		if not ok then error(res, 0) end
		-- beim ersten Mal sind die Maße oft noch nicht berechnet: gleich nochmal zeichnen
		if not c.redrawn then
			c.redrawn = true
			C_Timer.After(0.1, function() lib:RedrawSample() end)
		end
		return res
	end
end

function lib:LiveStop(entry)
	local c = entry.liveState
	if not c then return end
	lib:HideClone(c.clone)
	c.redrawn = nil
end

-- Beendet das gerade gezeigte Beispiel (bei echten Fenstern: Beispieldaten zurücknehmen, Kopie ausblenden)
function lib:StopSample()
	local st = self.hub and self.hub.stage
	if st and st.active then
		local e = st.active
		st.active = nil
		if e.live then pcall(lib.LiveStop, lib, e) end
	end
end

function lib:RedrawSample()
	local hub = self.hub
	if not hub then return end
	if self.checkingPreviews then return end   -- /sem check zeichnet gerade alle Vorschauen selbst (unsichtbar)
	if self.hubProfiles then
		self:StopSample()
		hub.stage:Hide()
		return
	end
	local entry, st = self.hubSelected, hub.stage
	if st.active and st.active ~= entry then self:StopSample() end
	local sample = entry and entry.sample
	if entry and entry.live then
		entry.liveSample = entry.liveSample or LiveSample(entry)
		sample = entry.liveSample
	end
	local searching = hub.query and hub.query ~= ""
	local top = PAGE_HEAD + 8 + (hub.tabsH or 0)
	local shown = false

	if sample and not searching then
		-- Jedes Fenster zeichnet in seinen eigenen Rahmen mit eigenem Speicher: sonst würden sich die Beispiele überlagern
		local host = st.hosts[entry]
		if not host then
			host = CreateFrame("Frame", nil, st)
			host:SetSize(1, 1)
			host.cache = {}
			host.spots = {}
			st.hosts[entry] = host
		end
		for e, h in pairs(st.hosts) do h:SetShown(e == entry) end
		if entry.live then st.active = entry end
		local ok, res = pcall(sample, host, host.cache)
		-- Fehler des Beispiels sichtbar machen (einmal je Meldung), sonst bliebe der Streifen einfach leer
		if not ok and st.lastError ~= res then
			st.lastError = res
			print("|cffe8c26aSexyEditMode|r: " .. (de and "Vorschau-Fehler: " or "Preview error: ") .. tostring(res))
		elseif ok and not (type(res) == "table" and res.w and res.h) and st.lastError ~= "bad" then
			st.lastError = "bad"
			print("|cffe8c26aSexyEditMode|r: " .. (de and "Vorschau liefert keine Größe (w, h)." or "Sample returned no size (w, h)."))
		end
		if ok and type(res) == "table" and res.w and res.h and res.w > 0 then
			shown = true
			local sw = (st:GetWidth() and st:GetWidth() > 10) and st:GetWidth() or STAGE_W
			local sh = (st:GetHeight() and st:GetHeight() > 10) and st:GetHeight() or H
			local scale = math.min(1, (sw - 2 * STAGE_PAD) / res.w, (sh - 2 * STAGE_PAD - HEAD_H - 40) / res.h)
			host:SetScale(scale)
			host:SetSize(res.w, res.h)
			host:ClearAllPoints()
			host:SetPoint("CENTER", st, "CENTER", 0, 4)
			local n = 0
			for _, part in ipairs(res.parts or {}) do
				n = n + 1
				local b = host.spots[n]
				if not b then
					b = CreateFrame("Button", nil, host)
					SampleEdge(b)
					b:SetScript("OnEnter", function(self)
						for _, e in ipairs(self.edges) do e:Show() end
						ShowTip(self, "RIGHT", self.partName or "", L.sampleTip)
					end)
					b:SetScript("OnLeave", function(self)
						for _, e in ipairs(self.edges) do e:SetShown(self.lit:IsShown()) end
						HideTip()
					end)
					b:SetScript("OnClick", function(self) lib:HubJump(lib.hubSelected, self.jump) end)
					host.spots[n] = b
				end
				b:SetFrameLevel(host:GetFrameLevel() + 20 + n)
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", host, "TOPLEFT", part.x, -part.y)
				b:SetSize(math.max(part.w, 4), math.max(part.h, 4))
				b.partName, b.jump, b.also = part.name, part.jump, part.also
				b:Show()
			end
			for i = n + 1, #host.spots do host.spots[i]:Hide() end
			-- neu gezeichnet: das Leuchten für die Einstellung unter der Maus wieder auf die passenden Teile legen
			self:HubLight(hub.litSpec)
		end
	end

	if not shown then self:StopSample() end
	st:SetShown(shown)
	st.hint:SetShown(shown)
	hub.scroll:ClearAllPoints()
	hub.scroll:SetPoint("TOPLEFT", hub.sideBg, "TOPRIGHT", 18, -top)
	hub.scroll:SetPoint("BOTTOMRIGHT", hub, "BOTTOMRIGHT", -14, FOOT_H + 8)
end

-- /sem check: Passen Vorschau und Einstellungen zusammen? Je Fenster mit Vorschau: Teile, deren jump zu keiner Einstellung führt
-- (ein Klick darauf läuft ins Leere, beim Überfahren leuchtet nichts), und sichtbare Einstellungen der Darstellung ohne Teil in der
-- Vorschau (dort leuchtet beim Überfahren nichts). Ausgeblendete Einstellungen (hidden) zählen nicht.
local LOOK_TYPES = { check = true, slider = true, select = true, color = true }
function lib:CheckPreviews()
	local function Say(text) DEFAULT_CHAT_FRAME:AddMessage("|cffb48cffSexyEditMode|r " .. text) end
	if self.checkingPreviews then return end
	-- Viele Teile werden an ihrer echten Position gemessen; die kennt das Spiel erst, wenn die Vorschau einmal sichtbar
	-- gezeichnet wurde (die Vorschau holt das selbst 0,1 s später nach). Darum zweimal: zeichnen, kurz warten, auswerten.
	-- Dafür muss das Einstellungsfenster offen sein; die Vorschauen sind dabei unsichtbar (Deckkraft 0).
	if not self.hub then self.hub = CreateHub() end
	if not self.hub:IsShown() then self:ToggleHub() end
	local st = self.hub.stage
	local list = {}
	for _, entry in ipairs(self.order) do
		local sample = entry.sample
		if entry.live then
			entry.liveSample = entry.liveSample or LiveSample(entry)
			sample = entry.liveSample
		end
		if sample then
			local host = st.hosts[entry]
			if not host then
				host = CreateFrame("Frame", nil, st)
				host:SetSize(1, 1)
				host.cache, host.spots = {}, {}
				st.hosts[entry] = host
			end
			list[#list + 1] = { entry = entry, sample = sample, host = host, shown = host:IsShown(), alpha = host:GetAlpha() }
		end
	end
	local wasShown = st:IsShown()
	st:Show()
	-- Ohne Ankerpunkt hat der Rahmen keine Position auf dem Bildschirm und nichts darin lässt sich messen: wie in RedrawSample
	-- mittig in den Streifen setzen, in der Größe des Beispiels
	local function Draw(item)
		local host = item.host
		host:SetAlpha(0)
		host:Show()
		if not host:GetPoint(1) then host:SetPoint("CENTER", st, "CENTER", 0, 4) end
		local ok, res = pcall(item.sample, host, host.cache)
		if ok and type(res) == "table" and res.w and res.h and res.w > 0 then host:SetSize(res.w, res.h) end
		if item.entry.live then pcall(lib.LiveStop, lib, item.entry) end
		return ok, res
	end
	self.checkingPreviews = true
	Say("Prüfe " .. #list .. " Fenster mit Vorschau ...")
	for _, item in ipairs(list) do Draw(item) end
	C_Timer.After(0.3, function()
		for _, item in ipairs(list) do
			local entry = item.entry
			local ok, res = Draw(item)
			local title = (entry.addon and (entry.addon .. ": ") or "") .. tostring(entry.name)
			if not (ok and type(res) == "table") then
				Say(title .. ": Vorschau-Fehler " .. tostring(res))
			else
				local specs, keys, used = EntryFlat(entry), {}, {}
				for _, s in ipairs(specs) do
					if s.jump ~= nil then keys[s.jump] = s end
					if s.id ~= nil then keys[s.id] = s end
					if s.name ~= nil then keys[s.name] = s end
				end
				local dead = {}
				for _, part in ipairs(res.parts or {}) do
					local s = part.jump and keys[part.jump]
					if s then used[s] = true elseif part.jump and part.jump ~= "_pos" then dead[#dead + 1] = tostring(part.jump) end
					for _, k in ipairs(part.also or {}) do
						if keys[k] then used[keys[k]] = true else dead[#dead + 1] = tostring(k) .. " (also)" end
					end
				end
				local missing, section = {}, false
				for _, s in ipairs(specs) do
					if s.type == "header" then section = s.behavior and true or false end   -- Abschnitt "Verhalten"
					if LOOK_TYPES[s.type] and not s.behavior and not section and not s.whole and not s.nopreview and not used[s] and not (s.hidden and s.hidden()) then
						missing[#missing + 1] = tostring(s.name)
					end
				end
				if #dead == 0 and #missing == 0 then
					Say(title .. ": passt")
				else
					if #dead > 0 then Say(title .. ": |cffff6060Teile ohne Einstellung:|r " .. table.concat(dead, ", ")) end
					if #missing > 0 then Say(title .. ": |cffe8c26aEinstellungen ohne Teil:|r " .. table.concat(missing, ", ")) end
				end
			end
			item.host:SetAlpha(item.alpha or 1)
			item.host:SetShown(item.shown)
		end
		st:SetShown(wasShown)
		self.checkingPreviews = nil
		Say(#list .. " Fenster geprüft. Ausgeschaltete Elemente (z. B. Etiketten aus) und solche, die es nur in einer anderen Ansicht gibt, erscheinen hier als ohne Teil.")
		self:RedrawSample()
	end)
end

-- Seitenleiste ------------------------------------------------------------------------

function lib:BuildNav()
	local hub = self.hub
	if not hub then return end
	if self.hubProfiles then return end
	for _, it in ipairs(hub.nav) do it:Hide(); it:ClearAllPoints() end
	local n, y, total = 0, 0, 0

	local function Take(height)
		n = n + 1
		local it = hub.nav[n]
		if not it then it = NavItem(hub.sideContent); hub.nav[n] = it end
		it:SetPoint("TOPLEFT", hub.sideContent, "TOPLEFT", 0, -y)
		it:SetPoint("TOPRIGHT", hub.sideContent, "TOPRIGHT", 0, -y)
		it:SetHeight(height)
		it:Show()
		y = y + height
		return it
	end

	-- Überschrift: kein Klick, keine Fläche
	local function Heading(text, big, gapBefore)
		y = y + (gapBefore or 0)
		local h = Take(big and 28 or 24)
		h.entry = nil
		h:EnableMouse(false)
		h.sel:Hide(); h.bar:Hide(); h.hl:Hide(); h.dot:Hide()
		h.text:ClearAllPoints()
		h.text:SetPoint("LEFT", 16, 0)
		h.text:SetPoint("RIGHT", -8, 0)
		if big then
			ui.Face(h.text, "GameFontNormal")
			h.text:SetTextColor(C.head[1], C.head[2], C.head[3])
		else
			ui.Face(h.text, "GameFontNormalSmall")
			h.text:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
		end
		h.text:SetText(text)
	end

	local selId = SelectedAddonId(self)
	for _, g in ipairs(Groups()) do total = total + g.count end
	for _, g in ipairs(Groups()) do
		if g.count > 0 and g.addon.id == selId then
			Heading(g.addon.title .. (g.addon.version and ("  |cff9a8f72" .. g.addon.version .. "|r") or ""), true, n > 0 and 10 or 0)
			for _, cat in ipairs(g.cats) do
				if cat.name then Heading(cat.name:upper(), false, 4) end
				for _, e in ipairs(cat.entries) do
					local it = Take(ROW_H)
					local selected = e == self.hubSelected
					it.entry = e
					it:EnableMouse(true)
					it.hl:Show()
					it.dot:Show()
					it.sel:SetShown(selected)
					it.bar:SetShown(selected)
					if selected then
						it.dot:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
						it.text:SetTextColor(C.title[1], C.title[2], C.title[3])
					else
						it.dot:SetColorTexture(0.42, 0.35, 0.24, 1)
						it.text:SetTextColor(C.text[1], C.text[2], C.text[3])
					end
					it.text:ClearAllPoints()
					it.text:SetPoint("LEFT", 32, 0)
					it.text:SetPoint("RIGHT", -8, 0)
					ui.Face(it.text, "GameFontHighlight")
					it.text:SetText(ShortName(e, g.addon.title))
				end
			end
		end
	end
	hub.sideContent:SetHeight(math.max(1, y))
end

-- Inhalt ------------------------------------------------------------------------------

-- Die Seite "Profile" ersetzt Menü, Inhalt und Vorschau: sie liegt als eigener Rahmen rechts neben der Leiste
local function ProfileMode(self, on)
	local hub = self.hub
	for _, w in ipairs({ hub.sideBg, hub.sideLine, hub.side, hub.pageTitle, hub.pageDesc, hub.scroll }) do w:SetShown(not on) end
	if on then
		hub.tabs:Hide()
		for _, r in ipairs(hub.rows) do r:Hide() end
		local news = self.hubProfiles == "news"
		local function Panel(key, fill)
			if not hub[key] then
				local p = CreateFrame("Frame", nil, hub)
				p:SetPoint("TOPLEFT", hub.railBg, "TOPRIGHT", 1, 0)
				p:SetPoint("BOTTOMRIGHT", hub, "BOTTOMRIGHT", -3, FOOT_H)
				hub[key] = p
				if fill then fill(lib, p) end
			end
			return hub[key]
		end
		if news then
			if hub.profilePanel then hub.profilePanel:Hide() end
			Panel("newsPanel", lib.FillNewsPanel):Show()
			if lib.RefreshNews then lib:RefreshNews() end
		else
			if hub.newsPanel then hub.newsPanel:Hide() end
			Panel("profilePanel", lib.FillProfilePanel):Show()
			if lib.RefreshProfiles then lib:RefreshProfiles() end
		end
	else
		if hub.profilePanel then hub.profilePanel:Hide() end
		if hub.newsPanel then hub.newsPanel:Hide() end
	end
end

function lib:BuildContent(resetScroll)
	local hub, entry = self.hub, self.hubSelected
	if not hub then return end
	hub.pageToggle:Hide()
	if hub.query and hub.query ~= "" then self.hubProfiles = nil end   -- eine Suche beendet die Seite Profile
	ProfileMode(self, self.hubProfiles and true or false)
	if self.hubProfiles then return end
	for _, r in ipairs(hub.rows) do r:Hide(); r:ClearAllPoints() end
	hub.rows = {}
	for _, b in ipairs(hub.resultItems or {}) do b:Hide(); b:ClearAllPoints() end
	self:BuildTabs()
	self:RedrawSample()
	if hub.query and hub.query ~= "" then return self:BuildResults() end
	if not entry then
		hub.pageTitle:SetText(#self.order == 0 and L.empty or L.pick)
		hub.pageDesc:SetText("")
		hub.content:SetHeight(1)
		return
	end
	local a = self.addons[entry.addon or "_other"]
	hub.pageTitle:SetText(a and ShortName(entry, a.title) or entry.name)
	hub.pageDesc:SetText(entry.description or "")
	if entry.power then hub.pageToggle:Update(entry); hub.pageToggle:Show() end
	local groups = EntryGroups(entry)
	local specs = EntryFlat(entry)
	if #groups >= 2 then specs = groups[hub.groupSel[entry] or 1].specs end
	local y, rows = self:BuildRows(hub.content, self.hubRowCache, specs, entry, CONTENT_W, HUBROWS, true)
	hub.rows = rows
	hub.content:SetHeight(math.max(1, y))
	if resetScroll then hub.scroll:SetVerticalScroll(0) end
end

-- Vom Edit-Mode-Dialog aufgerufen, wenn sich Zeilen ändern (Aufklappen, neue Einträge, ...)
function lib:RebuildHub()
	if self:HubIsShown() then self:BuildContent(false) end
end

function lib:RefreshHub()
	if not self:HubIsShown() then return end
	for _, r in ipairs(self.hub.rows) do
		if r.Update then r:Update() end
	end
	if self.hub.pageToggle:IsShown() then self.hub.pageToggle:Update(self.hub.pageToggle.entry) end
	self:RedrawSample()   -- das Beispiel folgt jeder Änderung
end

-- Öffnen ------------------------------------------------------------------------------

function lib:HubIsShown() return self.hub and self.hub:IsShown() and true or false end

function lib:HubSelect(entry)
	if not self.hub then self.hub = CreateHub() end
	self.hubProfiles = nil
	if self.hub.searchEdit and self.hub.searchEdit:GetText() ~= "" then self.hub.searchEdit:SetText("") end   -- Auswahl beendet die Suche
	self.hubSelected = entry
	self.hub.lastEntry = self.hub.lastEntry or {}
	if entry then self.hub.lastEntry[entry.addon or "_other"] = entry end
	if self.hub:IsShown() then
		self:BuildRail()
		self:BuildNav()
		self:BuildContent(true)
	else
		self.hub:Show()   -- OnShow baut Leiste und Inhalt auf
	end
end

-- Klick auf ein Addon in der Leiste: sein zuletzt gewähltes (sonst erstes) Fenster
function lib:HubSelectAddon(id)
	local hub = self.hub
	local entry = hub and hub.lastEntry and hub.lastEntry[id]
	if not entry then
		for _, g in ipairs(Groups()) do
			if g.addon.id == id and g.cats[1] then entry = g.cats[1].entries[1] break end
		end
	end
	if hub and hub.searchEdit and hub.searchEdit:GetText() ~= "" then hub.searchEdit:SetText("") end
	if entry then self:HubSelect(entry) end
end

-- Seite "Profile" im Einstellungsfenster (Rahmen und Inhalt: Profiles.lua)
-- Seite "Neuigkeiten" im Einstellungsfenster (Inhalt: News.lua)
function lib:HubShowNews()
	if not self.hub then self.hub = CreateHub() end
	self.hubProfiles = "news"
	if self.hub.searchEdit and self.hub.searchEdit:GetText() ~= "" then self.hub.searchEdit:SetText("") end
	if self.hub:IsShown() then
		self:BuildRail()
		self:BuildNav()
		self:BuildContent(true)
		self:RedrawSample()
	else
		self.hub:Show()
	end
end

function lib:HubShowProfiles()
	if not self.hub then self.hub = CreateHub() end
	self.hubProfiles = true
	if self.hub.searchEdit and self.hub.searchEdit:GetText() ~= "" then self.hub.searchEdit:SetText("") end
	if self.hub:IsShown() then
		self:BuildRail()
		self:BuildNav()
		self:BuildContent(true)
		self:RedrawSample()
	else
		self.hub:Show()
	end
end

function lib:ToggleHub()
	if not self.hub then self.hub = CreateHub() end
	if self.hub:IsShown() then
		self.hub:Hide()
		return
	end
	if not self.hubSelected then self.hubSelected = FirstEntry() end
	self.hub:Show()
end

-- Öffnet den Hub beim ersten Fenster des Addons (oder bei einem bestimmten Fenster)
function lib:OpenHub(addonOrEntry)
	local entry = addonOrEntry
	if type(addonOrEntry) == "string" then
		entry = nil
		for _, g in ipairs(Groups()) do
			if g.addon.id == addonOrEntry and g.cats[1] then entry = g.cats[1].entries[1] break end
		end
	end
	if entry then self:HubSelect(entry) else self:ToggleHub() end
end

-- Minimap-Knopf, /sem ------------------------------------------------------------------

SLASH_SEXYEDITMODE1 = "/sem"
SLASH_SEXYEDITMODE2 = "/sexyeditmode"
SlashCmdList.SEXYEDITMODE = function(msg)
	msg = (msg or ""):lower()
	if msg == "profiles" or msg == "profile" or msg == "profile" then
		if lib.OpenProfiles then lib:OpenProfiles() end
		return
	end
	if msg == "version" or msg == "ver" then
		lib:PrintVersions()
		return
	end
	if msg == "who" then
		if lib.PrintCharInfo then lib:PrintCharInfo() end
		return
	end
	if msg == "check" then
		lib:CheckPreviews()   -- passen Vorschau und Einstellungen zusammen?
		return
	end
	if msg == "style" or msg == "stil" then
		if lib.StyleReport then lib:StyleReport() end   -- Zustand des gemeinsamen Stils (Style.lua)
		return
	end
	if lib.Diagnose and lib:Diagnose(msg) then return end   -- errors, cpu, mem (Diagnose.lua)
	-- /sem hide|show|toggle|list [Addon] [Fenster]: Fenster aller Sexy-Addons ein-/ausblenden
	do
		local cmd, rest = msg:match("^(%S+)%s*(.-)$")
		if cmd == "hide" or cmd == "show" or cmd == "toggle" or cmd == "list" then
			local first, tail = rest:match("^(%S+)%s*(.-)$")
			local id
			if first then
				for aid in pairs(lib.addons or {}) do
					local l = aid:lower()
					if l == first or l:gsub("^sexy", "") == first then id = aid end
				end
			end
			if id then rest = tail end
			if lib:SlashWindows(id, cmd .. " " .. rest) then return end
		end
	end
	if msg == "news" or msg == "neuigkeiten" then
		lib:OpenNews()
		return
	end
	-- /sem setup [id]: die Ersteinrichtung eines Addons öffnen (ohne id die erste; Setup.lua)
	if msg == "setup" or msg:match("^setup%s") then
		local id = msg:match("^setup%s+(%S+)")
		if id == "reset" then   -- /sem setup reset [id]: "fertig" vergessen, die Fenster öffnen sich beim nächsten Einloggen wieder
			local only = msg:match("^setup%s+reset%s+(%S+)")
			local n = lib.ResetSetup and lib:ResetSetup(only) or 0
			print("|cffe8c26aSexyEditMode|r: " .. (de and ("Ersteinrichtung zurückgesetzt (" .. n .. "); sie öffnet sich beim nächsten Einloggen oder nach /reload wieder.") or ("Setup reset (" .. n .. "); it opens again at the next login or after /reload.")))
			return
		end
		if lib.OpenSetup and not lib:OpenSetup(id) then
			print("|cffe8c26aSexyEditMode|r: " .. (de and "Keine Ersteinrichtung angemeldet" or "No setup registered") .. (id and (": " .. id) or "."))
		end
		return
	end
	-- /sem theme [id]: das Theme wählen (auch wenn sich das Einstellungsfenster nicht öffnet); ohne id die Liste
	if msg == "theme" or msg:match("^theme%s") then
		local id = msg:match("^theme%s+(%S+)")
		if id and lib.themes[id] then
			lib:SetTheme(id)
			print("|cffe8c26aSexyEditMode|r: Theme " .. id)
		else
			local ids = {}
			for _, o in ipairs(lib:ThemeOptions()) do ids[#ids + 1] = o.value end
			print("|cffe8c26aSexyEditMode|r: /sem theme <" .. table.concat(ids, " | ") .. ">   (aktuell: " .. lib:GetThemeId() .. ")")
		end
		return
	end
	if msg == "move" or msg == "unlock" or msg == "lock" then
		lib:ToggleMoveMode()
		return
	end
	if msg == "minimap" then
		local icon = LibStub("LibDBIcon-1.0", true)
		local s = SexyEditModeDB and SexyEditModeDB.minimap
		if not (icon and s) then return end
		s.hide = not s.hide
		if s.hide then icon:Hide("SexyEditMode") else icon:Show("SexyEditMode") end
		print("|cffe8c26aSexyEditMode|r: " .. (s.hide and L.minimapHidden or L.minimapShown))
		return
	end
	lib:ToggleHub()
end

-- Eintrag im Spielmenü (Esc) über "AddOns": öffnet das Einstellungsfenster. Das Menü baut seine Knöpfe in InitButtons auf; der Eintrag kommt
-- danach dazu. Gibt es die Funktionen auf einem Client nicht, entfällt der Eintrag still.
local function AddGameMenuButton()
	local gm = _G.GameMenuFrame
	if not (gm and gm.AddButton and gm.InitButtons and hooksecurefunc) then return end
	hooksecurefunc(gm, "InitButtons", function(self)
		pcall(function()
			-- Name mit dem Farbverlauf (violett nach weiß) wie im Titel des Addons in der Addon-Liste
			local title = "|cffb48cffSexy|r|cffbd9affE|cffc7a9ffd|cffd0b7ffi|cffdac6fft|cffe3d4ffM|cffece2ffo|cfff6f1ffd|cffffffffe|r"
			local button = self:AddButton(title, function(_, mouse)
				if not InCombatLockdown() and HideUIPanel then HideUIPanel(GameMenuFrame) end
				if mouse == "RightButton" then lib:ToggleEditMode() else lib:ToggleHub() end
			end)
			-- Tooltip und Rechtsklick (Fenster entsperren). Die Knöpfe des Menüs kommen aus einem Pool: Rechtsklick nur für unseren
			-- Knopf zulassen, bei den übrigen zurücknehmen; die Tooltip-Skripte prüfen den Text, falls der Knopf später anders belegt wird.
			if type(button) == "table" and button.RegisterForClicks then
				if self.buttonPool and self.buttonPool.EnumerateActive then
					for b in self.buttonPool:EnumerateActive() do
						if b ~= button and b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp") end
					end
				end
				button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
				if not button.sexyTip then
					button.sexyTip = true
					button:HookScript("OnEnter", function(b)
						if b:GetText() ~= title then return end
						GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
						GameTooltip:SetText("SexyEditMode")
						GameTooltip:AddLine(L.menuLeft, 0.8, 0.8, 0.8)
						GameTooltip:AddLine(L.menuRight, 0.8, 0.8, 0.8)
						GameTooltip:Show()
					end)
					button:HookScript("OnLeave", function() GameTooltip:Hide() end)
				end
			end
			-- direkt über dem Eintrag "AddOns" des Menüs (dort stehen auch andere Addons): das Layout ordnet nach layoutIndex. Liefert
			-- AddButton den Knopf nicht zurück oder gibt es keinen AddOns-Eintrag, bleibt der Eintrag unten.
			if type(button) == "table" and self.buttonPool and self.buttonPool.EnumerateActive then
				local ref
				for b in self.buttonPool:EnumerateActive() do
					if b ~= button and b.GetText and b:GetText() == (_G.ADDONS or "AddOns") then ref = b end
				end
				if ref and ref.layoutIndex then button.layoutIndex = ref.layoutIndex - 0.25 end
			end
			if self.Layout then self:Layout() end
		end)
	end)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_LOGIN")
	AddGameMenuButton()
	SexyEditModeDB = SexyEditModeDB or {}
	SexyEditModeDB.minimap = SexyEditModeDB.minimap or {}
	local s = SexyEditModeDB.minimap
	if not s.minimapPos then s.minimapPos = 160 end   -- eigener Startwinkel, damit er nicht auf anderen Knöpfen liegt
	local ldb = LibStub("LibDataBroker-1.1", true)
	local icon = LibStub("LibDBIcon-1.0", true)
	if not (ldb and icon) then return end
	local obj = ldb:NewDataObject("SexyEditMode", {
		type = "launcher",
		label = "SexyEditMode",
		text = "SexyEditMode",
		icon = "Interface/AddOns/SexyEditMode/icon.tga",
		OnClick = function(_, button)
			if button == "RightButton" then
				lib:ToggleMoveMode()
			else
				lib:ToggleHub()
			end
		end,
		OnTooltipShow = function(tip)
			if not (tip and tip.AddLine) then return end
			tip:AddLine("SexyEditMode")
			tip:AddLine(L.minimapTip, 1, 1, 1)
			tip:AddLine(L.minimapTip2, 1, 1, 1)
		end,
	})
	if obj and not icon:IsRegistered("SexyEditMode") then icon:Register("SexyEditMode", obj, s) end
end)

-- Versionsabgleich der Sexy-Addons ---------------------------------------------------------------------------------------------
-- Jeder Spieler sendet die Versionen seiner Sexy-Addons (## Version der .toc) an Gruppe und Gilde; ist die eines anderen neuer,
-- erscheint einmal pro Sitzung und Addon eine Chatzeile. SexyInterrupter meldet das selbst und bleibt hier außen vor.
-- Addons ohne lesbare Version (GetAddOnMetadata fehlt manchmal) machen nicht mit.
local VER_PREFIX = "SexyVersions"
local VER_SKIP = { SexyInterrupter = true }
local VER_ADDONS = { "SexyEditMode", "SexyLoot", "SexyQuestHelper", "SexyHarvester" }
local verNoticed = {}

local function MetaVersion(name)
	local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	if not meta then return nil end
	local ok, v = pcall(meta, name, "Version")
	return ok and type(v) == "string" and v:match("^%d[%d%.]*$") or nil
end

local function VerNewer(a, b)   -- ist a neuer als b?
	local pa, pb = {}, {}
	for n in a:gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
	for n in b:gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
	for i = 1, math.max(#pa, #pb) do
		local x, y = pa[i] or 0, pb[i] or 0
		if x ~= y then return x > y end
	end
	return false
end

-- { [Addon] = Version } der geladenen Sexy-Addons dieses Spielers
function lib:MyVersions()
	local out = {}
	for _, name in ipairs(VER_ADDONS) do
		if self.addons[name] then
			local v = MetaVersion(name)
			if v then out[name] = v end
		end
	end
	return out
end

local function VerChannel()
	if IsInRaid and IsInRaid() then return "RAID" end
	if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInGroup and IsInGroup() then return "PARTY" end
end

local lastVerSend = 0
local function SendVersions()
	if GetTime() - lastVerSend < 10 then return end
	local parts = {}
	for name, v in pairs(lib:MyVersions()) do parts[#parts + 1] = name .. "=" .. v end
	if #parts == 0 then return end
	lastVerSend = GetTime()
	local msg = table.concat(parts, ";")
	local send = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
	if not send then return end
	local chan = VerChannel()
	if chan then pcall(send, VER_PREFIX, msg, chan) end
	if IsInGuild and IsInGuild() then pcall(send, VER_PREFIX, msg, "GUILD") end
end

local function OnVersions(msg)
	if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return end
	local mine = lib:MyVersions()
	for name, v in msg:gmatch("(%a+)=([%d%.]+)") do
		if not VER_SKIP[name] and mine[name] and not verNoticed[name] and VerNewer(v, mine[name]) then
			verNoticed[name] = true
			print(("|cffe8c26a%s|r: %s%s. %s"):format(name, de and "Es ist eine neue Version verfügbar v" or "A new version is available v", v,
				de and "Bitte aktualisieren!" or "Please update!"))
		end
	end
end

if not lib.versionFrame then
	lib.versionFrame = CreateFrame("Frame")
	local reg = (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
	if reg then pcall(reg, VER_PREFIX) end
	for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "CHAT_MSG_ADDON" }) do lib.versionFrame:RegisterEvent(e) end
	lib.versionFrame:SetScript("OnEvent", function(_, event, prefix, msg)
		if event == "CHAT_MSG_ADDON" then
			if prefix == VER_PREFIX then OnVersions(msg) end
		else
			-- kurz warten: beim Einloggen sind Gruppe und Gilde erst einen Augenblick später bekannt
			C_Timer.After(event == "PLAYER_ENTERING_WORLD" and 8 or 3, SendVersions)
		end
	end)
end

-- /sem version: die gelesenen Versionen zeigen
function lib:PrintVersions()
	local any = false
	for name, v in pairs(self:MyVersions()) do
		print("|cffe8c26aSexyEditMode|r: " .. name .. " " .. v)
		any = true
	end
	if not any then print("|cffe8c26aSexyEditMode|r: " .. (de and "Keine Versionen lesbar (GetAddOnMetadata fehlt)." or "No versions readable (GetAddOnMetadata missing).")) end
end
