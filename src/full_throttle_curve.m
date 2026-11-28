function curve = full_throttle_curve(motor, batt, prop, v_mph, rho_ratio, throttle)
%FULL_THROTTLE_CURVE Thrust, current and RPM against airspeed.
%
%   curve = full_throttle_curve(motor, batt, prop, v_mph)
%   curve = full_throttle_curve(motor, batt, prop, v_mph, rho_ratio, throttle)
%
%   Runs motor_operating_point at every airspeed in v_mph and collects the
%   results into vectors (same length as v_mph). This is the "predicted"
%   curve that a dynamic thrust test is compared against.

if nargin < 5, rho_ratio = 1; end
if nargin < 6, throttle = 1;  end

n = numel(v_mph);
curve.v_mph      = v_mph(:);
curve.thrust_lbf = zeros(n, 1);
curve.I_batt_A   = zeros(n, 1);
curve.rpm        = zeros(n, 1);
curve.P_batt_W   = zeros(n, 1);
curve.eff_total  = zeros(n, 1);

for i = 1:n
    op = motor_operating_point(motor, batt, prop, v_mph(i), throttle, rho_ratio);
    curve.thrust_lbf(i) = op.thrust_lbf;
    curve.I_batt_A(i)   = op.I_batt_A;
    curve.rpm(i)        = op.rpm;
    curve.P_batt_W(i)   = op.P_batt_W;
    curve.eff_total(i)  = op.eff_total;
end
end
