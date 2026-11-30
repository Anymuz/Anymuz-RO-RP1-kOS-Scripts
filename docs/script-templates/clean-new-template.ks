// INITALIZATION
RUNONCEPATH("0:/programs/"+ shipSeries:TOLOWER() +".ks").
// --------------------------------------------------------------

// CONFIGUTION
// --------------------------------------------------------------

// STARTUP
// initalizeProgram() returns FALSE with no power; nothing below may run then.
IF NOT initalizeProgram() {
    logMessage("Startup aborted: mission sequence halted.", "critical", TRUE, FALSE, TRUE).
} ELSE {
    // --------------------------------------------------------------

    // LAUNCH SEQUENCE
    // --------------------------------------------------------------

    // POST LAUNCH SYSTEMS
    // --------------------------------------------------------------

    // HOLD PROGRAM
    WAIT UNTIL FALSE.
}.
// --------------------------------------------------------------