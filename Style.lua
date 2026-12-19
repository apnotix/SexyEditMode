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
--                                       bg = { r, g, b }, band = { r, g, b } (Titelband), opacity, icon = { size, r, g, b, a } }   (icon.size 0 = kein Icon-Rahmen)
--   lib:StyleSpecs("SexyLoot")     -> Einstellungszeilen: Haken "Gemeinsamen Stil nutzen" und, wenn an, ein Knopf zur Stil-Seite
--   lib:StyleHidden("SexyLoot")    -> Funktion für spec.hidden: eigene Einstellung entfällt, solange der gemeinsame Stil gilt
--   lib:StyleBar("SexyLoot")       -> Balkentextur des Stils oder nil; Leisten über lib:ShineBar(bar, { addon = "SexyLoot" }) und
--                                     Texturen über lib:PaintBar(tex, r, g, b, a, "SexyLoot") folgen ihr von selbst

local de = GetLocale() == "deDE"
local function T(d, e) return de and d or e end

local DIR = "Interface\\AddOns\\SexyEditMode\\media\\fonts\\"
local FLAT = "Interface\\Buttons\\WHITE8x8"
local TT_BG = "Interface\\Buttons\\WHITE8x8"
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
	theme = "sexy", iconBorder = "normal", iconColor = { 0.42, 0.34, 0.15 }, background = "default", barTexture = "sexy", bg = { 0.08, 0.065, 0.05 }, opacity = 1,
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

-- Die API von DaylightUI, solange das Theme "daylight" gilt und DaylightUI geladen ist (sonst nil)
local function DaylightAPI()
	return lib:GetThemeId() == "daylight" and DaylightUI and DaylightUI.API or nil
end

local function BarTexture()
	local dl = DaylightAPI()
	local bar = dl and DaylightUI.Style and DaylightUI.Style.BAR
	if bar and bar.fill then return bar.fill end
	local key = Get("barTexture")
	return MediaPath("statusbar", key) or Find(BARS, key).path
end

local function Background()
	local key = Get("background")
	return MediaPath("background", key) or Find(BACKGROUNDS, key).path
end

-- Schrift, Fensterfarbe, Rand und Balkentextur von Daylight UI über den eigenen Stil legen
local function ApplyDaylight(st, dl)
	local c = dl.CardColors and dl.CardColors() or {}
	local font = dl.Font and dl.Font()
	if font then
		local path = Usable(font)
		st.titleFont, st.textFont = path, path
	end
	if c.window then st.bg = { c.window[1], c.window[2], c.window[3] } end
	if c.sidebar then st.band = { c.sidebar[1], c.sidebar[2], c.sidebar[3] } end
	local e = c.cardEdge or c.line or { 0.3, 0.3, 0.3 }
	st.border, st.edgeFile, st.edgeSize, st.inset, st.bgFile = "line", FLAT, 1, 1, FLAT
	st.backdrop = { bgFile = FLAT, edgeFile = FLAT, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
	st.borderColor = { e[1], e[2], e[3], 1 }
	st.icon = { size = 1, r = e[1], g = e[2], b = e[3], a = 1 }
	local bar = DaylightUI.Style and DaylightUI.Style.BAR
	if bar and bar.fill then st.barTexture = bar.fill end
end

-- Fenster im Look von Daylight UI (Stufe 2): DaylightUI.API.Skin zeichnet Schatten, runden Rand und Hintergrund als Kindframe.
-- Die Addons rufen das nach ihrem eigenen SetBackdrop auf (on = das Addon nutzt den gemeinsamen Stil): mit "Daylight UI übernehmen"
-- wird der eigene Backdrop durchsichtig und die Hülle gezeigt, sonst die Hülle versteckt (der Backdrop kommt vom Addon selbst).
function lib:SkinFrame(frame, on)
	if not (frame and frame.SetBackdropColor) then return end
	local dl = on and DaylightAPI()
	local shell = DaylightUI and DaylightUI.Style and DaylightUI.Style.GetShell and DaylightUI.Style.GetShell(frame)
	if dl and dl.Skin then
		-- Die Addons rufen das bei jeder Auffrischung ihrer Liste auf: die Hülle nur anlegen bzw. neu auslegen, wenn das Fenster
		-- noch keine hat oder seine Größe sich geändert hat (sonst legt Daylight UI sie jedes Mal neu aus)
		local w, h = frame:GetSize()
		if not (frame.semSkinned and shell and frame.semW == w and frame.semH == h) then
			-- Im Kampf keine Hülle an geschützten Fenstern anlegen (ADDON_ACTION_BLOCKED, der Fehler brach sonst die ganze
			-- Auffrischung des Addons ab, und die Farben kamen nicht an); die Hülle folgt beim nächsten Anwenden
			local protected = frame.IsProtected and frame:IsProtected()
			if InCombatLockdown() and (protected or not shell) then
				return frame.semSkinned == true
			end
			local ok, made = pcall(dl.Skin, frame, { window = true })
			if not ok then return false end
			shell = made or shell
			frame.semW, frame.semH = w, h
		end
		if not shell then return false end
		if not shell:IsShown() then shell:Show() end
		frame:SetBackdropColor(0, 0, 0, 0)
		frame:SetBackdropBorderColor(0, 0, 0, 0)
		frame.semSkinned = true
		-- Akzentlinie oben wie bei den Fenstern von Daylight UI (dessen Akzent: Farbe, Klassenfarbe oder Verlauf)
		pcall(function()
			local line = frame.semAccent
			if not line then
				line = frame:CreateTexture(nil, "OVERLAY", nil, 7)
				line:SetTexture(FLAT)
				frame.semAccent = line
			end
			-- Die Linie endet vor der Kurve der Ecken (wie die Linie der Fenster von Daylight UI: 6 Pixel Abstand, mindestens der Eckradius
			-- der Hülle): bei abgerundeten Ecken ragte sie sonst über die Rundung hinaus. Mit jeder Auffrischung neu, die Rundung ist einstellbar.
			local inset = 6
			local look = shell.styleLook
			if look and tonumber(look.cornerPx) then inset = math.max(inset, math.ceil(look.cornerPx)) end
			line:ClearAllPoints()
			line:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -2)
			line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -inset, -2)
			line:SetHeight(dl.LINE or 2)
			line:Show()
			if dl.PaintAccent then dl.PaintAccent(line, 1) end
		end)
	elseif frame.semSkinned then
		if shell then shell:Hide() end
		if frame.semAccent then frame.semAccent:Hide() end
		frame.semSkinned = nil
	end
	return frame.semSkinned == true
end

-- Knöpfe im Look von Daylight UI, mit seiner Animation (Rand läuft beim Überfahren nach, Druck, Klickton): DaylightUI.Widgets.ButtonLook
-- zeichnet Schichten und Spur in den Knopf; Mausereignisse hängen wir an die vorhandenen Skripte (HookScript), die eigenen
-- Tooltips und Klicks bleiben. Eigene Fläche, Hervorhebung und Rand des Knopfes (bg, hl, rim ...) entfallen.
-- Rückbau (Themewechsel): btn.semUndress nimmt alles wieder weg; die gezeichneten Teile bleiben erhalten und werden beim nächsten Mal
-- nur wieder gezeigt. Die Hooks lassen sich nicht entfernen und prüfen darum btn.semDressed.
local HIDE_KEYS = { "bg", "hl", "rim", "edge", "boxBg", "boxEdge" }

local function Snapshot(f)
	local s = {}
	for _, r in ipairs({ f:GetRegions() }) do s[r] = true end
	for _, c in ipairs({ f:GetChildren() }) do s[c] = true end
	return s
end

local function NewParts(f, before)
	local parts = {}
	for _, r in ipairs({ f:GetRegions() }) do if not before[r] then parts[#parts + 1] = r end end
	for _, c in ipairs({ f:GetChildren() }) do if not before[c] then parts[#parts + 1] = c end end
	return parts
end

function lib:DressButton(btn)
	if not btn or btn.semDressed then return btn and btn.semDressed end
	local dl = DaylightAPI()
	local W = dl and DaylightUI and DaylightUI.Widgets
	if not (W and W.ButtonLook and btn.text) then return end

	local look = btn.semLook
	if not look then
		look = {}
		local before = Snapshot(btn)
		if not pcall(W.ButtonLook, btn, look, btn.text) then return end
		btn.semLook = look
		btn.semParts = NewParts(btn, before)
		btn:HookScript("OnEnter", function() local l = btn.semDressed; if l then l.Hover(true) end end)
		btn:HookScript("OnLeave", function() local l = btn.semDressed; if l then l.Hover(false) end end)
		btn:HookScript("OnMouseDown", function() local l = btn.semDressed; if l then l.down = true; l.Paint() end end)
		btn:HookScript("OnMouseUp", function() local l = btn.semDressed; if l then l.down = false; l.Paint() end end)
		btn:HookScript("OnClick", function()
			if not btn.semDressed then return end
			local snd = DaylightUI and DaylightUI.Sound
			if snd and snd.Play then pcall(snd.Play, "click") end
		end)
	else
		for _, p in ipairs(btn.semParts or {}) do p:Show() end
		if look.Paint then look.Paint() end
	end
	btn.semDressed = look

	-- eigene Teile des Knopfes wegnehmen und merken, was sichtbar war
	local hidden = {}
	for _, k in ipairs(HIDE_KEYS) do
		local r = btn[k]
		if r and r.Hide then
			if r:IsShown() then hidden[#hidden + 1] = r end
			r:Hide()
		end
	end
	for _, t in ipairs(btn.boxEdges or {}) do
		if t:IsShown() then hidden[#hidden + 1] = t end
		t:Hide()
	end

	-- Textfarbe von Daylight UI; spätere SetTextColor-Aufrufe der Addons (Gold beim Einblenden, bei Reitern) bleiben ohne Wirkung
	local orig = { btn.text:GetTextColor() }
	pcall(function()
		local ink = dl.Colors and dl.Colors().TEXT
		if ink then
			btn.text:SetTextColor(ink[1], ink[2], ink[3])
			btn.text.SetTextColor = function() end
		end
	end)

	btn.semUndress = function()
		btn.semDressed = nil
		for _, p in ipairs(btn.semParts or {}) do p:Hide() end
		if look.Rest then look.Rest() end
		btn.text.SetTextColor = nil   -- wieder die Methode des Spiels
		btn.text:SetTextColor(orig[1] or 1, orig[2] or 1, orig[3] or 1, orig[4] or 1)
		for _, r in ipairs(hidden) do r:Show() end
		btn.semUndress = nil
	end
	return look
end

-- Auswahlfeld im Look von Daylight UI (wie sein Menüknopf): Knopf mit Animation, Text links, dessen Pfeil statt des eigenen "v"
function lib:DressSelect(btn)
	local look = self:DressButton(btn)
	if not look then return look end
	local W = DaylightUI and DaylightUI.Widgets
	if btn.arrow and not btn.semChevron and W and W.Icon then
		pcall(function()
			local ink = DaylightUI.Style and DaylightUI.Style.INK
			local ch = W.Icon(btn, "ui-chevron.png", 10, ink and ink.LABEL)
			ch:SetPoint("RIGHT", btn, "RIGHT", -10, 0)
			btn.semChevron = ch
		end)
	end
	if btn.semChevron then
		btn.semChevron:Show()
		btn.arrow:Hide()
		btn.arrow.Show = function() end
		local inner = btn.semUndress
		btn.semUndress = function()
			if inner then inner() end
			btn.semChevron:Hide()
			btn.arrow.Show = nil
			btn.arrow:Show()
			btn.semUndress = nil
		end
	end
	return look
end

-- Reiter im Look von Daylight UI (API.Tab: Text, Unterstreichung wächst beim Überfahren, Akzent wenn gewählt); nil ohne Daylight
function lib:DaylightTab(parent, text)
	local dl = DaylightAPI()
	if not (dl and dl.Tab) then return nil end
	local ok, tab = pcall(dl.Tab, parent, text or "")
	if ok and type(tab) == "table" and tab.Pick then return tab end
end

-- Aufklappliste im Look von Daylight UI (dessen Menü); true, wenn sie geöffnet wurde. spec.options wie bei OpenSelectMenu.
function lib:DaylightMenu(owner, spec)
	local dl = DaylightAPI()
	if not (dl and dl.Menu) then return false end
	local o = spec.options
	if type(o) == "function" then o = o() end
	local list = o or {}
	local keys, values, current = {}, {}, nil
	local now = spec.get()
	for i, opt in ipairs(list) do
		keys[i] = i
		values[i] = opt.label or tostring(opt.value)
		if opt.value == now then current = i end
	end
	local ok = pcall(dl.Menu, owner, keys, values, current, function(i)
		local opt = list[i]
		if opt then
			spec.set(opt.value)
			lib:RefreshDialog()
		end
	end, math.max(owner:GetWidth(), 140))
	return ok
end

-- Schalter, Regler und Farbfeld im Look von Daylight UI (für die Zeilen des Einstellungsfensters); nil ohne Daylight
local function DaylightWidgets()
	return DaylightAPI() and DaylightUI and DaylightUI.Widgets or nil
end

function lib:DaylightSwitch(parent)
	local dl = DaylightAPI()
	if not (dl and dl.Switch) then return nil end
	local ok, sw = pcall(dl.Switch, parent)
	if ok and type(sw) == "table" and sw.SetOn then return sw end
end

-- Spur, Füllung und Knauf eines Reglers (W.SliderLook): look.Fill(Anteil 0..1) setzt die Füllung
function lib:DaylightSliderLook(slider)
	local W = DaylightWidgets()
	if not (W and W.SliderLook) then return nil end
	local ok, look = pcall(W.SliderLook, slider, {})
	if ok and type(look) == "table" and look.Fill then return look end
end

-- get() gibt { r, g, b }, set({ r, g, b, a }) speichert; öffnet den Farbwähler des Spiels
function lib:DaylightSwatch(parent, get, set, hasAlpha)
	local W = DaylightWidgets()
	if not (W and W.Swatch) then return nil end
	local ok, b = pcall(W.Swatch, parent, {}, get, set, hasAlpha)
	if ok and type(b) == "table" and b.Refresh then return b end
end

-- Suchfeld von Daylight UI (API.Input mit Lupe und Löschknopf); onChange(text) bei jeder Eingabe
function lib:DaylightInput(parent, opts)
	local dl = DaylightAPI()
	if not (dl and dl.Input) then return nil end
	local ok, e = pcall(dl.Input, parent, opts)
	if ok and type(e) == "table" then return e end
end

-- Nur der Look des Eingabefelds (Fläche, Rand, Akzentrand beim Überfahren und Fokus) auf ein vorhandenes EditBox; true bei Erfolg
function lib:DaylightInputLook(box)
	local W = DaylightWidgets()
	if not (W and W.InputLook) then return false end
	local s = {}
	if not pcall(W.InputLook, box, s) then return false end
	box.semInput = s
	box:HookScript("OnEnter", s.Ease)
	box:HookScript("OnLeave", s.Ease)
	box:HookScript("OnEditFocusGained", s.Ease)
	box:HookScript("OnEditFocusLost", s.Ease)
	box:HookScript("OnHide", s.Rest)
	return true
end

-- Überfahr-Hervorhebung wie bei Daylight UI (API.Light blendet sanft ein und aus) statt der harten des Spiels
function lib:DaylightHover(b)
	local dl = DaylightAPI()
	if not (dl and dl.Light and b.hl) then return end
	local lit = b.semLit
	if not lit then
		lit = b:CreateTexture(nil, "BACKGROUND", nil, 1)
		lit:SetColorTexture(1, 1, 1, 0.06)
		lit:SetAllPoints()
		lit:SetAlpha(0)
		b.semLit = lit
		b:HookScript("OnEnter", function() if b.semHoverOn then pcall(dl.Light, lit, true) end end)
		b:HookScript("OnLeave", function() if b.semHoverOn then pcall(dl.Light, lit, false) end end)
	end
	lit:Show()
	local hlWasShown = b.hl:IsShown()
	b.hl:Hide()
	b.semHoverOn = true
	b.semUndress = function()
		b.semHoverOn = nil
		lit:Hide()
		lit:SetAlpha(0)
		if hlWasShown then b.hl:Show() end
		b.semUndress = nil
	end
end

-- Schließen-Kreuz von Daylight UI (API.Close) anstelle des Spiel-Kreuzes: das alte bleibt unsichtbar als Anker (z. B. für die Suche daneben)
function lib:DaylightClose(old, onClick)
	local dl = DaylightAPI()
	if not (dl and dl.Close and old) then return nil end
	local c = old.semClose
	if not c then
		local ok, made = pcall(dl.Close, old:GetParent(), onClick, 22)
		if not (ok and type(made) == "table") then return nil end
		c = made
		-- im Titelband, mit Abstand zum Rand (das Spiel-Kreuz sitzt über der Ecke, dort wäre es zu weit oben)
		c:SetPoint("TOPRIGHT", old:GetParent(), "TOPRIGHT", -10, -7)
		c:SetFrameLevel(old:GetFrameLevel() + 1)
		old.semClose = c
	end
	c:Show()
	old:SetAlpha(0)
	old:EnableMouse(false)
	old.semUndress = function()
		c:Hide()
		old:SetAlpha(1)
		old:EnableMouse(true)
		old.semUndress = nil
	end
	return c
end

-- Akzentfarbe von Daylight UI als { r, g, b }, solange "Daylight UI übernehmen" an ist (sonst nil)
function lib:DaylightAccentColor()
	local dl = DaylightAPI()
	if not (dl and dl.Accent) then return nil end
	local ok, r, g, b = pcall(dl.Accent)
	if ok and r then return { r, g, b } end
end

-- Textur in der Akzentfarbe von Daylight UI färben (auch dessen Verlauf oder Klassenfarbe, API.PaintAccent); true, wenn es geklappt hat
function lib:DaylightAccent(tex, alpha)
	local dl = DaylightAPI()
	if not (dl and dl.PaintAccent and tex) then return false end
	local ok = pcall(dl.PaintAccent, tex, alpha or 1)
	return ok
end

-- Pille (Etikett) malen: gefüllte Fläche des Tons (die Farben kommen mit Daylight UI aus dessen Bedeutungsfarben, siehe ApplyPalette).
-- Die Aufrufe laufen zentral hier durch; ein Rand wie bei den Chips von Daylight UI wurde probiert und wieder entfernt.
function lib.ui.PaintTone(tex, tone)
	if not (tex and tone) then return end
	tex:SetColorTexture(tone.bg[1], tone.bg[2], tone.bg[3], 1)
	if tex.semEdge then
		for _, t in ipairs(tex.semEdge) do t:Hide() end
	end
end

function lib:GetStyle()
	local titleFont, textFont = FontPath(Get("titleFont"), DEFAULTS.titleFont), FontPath(Get("textFont"), DEFAULTS.textFont)
	local border, edgeFile, edgeSize, inset = Border()
	local bgFile = Background()
	local bc, ic, bg = Get("borderColor"), Get("iconColor"), Get("bg")
	local icon = Find(ICONS, Get("iconBorder"))
	local st = {
		titleFont = titleFont, titleDelta = Get("titleSize") or 0, textFont = textFont,
		-- backdrop für SetBackdrop; edgeFile/edgeSize/bgFile einzeln für Addons, die Rahmen oder Fläche selbst zeichnen
		border = border, edgeFile = edgeFile, edgeSize = edgeSize, inset = inset, bgFile = bgFile,
		backdrop = { bgFile = bgFile, edgeFile = edgeFile, edgeSize = edgeFile and edgeSize or nil,
			insets = { left = inset, right = inset, top = inset, bottom = inset } },
		borderColor = { bc[1], bc[2], bc[3], border == "none" and 0 or 1 },
		bg = { bg[1], bg[2], bg[3] }, band = { 0.15, 0.12, 0.07 }, opacity = Get("opacity") or 1, barTexture = BarTexture(),
		icon = { size = icon.size, r = ic[1], g = ic[2], b = ic[3], a = 1 },
	}
	local dl = DaylightAPI()
	if dl then ApplyDaylight(st, dl) end
	-- ein Theme kann den Stil (Rand, Schrift, Balken ...) selbst anpassen: def.style(st) ändert die Tabelle
	local def = lib:GetTheme()
	if def and def.style then pcall(def.style, st) end
	return st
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

-- Die gemeinsamen Farbtabellen (lib.ui: BG, EDGE, BAND, ROWBG, GOLD, ACCENT, TONES und die Farben des Einstellungsfensters lib.hubColors)
-- werden an Ort und Stelle mit der Palette des gültigen Themes überschrieben, wie es auch die Addons mit ihren eigenen tun; so folgen
-- alle Stellen, die sie beim Zeichnen lesen (Titelband, Zeilen, Akzente, Pillen), nach dem nächsten Anwenden. Ohne Palette (Theme
-- "sexy") gelten wieder die beim ersten Mal gemerkten Werte.
local palette, hubBase, toneBase
local function ApplyPalette()
	local ui = lib.ui
	if not palette then
		palette = {}
		for _, k in ipairs({ "BG", "EDGE", "BAND", "ROWBG", "GOLD", "ACCENT" }) do
			local t = ui[k]
			palette[k] = { t[1], t[2], t[3], t[4] }
		end
	end

	local def = lib:GetTheme()
	local pal = {}
	if def and def.palette then
		local ok, res = pcall(def.palette)
		if ok and type(res) == "table" then pal = res end
	end

	for k, base in pairs(palette) do
		local src, t = (pal.ui and pal.ui[k]) or base, ui[k]
		t[1], t[2], t[3] = src[1], src[2], src[3]
		if k ~= "GOLD" and k ~= "ACCENT" then t[4] = 1 end
	end

	-- Etiketten (Pillen)
	local tones = ui.TONES
	if tones then
		if not toneBase then
			toneBase = {}
			for k, t in pairs(tones) do
				toneBase[k] = { bg = { t.bg[1], t.bg[2], t.bg[3] }, fg = { t.fg[1], t.fg[2], t.fg[3] } }
			end
		end
		for k, base in pairs(toneBase) do
			local want, t = pal.tones and pal.tones[k], tones[k]
			local fg, bg = want and want.fg or base.fg, want and want.bg or base.bg
			t.fg[1], t.fg[2], t.fg[3] = fg[1], fg[2], fg[3]
			t.bg[1], t.bg[2], t.bg[3] = bg[1], bg[2], bg[3]
		end
	end

	-- Flächen, die ein Theme nicht einzeln angibt (Felder, Eingaben, Addon-Leiste, Karten), werden aus den Farben des Fensters abgeleitet,
	-- damit im Einstellungsfenster kein Braun des Standardlooks stehen bleibt
	local ph = pal.hub
	if ph and ph.band then
		local band = ph.band
		ph.field = ph.field or { band[1], band[2], band[3] }
		ph.well = ph.well or { band[1] * 0.7, band[2] * 0.7, band[3] * 0.7 }
		ph.rail = ph.rail or ph.side or { band[1], band[2], band[3] }
		ph.card = ph.card or ph.sel or { band[1], band[2], band[3] }
		local g = ph.gold or { 0.91, 0.76, 0.42 }
		ph.head = ph.head or g
		ph.mark = ph.mark or g
		ph.button = ph.button or { g[1] * 0.86, g[2] * 0.83, g[3] * 0.67 }
	end

	-- die Farben des Einstellungsfensters (Hub.lua)
	local hub = lib.hubColors
	if hub then
		if not hubBase then
			hubBase = {}
			for k, t in pairs(hub) do hubBase[k] = { t[1], t[2], t[3], t[4] } end
		end
		for k, base in pairs(hubBase) do
			local src, t = (pal.hub and pal.hub[k]) or base, hub[k]
			t[1], t[2], t[3] = src[1], src[2], src[3]
			if base[4] then t[4] = 1 end
		end
	end
end

-- Die Farben eines Themes (auch eines, das gerade nicht gilt) für die Vorschau-Karten: { BG, EDGE, BAND, ROWBG, GOLD, ACCENT, tones }
function lib:ThemeColors(id)
	local def = self.themes[id]
	local pal
	if def and def.palette then
		local ok, res = pcall(def.palette)
		if ok and type(res) == "table" then pal = res end
	end
	local function rgb(t) return { t[1], t[2], t[3] } end
	local out = {}
	for _, k in ipairs({ "BG", "EDGE", "BAND", "ROWBG", "GOLD", "ACCENT" }) do
		out[k] = rgb((pal and pal.ui and pal.ui[k]) or (palette and palette[k]) or lib.ui[k])
	end
	out.tones = {}
	for _, k in ipairs({ "ok", "warn", "grey", "lack", "they" }) do
		local t = (pal and pal.tones and pal.tones[k]) or (toneBase and toneBase[k]) or lib.ui.TONES[k]
		out.tones[k] = { bg = rgb(t.bg), fg = rgb(t.fg) }
	end
	return out
end

-- Nach einer Änderung des Stils: alle Addons, die ihn nutzen, neu zeichnen
local changing = false
local function Changed()
	if changing then return end   -- ein Addon, das beim Anwenden wieder ändert, darf keine Schleife auslösen
	changing = true
	local ok, err = pcall(function()
	ApplyPalette()
	for _, id in ipairs(lib.styleOrder) do
		if lib:StyleOn(id) then Apply(id) end
	end
	if lib.RefreshBars then lib:RefreshBars() end   -- Leisten über ShineBar (SexyEditMode.lua)
	lib:RefreshDialog()
	end)
	changing = false
	if not ok and geterrorhandler then geterrorhandler()(err) end
end

-- Themewechsel (lib:SetTheme): Palette setzen, alle Addons neu zeichnen, Einstellungsfenster neu aufbauen
function lib:OnThemeChanged()
	-- jeder Schritt für sich geschützt: ein Fehler in einem Theme oder Addon darf den Wechsel nicht abbrechen
	Changed()
	local ok, err = pcall(self.Restyle, self)   -- schon gebaute Elemente zurück- oder umbauen (Theme.lua)
	if not ok and geterrorhandler then geterrorhandler()(err) end
	ok, err = pcall(self.ThemePrompt, self)
	if not ok and geterrorhandler then geterrorhandler()(err) end
end

-- Kleines Fenster nach einem Themewechsel: "Jetzt neu laden" oder "Später" (der Wechsel ist schon sichtbar, ganz vollständig nach dem Neuladen).
-- Verschwindet, wenn wieder das beim Laden gültige Theme gewählt ist.
function lib:ThemePrompt()
	local f = self.themePrompt
	local changed = self.themeAtLoad ~= nil and self:GetThemeId() ~= self.themeAtLoad
	if not changed then
		if f then f:Hide() end
		return
	end
	if f then f:Hide() end   -- neu bauen: Farben und Knöpfe folgen dem gültigen Theme
	f = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	self.themePrompt = f
	f:SetSize(380, 130)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 160)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	local bg, edge, band = lib.ui.BG, lib.ui.EDGE, lib.ui.BAND
	if f.SetBackdrop then
		f:SetBackdrop({ bgFile = FLAT, edgeFile = FLAT, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
		f:SetBackdropColor(bg[1], bg[2], bg[3], 1)
		f:SetBackdropBorderColor(edge[1], edge[2], edge[3], 1)
	end
	f.band = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	f.band:SetPoint("TOPLEFT", 1, -1)
	f.band:SetPoint("TOPRIGHT", -1, -1)
	f.band:SetHeight(26)
	f.band:SetColorTexture(band[1], band[2], band[3], 1)
	local gold = lib.ui.GOLD
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	f.title:SetPoint("LEFT", f.band, "LEFT", 10, 0)
	f.title:SetTextColor(gold[1], gold[2], gold[3])
	f.title:SetText(T("Theme gewechselt", "Theme changed"))
	f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	f.text:SetPoint("TOPLEFT", f.band, "BOTTOMLEFT", 12, -12)
	f.text:SetPoint("RIGHT", f, "RIGHT", -12, 0)
	f.text:SetJustifyH("LEFT")
	f.text:SetText(T("Das neue Theme ist schon zu sehen. Für die vollständige Umstellung muss das Interface neu geladen werden.",
		"The new theme is already visible. For a complete switch the interface has to be reloaded."))
	local ui = lib.ui
	f.reload = ui.HeaderButton(f, T("Jetzt neu laden", "Reload now"), 150, 26)
	f.reload:SetPoint("BOTTOMLEFT", 12, 12)
	f.reload:SetScript("OnClick", function() ReloadUI() end)
	f.later = ui.HeaderButton(f, T("Später", "Later"), 110, 26)
	f.later:SetPoint("BOTTOMRIGHT", -12, 12)
	f.later:SetScript("OnClick", function() f:Hide() end)
	if lib.Style then lib.Style:Window(f, true) end
	f:Show()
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
			self.Style:Window(f, s ~= nil)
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
	local specs = {
		-- Theme: die Optik für alle Sexy-Addons; ein Theme mit Palette oder Zeichnern ersetzt die eigenen Einstellungen darunter
		{ type = "themes", name = T("Theme", "Theme"),
			tooltip = T("Das Theme bestimmt Farben, Fensterhülle, Knöpfe und Reiter aller Sexy-Addons. Themes melden sich über SexyEditMode:RegisterTheme an (siehe README). Die Karten zeigen vorab, wie jedes Theme aussieht.",
				"The theme sets colors, window shell, buttons and tabs of all Sexy addons. Themes register through SexyEditMode:RegisterTheme (see README). The cards show beforehand how each theme looks."),
			hidden = function() return #lib:ThemeOptions() < 2 end,
			options = function() return lib:ThemeOptions() end,
			get = function() return lib:GetThemeId() end,
			set = function(v) lib:SetTheme(v) end },
		-- Der Wechsel zeichnet Farben, Hüllen, Knöpfe und Reiter live um; Teile, die ihre Farben beim Anlegen festlegen, ziehen erst nach
		-- einem Neuladen ganz mit. Der Knopf erscheint, sobald das Theme vom beim Laden gültigen abweicht.
		{ type = "buttonrow", name = T("Für die vollständige Umstellung neu laden", "Reload for a complete switch"),
			text = T("Neu laden", "Reload"),
			hidden = function() return lib.themeAtLoad == nil or lib:GetThemeId() == lib.themeAtLoad end,
			onClick = function() ReloadUI() end },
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
			get = function() return math.floor((Get("opacity") or 1) * 100 + 0.5) end,
			set = function(v) Set("opacity", v / 100) end },
		{ type = "button", name = T("Stil auf Standard zurücksetzen", "Reset style to default"), onClick = function()
			local s = DB()
			for k in pairs(DEFAULTS) do s[k] = nil end
			Changed()
			lib:RebuildDialog()
		end },
	}
	-- mit Daylight UI entfällt alles, was es vorgibt (die Überschriften verschwinden mit ihren Zeilen); "Genutzt von" bleibt
	for i = 5, #specs - 1 do
		local spec = specs[i]
		local own = spec.hidden
		-- ein Theme mit eigenem Stil (Daylight UI, Polestar ...) ersetzt die eigenen Einstellungen darunter
		spec.hidden = function()
			local def = lib:GetTheme()
			return DaylightAPI() ~= nil or (def and def.style ~= nil) or (own and own())
		end
	end
	return specs
end

-- Das Theme "Daylight UI": Adapter auf die API von DaylightUI (steht nur in der Auswahl, wenn DaylightUI geladen ist). Die Zeichner sind die
-- Funktionen oben; sie prüfen selbst, ob das Theme gilt.
local function DaylightPalette()
	local dl = DaylightUI and DaylightUI.API
	if not dl then return nil end
	local c, ink, r, g, b = {}, {}
	pcall(function()
		c = dl.CardColors and dl.CardColors() or {}
		ink = dl.Colors and dl.Colors() or {}
		if dl.Accent then r, g, b = dl.Accent() end
	end)
	local accent = r and { r, g, b } or nil
	local ctrl = c.control or { 0.13, 0.13, 0.15 }
	local pal = {
		ui = { BG = c.window, EDGE = c.cardEdge, BAND = c.sidebar, ROWBG = c.card, GOLD = accent, ACCENT = accent },
		hub = { bg = c.window, edge = c.cardEdge, band = c.sidebar, side = c.list, line = c.cardEdge, sel = c.card,
			text = c.text, muted = c.dim, title = c.value, gold = accent },
		tones = {},
	}
	-- Pillen: Schrift in der Bedeutungsfarbe von Daylight UI (GOOD, WARN, BAD, LABEL, Akzent), Fläche das neutrale Dunkelgrau der Steuerelemente,
	-- nur leicht in der Farbe der Schrift getönt (nicht bräunlich)
	for k, fg in pairs({ ok = ink.GOOD, warn = ink.WARN, lack = ink.BAD, grey = ink.LABEL, they = accent }) do
		pal.tones[k] = { fg = fg,
			bg = { ctrl[1] * 0.85 + fg[1] * 0.15, ctrl[2] * 0.85 + fg[2] * 0.15, ctrl[3] * 0.85 + fg[3] * 0.15 } }
	end
	return pal
end

lib:RegisterTheme("daylight", {
	name = "Daylight",
	available = function() return DaylightUI ~= nil and DaylightUI.API ~= nil end,
	palette = DaylightPalette,
	previewLine = true,   -- die Vorschau-Karte zeigt die Akzentlinie oben
	painters = {
		Window = function(frame, on) return lib:SkinFrame(frame, on) end,
		Button = function(btn) return lib:DressButton(btn) end,
		Select = function(btn) return lib:DressSelect(btn) end,
		Tab = function(parent, text) return lib:DaylightTab(parent, text) end,
		Menu = function(owner, spec) return lib:DaylightMenu(owner, spec) end,
		Close = function(old, onClick) return lib:DaylightClose(old, onClick) end,
		Switch = function(parent) return lib:DaylightSwitch(parent) end,
		SliderLook = function(slider) return lib:DaylightSliderLook(slider) end,
		Swatch = function(parent, get, set, hasAlpha) return lib:DaylightSwatch(parent, get, set, hasAlpha) end,
		Input = function(parent, opts) return lib:DaylightInput(parent, opts) end,
		InputLook = function(box) return lib:DaylightInputLook(box) end,
		Hover = function(btn) return lib:DaylightHover(btn) end,
		Accent = function(tex, alpha) return lib:DaylightAccent(tex, alpha) end,
		AccentColor = function() return lib:DaylightAccentColor() end,
	},
})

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

-- Die Farben gelten schon beim Anlegen der Fenster der anderen Addons (sie laden nach SexyEditMode): sofort nach dem Laden setzen
local early = CreateFrame("Frame")
early:RegisterEvent("ADDON_LOADED")
early:SetScript("OnEvent", function(self, _, name)
	if name ~= "SexyEditMode" then return end
	self:UnregisterAllEvents()
	lib.themeAtLoad = lib:GetThemeId()
	pcall(ApplyPalette)
end)

-- einen Frame nach PLAYER_LOGIN: manche Addons (SexyQuestHelper, SexyInterrupter) melden sich erst bei PLAYER_LOGIN an
loader:SetScript("OnEvent", function(self)
	self:UnregisterAllEvents()
	C_Timer.After(0, function()
		AddPage()
		Changed()   -- jetzt sind alle Addons und ihre Medien geladen
		lib.styleLoginApplied = true
		-- Daylight UI meldet, wenn der Spieler Schrift, Akzent oder anderes ändert
		local dl = DaylightUI and DaylightUI.API
		if dl and dl.On then
			dl.On("StyleChanged", function() if lib:GetThemeId() == "daylight" then Changed() end end, "SexyEditMode")
		end
	end)
end)
