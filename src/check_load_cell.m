function result = check_load_cell(log, min_std_lbf)
%CHECK_LOAD_CELL Decide whether a load-cell log has usable data.
%
%   result = check_load_cell(log)
%   result = check_load_cell(log, min_std_lbf)
%
%   A running motor on a load cell always shows some noise and vibration.
%   A channel that reads the exact same number for every sample means the
%   bridge is not connected, the wrong channel was opened, or the logger
%   never armed. This check catches that before anyone fits a curve to it.
%
%   Checks
%     - enough samples
%     - force is not flat (standard deviation above min_std_lbf)
%     - calibration was applied (gain = 1 and bias = 0 means the raw bridge
%       voltage was written out as "force")
%
%   result.ok        true if the log can be used
%   result.problems  cell array of plain-English problems found
%   result.n, result.rate_hz, result.std_lbf

if nargin < 2
    min_std_lbf = 0.01;     % a spinning prop is far noisier than this
end

result.n = numel(log.force_lbf);
result.std_lbf = std(log.force_lbf);
if result.n > 1
    result.rate_hz = 1 / mean(diff(log.t_s));
else
    result.rate_hz = NaN;
end
result.problems = {};

if result.n < 10
    result.problems{end+1} = sprintf('only %d samples', result.n);
end
if result.n > 1 && result.std_lbf < min_std_lbf
    result.problems{end+1} = sprintf( ...
        'force is flat (std %.6f lbf, value %.6f): load cell not reading', ...
        result.std_lbf, log.force_lbf(1));
end
if log.gain == 1 && log.bias == 0
    result.problems{end+1} = 'gain = 1 and bias = 0: calibration was never applied';
end

result.ok = isempty(result.problems);
end
