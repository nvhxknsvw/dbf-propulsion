%% SCREEN_PROPELLERS  Which APC props work on the A-5025-415 under the 100 A fuse?
%
% Runs every APC table in data/apc through the motor model at full
% throttle, then checks the fuse limit, take-off thrust, thrust at speed
% and APC's RPM limit. Ends with the rule-of-thumb sizing checks for the
% best candidate.
%
% Run from anywhere:  run('scripts/screen_propellers.m')

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(repo_root, 'src'));
cfg = rig_config(repo_root);

files = dir(fullfile(cfg.apc_dir, 'PER3_*.dat'));
props = cell(1, numel(files));
for k = 1:numel(files)
    props{k} = read_apc_per3(fullfile(cfg.apc_dir, files(k).name));
end

% Mission numbers (2026 aircraft, light payload mission)
limits.max_current_A   = cfg.max_static_A;
limits.min_static_lbf  = 0.45 * 7.0;    % T/W 0.45 at ~7 lb take-off weight
limits.cruise_mph      = 90;            % high-speed lap target
limits.cruise_drag_lbf = 3.0;           % rough drag at 90 mph, assumed
limits.apc_rpm_const   = 150000;        % APC thin-electric limit, rpm * in

res = screen_props(cfg.motor, cfg.batt, props, limits);

fprintf('Motor: %s on 6S, full throttle, fresh pack\n\n', cfg.motor.name);
fprintf('%-8s %9s %8s %8s %9s %10s  %s\n', 'prop', 'static T', 'static A', 'rpm', 'rpm lim', 'T @ 90mph', 'result');
for k = 1:numel(res)
    r = res(k);
    fprintf('%-8s %9.1f %8.0f %8.0f %9.0f %10.1f  %s\n', r.name, r.static_lbf, ...
            r.static_A, r.static_rpm, r.rpm_limit, r.cruise_lbf, r.reason);
end

% Sizing checks on the passing prop with the most thrust at speed
passing = res([res.pass]);
if isempty(passing)
    fprintf('\nNo prop passed every check.\n');
else
    [~, best] = max([passing.cruise_lbf]);
    pick = passing(best);
    p = props{strcmp(cellfun(@(q) q.name, props, 'UniformOutput', false), pick.name)};
    op0 = motor_operating_point(cfg.motor, cfg.batt, p, 0);
    chk = sizing_checks(op0, pick.rpm_needed, cfg.motor, cfg.batt, cfg.esc_A, 2400, cfg.batt.capacity_mAh);
    fprintf('\nSizing checks for %s:\n', pick.name);
    if chk.burst_ok, burst_txt = 'OK'; else, burst_txt = 'NOT OK'; end
    fprintf('  burst power needed %.0f W vs 2400 W continuous rating -> %s\n', ...
            chk.burst_needed_W, burst_txt);
    fprintf('  holding %g mph needs %.0f rpm -> Kv needed %.0f (motor is %d)\n', ...
            limits.cruise_mph, pick.rpm_needed, chk.kv_needed, chk.kv_actual);
    fprintf('  ESC margin %.2f (want at least 1.2)\n', chk.esc_margin);
    fprintf('  battery needs at least %.0fC\n', chk.min_C);
end

