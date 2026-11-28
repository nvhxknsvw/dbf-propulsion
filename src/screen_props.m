function results = screen_props(motor, batt, props, limits, rho_ratio)
%SCREEN_PROPS Check a list of props against the competition limits.
%
%   results = screen_props(motor, batt, props, limits, rho_ratio)
%
%   props    cell array of structs from read_apc_per3
%   limits.max_current_A    fuse check on a full-throttle static run
%   limits.min_static_lbf   static thrust needed for take-off
%   limits.cruise_mph       airspeed where cruise thrust is checked
%   limits.cruise_drag_lbf  drag at that airspeed (thrust must beat it)
%   limits.apc_rpm_const    APC rpm limit = const / diameter[in]
%                           (150,000 for thin-electric "E" props)
%
%   results(k) has the prop name, the static operating point, the cruise
%   thrust at full throttle, the RPM needed to just hold cruise speed
%   (thrust = drag), and pass/fail flags with a short reason.

if nargin < 5, rho_ratio = 1; end

results = struct('name', {}, 'static_lbf', {}, 'static_A', {}, ...
                 'static_rpm', {}, 'rpm_limit', {}, 'cruise_lbf', {}, ...
                 'cruise_rpm', {}, 'rpm_needed', {}, 'pass', {}, 'reason', {});

for k = 1:numel(props)
    p = props{k};
    s = motor_operating_point(motor, batt, p, 0, 1, rho_ratio);
    c = motor_operating_point(motor, batt, p, limits.cruise_mph, 1, rho_ratio);

    r.name       = p.name;
    r.static_lbf = s.thrust_lbf;
    r.static_A   = s.I_batt_A;
    r.static_rpm = s.rpm;
    r.rpm_limit  = limits.apc_rpm_const / p.diam_in;
    r.cruise_lbf = c.thrust_lbf;
    r.cruise_rpm = c.rpm;
    r.rpm_needed = rpm_for_thrust(p, limits.cruise_mph, limits.cruise_drag_lbf, rho_ratio);

    reasons = {};
    if s.I_batt_A > limits.max_current_A
        reasons{end+1} = sprintf('%.0f A static > %.0f A', s.I_batt_A, limits.max_current_A);
    end
    if s.thrust_lbf < limits.min_static_lbf
        reasons{end+1} = sprintf('%.1f lbf static < %.1f lbf', s.thrust_lbf, limits.min_static_lbf);
    end
    if c.thrust_lbf < limits.cruise_drag_lbf
        reasons{end+1} = sprintf('%.1f lbf at %g mph < drag', c.thrust_lbf, limits.cruise_mph);
    end
    if max(s.rpm, c.rpm) > r.rpm_limit
        reasons{end+1} = sprintf('%.0f rpm > APC limit %.0f', max(s.rpm, c.rpm), r.rpm_limit);
    end
    r.pass = isempty(reasons);
    if r.pass
        r.reason = 'passes';
    else
        r.reason = strjoin(reasons, '; ');
    end
    results(end+1) = r; %#ok<AGROW>
end
end

function rpm = rpm_for_thrust(prop, v_mph, thrust_lbf, rho_ratio)
% Lowest RPM at which the prop makes the given thrust at this airspeed
lo = 500; hi = 30000;
if apc_lookup(prop, hi, v_mph, rho_ratio) < thrust_lbf
    rpm = NaN;          % cannot make that thrust at any sensible RPM
    return
end
for iter = 1:60
    mid = 0.5 * (lo + hi);
    if apc_lookup(prop, mid, v_mph, rho_ratio) < thrust_lbf
        lo = mid;
    else
        hi = mid;
    end
end
rpm = hi;
end
