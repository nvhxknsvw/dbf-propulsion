function op = motor_operating_point(motor, batt, prop, v_mph, throttle, rho_ratio)
%MOTOR_OPERATING_POINT Steady RPM, current and thrust for a motor + prop.
%
%   op = motor_operating_point(motor, batt, prop, v_mph, throttle, rho_ratio)
%
%   motor.Kv      [rpm/V]
%   motor.R_ohm   winding resistance [ohm]
%   motor.I0_A    no-load current [A]
%   batt.V        pack voltage under load, before the source resistance [V]
%   batt.R_ohm    pack + wiring + fuse + ESC resistance [ohm]
%   prop          struct from read_apc_per3
%   v_mph         airspeed [mph]
%   throttle      0..1 (1 = full throttle). Default 1.
%   rho_ratio     air density ratio (default 1)
%
%   Model (the standard "three-constant" brushless motor model):
%     back EMF         E  = rpm / Kv
%     motor voltage    Vm = throttle * (Vbatt - Ibatt * Rsource)
%     battery current  Ibatt = throttle * Im      (ideal PWM ESC)
%     motor current    Im = (Vm - E) / Rm
%     shaft power      Ps = E * (Im - I0)
%   The motor settles at the RPM where shaft power equals the power the
%   propeller absorbs at that RPM and airspeed. Solved by bisection.

if nargin < 5 || isempty(throttle)
    throttle = 1;
end
if nargin < 6
    rho_ratio = 1;
end

Kv = motor.Kv; Rm = motor.R_ohm; I0 = motor.I0_A;
Vb = batt.V;   Rs = batt.R_ohm;   t = throttle;

% Motor current as a function of RPM (solved from the equations above)
motor_current = @(rpm) (t * Vb - rpm / Kv) / (Rm + t^2 * Rs);
shaft_power   = @(rpm) (rpm / Kv) * (motor_current(rpm) - I0);

% Bisection between "almost stopped" and the no-load speed
lo = 1;
hi = Kv * t * Vb;
for iter = 1:80
    mid = 0.5 * (lo + hi);
    [~, prop_power] = apc_lookup(prop, mid, v_mph, rho_ratio);
    if shaft_power(mid) > prop_power
        lo = mid;     % motor has spare power: it speeds up
    else
        hi = mid;     % prop needs more than the motor gives: slower
    end
end
rpm = 0.5 * (lo + hi);

[thrust_lbf, prop_power_W] = apc_lookup(prop, rpm, v_mph, rho_ratio);
Im = motor_current(rpm);

op.v_mph        = v_mph;
op.throttle     = t;
op.rpm          = rpm;
op.I_motor_A    = Im;
op.I_batt_A     = t * Im;
op.V_motor      = t * (Vb - t * Im * Rs);
op.thrust_lbf   = thrust_lbf;
op.P_shaft_W    = prop_power_W;
op.P_batt_W     = Vb * op.I_batt_A;              % power out of the pack
op.eff_motor    = op.P_shaft_W / max(op.V_motor * Im, eps);
op.eff_prop     = (thrust_lbf * 4.44822) * (v_mph * 0.44704) / max(prop_power_W, eps);
op.eff_total    = (thrust_lbf * 4.44822) * (v_mph * 0.44704) / max(op.P_batt_W, eps);
end
