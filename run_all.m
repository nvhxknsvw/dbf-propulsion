%% RUN_ALL  Run every analysis in order. Run from the repo root.
%
%   >> run_all
%
% Works in MATLAB (R2019b or newer) and GNU Octave 7+. No toolboxes.

here = fileparts(mfilename('fullpath'));
cd(here);

scripts = {'check_rig_logs', 'analyze_dynamic_thrust', 'crosscheck_motocalc', 'screen_propellers'};
for k = 1:numel(scripts)
    fprintf('\n==================== %s ====================\n', scripts{k});
    run(fullfile(here, 'scripts', [scripts{k} '.m']));
    cd(here);
end
