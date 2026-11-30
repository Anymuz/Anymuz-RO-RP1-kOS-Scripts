// EXPLAINATION
// * For tracking and monitoring flight and engine
// --------------------------------------------------------------

// FLIGHT TRACKING
// Stores flight stats in flightData
DECLARE FUNCTION trackFlightStats {
    // UNTIL flightData["descentCaptured"] {
    WHEN TRUE THEN  {
        IF SHIP:VELOCITY:SURFACE:MAG > flightData["maxVelocity"] {
            SET flightData["maxVelocity"] TO SHIP:VELOCITY:SURFACE:MAG.
            SET flightData["maxVelocityAlt"] TO ALTITUDE.
        }.
        IF ALTITUDE > flightData["apogeeAlt"] {
            SET flightData["apogeeAlt"] TO ALTITUDE.
            SET flightData["apogeeVelocity"] TO SHIP:VELOCITY:SURFACE:MAG.
        }.
        IF SHIP:APOAPSIS > flightData["maxApoapsis"] {
            SET flightData["maxApoapsis"] TO SHIP:APOAPSIS.
            SET flightData["maxApoapsisAlt"] TO ALTITUDE.
        }.
        IF SHIP:VERTICALSPEED < 0 AND NOT flightData["descentCaptured"] {
            SET flightData["descentCaptured"] TO TRUE.
            SET flightData["apogeeAlt"] TO ALTITUDE.
            SET flightData["apogeeVelocity"] TO SHIP:VELOCITY:SURFACE:MAG.
        }.
        // WAIT 0.1.
        PRESERVE.
    }.
}.
// --------------------------------------------------------------

// ENGINE MONITORING
// Watches engine for failures
DECLARE FUNCTION monitorEngines {
    DECLARE PARAMETER engineTag IS "U-1250".
    DECLARE PARAMETER remainingFuelPercentage IS 2. // % left at cutoff
    DECLARE PARAMETER fuelTank IS "HPSFT".
    DECLARE PARAMETER spoolupTime IS 0.13.

    // Alarm trips for the monitoring system
    LOCAL engineWasRunning IS FALSE.
    LOCAL ignitionFailureReported IS FALSE.
    LOCAL engineFailureReported IS FALSE.
    LOCAL flameoutReported IS FALSE.
    LOCAL thrustLossReported IS FALSE.
    LOCAL engineOfflineReported IS FALSE.

    LOCAL startupGrace IS MAX(spoolupTime, 0.7). // seconds
    LOCAL thrustSeen IS FALSE.
    LOCAL thrustStartTime IS 0.
    LOCAL mainPhaseStartTime IS -1. // When "main" phase was first seen, starts the ignition grace window.
    LOCAL checkInterval IS 0.1. // seconds
    LOCAL nextCheck IS 0.

    // Time-gated condition instead of WAIT in the body: triggers must not block the scheduler.
    WHEN TIME:SECONDS >= nextCheck THEN {
        SET nextCheck TO TIME:SECONDS + checkInterval.
        IF flightData["phase"] = "main" AND mainPhaseStartTime < 0 {
            SET mainPhaseStartTime TO TIME:SECONDS.
        }.
        LOCAL ignitionGraceOver IS mainPhaseStartTime >= 0 AND TIME:SECONDS > mainPhaseStartTime + startupGrace.

        LOCAL engines IS SHIP:PARTSTAGGED(engineTag).
        FOR engine IN engines {
            // Fuel Check
            LOCAL hasFuel IS FALSE.
            IF getResourcePercent("", fuelTank) > remainingFuelPercentage {
                SET hasFuel TO TRUE.
            }.
            IF engine:THRUST > 0 {
                // Separate line: thrust arrived after an ignition failure was reported.
                IF ignitionFailureReported AND NOT engineWasRunning {
                    logMessage("Delayed ignition: thrust " + ROUND(TIME:SECONDS - mainPhaseStartTime, 2) + "s after main phase start.", "alert", TRUE, FALSE, TRUE).
                }.
                SET engineWasRunning TO TRUE.

                IF NOT thrustSeen {
                    SET thrustSeen TO TRUE.
                    SET thrustStartTime TO TIME:SECONDS.
                }.
            }.

            // Ignition failure, only after the spool-up grace so a slow start isn't reported as failed
            IF flightData["phase"] = "main" AND ignitionGraceOver AND hasFuel AND engine:THRUST = 0 AND NOT (engineWasRunning OR ignitionFailureReported) {
                logMessage("Engine ignition failure detected.", "critical", TRUE, TRUE, TRUE).
                playEngineFailureAlarm().
                SET ignitionFailureReported TO TRUE.
            }.

            // Complete failure
            IF engineWasRunning AND hasFuel AND engine:THRUST = 0 AND NOT engineFailureReported {
                logMessage("Engine failure detected: no engine output.", "critical", TRUE, TRUE, TRUE).
                playEngineFailureAlarm().
                SET engineFailureReported TO TRUE.
            }.

            // Flameout failure
            IF engine:FLAMEOUT AND NOT flameoutReported {
                IF hasFuel {
                    logMessage("Engine flameout detected despite fuel availability.", "critical", TRUE, TRUE, TRUE).
                    playEngineFailureAlarm().
                } ELSE {
                    logMessage("Engine flameout detected due to fuel depletion.", "alert", TRUE, TRUE, TRUE).
                }.
                SET flameoutReported TO TRUE.
            }.

            // Thrust loss failure (below 85%)
            LOCAL thrustReady IS thrustSeen AND TIME:SECONDS > thrustStartTime + startupGrace.
            LOCAL thrustLow IS engine:MAXTHRUST > 0 AND engine:THRUST < (engine:MAXTHRUST * 0.85) AND engine:THRUST > 0.
            IF hasFuel AND thrustReady AND thrustLow AND NOT thrustLossReported {
                logMessage("Engine thrust loss detected: " + ROUND(engine:THRUST, 2) + " / " + ROUND(engine:MAXTHRUST, 2) + ".", "alert", TRUE, FALSE, TRUE).
                logMessage("Engine output: " + ROUND((engine:THRUST / engine:MAXTHRUST) * 100, 2) + "%.", "alert", TRUE, FALSE, TRUE).
                logMessage("Possible engine malfunction detected.", "warning", TRUE, TRUE, TRUE).
                playEngineFailureAlarm(3).
                SET thrustLossReported TO TRUE.
            }.

            // Engine offline
            IF (ignitionFailureReported OR engineFailureReported OR flameoutReported) AND NOT engineOfflineReported {
                logMessage("Main engine offline.", "offline", TRUE, FALSE, TRUE).
                SET engineOfflineReported TO TRUE.
            }.
        }.

        PRESERVE.
    }.
}.
// --------------------------------------------------------------