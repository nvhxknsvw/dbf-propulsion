function cfg = rig_config(repo_root)
%RIG_CONFIG Every hardware number and file path in one place.
%
%   cfg = rig_config(repo_root)
%
%   Change a number here and every script picks it up. Sources are noted
%   next to each value; "assumed" means nobody measured it.

% Files (absolute, so scripts work from any folder)
if nargin < 1
    repo_root = fileparts(fileparts(mfilename('fullpath')));
end
cfg.apc_dir       = fullfile(repo_root, 'data', 'apc');
cfg.fig40_file    = fullfile(repo_root, 'data', 'report', 'dynamic_thrust_fig40_digitized.csv');
cfg.rig_log_dir   = fullfile(repo_root, 'data', 'rig_logs', '2025-12-11');
cfg.motocalc_file = fullfile(repo_root, 'data', 'motocalc', 'motocalc_SII-4025-520_14x12E.csv');
cfg.results_dir   = fullfile(repo_root, 'results');

% 2026 competition motor: Scorpion A-5025-415 (Scorpion published specs)
cfg.motor.name  = 'Scorpion A-5025-415';
cfg.motor.Kv    = 415;        % rpm/V
cfg.motor.R_ohm = 0.00545;    % winding resistance
cfg.motor.I0_A  = 2.15;       % no-load current (listed at 20 V)

% 6S LiPo under load
cfg.batt.V      = 22.2;       % 3.7 V/cell nominal
cfg.batt.R_ohm  = 0.020;      % pack + leads + fuse + ESC, assumed
cfg.batt.capacity_mAh = 4500;

% Speed controller
cfg.esc_A       = 120;        % Scorpion Tribunus 120 A continuous

% Competition limits (AIAA DBF rules)
cfg.fuse_A      = 100;        % maximum fuse rating
cfg.max_static_A = 90;        % team rule: stay 10 A under the fuse
end
