# DBF propulsion analysis

MATLAB tools for the propulsion side of Santa Clara University's AIAA Design/Build/Fly 2026 airplane. They read APC propeller data, predict what a motor and prop will do at full throttle, check rig logs before anyone trusts them, and compare predictions against what the car-mounted dynamic thrust rig actually measured.

> **About this repo.** The original scripts lived on a GitHub account I no longer have. I rebuilt them in November 2026 with AI coding assistance, working from the files that survived on the team drive. The raw rig log (600+ thrust, current, voltage and airspeed points) did not survive, so the dynamic thrust analysis works from the binned curve published in the team's design report. Everything in `data/` is real team data; nothing is synthetic.

Runs in MATLAB R2019b+ or GNU Octave 7+, with no toolboxes.

```matlab
>> run_all              % every analysis, in order
>> cd tests; run_tests  % 11 unit tests
```

## What the analyses found

### 1. The rig vs. the model (`scripts/analyze_dynamic_thrust.m`)

The design report's "predicted" thrust line turned out to be APC's table for a **20x13E at a fixed 8000 rpm**, and it only lines up with APC's numbers when the chart's speed axis is read as **mph** (RMS gap 0.44 lbf) rather than the labelled ft/s (5.3 lbf). The measured thrust (26.7 lbf static) is also far beyond anything a 14x14E can make on this motor (about 10 lbf), so the test prop was the 20x13E.

A fixed-RPM prediction ignores that the motor slows down as the prop loads up. Solving the motor and prop together at full throttle gets much closer to the measurement:

| Airspeed (mph) | Measured (lbf) | Fixed 8000 rpm (lbf) | Motor + prop model (lbf) | Model current (A) |
|---:|---:|---:|---:|---:|
| 0  | 26.7 | 32.6 | 28.7 | 159 |
| 30 | 22.0 | 29.4 | 24.2 | 174 |
| 60 | 18.2 | 21.6 | 18.0 | 168 |
| 90 | 8.5  | 11.2 | 10.9 | 130 |

| Prediction | Mean error | RMS error |
|---|---:|---:|
| Fixed 8000 rpm (report) | −5.0 lbf (−20%) | 5.2 lbf |
| Full-throttle motor + prop model | −1.3 lbf (−7%) | 1.6 lbf |

The model says this setup pulls about 160 A at full throttle, well over the 100 A competition fuse. The rig logged current, but that channel did not survive, so I can't check it.

### 2. Rig log health check (`scripts/check_rig_logs.m`)

The three load-cell logs from the 11 Dec 2025 car runs (60, 60 and 80 mph targets) read a constant −0.000029 for every sample, with gain 1 and bias 0. The bridge was never live and no calibration was loaded. `check_load_cell` rejects all three, so a flat channel can't silently turn into a "zero thrust" result.

### 3. Model vs. MotoCalc (`scripts/crosscheck_motocalc.m`)

Same setup the 2025 team ran in MotoCalc 8 (Scorpion SII-4025-520, APC 14x12E, 6S, 2201 ft, 85 °F):

| Model | Thrust vs MotoCalc |
|---|---|
| Plain APC data | +18.5% mean, +22% worst |
| APC × MotoCalc's prop constants (Pconst 1.37, Tconst 0.947) | −1.1% mean, −5% worst |

Real props absorb more power than APC's simulation predicts, and that one factor accounts for most of the gap. That's why the rig exists: the prop power factor has to be measured, not guessed.

### 4. Prop screen (`scripts/screen_propellers.m`)

A-5025-415 on 6S at full throttle, checked against a 90 A static limit (10 A under the fuse), take-off thrust, thrust at 90 mph and APC's RPM limit (150,000 / diameter):

| Prop | Static thrust | Static current | Result |
|---|---:|---:|---|
| 12x12E | 6.3 lbf | 31 A | too little thrust at 90 mph |
| 14x12E | 10.0 lbf | 48 A | passes |
| 14x14E | 10.0 lbf | 55 A | passes, most thrust at speed |
| 20x13E | 28.7 lbf | 159 A | over the fuse and over APC's RPM limit at full throttle |

Holding 90 mph on the 14x14E needs about 7,400 rpm, which works out to a Kv of 418 by the Virginia Tech guide's rule (rpm ÷ (V × 0.8)). The A-5025 is 415 Kv, so it's right on the line.

## How it works

```
data/apc/PER3_*.dat ──► read_apc_per3 ──► apc_lookup (Ct, Cp vs J; any rpm, any airspeed, any air density)
                                              │
motor Kv, R, I0 + battery V, R ─────────► motor_operating_point (bisection: motor shaft power = prop power)
                                              │
                                              ├─► full_throttle_curve ──► compare_curves ◄── measured curve
                                              └─► screen_props ──► sizing_checks
rig log ──► read_phidget_log ──► check_load_cell ──► bin_by_speed
```

* **Prop model.** APC publishes one table per 1000 rpm. `apc_lookup` converts airspeed to advance ratio J = V/(nD), interpolates Ct and Cp in J inside the two neighboring tables, blends across RPM, then scales back with T = Ct·ρ·n²·D⁴ and P = Cp·ρ·n³·D⁵. Interpolating coefficients instead of pounds keeps the n² and n³ scaling right between tables. Optional `power_factor` and `thrust_factor` fields calibrate it to test data.
* **Motor model.** The standard three-constant model (Kv, winding resistance, no-load current) with the battery, wiring and ESC resistance in series and an ideal PWM ESC. `motor_operating_point` finds the RPM where the motor's shaft power equals the power the prop absorbs.
* **Air density.** `air_density_ratio` uses standard-atmosphere pressure at field altitude plus the actual temperature. Thrust and power scale with it directly. At 2201 ft and 85 °F it's 0.879.

More detail, including every equation and assumption: [`docs/method.md`](docs/method.md).

## Repo layout

| Path | What it is |
|---|---|
| `run_all.m` | Runs the four analyses |
| `scripts/` | One script per analysis |
| `src/` | Functions (readers, prop and motor models, checks); `rig_config.m` holds every hardware number |
| `tests/run_tests.m` | Unit tests (also run by GitHub Actions in Octave) |
| `data/` | Source data, with a README for where each file came from |
| `results/` | Output tables (plots are written here too but not committed) |

## Limits

* The measured curve has 10 points read off a published chart (±0.3 lbf), not the original 600+ point log.
* Battery resistance (20 mΩ) is assumed. The motor constants come from Scorpion's spec sheet, not a measurement.
* The motor model has no heating, and the ESC is ideal. Expect current to be off by 10 to 15% at speed (see the MotoCalc check).
* APC's data is a simulation. The power factor needed to match reality is the biggest unknown in every prediction here.
