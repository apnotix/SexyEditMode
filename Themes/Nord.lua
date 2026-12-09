local lib = LibStub("SexyEditMode-1.0", true)
if not (lib and lib.RegisterColorTheme) then return end

-- Theme "Nord": kühles Blaugrau, Eisblau als Akzent (Farben der Nord-Palette). Ruhig und kontrastarm, gut für lange Sitzungen.
lib:RegisterColorTheme("nord", {
	name = "Nord",
	BG = { 0.180, 0.204, 0.251 }, EDGE = { 0.298, 0.337, 0.416 }, BAND = { 0.231, 0.259, 0.322 }, ROWBG = { 0.208, 0.235, 0.290 },
	TITLE = { 0.925, 0.937, 0.957 }, ACCENT = { 0.533, 0.753, 0.816 },
	ok = { 0.639, 0.745, 0.549 }, warn = { 0.922, 0.796, 0.545 }, lack = { 0.882, 0.510, 0.529 }, grey = { 0.600, 0.647, 0.729 },
	they = { 0.533, 0.753, 0.816 }, pillBase = { 0.20, 0.23, 0.28 },
	side = { 0.160, 0.180, 0.225 }, line = { 0.26, 0.30, 0.37 }, sel = { 0.26, 0.30, 0.37 }, text = { 0.898, 0.914, 0.941 }, muted = { 0.604, 0.647, 0.729 },
})
