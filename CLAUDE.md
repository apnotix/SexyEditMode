# CLAUDE.md

Guidance for Claude Code when working in this repository.

## Project overview

SexyEditMode is a World of Warcraft addon (pure Lua, no build step) for **Forever** (Interface `16001`) and **Retail** (`120100`). It contains the library `SexyEditMode-1.0` (Edit Mode integration + settings rows) and the shared settings window ("Hub", [Hub.lua](Hub.lua)) that all Sexy addons (SexyLoot, SexyQuestHelper, SexyInterrupter, SexyHarvester) plug into.

There is no compiler, linter or test suite. Deploy by copying/linking the folder as `SexyEditMode` into `Interface/AddOns/`, then restart the client (new `.toc` entries are only read on a full restart, `/reload` is not enough).

## Layout

- [SexyEditMode.lua](SexyEditMode.lua): the library (`LibStub("SexyEditMode-1.0")`, MINOR in the first lines; bump it on every change). `lib:Register(frame, opts)`, row builders (`ROWS`), `lib:BuildRows` (shared by the small Edit Mode dialog and the Hub), `lib:EntrySpecs`, `lib:Navigate`. The public header comment documents all spec types. Internals needed by Hub.lua are exported as `lib.ui`.
- [Hub.lua](Hub.lua): `lib:RegisterAddon(id, { title, version })`, the Hub window (sidebar grouped by `entry.addon`, content = the entry's settings rows), `/sem`, minimap button (LibDBIcon). The Hub keeps its own row cache (`lib.hubRowCache`); `lib:RebuildDialog`/`lib:RefreshDialog` also rebuild/refresh the Hub.
- [Theme.lua](Theme.lua): theme register and the interface `lib.Style` for all Sexy addons (see its header comment for the theme format): `lib:RegisterTheme`, `lib:GetThemeId`, `lib:SetTheme`, `lib:ThemeOptions`. The active theme's `palette()` overwrites the shared color tables (`SexyEditModeUI`: BG, EDGE, BAND, ROWBG, GOLD, ACCENT, TONES, hub colors) in place; its `painters` draw windows, buttons, tabs, selects, switches, sliders, inputs and the close cross. Built-in themes: `sexy` (no palette, no painters: the addons' own look) and `daylight` (in Style.lua, adapter on DaylightUI.API).
- [Style.lua](Style.lua): shared style for all Sexy addons (font, font size, window border, icon border, background; page "Shared style" in the Hub, stored in `SexyEditModeDB.style`). Addons opt in per tick: `lib:RegisterStyleUser`, `lib:StyleOn`, `lib:GetStyle`, `lib:StyleSpecs`, `lib:StyleHidden`; their own options for these get `hidden` while it is on.
- [Sounds.lua](Sounds.lua): shared sound choice (`lib:SoundOptions`, `lib:SoundChannelOptions`, `lib:SoundKey`, `lib:PlaySound`): game sounds as `"kit:NAME"`, game files without a SOUNDKIT entry as `"file:PATH"` (LibSharedMedia only accepts files under `Interface\`; newer versions raise an error otherwise), LibSharedMedia sounds as `"lsm:NAME"`; older forms (plain SOUNDKIT name, LSM name, file path, sound ID) are understood too.
- `Libs/`: LibStub, CallbackHandler-1.0, LibDataBroker-1.1, LibDBIcon-1.0, LibSharedMedia-3.0 (vendored from SexyInterrupter's / SexyLoot's `lib/`). Fonts, borders and backgrounds of the shared style come from LibSharedMedia.
- [tools/make_icon.py](tools/make_icon.py): generates `icon.png` (CurseForge) and `icon.tga` (game).

## Rules

- Positions and settings stay in each addon's own SavedVariables (`opts.db`); this addon only stores its own data in `SexyEditModeDB` (minimap button, move mode, profiles, errors, news, shared style).
- No `UIDropDownMenuTemplate` (blocked for addons), no XML `<Binding>`, no `COMBAT_LOG_EVENT_UNFILTERED` (see the other Sexy repos' CLAUDE.md).
- Keep the lib API backwards compatible: addons may still embed an older copy; `LibStub` picks the highest MINOR.

## Packaging / CI

[.github/workflows/release.yml](.github/workflows/release.yml) runs on every push to `master`: bumps the patch number in [SexyEditMode.toc](SexyEditMode.toc), tags it and runs `BigWigsMods/packager` (same mechanism as the other Sexy repos). `[skip ci]` in the commit message suppresses a release. CurseForge needs `## X-Curse-Project-ID:` in the TOC and the `CF_API_KEY` secret. Texts for the CurseForge page live in [curseforge/](curseforge/).
