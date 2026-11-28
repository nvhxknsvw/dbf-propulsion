%% ANALYZE_DYNAMIC_THRUST  Measured vs predicted thrust from the car-mounted rig
%
% Data: data/report/dynamic_thrust_fig40_digitized.csv
%   The binned curve from the 2026 design report (Figure 40). The rig
%   logged 600+ thrust / current / voltage / airspeed points through the
%   flight controller; that raw log was lost, so this works from the
%   10-bin curve that survived.
%
% What this script does
%   1. Rebuilds the report's "Predicted" line from APC data, to find out
%      exactly what it was (which prop, which RPM, which speed unit).
%   2. Builds a better prediction: the motor and the prop solved together
%      at full throttle, so RPM drops as the prop loads up.
%   3. Compares both predictions with the measured curve.
%
% Run from anywhere:  run('scripts/analyze_dynamic_thrust.m')

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(repo_root, 'src'));
cfg = rig_config(repo_root);

%% Load the surviving test curve
raw = dlmread(cfg.fig40_file, ',', 9, 0);    % skip the 9 comment/header lines
speed    = raw(:, 1);
pred_rpt = raw(:, 2);      % "Predicted" line as published
actual   = raw(:, 3);      % "Actual" (measured) line

%% 1. What was the report's prediction?
% The report text says the test used the 14x14E. Check what each prop can
% actually make, and try both speed units for the axis.
p20 = read_apc_per3(fullfile(cfg.apc_dir, 'PER3_20x13E.dat'));
p14 = read_apc_per3(fullfile(cfg.apc_dir, 'PER3_14x14E.dat'));

apc20_axis_mph = zeros(size(speed));
apc20_axis_fts = zeros(size(speed));
for i = 1:numel(speed)
    apc20_axis_mph(i) = apc_lookup(p20, 8000, speed(i));            % axis read as mph
    apc20_axis_fts(i) = apc_lookup(p20, 8000, speed(i) / 1.46667);  % axis read as ft/s
end
s_mph = compare_curves(pred_rpt, apc20_axis_mph);
s_fts = compare_curves(pred_rpt, apc20_axis_fts);

fprintf('--- 1. Rebuilding the report''s predicted line ---\n');
fprintf('APC 20x13E at 8000 rpm, axis read as mph : RMS difference %.2f lbf\n', s_mph.rms_err);
fprintf('APC 20x13E at 8000 rpm, axis read as ft/s: RMS difference %.2f lbf\n', s_fts.rms_err);
fprintf('Best 14x14E static thrust on this motor  : %.1f lbf (measured static was %.1f lbf)\n', ...
        motor_operating_point(cfg.motor, cfg.batt, p14, 0).thrust_lbf, actual(1));
fprintf(['=> The predicted line is APC''s 20x13E at a fixed 8000 rpm, and the chart''s\n' ...
         '   speed axis is really mph, not ft/s. The thrust levels only fit the 20x13E.\n\n']);

v_mph = speed;   % from here on, treat the axis as mph

%% 2. Motor + prop solved together at full throttle
model = full_throttle_curve(cfg.motor, cfg.batt, p20, v_mph);

%% 3. Compare
s_fixed = compare_curves(actual, pred_rpt);
s_model = compare_curves(actual, model.thrust_lbf);

fprintf('--- 2/3. Measured vs predicted (20x13E, mph) ---\n');
fprintf('%6s %10s %12s %12s %10s %8s\n', 'mph', 'measured', 'fixed-rpm', 'motor-model', 'model A', 'rpm');
for i = 1:numel(v_mph)
    fprintf('%6.0f %10.1f %12.1f %12.1f %10.0f %8.0f\n', v_mph(i), actual(i), ...
            pred_rpt(i), model.thrust_lbf(i), model.I_batt_A(i), model.rpm(i));
end
fprintf('\nFixed 8000 rpm prediction : mean error %+.1f lbf (%+.0f%%), RMS %.1f lbf\n', ...
        s_fixed.mean_err, s_fixed.mean_pct, s_fixed.rms_err);
fprintf('Full-throttle motor model : mean error %+.1f lbf (%+.0f%%), RMS %.1f lbf\n', ...
        s_model.mean_err, s_model.mean_pct, s_model.rms_err);
fprintf(['Note: the model needs about %.0f A static at full throttle, above the\n' ...
         '100 A competition fuse. Current was logged on the rig but did not survive,\n' ...
         'so this cannot be checked against the measurement.\n'], model.I_batt_A(1));

%% Save a results table
if ~exist(cfg.results_dir, 'dir'), mkdir(cfg.results_dir); end
out = [v_mph actual pred_rpt model.thrust_lbf model.I_batt_A model.rpm];
fid = fopen(fullfile(cfg.results_dir, 'dynamic_thrust_comparison.csv'), 'w');
fprintf(fid, 'airspeed_mph,measured_lbf,report_fixed_rpm_lbf,motor_model_lbf,motor_model_batt_A,motor_model_rpm\n');
fprintf(fid, '%.0f,%.1f,%.1f,%.2f,%.1f,%.0f\n', out');
fclose(fid);

%% Plot
f = new_figure();
if ~isempty(f)
    plot(v_mph, actual, 'ko-', 'LineWidth', 1.5); hold on;
    plot(v_mph, pred_rpt, 'b--', 'LineWidth', 1.2);
    plot(v_mph, model.thrust_lbf, 'r-', 'LineWidth', 1.2);
    grid on; xlabel('Airspeed [mph]'); ylabel('Thrust [lbf]');
    lg = legend('Measured (rig)', 'APC 20x13E at fixed 8000 rpm', 'Full-throttle motor + prop model', 'Location', 'northeast');
    set(lg, 'FontSize', 9);
    ylim([0 40]);
    title('Dynamic thrust: Scorpion A-5025-415 + APC 20x13E, 6S');
    if save_plot(f, fullfile(cfg.results_dir, 'dynamic_thrust_comparison.png'))
        fprintf('Plot saved to results/dynamic_thrust_comparison.png\n');
    end
    close(f);
end
