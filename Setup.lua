local lib = LibStub("SexyEditMode-1.0", true)
if not lib then return end

-- Ersteinrichtung (Setup): ein Fenster, das beim ersten Start eines Addons fragt, was es anzeigen soll. Je Fenster eine große Kachel mit dem Beispielfenster
-- darin (Klick = ein/aus, aus = abgedunkelt), je Schalter ohne Beispiel eine kleine Kachel, Auswahlgruppen als Reihe von Optionskacheln mit eigenem Bild.
--
--   lib:RegisterSetup(id, {
--       title = "Willkommen bei ...", intro = "Text unter dem Titel",
--       toggles = { { name, hint, get = function() return bool end, set = function(v) end,
--                     sample = function(host, cache) ... return { w, h } end },   -- optional, wie Register(sample): das Fenster in der großen Kachel;
--                   ... },                                                        -- ohne sample entsteht eine kleine Kachel
--       choices = { { name, options = { { name, hint, value, scene = function(frame, value) end }, ... },   -- scene zeichnet das Bild der Optionskachel
--                     get = function() return value end, set = function(value) end }, ... },
--       bigColumns = 3, tileHeight = 312,       -- optional: große Kacheln je Zeile und ihre Höhe
--       choiceHeight = 200,                     -- optional: Höhe der Optionskacheln
--       smallColumns = 4, smallTitle = "Text",  -- optional: kleine Kacheln je Zeile; Überschrift über ihnen
--       autoOpen = function() return true end,  -- optional: false = nicht von selbst öffnen (z. B. wer das Addon schon eingestellt hat); /sem setup geht immer
--       onDone = function() end,                -- nach "Fertig"
--       version = 2,                            -- optional (Standard 1): Stand der Einrichtung. Wer sie mit einer kleineren Nummer beendet hat, bekommt das Fenster beim nächsten
--                                               -- Login noch einmal; Schalter mit since = 2 tragen dann das Etikett NEU (updateIntro = Text unter dem Titel statt intro)
--       toggles = { { ..., since = 2 } }        -- optional: seit welcher version es den Schalter gibt
--   })
--   lib:OpenSetup(id)      öffnet das Fenster (auch /sem setup [id]); lib:SetupDone(id) sagt, ob es schon einmal beendet wurde
--   lib:ResetSetup([id])   vergisst "fertig" (eines oder aller Addons; auch /sem setup reset [id]), damit sich das Fenster wieder von selbst öffnet
-- Beim ersten Einloggen öffnet sich das Fenster eines Addons einmal von selbst (außer im Kampf); "Fertig" und "Überspringen" merken es account-weit
-- in SexyEditModeDB.setupDone[id] und öffnen gleich das nächste Addon, dessen Einrichtung noch offen ist (nur in dieser Kette, nicht bei /sem setup).

local de = GetLocale() == "deDE"
local L = {
	eyebrow = de and "ERSTEINRICHTUNG" or "FIRST-TIME SETUP",
	done = de and "Fertig" or "Done",
	on = de and "An" or "On",
	off = de and "Aus" or "Off",
	skip = de and "Überspringen" or "Skip",
	later = de and "Alles weitere später unter /sem" or "More later under /sem",
	new = de and "NEU" or "NEW",
	eyebrowNew = de and "NEU IN DER EINRICHTUNG" or "NEW IN THE SETUP",
	introNew = de and "Neu seit deiner letzten Einrichtung: die mit NEU markierten Kacheln. Alles andere bleibt, wie du es eingestellt hast."
		or "New since your last setup: the tiles marked NEW. Everything else stays as you set it.",
}

lib.setups, lib.setupOrder = lib.setups or {}, lib.setupOrder or {}

function lib:RegisterSetup(id, spec)
	if not self.setups[id] then self.setupOrder[#self.setupOrder + 1] = id end
	self.setups[id] = spec
end

-- Bis zu welchem Stand wurde die Einrichtung beendet? 0 = noch nie; ältere Versionen speicherten nur "true" (= Stand 1)
local function DoneVersion(id)
	local d = SexyEditModeDB
	local v = d and d.setupDone and d.setupDone[id]
	if type(v) == "number" then return v end
	return v and 1 or 0
end

-- Beendet, wenn der gespeicherte Stand die version der Einrichtung erreicht: erhöht ein Addon sie, öffnet sich das Fenster noch einmal
function lib:SetupDone(id)
	local spec = self.setups[id]
	return DoneVersion(id) >= ((spec and spec.version) or 1)
end

local function MarkDone(id)
	SexyEditModeDB = SexyEditModeDB or {}
	SexyEditModeDB.setupDone = SexyEditModeDB.setupDone or {}
	local spec = lib.setups[id]
	SexyEditModeDB.setupDone[id] = (spec and spec.version) or true
end

local WHITE = "Interface/Buttons/WHITE8x8"
local frames = {}

local function Solid(parent, layer, c, sub)
	local t = parent:CreateTexture(nil, layer, nil, sub or 0)
	t:SetTexture(WHITE)
	t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
	return t
end

local function Text(parent, size, c, flags)
	local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	fs:SetFont(lib.ownFonts and lib.ownFonts.text or select(1, fs:GetFont()), size, flags or "")
	fs:SetTextColor(c[1], c[2], c[3])
	fs:SetJustifyH("LEFT")
	return fs
end

-- Überschrift: Titelschrift und Gold wie im Kopf der Fenster (Morpheus bzw. die Titelschrift des gemeinsamen Stils, schwarzer Rand)
local function Heading(parent, size)
	local C = lib.hubColors
	local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	fs:SetFont(lib.ownFonts and lib.ownFonts.title or "Fonts/MORPHEUS.TTF", size, "OUTLINE")
	fs:SetTextColor(C.head[1], C.head[2], C.head[3])
	fs:SetJustifyH("LEFT")
	return fs
end

local function Edge(btn, on)
	local C = lib.hubColors
	local c = on and C.gold or C.line
	for _, t in ipairs(btn.edges) do t:SetVertexColor(c[1], c[2], c[3], 1) end
	local bg = on and C.sel or C.side
	btn.bg:SetVertexColor(bg[1], bg[2], bg[3], 1)
end

local function Button(parent, w, h)
	local C = lib.hubColors
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h)
	b.bg = Solid(b, "BACKGROUND", C.side)
	b.bg:SetAllPoints()
	b.edges = {}
	for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true }, { "TOPLEFT", "BOTTOMLEFT", false }, { "TOPRIGHT", "BOTTOMRIGHT", false } }) do
		local t = Solid(b, "BORDER", C.line)
		t:SetPoint(p[1]); t:SetPoint(p[2])
		if p[3] then t:SetHeight(1) else t:SetWidth(1) end
		b.edges[i] = t
	end
	b.hl = Solid(b, "HIGHLIGHT", { 1, 1, 1, 0.06 })
	b.hl:SetAllPoints()
	return b
end

-- Kacheln: eine große Kachel je Fenster mit Beispielfenster (toggle.sample) darin und eine kleine je Schalter ohne
-- Beispiel. Ein Klick schaltet um; aus = abgedunkelte Vorschau mit "Aus".
local BIG_H, SMALL_H, GAP = 312, 60, 18

local function BuildTiles(f, spec, W, C)
	local bigH = spec.tileHeight or BIG_H
	local big, small = {}, {}
	for i, t in ipairs(spec.toggles or {}) do
		if t.sample then big[#big + 1] = i else small[#small + 1] = i end
	end
	local bigCols = spec.bigColumns or 3
	local bigW = math.floor((W - 48 - GAP * (bigCols - 1)) / bigCols)
	local smallCols = spec.smallColumns or 4
	local smallW = math.floor((W - 48 - 12 * (smallCols - 1)) / smallCols)
	local choiceH = spec.choiceHeight or 200
	local y = -108
	local function MakeTile(i, t, w, h, isBig)
		local b = Button(f, w, h)
		b.name = Text(b, 14, C.text)
		b.name:SetPoint("TOPLEFT", 16, -12)
		b.name:SetPoint("RIGHT", b, "RIGHT", -86, 0)
		b.name:SetText(t.name)
		b.hint = Text(b, 11, C.muted)
		b.hint:SetPoint("TOPLEFT", 16, -32)
		b.hint:SetPoint("RIGHT", b, "RIGHT", -86, 0)
		b.hint:SetWordWrap(false)
		b.hint:SetText(t.hint or "")
		if t.since then   -- Etikett NEU, solange es dem Spieler neu ist (f.ApplyNew)
			b.newTag = Text(b, 10, C.gold, "OUTLINE")
			b.newTag:SetPoint("LEFT", b.name, "LEFT", b.name:GetStringWidth() + 8, 0)
			b.newTag:SetText(L.new)
			b.newTag:Hide()
		end
		b.track = Solid(b, "ARTWORK", C.line)
		b.track:SetSize(40, 20)
		if isBig then b.track:SetPoint("TOPRIGHT", -14, -12) else b.track:SetPoint("RIGHT", -14, 0) end   -- kleine Kachel: Schalter vertikal mittig
		b.knob = Solid(b, "OVERLAY", { 0.97, 0.98, 0.99, 1 })
		b.knob:SetSize(16, 16)
		b.state = Text(b, 11, C.muted)
		b.state:SetPoint("RIGHT", b.track, "LEFT", -8, 0)
		if isBig then
			local pv = CreateFrame("Frame", nil, b)
			pv:SetPoint("TOPLEFT", 2, -62)
			pv:SetPoint("BOTTOMRIGHT", -2, 2)
			pv:SetClipsChildren(true)
			local g = pv:CreateTexture(nil, "BACKGROUND")
			g:SetAllPoints()
			g:SetTexture(WHITE)
			lib.SetVerticalGradient(g, { 0.08, 0.10, 0.17, 1 }, { 0.12, 0.17, 0.15, 1 })
			b.preview = pv
			b.pw, b.ph = w - 4, h - 64
			local dim = CreateFrame("Frame", nil, pv)
			dim:SetAllPoints()
			dim:SetFrameLevel(pv:GetFrameLevel() + 10)
			local dt = dim:CreateTexture(nil, "BACKGROUND")
			dt:SetAllPoints()
			dt:SetTexture(WHITE)
			dt:SetVertexColor(0.05, 0.06, 0.1, 0.72)
			b.offText = Text(dim, 14, C.text, "OUTLINE")
			b.offText:SetPoint("CENTER")
			b.offText:SetText(L.off)
			b.dim = dim
			-- Klickfläche über der Vorschau: mausaktive Teile der Beispielfenster (z. B. Schließen-Kreuze) sollen den Klick nicht schlucken
			local click = CreateFrame("Button", nil, pv)
			click:SetAllPoints()
			click:SetFrameLevel(pv:GetFrameLevel() + 20)
			click:SetScript("OnClick", function() b:Click() end)
		end
		b:SetScript("OnClick", function()
			t.set(not t.get())
			f:Refresh()
		end)
		return b
	end
	for k, i in ipairs(big) do
		local b = MakeTile(i, spec.toggles[i], bigW, bigH, true)
		b:SetPoint("TOPLEFT", 24 + ((k - 1) % bigCols) * (bigW + GAP), y - math.floor((k - 1) / bigCols) * (bigH + GAP))
		f.toggles[i] = b
	end
	y = y - math.ceil(#big / bigCols) * (bigH + GAP)
	-- Auswahlgruppen: je Option eine Kachel mit eigenem Bild (option.scene(frame, value)); die gewählte hat den goldenen Rahmen
	f.choiceTiles = {}
	for ci, ch in ipairs(spec.choices or {}) do
		local lab = Heading(f, 15)
		lab:SetPoint("TOPLEFT", 24, y)
		lab:SetText(string.upper(ch.name or ""))
		y = y - 28
		local n = #ch.options
		local w = math.floor((W - 48 - GAP * (n - 1)) / n)
		local group = {}
		for oi, opt in ipairs(ch.options) do
			local b = Button(f, w, choiceH)
			b:SetPoint("TOPLEFT", 24 + (oi - 1) * (w + GAP), y)
			b.name = Text(b, 14, C.text)
			b.name:SetPoint("TOPLEFT", 16, -12)
			b.name:SetText(opt.name)
			b.hint = Text(b, 11, C.muted)
			b.hint:SetPoint("TOPLEFT", 16, -32)
			b.hint:SetPoint("RIGHT", b, "RIGHT", -16, 0)
			b.hint:SetWordWrap(false)
			b.hint:SetText(opt.hint or "")
			local pv = CreateFrame("Frame", nil, b)
			pv:SetPoint("TOPLEFT", 2, -62)
			pv:SetSize(w - 4, choiceH - 64)
			pv:SetClipsChildren(true)
			local g = pv:CreateTexture(nil, "BACKGROUND")
			g:SetAllPoints()
			g:SetTexture(WHITE)
			lib.SetVerticalGradient(g, { 0.08, 0.10, 0.17, 1 }, { 0.12, 0.17, 0.15, 1 })
			b.sceneFrame = pv
			b:SetScript("OnClick", function()
				ch.set(opt.value)
				f:Refresh()
			end)
			group[oi] = { btn = b, opt = opt }
		end
		f.choiceTiles[ci] = { group = group, ch = ch }
		y = y - (choiceH + GAP)
	end
	if #small > 0 and spec.smallTitle then
		local lab = Heading(f, 15)
		lab:SetPoint("TOPLEFT", 24, y)
		lab:SetText(string.upper(spec.smallTitle))
		y = y - 28
	end
	for k, i in ipairs(small) do
		local b = MakeTile(i, spec.toggles[i], smallW, SMALL_H, false)
		b:SetPoint("TOPLEFT", 24 + ((k - 1) % smallCols) * (smallW + 12), y - math.floor((k - 1) / smallCols) * (SMALL_H + 12))
		f.toggles[i] = b
	end

	-- Zustand der Kacheln (Rahmen, Schalter, Abdunklung)
	function f:RefreshTiles()
		local C2 = lib.hubColors
		for i, t in ipairs(spec.toggles or {}) do
			local b = self.toggles[i]
			local on = t.get() and true or false
			Edge(b, on)
			local tc = on and C2.gold or C2.line
			b.track:SetVertexColor(tc[1], tc[2], tc[3], 1)
			b.knob:ClearAllPoints()
			b.knob:SetPoint(on and "RIGHT" or "LEFT", b.track, on and "RIGHT" or "LEFT", on and -2 or 2, 0)
			b.state:SetText(on and L.on or L.off)
			local sc = on and C2.gold or C2.muted
			b.state:SetTextColor(sc[1], sc[2], sc[3])
			if b.dim then b.dim:SetShown(not on) end
		end
		for _, c in ipairs(self.choiceTiles or {}) do
			local cur = c.ch.get()
			for _, o in ipairs(c.group) do
				local sel = o.opt.value == cur
				Edge(o.btn, sel)
				local nc = sel and C2.gold or C2.text
				o.btn.name:SetTextColor(nc[1], nc[2], nc[3])
			end
		end
	end
	-- Beispielfenster in die Vorschau der Kacheln setzen, so verkleinert, dass sie hineinpassen
	local reported = {}
	local function Call(key, fn, ...)
		local ok, res = pcall(fn, ...)
		if not ok and not reported[key] then   -- ein Fehler im Beispiel soll nicht still bleiben: einmal melden
			reported[key] = true
			if geterrorhandler then geterrorhandler()("SexyEditMode Einrichtung (" .. tostring(spec.title or "?") .. ", " .. tostring(key) .. "): " .. tostring(res)) end
		end
		return ok, res
	end
	function f:TileSamples()
		for ci, c in ipairs(self.choiceTiles or {}) do
			for oi, o in ipairs(c.group) do
				if o.opt.scene then Call("choice" .. ci .. "." .. oi, o.opt.scene, o.btn.sceneFrame, o.opt.value) end
			end
		end
		for i, t in ipairs(spec.toggles or {}) do
			local b = self.toggles[i]
			if t.sample and b and b.preview then
				local host = self.hosts[i]
				if not host then
					host = CreateFrame("Frame", nil, b.preview)
					host:SetSize(1, 1)
					host.cache = {}
					self.hosts[i] = host
				end
				local ok, res = Call("sample" .. i, t.sample, host, host.cache)
				if ok and type(res) == "table" and res.w and res.h and res.w > 0 and res.h > 0 then
					host:SetSize(res.w, res.h)
					-- passt es hinein, ganz sichtbar; ein hohes Fenster (z. B. das Würfelfenster) wird nicht winzig, sondern mindestens halb groß
					-- gezeigt und unten abgeschnitten (die Vorschau schneidet ab)
					local fit = math.min(1, (b.pw - 24) / res.w, (b.ph - 24) / res.h)
					local s = math.min(1, (b.pw - 24) / res.w, math.max(fit, 0.5))
					host:SetScale(math.max(0.2, s))
					host:ClearAllPoints()
					if res.h * s > b.ph - 8 then host:SetPoint("TOP", b.preview, "TOP", 0, -10) else host:SetPoint("CENTER", b.preview, "CENTER", 0, 0) end
				end
			end
		end
	end
end

local function Build(id, spec)
	local C = lib.hubColors
	local nb, ns = 0, 0
	for _, t in ipairs(spec.toggles or {}) do
		if t.sample then nb = nb + 1 else ns = ns + 1 end
	end
	local W = 1180
	local H = 108 + math.ceil(nb / (spec.bigColumns or 3)) * ((spec.tileHeight or BIG_H) + GAP) + #(spec.choices or {}) * (28 + (spec.choiceHeight or 200) + GAP)
		+ (ns > 0 and spec.smallTitle and 28 or 0) + math.ceil(ns / (spec.smallColumns or 4)) * (SMALL_H + 12) + 12 + 66
	local f = CreateFrame("Frame", "SexyEditModeSetup_" .. id, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	f:SetSize(W, H)
	-- Maßstab an den Bildschirm: 70 % von dem, was höchstens 80 % der Höhe und 90 % der Breite füllt; nie unter 0,5 und nie über 1
	local function Fit()
		local uw, uh = UIParent:GetWidth(), UIParent:GetHeight()
		if not (uw and uh and uw > 0 and uh > 0) then return end
		-- alle Setups gleich groß auf dem Bildschirm (Maßstab wie bei einem Fenster von 1180 x 640), solange das Fenster ganz hineinpasst
		local scale = 0.7 * math.min(uw * 0.9 / 1180, uh * 0.8 / 640)
		scale = math.min(scale, uw * 0.95 / W, uh * 0.95 / H)
		f:SetScale(math.max(0.5, math.min(1, scale)))
	end
	Fit()
	f:HookScript("OnShow", Fit)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	if f.SetBackdrop then
		f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
		f:SetBackdropColor(C.bg[1], C.bg[2], C.bg[3], 1)
		f:SetBackdropBorderColor(C.edge[1], C.edge[2], C.edge[3], 1)
	end
	tinsert(UISpecialFrames, f:GetName())

	-- Kopf
	local head = Solid(f, "BACKGROUND", C.band, 1)
	head:SetPoint("TOPLEFT", 1, -1)
	head:SetPoint("TOPRIGHT", -1, -1)
	head:SetHeight(86)
	local eyebrow = Text(f, 11, C.muted)
	eyebrow:SetPoint("TOPLEFT", 24, -14)
	eyebrow:SetText(L.eyebrow)
	local title = Heading(f, 24)
	title:SetPoint("TOPLEFT", 24, -30)
	title:SetText(spec.title or id)
	local intro = Text(f, 12, C.muted)
	intro:SetPoint("TOPLEFT", 24, -58)
	intro:SetPoint("RIGHT", f, "RIGHT", -24, 0)
	intro:SetText(spec.intro or "")

	f.toggles, f.choices, f.hosts = {}, {}, {}
	BuildTiles(f, spec, W, C)

	-- Wer die Einrichtung schon mit einem älteren Stand beendet hat, sieht, was neu ist: Etikett NEU an den neuen Kacheln und ein anderer Text
	function f:ApplyNew()
		local seen = self.seen or 0
		local returning = seen > 0 and ((spec.version or 1) > seen)
		eyebrow:SetText(returning and L.eyebrowNew or L.eyebrow)
		intro:SetText(returning and (spec.updateIntro or L.introNew) or (spec.intro or ""))
		for i, t in ipairs(spec.toggles or {}) do
			local b = self.toggles[i]
			if b and b.newTag then b.newTag:SetShown(returning and t.since > seen) end
		end
	end

	-- Fußleiste
	local foot = Solid(f, "BACKGROUND", C.band, 1)
	foot:SetPoint("BOTTOMLEFT", 1, 1)
	foot:SetPoint("BOTTOMRIGHT", -1, 1)
	foot:SetHeight(56)
	local note = Text(f, 11, C.muted)
	note:SetPoint("BOTTOMLEFT", 24, 22)
	note:SetText(L.later)
	local skip = Button(f, 120, 30)
	skip:SetPoint("BOTTOMRIGHT", -160, 13)
	skip.label = Text(skip, 12, C.text)
	skip.label:SetJustifyH("CENTER")
	skip.label:SetPoint("CENTER")
	skip.label:SetText(L.skip)
	-- Schließen ohne Knopf (Escape) zählt wie "Überspringen": sonst käme das Fenster bei jedem Login wieder und die Kette bliebe stehen
	local finished = false
	local function Finish(runDone)
		if finished then return end
		finished = true
		MarkDone(id)
		f:Hide()
		if runDone and spec.onDone then pcall(spec.onDone) end
		lib:OpenNextSetup(id, f.chain)
	end
	f:HookScript("OnHide", function() if not finished then Finish(false) end end)
	f:HookScript("OnShow", function() finished = false end)
	skip:SetScript("OnClick", function() Finish(false) end)
	local done = Button(f, 120, 30)
	done:SetPoint("BOTTOMRIGHT", -24, 13)
	done.label = Text(done, 12, C.text, "OUTLINE")
	done.label:SetJustifyH("CENTER")
	done.label:SetPoint("CENTER")
	done.label:SetText(L.done)
	Edge(done, true)
	done:SetScript("OnClick", function() Finish(true) end)
	lib.Style:Button(skip)
	lib.Style:Button(done)

	-- Zeitgeber: die Beispielfenster und Bilder zeichnen sich neu (Animationen)
	local acc = 0
	f:SetScript("OnUpdate", function(self, dt)
		acc = acc + dt
		if acc >= 0.5 then acc = 0; self:TileSamples() end
	end)

	function f:Refresh()
		self:RefreshTiles()
		self:TileSamples()
	end
	return f
end

function lib:OpenSetup(id, chain)
	id = id or self.setupOrder[1]
	if id and not self.setups[id] then   -- Schreibweise egal ("/sem setup sexyquesthelper")
		local low = string.lower(id)
		for _, known in ipairs(self.setupOrder) do
			if string.lower(known) == low then id = known break end
		end
	end
	local spec = id and self.setups[id]
	if not spec then return false end
	local f = frames[id]
	if not f then
		f = Build(id, spec)
		frames[id] = f
	end
	f.chain = chain and true or false
	f.seen = DoneVersion(id)
	f:ApplyNew()
	f:Show()
	f:Raise()
	f:Refresh()
	return true
end

-- Das erste Addon, dessen Einrichtung noch offen ist (und von selbst öffnen darf), außer `skipId`
local function NextOpen(skipId)
	for _, id in ipairs(lib.setupOrder) do
		local spec = lib.setups[id]
		if id ~= skipId and not lib:SetupDone(id) and not (spec and spec.autoOpen and not spec.autoOpen()) then return id end
	end
end

-- Nach "Fertig" oder "Überspringen" in der Kette der automatisch geöffneten Fenster: das nächste öffnen (nicht im Kampf)
function lib:OpenNextSetup(afterId, chain)
	if not chain or InCombatLockdown() then return end
	local nextId = NextOpen(afterId)
	if nextId then C_Timer.After(0.3, function() if not InCombatLockdown() then lib:OpenSetup(nextId, true) end end) end
end

-- "fertig" vergessen (eines Addons oder aller): die Fenster öffnen sich beim nächsten Einloggen wieder von selbst
function lib:ResetSetup(id)
	local d = SexyEditModeDB
	if not (d and d.setupDone) then return 0 end
	local n = 0
	for known in pairs(d.setupDone) do
		if not id or string.lower(known) == string.lower(id) then d.setupDone[known] = nil; n = n + 1 end
	end
	return n
end

-- Beim ersten Einloggen: das erste Addon, dessen Einrichtung noch nicht beendet wurde (nicht im Kampf; später versuchen)
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	C_Timer.After(6, function()
		local function Try()
			if InCombatLockdown() then C_Timer.After(10, Try) return end
			local id = NextOpen()
			if id then lib:OpenSetup(id, true) end
		end
		Try()
	end)
end)
