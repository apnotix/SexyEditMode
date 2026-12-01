local lib = LibStub("SexyEditMode-1.0", true)
if not (lib and lib.ui) then return end

-- Gemeinsame Ton-Auswahl für alle Sexy-Addons: Spielsounds (SOUNDKIT) und alle Töne aus LibSharedMedia-3.0 (liegt in Libs/,
-- dazu kommen Töne anderer Addons und Pakete wie SharedMedia).
--
-- Für Addons:
--   lib:SoundOptions()                  -> Auswahl für eine select-Zeile: "kit:NAME" (Spielsound), "file:PFAD" (Spieldatei ohne
--                                          SOUNDKIT-Eintrag, siehe FILES) und "lsm:NAME" (LibSharedMedia)
--   lib:SoundChannelOptions()           -> Tonkanäle (Master, SFX, Dialog, Ambience); die Lautstärke folgt dem Kanal
--   lib:SoundKey(value)                 -> gespeicherten Wert in die Form der Auswahl bringen (für get der select-Zeile)
--   lib:PlaySound(value, channel, fallback) -> spielt den Ton; ist er nicht vorhanden, den Ersatz (Standard: Questliste öffnen)
--
-- Verstanden werden auch die älteren Formen der Addons: "NAME" eines Spielsounds (SexyLoot, SexyQuestHelper), ein
-- LibSharedMedia-Name ohne "lsm:" und ein Dateipfad (SexyInterrupter) oder eine Sound-ID als Zahl.

local de = GetLocale() == "deDE"
local function T(d, e) return de and d or e end

local KITS = {
	{ "IG_QUEST_LIST_OPEN", T("Questliste öffnen", "Quest list open") },
	{ "READY_CHECK", T("Bereitschaftscheck", "Ready check") },
	{ "RAID_WARNING", T("Schlachtzugswarnung", "Raid warning") },
	{ "ALARM_CLOCK_WARNING_3", T("Wecker", "Alarm clock") },
	{ "MAP_PING", T("Kartenping", "Map ping") },
	{ "UI_QUEST_ROLLING_FORWARD_01", T("Quest abgegeben", "Quest turned in") },
	{ "TELL_MESSAGE", T("Flüstern", "Whisper") },
	{ "AUCTION_WINDOW_OPEN", T("Auktionshaus", "Auction house") },
	{ "UI_EPICLOOT_TOAST", T("Epische Beute", "Epic loot") },
	{ "IG_PLAYER_INVITE", T("Einladung", "Invitation") },
}

-- Spieldateien ohne SOUNDKIT-Eintrag, gespeichert als "file:PFAD". LibSharedMedia nimmt nur Dateien unter Interface\ an
-- (neuere Versionen melden sonst einen Fehler), darum stehen sie hier.
local FILES = {
	{ "Sound\\Spells\\PVPFlagTaken.ogg", T("Flagge genommen (PvP)", "Flag taken (PvP)") },   -- Standardton von SexyInterrupter
}

local DEFAULT = "kit:IG_QUEST_LIST_OPEN"

local function LSM() return LibStub("LibSharedMedia-3.0", true) end

function lib:SoundOptions()
	local list = {}
	for _, k in ipairs(KITS) do
		if SOUNDKIT and SOUNDKIT[k[1]] then list[#list + 1] = { value = "kit:" .. k[1], label = k[2] } end
	end
	for _, f in ipairs(FILES) do list[#list + 1] = { value = "file:" .. f[1], label = f[2] } end
	local media = LSM()
	if media then
		local names = {}
		for name in pairs(media:HashTable("sound")) do
			if name ~= "None" then names[#names + 1] = name end   -- "None" braucht es nicht: jedes Addon hat einen Haken für den Ton
		end
		table.sort(names)
		for _, name in ipairs(names) do list[#list + 1] = { value = "lsm:" .. name, label = name } end
	end
	return list
end

function lib:SoundChannelOptions()
	return {
		{ value = "Master", label = T("Gesamt", "Master") },
		{ value = "SFX", label = T("Effekte", "Effects") },
		{ value = "Dialog", label = T("Dialog", "Dialog") },
		{ value = "Ambience", label = T("Umgebung", "Ambience") },
	}
end

function lib:SoundKey(value)
	if type(value) ~= "string" or value == "" then return value end
	local head = value:sub(1, 4)
	if head == "kit:" or head == "lsm:" or value:sub(1, 5) == "file:" then return value end
	if SOUNDKIT and SOUNDKIT[value] then return "kit:" .. value end
	-- Dateipfad: eine der Spieldateien oben oder ein LibSharedMedia-Ton (dann gilt dessen Name)
	local function Same(path) return (path:lower():gsub("/", "\\")) end
	local wanted = Same(value)
	for _, f in ipairs(FILES) do
		if Same(f[1]) == wanted then return "file:" .. f[1] end
	end
	local media = LSM()
	if media then
		local sounds = media:HashTable("sound")
		if sounds[value] then return "lsm:" .. value end
		for name, path in pairs(sounds) do
			if type(path) == "string" and Same(path) == wanted then return "lsm:" .. name end
		end
	end
	return value
end

-- Spielt einen Wert ab; liefert true, wenn das Spiel ihn angenommen hat
local function Play(value, channel)
	if value == nil then return false end
	if type(value) == "number" then return PlaySound(value, channel) and true or false end
	if type(value) ~= "string" or value == "" then return false end
	local key = lib:SoundKey(value)
	local head, rest = key:sub(1, 4), key:sub(5)
	if key:sub(1, 5) == "file:" then
		return PlaySoundFile(key:sub(6), channel) and true or false
	elseif head == "kit:" then
		local id = SOUNDKIT and SOUNDKIT[rest]
		return id and PlaySound(id, channel) and true or false
	elseif head == "lsm:" then
		local media = LSM()
		local path = media and media:Fetch("sound", rest, true)
		return path and PlaySoundFile(path, channel) and true or false
	end
	-- Dateipfad
	return PlaySoundFile(key, channel) and true or false
end

function lib:PlaySound(value, channel, fallback)
	channel = channel or "Master"
	local ok, played = pcall(Play, value, channel)
	if ok and played then return true end
	ok, played = pcall(Play, fallback or DEFAULT, channel)
	if ok and played then return true end
	if fallback and fallback ~= DEFAULT then
		ok, played = pcall(Play, DEFAULT, channel)
		return ok and played or false
	end
	return false
end
