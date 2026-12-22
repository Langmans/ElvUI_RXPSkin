# Changelog

## Unreleased

- The Eltruism and WindTools shadows come from LibElvLook-1.0, embedded; they look as before.

- ElvUI skin for RestedXP Guides (an ElvUI theme, ElvUI's borders on the guide window), Loreward
  and RestedXP Navigator, for WoW: Forever.
- First-run installer in ElvUI's plugin installer; options under `/ec` > RXP Skin.
- API for other plugins: `Configure`, `IsInstalled`, `ShowInstaller`.
- Eltruism's or WindTools' shadow round the skinned windows when that addon's shadows are on.
- RestedXP's step list scroll bar and its Active Targets frame skinned too.
- A translucent style: see-through windows at a chosen alpha, nested parts without backdrop.
- The guide window's shadow sits on its visible edge instead of 3 pixels outside it.
- Waymark's As Told panel on ElvUI's backdrop, with its own switch and installer page.
- The shadow switch works without a reload.
- A transparent style: no backdrop, border or shadow anywhere, only the text.
- Fonts: a SharedMedia font, outline and shadow for the text in the skinned windows; by default
  ElvUI's own general font and style, followed when they change.
- RestedXP's logo gives way to your class icon in an ElvUI frame, its cog in ElvUI's value colour.
- RestedXP's scroll bar shows only while the pointer is over the guide window.
- Loreward's progress bar like ElvUI's data bars: ElvUI's texture in its value colour.
- The see-through styles only for what stays on screen; windows you open keep ElvUI's skin.
- RestedXP's step list marks the current step and dims the finished ones.
- Mob, NPC and item names coloured in guide text that doesn't tag them.
- Works with RestedXP Guides v4.11.40, which renamed its theme functions and made Active Targets
  a widget of its own.
- Changing an option no longer loads RestedXP's guide again (the step list lost its quest names
  for a while); with "Mark the current step" off the list looks as RestedXP draws it.
- RestedXP's v2 guide window: ElvUI's backdrop and shadow on its header and step list frame, and
  ElvUI's art (class icon, tinted buttons, no banner); its step list's rows in ElvUI's style with
  the step marks, and ElvUI's scroll bar.
- Widgets a window gains while it stays open (Loreward's Find rows) are skinned too.
- RestedXP's v2 active steps on ElvUI's backdrop instead of RestedXP's border and shadow.
- Styles of their own for RestedXP's active steps and for its step list's finished, current and
  upcoming steps (v1 and v2): the style's, or another, such as framed steps in a transparent
  guide window; a row takes its new style as the guide moves on. Each has an alpha too: the
  backdrop's when translucent, the text's when transparent.
- RestedXP Professions: its window on ElvUI's backdrop as part of the HUD, its setup dialog in
  ElvUI's style; a switch and an installer page of its own.
- The plugin loads only with one of the addons it skins (load on demand, loaded with them), so
  without any of them it is off altogether.
- An addon's switch is greyed out while that addon is not loaded, the RestedXP tab without
  RestedXP Guides; the installer does not come at login with none of the addons loaded.
- The options page in two tabs, General and RestedXP, with the options in fieldsets.
- Navigator's waypoint header on ElvUI's backdrop instead of its panel art, following the style.
- "Mark the current step" is a bar in the value colour along the current step only; the rows'
  dimming is RestedXP's own again, or the parts' alpha.
- With _DebugLog installed, a tab under `/dl` with what the plugin finds and skins.
