%% CHECK_RIG_LOGS  Sanity-check the load-cell logs from the 11 Dec 2025 car runs
%
% The rig laptop wrote one text file per run (target speed in the name).
% Before reducing any run, make sure the load cell was actually reading.
%
% Run from anywhere:  run('scripts/check_rig_logs.m')

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(repo_root, 'src'));
cfg = rig_config(repo_root);

files = dir(fullfile(cfg.rig_log_dir, '*.txt'));
fprintf('%-16s %8s %8s %8s %8s  %s\n', 'file', 'target', 'samples', 'rate Hz', 'std lbf', 'result');

for k = 1:numel(files)
    log = read_phidget_log(fullfile(cfg.rig_log_dir, files(k).name));
    chk = check_load_cell(log);
    if chk.ok
        verdict = 'OK';
    else
        verdict = ['REJECT: ' strjoin(chk.problems, '; ')];
    end
    fprintf('%-16s %6.0f %8d %8.1f %8.5f  %s\n', files(k).name, log.target_mph, ...
            chk.n, chk.rate_hz, chk.std_lbf, verdict);
end

fprintf(['\nAll three runs from this session read a constant -0.000029 with gain 1\n' ...
         'and bias 0, so the bridge input was never live and no calibration was\n' ...
         'loaded. These runs cannot be used for thrust. The fix before the next\n' ...
         'session: hang a known weight on the load cell, confirm the reading\n' ...
         'moves, then set gain and bias from a two-point calibration.\n']);
