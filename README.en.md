# SexyEditMode

Shared settings window and Edit Mode library for the Sexy addons: **SexyLoot**, **SexyQuestHelper**, **SexyInterrupter**, **SexyHarvester**. Runs on **WoW: Forever** and **Retail**.

([Deutsche Version](README.md))

## What it does

- **One window for all Sexy addons:** the windows of every loaded addon are listed on the left (grouped by addon), their settings on the right. Open with `/sem` or the minimap button (right click opens Edit Mode).
- **Edit Mode library:** makes addon frames movable in Blizzard's Edit Mode, with a dialog for position, size, visibility and the addon's own settings.
- Own widgets (checkbox, slider, select, colour, button, text field) that avoid Blizzard's drop-down templates, which addons may not use.
- **Shared sounds:** one sound choice for all Sexy addons (game sounds and every sound from LibSharedMedia) with sound channel.
- **Shared style:** set fonts (separately for headers and content) and header size, bar texture, window border, icon border and background once for all Sexy addons (/sem › SexyEditMode › Shared style). Fonts, borders and backgrounds come from LibSharedMedia. An addon only uses the style with the tick "Use the shared style"; its own options for these are hidden then. With the tick "Settings window" it also applies to the settings window itself. In the field "Theme" you pick the look for all Sexy addons: "Sexy (default)" or, when Daylight UI is loaded, "Daylight UI". Own themes register with `SexyEditMode:RegisterTheme` (see the header comment of [Theme.lua](Theme.lua)).

## For addon authors

```lua
local SEM = LibStub("SexyEditMode-1.0")
SEM:RegisterAddon("MyAddon", { title = "MyAddon", version = "1.0" })
SEM:Register(frame, {
    name = "MyAddon: Window",
    addon = "MyAddon",
    db = MyAddonDB.frames.window,
    settings = {
        { type = "header", name = "Display", id = "view" },
        { type = "check", name = "Hide title", get = function() return x end, set = function(v) x = v end },
    },
})
```

All row types and options are documented in the header comment of [SexyEditMode.lua](SexyEditMode.lua).

Shared style (see the header comment of [Style.lua](Style.lua)):

```lua
SEM:RegisterStyleUser("MyAddon", { title = "MyAddon", apply = function() MyAddon:Redraw() end })
-- in the settings: SEM:StyleSpecs("MyAddon") (tick and button), own options with hidden = SEM:StyleHidden("MyAddon")
local s = SEM:StyleOn("MyAddon") and SEM:GetStyle()   -- s.titleFont, s.titleDelta, s.textFont, s.backdrop, s.borderColor, s.bg, s.opacity, s.icon
```

Sounds (see [Sounds.lua](Sounds.lua)):

```lua
{ type = "select", name = "Sound", options = function() return SEM:SoundOptions() end,
  get = function() return SEM:SoundKey(db.sound) end, set = function(v) db.sound = v; SEM:PlaySound(v, db.channel) end }
SEM:PlaySound(db.sound, db.channel)   -- "kit:NAME" or "lsm:NAME"; if the sound is missing, the default sound plays
```

First-time setup (see the header comment of [Setup.lua](Setup.lua)): a window with one tile per window including its sample window, small tiles for switches and choice groups with a picture of their own:

```lua
SEM:RegisterSetup("MyAddon", { title = "Welcome", intro = "...",
  toggles = { { name = "Window", hint = "...", get = function() return x end, set = function(v) x = v end, sample = MySamples.window } },
  choices = { { name = "View", options = { { name = "A", hint = "...", value = 1, scene = function(frame, value) end } }, get = ..., set = ... } } })
```

## Commands

| Command | Description |
|---|---|
| `/sem` | Show or hide the settings window |
| `/sem minimap` | Show or hide the minimap button |
| `/sem errors` | Show the errors of the Sexy addons in a window you can copy from (`/sem errors chat` in the chat, `/sem errors clear` empties the list) |
| `/sem cpu` / `/sem mem` | CPU time (first `/sem cpu on` and `/reload`) and memory of the Sexy addons |
| `/sem check` | Checks whether preview and settings of every window match (parts without a setting, settings without a part) |
| `/sem setup [addon]` | Open the first-time setup of an addon (`/sem setup reset [addon]` makes it appear by itself again at the next login) |
| `/sem style` | State of the shared style: which addons use it, how often it was applied, errors and saved values |

## Note

The Sexy addons need this addon. CurseForge and the common addon managers install it automatically.
