# guiPanels.ks

Path: `0:/lib/gui/guiPanels.ks`

## Purpose
Opt-in aggregator that loads the full set of shared GUI panels. Each panel controls
a different aspect of the vessel and lives in its own file under `lib/gui/panels/`,
so panels can be added, removed, or reordered independently. This file just
`RUNONCEPATH`s them all.

**Not auto-loaded by `gui.ks`.** Purpose-built families load only the panels they
show (via `RUNONCEPATH` in `gui/<family>.ks`). This bundle is pulled in for the
full set by `guiUseStandardLayout()` in `guiDashboard.ks`.

## Imports
- `0:/lib/resources.ks`
- `0:/lib/science.ks`
- `0:/lib/gui/panels/resourcesPanel.ks`
- `0:/lib/gui/panels/sciencePanel.ks`

## Globals declared
- None.

## Functions
- None directly. Loading this file makes the panel builders available: `buildResourcesPanel`, `buildSciencePanel`.

## Panel files
| File | Builder | Aspect |
| --- | --- | --- |
| `panels/resourcesPanel.ks` | `buildResourcesPanel` | Ship-wide resource overview (auto-discovered). |
| `panels/sciencePanel.ks` | `buildSciencePanel` | Experiment toggles; status shows the last script command. |

## Notes
Load order here only affects the default appearance order in a composed
dashboard, not whether a builder is defined. Add a new shared panel by dropping a
file in `panels/`, adding one `RUNONCEPATH` line here, and `RUNONCEPATH`ing it in
each `gui/<family>.ks` that shows it.

