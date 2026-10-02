# ATG Fixes

Local Sine mod that repairs two Advanced Tab Groups features that broke on
Zen 1.21+ (Firefox 145 base). Not a Nebula conflict — Nebula's competing tab
group bar lives behind the `nebula-folder-styling` pref, which is off.

## 1. Group color line was invisible

Advanced Tab Groups colors a group in two steps:

1. `group.color = "<groupId>"`, which makes Zen write
   `--tab-group-color: var(--tab-group-<groupId>)` on the group element.
2. It publishes the actual gradient on `:root` as `--tab-group-color-<groupId>`.

Firefox renamed its group palette variables from `--tab-group-color-blue` to
`--tab-group-blue`, so step 1 now looks for a name step 2 never writes. The
lookup fails, `--tab-group-color` becomes invalid, and every rule that reads it
silently paints nothing — including the 2px line drawn by
`.tab-group-container::after`.

`atg-fixes.uc.js` mirrors the legacy `--tab-group-color-*` properties onto the
names Zen actually reads, which restores the line, the label chip and the group
icon color at once. `userChrome.css` then restates the line rule with enough
specificity to win the cascade.

## 2. Collapsing a group was not animated

Advanced Tab Groups collapses a group by setting `max-height: 0` on its tabs,
but no stylesheet in Zen or Firefox declares a transition for that property on
tabs anymore, and `max-height: none -> 0` cannot interpolate regardless.
`userChrome.css` gives expanded tabs an explicit `max-height` plus a transition
so both directions animate.

## Tuning

Override any of these in `:root`:

| Variable | Default | Purpose |
| --- | --- | --- |
| `--atg-line-width` | `2px` | Thickness of the group line |
| `--atg-line-offset` | `-2px` | Horizontal position relative to the tab column |
| `--atg-line-radius` | `2px` | Line rounding |
| `--atg-line-opacity` | `1` | Line opacity |
| `--atg-tab-height` | derived | Upper bound for the collapse animation. Raise it if tabs look clipped, lower it to remove dead time at the start of the animation |
| `--atg-collapse-duration` | `200ms` | Collapse/expand duration |
| `--atg-collapse-easing` | `cubic-bezier(0.2, 0.7, 0.3, 1)` | Collapse/expand easing |

## Install

Symlinked into the profile and registered in Sine's `mods.json`:

```
~/Library/Application Support/zen/Profiles/get7dqs1.default-release/chrome/sine-mods/zzz-atg-fixes
  -> ~/.dotfiles/zen/sine-mods/zzz-atg-fixes
```

The `zzz-` prefix matters: Sine builds `chrome.css` by sorting mod ids, so this
one is imported after Nebula, Nova and Advanced Tab Groups.

The `mods.json` entry sets `no-updates: true` so Sine never tries to fetch a
remote version of it.
