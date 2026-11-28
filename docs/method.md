# Method

Units follow the team's habit: thrust in lbf, airspeed in mph, power in W. Internally the prop math runs in SI.

## 1. Propeller: APC tables to thrust and power

APC's `PER3_*.dat` files give, for each RPM from 1000 up, a table against airspeed with:

* advance ratio J = V / (n D)
* thrust coefficient Ct = T / (ρ n² D⁴)
* power coefficient Cp = P / (ρ n³ D⁵)

with n in rev/s, D in m and ρ = 1.225 kg/m³.

`apc_lookup(prop, rpm, v_mph, rho_ratio)`:

1. J = V / (n D) for the requested RPM and airspeed.
2. In the two tables that bracket the RPM, interpolate Ct(J) and Cp(J) linearly.
3. Blend the two tables linearly in RPM (Reynolds number and tip Mach change with RPM).
4. T = Ct · ρ · n² · D⁴ and P = Cp · ρ · n³ · D⁵, with ρ = 1.225 × rho_ratio.
5. Past the last row of a table (the prop is unloaded, windmilling) T = P = 0.

Why coefficients: interpolating thrust in pounds between the 7000 and 8000 rpm tables is linear in RPM, but thrust really goes as n². Coefficients barely change between tables, so interpolating them is far more accurate.

Optional calibration: `prop.power_factor` multiplies P and `prop.thrust_factor` multiplies T.

## 2. Motor and battery

Three-constant brushless DC motor model:

| Symbol | Meaning |
|---|---|
| Kv | speed constant, rpm/V |
| Rm | winding resistance, Ω |
| I0 | no-load current, A |
| Vb | pack voltage under load, V |
| Rs | pack + leads + fuse + ESC resistance, Ω |
| t | throttle, 0 to 1 |

Equations:

* back EMF: E = rpm / Kv
* the ESC chops the pack voltage, so the motor sees Vm = t (Vb − Ib Rs), and the battery current is Ib = t Im
* motor current: Im = (Vm − E) / Rm, which works out to Im = (t Vb − E) / (Rm + t² Rs)
* shaft power: Ps = E (Im − I0)

`motor_operating_point` finds the RPM where Ps equals the prop's absorbed power P(rpm, V) by bisection between 1 rpm and the no-load speed Kv · t · Vb. Below the answer the motor has power to spare and speeds up. Above it the prop needs more than the motor gives and it slows down. Bisection always converges because Ps − P goes from positive to negative across that range.

## 3. Air density

`air_density_ratio(alt_ft, temp_F)`:

* p = 101325 (1 − 2.25577×10⁻⁵ h)^5.25588 Pa (standard atmosphere, h in m)
* ρ = p / (287.05 T), T in K
* ratio = ρ / 1.225

## 4. Rig log reduction

* `read_phidget_log` reads the header (date, target speed, gain, bias) and the CSV block.
* `check_load_cell` rejects a run if it has fewer than 10 samples, if the force standard deviation is below 0.01 lbf (a spinning prop is always noisier than that), or if gain = 1 and bias = 0 (no calibration loaded).
* `bin_by_speed` averages a (speed, thrust) point cloud into speed bins with mean, standard deviation and count. This is how a car run, where speed sweeps up and down, becomes one curve.
* `compare_curves` gives mean error, RMS error, mean % error and the mean measured/predicted ratio.

## 5. Sizing checks

From the Virginia Tech RC/DBF propulsion selection guide:

* burst power needed = 1.2 × static shaft power / 0.72 (20% margin; 0.72 is an assumed motor × ESC efficiency)
* Kv needed = RPM needed / (loaded voltage × 0.8) (0.8 is the ESC's voltage utilization)
* ESC margin = ESC rating / maximum current (want at least 1.2)
* minimum C rating = maximum current / capacity in Ah

`screen_props` also finds the RPM needed to hold a cruise speed (thrust = drag) by bisection, and checks APC's RPM limit of 150,000 / diameter (in) for thin-electric props.
