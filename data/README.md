# Data

All of this is real data from the SCU Design/Build/Fly team. None of it is synthetic.

| File | What it is | Source |
|---|---|---|
| `apc/PER3_12x12E.dat`, `PER3_14x12E.dat`, `PER3_14x14E.dat`, `PER3_20x13E.dat` | APC's published performance tables (thrust, power, Ct, Cp against airspeed at each 1000 rpm). Sea-level standard air. | APC Propellers (apcprop.com), from the team's copy |
| `report/dynamic_thrust_fig40_digitized.csv` | The binned dynamic thrust curve (predicted and measured, 10 speeds) | Read off Figure 40 of the SCU DBF 2026 design report at each gridline, about ±0.3 lbf |
| `rig_logs/2025-12-11/*.txt` | Load-cell logs from three car runs on 11 Dec 2025, written by the rig laptop. Header plus `Timestamp (s), Voltage (V), Force (lbs)` at about 4 Hz. | Rig laptop, unedited apart from line endings |
| `motocalc/motocalc_SII-4025-520_14x12E.csv` | MotoCalc 8 "In-flight Analysis" export for the 2025 airplane: Scorpion SII-4025-520, APC 14x12E, 6S, 2201 ft, 85 °F | 2025 team, unedited apart from line endings and text encoding |

## Notes

* **Figure 40's speed axis.** The chart is labelled ft/s, but the predicted line only matches APC's 20x13E data at 8000 rpm when the axis is read as mph. `scripts/analyze_dynamic_thrust.m` shows the check. The analyses treat the axis as mph.
* **The rig logs are flat.** Every sample in all three files is −0.000029 with gain 1 and bias 0, so the load cell was not reading on that day. They're kept because they're the real logger format and they show why `check_load_cell` exists.
* **The raw 600+ point log is gone.** It was logged through the flight controller and lost along with the original repo. Only the binned curve in the report survives.
