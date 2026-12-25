# ElvUI RXP Skin

An ElvUI plugin that gives **RestedXP Guides**, **Loreward**, **RestedXP Navigator** and Waymark's
As Told panel ElvUI's look, for WoW: Forever.

> [!NOTE]
> **Inspiration:** I level with RestedXP and Loreward in an ElvUI interface, and wanted them to
> look like the rest of it, shadows from Eltruism and WindTools included.

- **RestedXP Guides**: the guide window, its steps, step list, scroll bar and the Active Targets
  frame in ElvUI's style, and an "ElvUI" theme in RestedXP's own theme list, in ElvUI's colours and
  font. RestedXP's art in ElvUI's look: no banners, your class icon in an ElvUI frame in place of
  its logo, the settings cog in ElvUI's value colour. The scroll bar shows only while the pointer is
  over the guide window, as the Carrot tracker does it. In the step list the current step gets an
  accent bar and its number in ElvUI's value colour, finished steps are dimmed. Mobs, NPCs and
  items a step names in its `.mob`, `.target` and `.collect` lines are coloured in its text in
  RestedXP's own text colours, also in guides that don't tag them (Loreward's).
- **Loreward**: its windows and cards in ElvUI's colours and borders instead of parchment, its
  buttons, check boxes, edit boxes and scroll bars in ElvUI's style; the progress strip's bar like
  ElvUI's data bars.
- **RestedXP Navigator**: its panels in ElvUI's colours, its close buttons and drop-downs in
  ElvUI's style.
- **Waymark**: its As Told panel on ElvUI's backdrop instead of its own dark glass.
- **Shadows**: with Eltruism or WindTools loaded and that addon's own shadow option on, the skinned
  windows get its shadow.
- **Fonts**: on the text in the skinned windows, at the sizes the addons give it, ElvUI's general
  font and style, followed when you change them in ElvUI; or a SharedMedia font, outline and
  shadow of your own. RestedXP's ElvUI theme takes it too. ElvUI's Font Slug switch (sharper text)
  applies, as the font goes through ElvUI's `FontTemplate`.
- **Three styles** for what stays on screen while playing (the guide window, Loreward's strip and
  cards, Waymark's panel): ElvUI's own; translucent: see-through at an alpha of your choice, and
  no backdrop or border on the parts inside (step numbers, list rows, title tabs, edit boxes);
  transparent: no backdrop, border or shadow, only the text, like Eltruism's transparent chat.
  Windows you open (Loreward's Find, Plan and the like, Navigator's) keep ElvUI's own skin.

Every addon except ElvUI is optional; a skin only runs for an addon that is loaded.

## Use

The first time, ElvUI's plugin installer asks per loaded addon whether to skin it, and whether
RestedXP should use the ElvUI theme. Everything can be changed later under `/ec` > **RXP Skin**,
where the installer can also be run again. Switching a skin off takes effect after a reload.

## Options

![The options of RXP Skin: Run the installer; RestedXP Guides; Loreward; RestedXP Navigator; Waymark; RestedXP Professions; Style; Translucent backdrop; Shadows; Fonts; Use ElvUI's font; Font; and more](docs/options.svg)

## For other plugins

An ElvUI edit's own installer can set this plugin up and skip its installer, through the global
named after the folder (`ElvUI_RXPSkin`):

```lua
local skin = _G.ElvUI_RXPSkin
if skin and not skin:IsInstalled() then
    skin:Configure({
        restedxp = true, loreward = true, navigator = true, waymark = true,
        hideArt = true, shadow = true,
        style = "translucent", alpha = 0.5, -- or style = "elvui" / "transparent"
        scrollHover = true, markSteps = true, nameColors = true,
        fonts = true, fontFromElvUI = false, font = "Expressway", fontStyle = "OUTLINE", fontShadow = false,
        rxpTheme = true, -- put RestedXP Guides on the ElvUI theme
    })
end
```

`Configure` takes booleans by the option keys, `style`, `alpha` (0 to 1), `font` (a SharedMedia
name) and `fontStyle` (one of ElvUI's outlines, not a "SHADOW..." style), and ignores the rest or a
value out of range; calling it counts as the installer having run. `ShowInstaller()` queues the installer again.

## How it works

- **RestedXP** (`RestedXP.lua`): RestedXP draws from a theme table picked by name in its profile.
  The plugin registers a theme named "ElvUI" with `RegisterTheme`, its colour tables filled from
  `E.media` and refilled in place when ElvUI's media change; RestedXP's v2 copy gets ElvUI's border
  colour and a one-pixel edge. RestedXP falls back to its default for a theme it does not know, so
  the saved name is harmless with the plugin off.
- **RestedXP Professions** (`Professions.lua`): its window (`RXPProfessionsFrame`) sets its
  backdrop and its title bar's in RestedXP's theme on every theme change; both get ElvUI's template
  in force mode as HUD frames, the title bar's banner is hidden (a new texture leaves it hidden).
  Its setup dialog (`RXPProfessionsSetup`) is a window with ElvUI's skin. Its own EllesmereUI look
  is left alone.
- **RestedXP's v2 interface**: its guide window is an AceGUI widget (`addon.v2:GetGuideWindow()`,
  made on first call, hooked) that draws its own backdrops of textures. Those are hidden after each
  `UpdateSubTheme`; the header and the step list frame get ElvUI's template, the window a shadow,
  and the art the same treatment as the v1 window. Its step list (`RXPV2GuideSteps`, hooked
  `SetRows`) has its rows skinned and marked and ElvUI's scroll bar; its active steps
  (`GetActiveStepsFrame`, hooked `LayoutFinished`) each have their card and title tab skinned.
- **Part styles**: the active steps (v1 and v2) are skinned with `hud = Skin.STEPS`, the step
  list's rows with one of `Skin.parts` (past, current, future), moved by `Skin.SetPart` each time
  the marks are drawn. `Skin.StyleOf` gives each its setting (`stepStyle`, `pastStyle`,
  `currentStyle`, `futureStyle`), or the plugin's style while that is "same". A row with a style
  of its own is not a part inside the window: translucent gives it a see-through backdrop. Each
  part's alpha (`stepAlpha` and the like) is its backdrop's in its own translucent style
  (`Skin.Alpha`) and its text's in its own transparent style (`Skin.TextAlpha`, set as the row's
  alpha); otherwise rows keep RestedXP's own alpha (a finished step at half).
- **Backdrops** (`Skin.lua`): the addons set their own backdrops again on every redraw. A skinned
  frame keeps a hook on `SetBackdrop` that puts ElvUI's template back. RestedXP's frames keep their
  own background colour, which marks step states; Loreward's get ElvUI's colours forced.
- **Translucent**: a skinned frame is a window or "inner" (nested in one). In the translucent
  style windows get the plugin's alpha through ElvUI's `customBackdropAlpha`, inner parts the
  `NoBackdrop` template; in the transparent style every skinned frame gets `NoBackdrop` and the
  shadows are hidden. Switching style re-applies every skinned frame without a reload.
- **HUD and windows**: `Skin.Backdrop`, `Skin.Shadow` and `Skin.Window` take a `hud` flag; only
  HUD frames follow the see-through styles. All of RestedXP's frames and Waymark's panel are HUD,
  of Loreward's the ones in `Loreward.HUD`.
- **Step list marks**: RestedXP sets the rows' alpha again in `SetStep` and `BottomFrame.UpdateFrame`
  (1 for shown rows, 0 for steps above your level); after both, current rows (`step.active`) get
  100% and an accent texture, finished ones (`completed` or before `GetGuideProgress()`) 35%, the
  rest 80%. Rows at 0 are left alone.
- **Names** (`Names.lua`): per step, the names from its elements' `mobs`/`unitscan` (enemy),
  `targets` (friendly) and `itemName` (loot), longest first, worked out once. After RestedXP's
  `settings.ReplaceColors` (static text, rebuilt from its original each time) and `Call` (element
  updates, the objective lines) each occurrence not already inside a `|c…|r` span is wrapped in
  RestedXP's `guideTextColors` for its tag, a plural or possessive along.
- **Fonts** (`Fonts.lua`): Loreward, Navigator and Waymark use the game's font objects, which the
  whole UI shares, so the font strings inside the skinned windows are taken one by one instead:
  swept when a window is skinned, shown again or resized, and after RestedXP's renders. A hook on
  the shared font string methods `SetFont` and `SetFontObject` puts the chosen font back, through
  ElvUI's `FontTemplate`, on a taken font string whenever its addon sets a font again; the size
  stays the addon's. Text anywhere else is left alone. Switching the fonts off takes a reload.
- **Scroll bar**: RestedXP's `RXPFrame.UpdateScrollBar` only puts its theme's art on the step
  list's bar, on every render; after ElvUI's `HandleScrollBar` it is replaced by an empty function.
  On hover: a frame inside the guide window looks ten times a second (its OnUpdate runs only while
  the window shows) whether the pointer is over it, and fades the bar in (0.15 s) or out (0.4 s)
  with ElvUI's `UIFrameFadeIn`/`UIFrameFadeOut`, the timings of Carrot's own.
- **RestedXP version**: written against RestedXP Guides v4.11.40, whose names it uses:
  `addon.v2:IsEnabled()`, `addon:UpdateTheme()`, `RXPFrame:UpdateSubTheme()` (called through
  `RXPFrame:UpdateTheme`).
- **Active Targets**: an `RXPV2MiniFrame` AceGUI widget (`targeting.activeTargetWindow`, its frame
  `RXPTargetFrame`), which draws its own backdrop of textures (`rxpBackground`, `rxpBorder`,
  `rxpShadow`) on its frame and title tab in `UpdateSubTheme`. Those are hidden after each
  `UpdateSubTheme`, and both get ElvUI's template.
- **Art**: RestedXP sets its banners, logo and cog texture again on each render; after its
  `UpdateSubTheme` the plugin hides the banners and logo, shows the class icon (the game's
  `Icons-Classes` sheet at the player's `CLASS_ICON_TCOORDS`, its rim cropped) in an ElvUI frame,
  and tints the cog's normal texture.
- **Guide window shadow**: `RXPFrame` is 3 pixels wider than the list and footer it shows, so the
  shadow goes round a frame spanning just those two.
- **Waymark** (`Waymark.lua`): the As Told panel draws its glass as textures on the panel itself,
  made once; they are hidden and ElvUI's backdrop goes on a frame of the panel's level, under the
  words' frame and just their width (the panel is 18 pixels wider, where the glass faded out).
- **Loreward and Navigator** have no API for this. Their windows are named frames built on first
  use; a ticker looks for them twice a second and stops once all are found. Widgets are recognised
  by what their Blizzard template leaves on them (`Left`/`Middle`/`Right`, `Text`, the close
  button's atlas) and each is skinned once, also those added later (on the window's `OnShow`).
- **Shadows**: [LibElvLook-1.0](https://github.com/Langmans/LibElvLook-1.0) finds out whose shadow
  the player has on, Eltruism's first, else WindTools', and makes it in that addon's look. Which
  windows take one, and none for the HUD in the transparent style, is the plugin's: the windows are
  remembered, so the plugin's switch shows, hides or first makes their shadows without a reload.
- ElvUI's Skins calls each addon's skin through `S:AddCallbackForAddon`, registered as the files
  load: Skins starts before any plugin's module.

With _DebugLog installed, `Debug.lua` logs what the plugin finds and skins in a tab of its own under
`/dl`.

## Development

```
.lua\bin\lua.exe tests\check.lua          lint, tests, coverage
.lua\bin\lua.exe tests\check.lua test     tests only (--filter=x for a part)
.lua\bin\lua.exe tests\check.lua format   StyLua
.lua\bin\lua.exe tests\check.lua libs     fetch Libs\ from the .pkgmeta externals
```

`Libs\` is not in git: the packager fetches the `.pkgmeta` externals for a release, and
`tests\libs.lua` fetches the same tags before the tests and the lint. A game folder that is a
worktree of this repository needs `tests\check.lua libs` run in it too.

`tests\setup-lua.ps1` builds `.lua\` (needs the Visual Studio C++ tools). The busted specs run on a
simulated client (`tests\wow.lua`); `InGame\Tests.lua` checks that client's assumptions in the real
game through WoWUnit (debug builds only), and `tests\ingame_spec.lua` runs those same tests on the
simulated client.
