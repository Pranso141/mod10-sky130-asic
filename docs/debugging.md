# What changed during physical design

The checked-in [original P&R script](../archive/pnr.tcl) predates the interactive edits. The working [reconstruction](../scripts/pnr.tcl) incorporates the changes below. It needs validation in the licensed environment.

| Symptom | Intervention and remaining work |
| --- | --- |
| Power nets missing at initialization | Declare VPWR and VGND before design import. Connect VPB to VPWR and VNB to VGND as well as the supply pins. Check the resulting physical connections separately. |
| Floorplan site argument rejected | Pass the database object from `get_db sites unithd`. The requested 30 µm square core snaps to 29.90 × 29.92 µm in the DEF. |
| Unassigned ports and disconnected clock graph (IMPCCOPT-2215) | The interactive session placed clk and nrst on left met3 and count on right met3, removed fillers, ran ECO routing and restored fillers. The reconstructed flow places pins before placement and clock optimization. Inspect the clock tree after rerunning. |
| Post-route optimization error IMPOPT-6080 | The session requested SI optimization without OCV. The reconstruction omits that failed optimization. Configure compatible timing views and analysis mode before retrying it. |
| GDS map warnings IMPOGDS-391 | The final session used `-unit 1000`, a custom layer map and merged cell GDS. Innovus rejected six NAME entries. The rerun map drops those entries. Verify pin text and layer purposes against the installed process map before LVS. |

## Reading the checks in order

1. At 21:56 the [early all-net report](../reports/early/innovus_conn.rpt) listed six unassigned pins and 80 violations. The early DRC capture stops during initialization.
2. At 22:43 the [geometry report](../reports/pnr/modten.geom.rpt) recorded zero violations. The [all-net excerpt](../reports/pnr/all-nets.rpt) still recorded 33 disconnected terminals, one special-wire issue and 42 disconnected pieces on VGND.
3. At 22:45 the [regular-net report](../reports/pnr/modten.conn.rpt) found no problems. Its narrower scope leaves the VGND findings open.
4. At 22:46 the [stream report](../reports/pnr/stream_out.rpt) recorded the export command. The header alone cannot establish correct label mapping.

## Before signoff

Trace VGND from ring to rails, vias, taps and VNB terminals. Compare the LEF pin definitions with the merged geometry. Resolve or formally justify each marker and repeat unrestricted connectivity. Verify clock connectivity and skew, setup and hold across appropriate corners, then run independent DRC and LVS on the exported stream with the correct decks and supply names. Archive the resulting reports with the matching GDS revision.
