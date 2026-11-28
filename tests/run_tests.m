function run_tests()
%RUN_TESTS Quick checks that the tools still give sensible answers.
%
%   >> run_tests          (from the repo root or the tests folder)
%
%   Each test prints PASS or FAIL. Errors out at the end if anything failed,
%   so it can also run in CI:  octave --eval "cd tests; run_tests"

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(repo_root, 'src'));
cfg = rig_config(repo_root);

tests = {
    @() test_apc_reader(cfg)
    @() test_apc_lookup_hits_table(cfg)
    @() test_apc_lookup_scales_with_density(cfg)
    @() test_motor_power_balance(cfg)
    @() test_more_throttle_more_thrust(cfg)
    @() test_bin_by_speed()
    @() test_compare_curves()
    @() test_flat_load_cell_rejected(cfg)
    @() test_noisy_load_cell_accepted()
    @() test_motocalc_reader(cfg)
    @() test_report_prediction_is_mph(cfg)
};

n_fail = 0;
for k = 1:numel(tests)
    name = func2str(tests{k});
    try
        tests{k}();
        fprintf('PASS  %s\n', name);
    catch err
        n_fail = n_fail + 1;
        fprintf('FAIL  %s\n      %s\n', name, err.message);
    end
end
fprintf('\n%d of %d tests passed\n', numel(tests) - n_fail, numel(tests));
if n_fail > 0
    error('run_tests:failed', '%d test(s) failed', n_fail);
end
end

% ---------------------------------------------------------------- tests

function test_apc_reader(cfg)
p = read_apc_per3(fullfile(cfg.apc_dir, 'PER3_14x14E.dat'));
check(strcmp(p.name, '14x14E'), 'name should be 14x14E');
check(p.diam_in == 14 && p.pitch_in == 14, 'diameter and pitch should be 14');
check(numel(p.rpm) == numel(p.block), 'one table per RPM');
check(p.rpm(1) == 1000, 'first table is 1000 rpm');
check(all(diff(p.block(1).v_mph) > 0), 'airspeed increases down each table');
end

function test_apc_lookup_hits_table(cfg)
% At an RPM that has its own table, the lookup must return APC's number
p = read_apc_per3(fullfile(cfg.apc_dir, 'PER3_14x12E.dat'));
k = find(p.rpm == 8000);
for row = [1 10 20]
    [T, P] = apc_lookup(p, 8000, p.block(k).v_mph(row));
    check(abs(T - p.block(k).thrust_lbf(row)) < 0.02 * max(p.block(k).thrust_lbf(row), 0.1), ...
          sprintf('thrust row %d off: %.3f vs %.3f', row, T, p.block(k).thrust_lbf(row)));
    check(abs(P - p.block(k).power_W(row)) < 0.02 * max(p.block(k).power_W(row), 1), ...
          sprintf('power row %d off: %.1f vs %.1f', row, P, p.block(k).power_W(row)));
end
end

function test_apc_lookup_scales_with_density(cfg)
p = read_apc_per3(fullfile(cfg.apc_dir, 'PER3_14x12E.dat'));
T1 = apc_lookup(p, 7500, 30, 1.0);
T2 = apc_lookup(p, 7500, 30, 0.8);
check(abs(T2 / T1 - 0.8) < 1e-9, 'thrust should scale with density');
end

function test_motor_power_balance(cfg)
% At the solved point, shaft power from the motor equals prop power
p = read_apc_per3(fullfile(cfg.apc_dir, 'PER3_14x14E.dat'));
op = motor_operating_point(cfg.motor, cfg.batt, p, 40, 1);
E = op.rpm / cfg.motor.Kv;
P_motor = E * (op.I_motor_A - cfg.motor.I0_A);
check(abs(P_motor - op.P_shaft_W) / op.P_shaft_W < 0.01, ...
      sprintf('power balance off: motor %.1f W vs prop %.1f W', P_motor, op.P_shaft_W));
check(op.rpm < cfg.motor.Kv * cfg.batt.V, 'loaded rpm must be below no-load rpm');
end

function test_more_throttle_more_thrust(cfg)
p = read_apc_per3(fullfile(cfg.apc_dir, 'PER3_14x14E.dat'));
a = motor_operating_point(cfg.motor, cfg.batt, p, 0, 0.6);
b = motor_operating_point(cfg.motor, cfg.batt, p, 0, 1.0);
check(b.thrust_lbf > a.thrust_lbf && b.I_batt_A > a.I_batt_A, ...
      'full throttle should give more thrust and current than 60%');
end

function test_bin_by_speed()
v = [1 2 3 11 12 25];
y = [10 20 30 40 50 60];
b = bin_by_speed(v, y, [0 10 20 30]);
check(isequal(b.count', [3 2 1]), 'bin counts wrong');
check(abs(b.mean(1) - 20) < 1e-12 && abs(b.mean(2) - 45) < 1e-12, 'bin means wrong');
end

function test_compare_curves()
s = compare_curves([9 18 27], [10 20 30]);
check(abs(s.mean_pct + 10) < 1e-9, 'mean percent error should be -10%');
check(abs(s.ratio - 0.9) < 1e-9, 'ratio should be 0.9');
end

function test_flat_load_cell_rejected(cfg)
log = read_phidget_log(fullfile(cfg.rig_log_dir, '60_mph_002.txt'));
check(log.target_mph == 60, 'target speed should be read from the header');
check(numel(log.t_s) == 89, 'should read 89 samples');
r = check_load_cell(log);
check(~r.ok, 'flat, uncalibrated log must be rejected');
end

function test_noisy_load_cell_accepted()
log.t_s = (0:0.25:20)';
log.force_lbf = 10 + 0.3 * sin(7 * log.t_s);
log.volts = log.force_lbf / 1000;
log.gain = 1000; log.bias = 0.05;
r = check_load_cell(log);
check(r.ok, 'a live, calibrated channel should pass');
end

function test_motocalc_reader(cfg)
mc = read_motocalc_csv(cfg.motocalc_file);
check(mc.motor.Kv == 520 && abs(mc.motor.R_ohm - 0.016) < 1e-12, 'motor constants');
check(mc.batt.cells == 6 && strcmp(mc.prop_name, '14x12E'), 'battery and prop');
check(mc.alt_ft == 2201 && mc.temp_F == 85, 'field conditions');
check(abs(mc.thrust_lbf(1) - 160.5/16) < 1e-9, 'static thrust converted from oz');
end

function test_report_prediction_is_mph(cfg)
% The report's predicted line must match APC 20x13E at 8000 rpm in mph
raw = dlmread(cfg.fig40_file, ',', 9, 0);
p = read_apc_per3(fullfile(cfg.apc_dir, 'PER3_20x13E.dat'));
apc = arrayfun(@(v) apc_lookup(p, 8000, v), raw(:, 1));
s = compare_curves(raw(:, 2), apc);
check(s.rms_err < 1.0, sprintf('expected a close match, RMS %.2f lbf', s.rms_err));
end

% ---------------------------------------------------------------- helper

function check(cond, msg)
if ~cond
    error('check:failed', '%s', msg);
end
end
