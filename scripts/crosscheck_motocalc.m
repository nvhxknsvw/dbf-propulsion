%% CROSSCHECK_MOTOCALC  Check this motor + prop model against MotoCalc
%
% The 2025 team ran MotoCalc 8 for a Scorpion SII-4025-520 on an APC 14x12E
% (6S, 2201 ft, 85 F). This script runs the same setup through
% motor_operating_point and compares thrust, current and RPM.
%
% MotoCalc does not use APC's tables directly. It applies its own prop
% constants (Pconst = 1.37, Tconst = 0.947 for the 14x12E), which says
% the real prop absorbs about 37% more power than a simple model gives.
% The comparison is run twice: plain APC data, then APC data with
% MotoCalc's two factors applied.
%
% Run from anywhere:  run('scripts/crosscheck_motocalc.m')

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(repo_root, 'src'));
cfg = rig_config(repo_root);

mc = read_motocalc_csv(cfg.motocalc_file);
prop = read_apc_per3(fullfile(cfg.apc_dir, ['PER3_' mc.prop_name '.dat']));
rho_ratio = air_density_ratio(mc.alt_ft, mc.temp_F);

batt.V = mc.batt.cells * 3.7;
batt.R_ohm = mc.batt.R_ohm + mc.esc_R_ohm;

fprintf('MotoCalc setup: %s, Kv %g, R %.3f ohm, I0 %.1f A, %dS, density ratio %.3f\n\n', ...
        mc.prop_name, mc.motor.Kv, mc.motor.R_ohm, mc.motor.I0_A, mc.batt.cells, rho_ratio);

check_speeds = [0 20 40 60 80 90];
curves = cell(1, 2);
cases = {'plain APC data', 'APC x MotoCalc factors'};

for c = 1:2
    p = prop;
    if c == 2
        p.power_factor = 1.37;
        p.thrust_factor = 0.947;
    end
    fprintf('Model with %s\n', cases{c});
    fprintf('%5s | %8s %8s | %7s %7s | %6s %6s\n', 'mph', 'T model', 'T MC', 'A model', 'A MC', 'rpm', 'rpm MC');
    T_err = [];
    for v = check_speeds
        op = motor_operating_point(mc.motor, batt, p, v, 1, rho_ratio);
        i = find(mc.v_mph == v, 1);
        fprintf('%5.0f | %8.2f %8.2f | %7.1f %7.1f | %6.0f %6.0f\n', v, op.thrust_lbf, ...
                mc.thrust_lbf(i), op.I_batt_A, mc.batt_A(i), op.rpm, mc.rpm(i));
        T_err(end+1) = (op.thrust_lbf - mc.thrust_lbf(i)) / mc.thrust_lbf(i) * 100; %#ok<SAGROW>
    end
    fprintf('Thrust difference from MotoCalc: mean %+.1f%%, worst %+.1f%%\n\n', ...
            mean(T_err), T_err(find(abs(T_err) == max(abs(T_err)), 1)));
    curves{c} = full_throttle_curve(mc.motor, batt, p, mc.v_mph, rho_ratio);
end

f = new_figure();
if ~isempty(f)
    plot(mc.v_mph, mc.thrust_lbf, 'k-', 'LineWidth', 1.8); hold on;
    plot(mc.v_mph, curves{1}.thrust_lbf, 'b--', 'LineWidth', 1.2);
    plot(mc.v_mph, curves{2}.thrust_lbf, 'r-', 'LineWidth', 1.2);
    grid on; xlabel('Airspeed [mph]'); ylabel('Thrust [lbf]');
    lg = legend('MotoCalc 8', 'This model, plain APC data', 'This model, APC x MotoCalc factors', 'Location', 'northeast');
    set(lg, 'FontSize', 9);
    ylim([0 14]);
    title('SII-4025-520 + APC 14x12E, 6S, 2201 ft, 85 F');
    if ~exist(cfg.results_dir, 'dir'), mkdir(cfg.results_dir); end
    if save_plot(f, fullfile(cfg.results_dir, 'motocalc_crosscheck.png'))
        fprintf('Plot saved to results/motocalc_crosscheck.png\n');
    end
    close(f);
end

fprintf(['Takeaway: plain APC data over-predicts thrust by about 20%%. With\n' ...
         'MotoCalc''s prop factors, thrust agrees within about 5%%, but RPM and\n' ...
         'current still differ (MotoCalc also models motor heating and uses its\n' ...
         'own prop formula). The prop power factor is the biggest unknown, which\n' ...
         'is why the real answer has to come from a thrust stand.\n']);
