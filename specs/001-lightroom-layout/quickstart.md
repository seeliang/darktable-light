# Quickstart: check the Lightroom layout

Needs: darktable 5.8.0 closed, and two or more raw photos. The scripts use a throwaway darktable and delete their photo copies.

| # | Do | Expect | Covers |
|---|---|---|---|
| 1 | run the layout test script | both views match `config/layout.conf` in content, side and order | FR-001, 002, 003, SC-001 |
| 2 | switch to everything and back in both views, then restart | under 2 seconds; state kept | FR-007, 008, SC-004 |
| 3 | open Crop, Remove, Masking, Geometry | tool fully on screen; sections come back afterwards | SC-003 |
| 4 | add a mask, then move Exposure, Vibrance and Color Grading | the base adjustment changes, the mask's doesn't | R5 |
| 5 | open a photo that uses a hidden module | module is listed under active modules | FR-006 |
| 6 | export 10 edited photos before and after installing | identical images | FR-009, SC-005 |
| 7 | install twice, then undo | the first backup's layout is back | FR-011 |
| 8 | press E, G, D, C and Ctrl+1 to Ctrl+6 by hand | as in the spec's key table | FR-012 |

Also run the existing panel tests (`tests/run-probe.sh`, `tests/run-panel-probe.sh`), since the panel's sections change.
