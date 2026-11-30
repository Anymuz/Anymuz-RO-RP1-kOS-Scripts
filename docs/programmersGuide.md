# Programmer's Guide: Program and Ship Scripts

How to write a family program (`programs/<family>.ks`) and the ship scripts that
use it (`ships/<family>/<ShipName>.ks`), starting from the templates in
[`docs/script-templates/`](script-templates/).

For *why* the system is split this way, read the
[Script System Manual](system/scriptSystemManual.md). This guide is the
practical "how".

---

## Contents

1. [Before you start](#1-before-you-start)
2. [Naming and file locations](#2-naming-and-file-locations)
3. [What already exists when your script runs](#3-what-already-exists-when-your-script-runs)
4. [The templates](#4-the-templates)
5. [Writing a family program](#5-writing-a-family-program)
6. [Writing a ship script](#6-writing-a-ship-script)
7. [Reusing another variant's script](#7-reusing-another-variants-script)
8. [Adding a family dashboard (optional)](#8-adding-a-family-dashboard-optional)
9. [Rules that keep scripts working](#9-rules-that-keep-scripts-working)
10. [Checklist](#10-checklist)

---

## 1. Before you start

A new vehicle needs two kinds of file:

| File | One per | Owns |
| --- | --- | --- |
| `programs/<family>.ks` | family (series) | libraries used, family-wide globals, variant rules, family helpers |
| `ships/<family>/<ShipName>.ks` | vessel | per-ship tuning and the mission sequence |

If the family already has a program, you only need a ship script (section 6).

---

## 2. Naming and file locations

`system/loadShip.ks` picks the ship script from `SHIP:NAME`, so the vessel name
in the VAB/SPH **is** the file path:

| Vessel name | Script that runs |
| --- | --- |
| `<Family>-<Variant>` (e.g. `Rocket-A1`) | `0:/ships/rocket/Rocket-A1.ks` |
| `<Name>` (no `-`) | `0:/ships/<Name>.ks` |

- The family folder is the part before the first `-`, lowercased.
- The file name is the full vessel name.
- The family program is `programs/<family-lowercase>.ks`.
- If no file matches, `system/failureInfo.ks` runs instead.

---

## 3. What already exists when your script runs

`boot/boot.ks` -> `system/main.ks` -> `system/loadShip.ks` -> your ship script.
By the time your ship script starts, these exist:

| Provided by | What |
| --- | --- |
| `system/main.ks` | `shipName`, `shipSeries` (part before `-`), `shipVariant` (part after `-`, or `"N/A"`) |
| `system/main.ks` | `flightData` lexicon (`phase`, peaks, `launchGeo`, ...) |
| `system/main.ks` | `lib/logging.ks`, `lib/utils.ks`, `lib/resources.ks`, `lib/parts.ks`, `lib/audio.ks` loaded |
| `system/loadShip.ks` | `setupAudio()` already called |

Everything else (flight libraries, GUI, family globals) is loaded by your family
program.

---

## 4. The templates

| Template | Use it for |
| --- | --- |
| [`ship-template.ks`](script-templates/ship-template.ks) | First time writing a ship script. Same layout as the clean one, with `*` instruction comments explaining every section. Delete the `*` comments when done. |
| [`clean-new-template.ks`](script-templates/clean-new-template.ks) | A new ship script once you know the layout. Section headers only. |
| [`clean-reuse-template.ks`](script-templates/clean-reuse-template.ks) | A variant that flies exactly like an existing ship script (section 7). |

There is no program template; section 5 gives the layout to follow.

Every template keeps the same section headers, separated by
`// ------------------------------------------------------------------`:

```
// INITALIZATION
// CONFIGUTION
// STARTUP
// LAUNCH SEQUENCE
// POST LAUNCH SYSTEMS
// HOLD PROGRAM
```

Keep them, even when a section is empty, so every script reads the same way.

---

## 5. Writing a family program

Create `programs/<family>.ks`. The ship script loads it with
`RUNONCEPATH("0:/programs/" + shipSeries:TOLOWER() + ".ks")`.

Recommended layout, top to bottom:

```
// LOCAL INITIALIZATION
LOCAL alarmStopKey IS "#".           // Key that stops an alarm sound; used by initalizeProgram().
LOCAL type IS shipVariant:TOUPPER(). // Short name for variant checks below.

// Logging setup.
SET logConfig["timestamp"] TO TRUE.
SET logConfig["writeFile"] TO TRUE.
SET logConfig["logFile"] TO "archive:/logs/" + shipName + "_flightlog.txt".
// --------------------------------------------------------------

// SERIES FUNCTION LIBRARIES
RUNONCEPATH("0:/lib/launch.ks").
RUNONCEPATH("0:/lib/tracking.ks").
// ...only the libraries this family uses...
RUNONCEPATH("0:/gui/<family>.ks"). // Optional family dashboard (section 8).
// --------------------------------------------------------------

// SERIES GLOBAL CONFIGURATION
// Part tags and family-wide defaults shared by every variant.
GLOBAL fuelTank IS "<tank tag>".
// --------------------------------------------------------------

// VARIANT SPECIFIC CONFIGURATIONS
IF type = "A1" {
    GLOBAL mainEngine IS "<engine tag>".
} ELSE {
    logMessage("Unknown <family> variant, check ship naming and script assignment.", "critical", TRUE, TRUE, TRUE).
}.
// --------------------------------------------------------------

// MEASURE RESOURCE LEVELS
GLOBAL shipResources IS getResourceSummary(). // Required by initalizeProgram().
// --------------------------------------------------------------

// SERIES SPECIFIC FUNCTIONS
// Family helpers, e.g. activateSystems(), register<Family>Systems().
// --------------------------------------------------------------
```

What each part is for:

- **Local initialization** - values used only while setting up, plus logging.
  `logConfig["logFile"]` gives each ship its own log in `logs/`.
- **Series function libraries** - `RUNONCEPATH` each `lib/` file the family
  needs. The core libraries from section 3 are already loaded.
- **Series global configuration** - part tags (match the kOS tags set on parts
  in the editor) and default thresholds. Use `GLOBAL` so ship scripts and
  libraries can read them.
- **Variant specific configurations** - branch on `shipVariant` for anything
  that differs between variants (engine tag, avionics, which systems exist).
  Log a `critical` message for unknown variants.
- **Measure resource levels** - `shipResources` must exist before the ship
  script calls `initalizeProgram()`; it reads the starting `ElectricCharge`.
- **Series specific functions** - family-only helpers. Declaring a function
  does not run it; the ship script decides when to call it.

Rules for program files:

- Nothing here should launch, stage or arm triggers at load time. Declare
  values and functions; let the ship script call them.
- Values that one ship may change belong in the ship script, not here.

---

## 6. Writing a ship script

1. Create the folder `ships/<family>/` if it does not exist.
2. Copy [`ship-template.ks`](script-templates/ship-template.ks) (or
   [`clean-new-template.ks`](script-templates/clean-new-template.ks)) to
   `ships/<family>/<ShipName>.ks`.
3. Fill in each section:

| Section | Put here |
| --- | --- |
| `INITALIZATION` | Leave the `RUNONCEPATH("0:/programs/...")` line as is. It loads the family program from `shipSeries`. |
| `CONFIGUTION` | Values unique to this vessel: tunings, overrides of family defaults. |
| `STARTUP` | The `initalizeProgram()` check (below), then ship-specific setup such as system registration or starting the dashboard. |
| `LAUNCH SEQUENCE` | Calls that prepare and perform launch, e.g. from `lib/launch.ks`. |
| `POST LAUNCH SYSTEMS` | Calls that arm monitoring and automation after lift-off, e.g. `trackFlightStats()`, `monitorEngines(...)`. |
| `HOLD PROGRAM` | `WAIT UNTIL FALSE.` - keeps the script alive so armed triggers keep running. |

### The startup check

`initalizeProgram()` returns `FALSE` when the vessel has no electric charge.
In kOS, `RETURN` only ends a function or trigger body, not a script file, so
everything after the check goes inside the `ELSE` block. This is already laid
out in the templates:

```
IF NOT initalizeProgram() {
    logMessage("Startup aborted: mission sequence halted.", "critical", TRUE, FALSE, TRUE).
} ELSE {
    // STARTUP extras, LAUNCH SEQUENCE, POST LAUNCH SYSTEMS ...
    WAIT UNTIL FALSE.
}.
```

Do not move launch or arming calls outside the `ELSE` block, or they will run
on a vessel with no power.

Which functions to call, and their parameters, are in the per-library docs
under [`docs/lib/`](lib/).

---

## 7. Reusing another variant's script

When a new variant flies the same sequence as an existing one, use
[`clean-reuse-template.ks`](script-templates/clean-reuse-template.ks):

1. Copy it to `ships/<family>/<NewShipName>.ks`.
2. Set `copyExisting` to the existing ship's file name without `.ks`, e.g.
   `LOCAL copyExisting IS "Rocket-A1".`
3. Leave the other sections commented out. The existing script loads the
   program, runs the startup check and holds the program itself.

Variant differences (different engine tag and so on) go in the family
program's `VARIANT SPECIFIC CONFIGURATIONS`, keyed on `shipVariant`, so the
reused script picks them up automatically.

---

## 8. Adding a family dashboard (optional)

A family GUI lives in `gui/<family>.ks` and is loaded by the family program
with `RUNONCEPATH`. It builds the window from the shared toolkit in
`lib/gui/`. Start the dashboard from the ship script's `STARTUP` block, inside
the `ELSE`.

See [lib/gui/README.md](../lib/gui/README.md) for concepts and recipes, and
[lib/gui/REFERENCE.md](../lib/gui/REFERENCE.md) for the full API.

---

## 9. Rules that keep scripts working

- **Libraries with `RUNONCEPATH`, entry scripts with `RUNPATH`.**
  `RUNONCEPATH` skips a file that is already loaded.
- **No `WAIT` inside `WHEN`/`ON` triggers or GUI callbacks.** A wait there
  holds up the mainline script and other triggers. Use a time condition
  (`WHEN TIME:SECONDS >= nextCheck THEN`) instead.
- **Triggers die when the script ends.** That is why every sequence ends with
  `WAIT UNTIL FALSE.`
- **`GLOBAL` only for values other files must read**; `LOCAL` for everything
  else.
- **Part tags, not part names.** Use `SHIP:PARTSTAGGED("<tag>")` so mod part
  renames do not break scripts.
- **Log through `logMessage`.**
  `logMessage(message, messageType, consoleTimestamp, playSound, outputToConsole)`.
  Keep console messages short; use existing `messageType` tags.
- **Statements end with `.`**, including closing braces (`}.`), except a
  closing brace followed by `ELSE`.

---

## 10. Checklist

- [ ] Vessel name in the editor matches `ships/<family>/<ShipName>.ks` exactly.
- [ ] `programs/<family>.ks` exists and defines `shipResources` and `alarmStopKey`.
- [ ] Part tags in the program/ship script match the kOS tags on the craft.
- [ ] Ship script keeps the template section headers.
- [ ] Launch and post-launch calls are inside the `initalizeProgram()` `ELSE` block.
- [ ] Script ends with `WAIT UNTIL FALSE.` (unless it reuses another script).
- [ ] Tested in the in-game simulation before a career flight.
