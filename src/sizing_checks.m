function chk = sizing_checks(static_op, cruise_rpm, motor, batt, esc_A, burst_rating_W, capacity_mAh)
%SIZING_CHECKS Rule-of-thumb motor, ESC and battery checks.
%
%   chk = sizing_checks(static_op, cruise_rpm, motor, batt, esc_A, ...
%                       burst_rating_W, capacity_mAh)
%
%   These are the hand checks from the Virginia Tech RC/DBF propulsion
%   selection guide, applied to the model's full-throttle static point:
%
%     burst power needed = 1.2 * static shaft power / 0.72
%         (20% margin; 0.72 = assumed motor * ESC efficiency)
%     Kv needed          = cruise RPM / (loaded voltage * 0.8)
%         (0.8 = ESC voltage utilization)
%     ESC margin         = ESC rating / max current   (want 1.2 to 1.5)
%     minimum C rating   = max current / capacity in Ah
%
%   static_op  output of motor_operating_point at 0 mph, full throttle

chk.burst_needed_W   = 1.2 * static_op.P_shaft_W / 0.72;
chk.burst_rating_W   = burst_rating_W;
chk.burst_ok         = chk.burst_needed_W <= burst_rating_W;

chk.kv_needed        = cruise_rpm / (batt.V * 0.8);
chk.kv_actual        = motor.Kv;

chk.esc_margin       = esc_A / static_op.I_batt_A;
chk.esc_ok           = chk.esc_margin >= 1.2;

chk.min_C            = static_op.I_batt_A / (capacity_mAh / 1000);
end
