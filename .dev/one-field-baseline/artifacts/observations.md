# Desktop observations

The sustained desktop Studio trace covered 8 warm-up laps and 37 measured laps (922.963 seconds). All completed laps conserved stock. Final count: 1,344 stored, zero carried. The 55,380 measured PreRender intervals gave p95 17.8391 ms; active p95 17.9071 ms. These are callback intervals, not a count of frames presented to the player. [Aggregated table](metrics-0101-1048-metrics.json) excludes machine identifiers and raw captures.

A separate startup trace recorded the empty join at +3.795 s, a delayed scripted movement request at +15.067 s and verified harvest at +18.178 s. Other waits intervene, so none of those timestamps scores time to first useful control. No cold-start pass, device result or multiplayer budget follows.
