# Debugging the SKY130 counter

[README](../README.md) · [Worked calculations](calculations.md) · [Numbered log excerpts](../reports/pnr/session-excerpts.txt)

The [original script](../archive/pnr.tcl) predates interactive changes. The [reconstructed flow](../scripts/pnr.tcl) moves pin assignment earlier and still needs a licensed rerun. The entries below distinguish observed outcomes from likely explanations.

## Bring-up and floorplanning

| Symptom | Evidence and response | Lesson |
| --- | --- | --- |
| Zero linked timing cells, IMPTCM-168, IMPSE-110, IMPOPT-6029 | In log1 the ambiguous `-T` stopped `create_rc_corner`. The [revised MMMC setup](../scripts/mmmc.tcl) uses `-temperature 25`. Log7 links 428 library cells. | Check the first Tcl error. The library set feeds the timing condition. That condition and the RC corner feed the delay corner. Pair it with the SDC constraint mode in the active setup and hold view. The 428 library matches are separate from 16 instantiated cells. |
| Missing global supplies, IMPDB-1216 | Declare VPWR and VGND before import. Bind VPB to VPWR and VNB to VGND along with the power pins. | A logical net binding still needs a physical continuity check. |
| IMPTCM-162 followed by an add_rings SEGV | In log6 the site lookup failed, then ring generation crashed. The later run used `create_floorplan -site [get_db sites unithd] -core_size 30 30 12 12 12 12` successfully. | Stop after a failed floorplan. Confirm the core exists before adding rings. The sequence suggests a cascade. The log does not establish the internal crash cause. |

## Placement, routing and clock checks

| Symptom | What changed | Outcome |
| --- | --- | --- |
| 18 li1 shorts after filler insertion | Log1 records all 18 on local interconnect. The later flow used `set_db design_bottom_routing_layer met1`, removed fillers, ran `route_eco` and restored fillers. | [Final geometry check](../reports/pnr/modten.geom.rpt) passed. Multiple changes occurred, so the run does not isolate the effect of one setting. |
| IMPVFC-97 and IMPOPT-665 | Six ports were unplaced. The final session used `edit_pin` on met3, with clk and nrst left and count on the right, then ECO routing. | All six pins appear in the [DEF](../results/pnr/modten_final.def). Regular connectivity passed. Place ports before clock optimization on the next run. |
| IMPCCOPT-2215 | Log7 line 2954 explicitly reports an incompletely connected traversal graph for clk. An unplaced clock port is a plausible contributor. | Rerun clock optimization and inspect clock sinks, skew and insertion delay. A later routing check cannot establish the earlier clock result. |
| IMPOPT-6080 | AAE-SI optimization required OCV analysis. The attempted post-route optimization errored and the reconstruction omits it. | Check the analysis mode and appropriate timing models before retrying. A TT corner alone does not identify the analysis mode. Positive reported setup slack cannot validate a failed optimization. |

## Why the marker counts disagree

The last session showed 17 connectivity violations at an intermediate stage and 76 after later routing and filler changes. A separate earlier report lists 80. Keep the run, design stage and check scope with each number.

The final log shows VNB references. Well or substrate connectivity through taps may account for some markers. The report also lists disconnected special wiring and net pieces. Check actual rail and via continuity, then use extracted well connectivity and LVS before dismissing any findings.

The diagnostic printed 350 message entries, 274 without VGND and 33 containing VNB. These counts describe the retrieved message list. The transcript cannot prove a Tcl quoting bug. Count database objects separately and examine one message per object in Innovus.

```tcl
set markers [get_db markers]
puts "Marker objects = [llength $markers]"
foreach m $markers {
    puts "[get_db $m .bbox] | [get_db $m .message]"
}
```

Run this immediately after the check of interest and compare the marker types with that report. Different checks can populate the marker database.

## Warnings worth keeping

| Diagnostic | Interpretation and follow-up |
| --- | --- |
| TECHLIB-302 | A library cell such as a decap lacked a logic function. Check which cell was named before accepting analysis-only use. |
| IMPEXT-2773, IMPEXT-2766, IMPEXT-6197 | The run used default via resistance and LEF sheet values without a specified capacitance table. Timing is approximate. Supply validated RC data and repeat extraction before relying on it for signoff. |
| NRIF-95 | The router reset the invalid top-layer value 0 to maximum layer 6. Check the active stack and set the intended routing limits explicitly. |
| IMPOGDS-391 | The [export](../reports/pnr/stream_out.rpt) used `-unit 1000` and merged the library GDS. Innovus rejected six NAME entries in the [original map](../archive/sky130_innovus.map). The [rerun map](../scripts/sky130_innovus.map) drops them. Verify label mapping and pin names in the stream before LVS. |

## Reading the checks in order

1. At 21:56 the [early all-net report](../reports/early/innovus_conn.rpt) listed six unassigned pins and 80 violations. The early DRC capture stops during initialization.
2. At 22:43 the [geometry report](../reports/pnr/modten.geom.rpt) recorded zero violations. The [all-net excerpt](../reports/pnr/all-nets.rpt) still recorded 33 disconnected terminals, one special-wire issue and 42 disconnected pieces on VGND.
3. At 22:45 the [regular-net report](../reports/pnr/modten.conn.rpt) found no problems. Its narrower scope leaves the VGND findings open.
4. At 22:46 the [stream report](../reports/pnr/stream_out.rpt) recorded the export command. The header alone cannot establish correct label mapping.

## Before signoff

Trace VGND from ring to rails, vias, taps and VNB terminals. Compare the LEF pin definitions with the merged geometry. Resolve or formally justify each marker and repeat unrestricted connectivity. Verify clock connectivity and skew, setup and hold across appropriate corners, then run independent DRC and LVS on the exported stream with the correct decks and supply names. Archive the resulting reports with the matching GDS revision.
