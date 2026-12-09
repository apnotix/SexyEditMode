local lib = LibStub("SexyEditMode-1.0", true)
if not (lib and lib.RegisterColorTheme) then return end

-- Theme "Ember": fast schwarz mit glühendem Orange. Wärmer als der Standard, aber mit mehr Kontrast.
lib:RegisterColorTheme("ember", {
	name = "Ember",
	BG = { 0.071, 0.051, 0.043 }, EDGE = { 0.290, 0.165, 0.110 }, BAND = { 0.114, 0.071, 0.051 }, ROWBG = { 0.102, 0.071, 0.055 },
	TITLE = { 1.0, 0.62, 0.37 }, ACCENT = { 1.0, 0.48, 0.18 },
	ok = { 0.61, 0.84, 0.48 }, warn = { 1.0, 0.70, 0.28 }, lack = { 1.0, 0.42, 0.37 }, grey = { 0.66, 0.56, 0.50 },
	they = { 1.0, 0.62, 0.37 }, pillBase = { 0.13, 0.095, 0.075 },
	side = { 0.090, 0.060, 0.045 }, line = { 0.20, 0.12, 0.085 }, sel = { 0.17, 0.10, 0.07 }, text = { 0.94, 0.89, 0.85 }, muted = { 0.66, 0.56, 0.50 },
})
