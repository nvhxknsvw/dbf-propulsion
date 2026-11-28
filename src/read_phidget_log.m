function log = read_phidget_log(filename)
%READ_PHIDGET_LOG Read a load-cell speed-test log written by the rig laptop.
%
%   log = read_phidget_log('data/rig_logs/2025-12-11/60_mph_001.txt')
%
%   The logger writes a short header (test date, target speed, calibration
%   gain and bias, summary statistics) and then a CSV block:
%       Timestamp (s),Voltage (V),Force (lbs)
%
%   Returns
%     log.file, log.test_date, log.target_mph
%     log.gain, log.bias           calibration used when the file was written
%     log.t_s, log.volts, log.force_lbf   column vectors

fid = fopen(filename, 'r');
if fid < 0
    error('read_phidget_log:fileNotFound', 'Could not open %s', filename);
end

log.file = filename;
log.test_date = '';
log.target_mph = NaN;
log.gain = NaN;
log.bias = NaN;
data = [];
in_data = false;

line = fgetl(fid);
while ischar(line)
    txt = strtrim(line);
    if in_data
        nums = sscanf(txt, '%f,%f,%f')';
        if numel(nums) == 3
            data(end+1, :) = nums; %#ok<AGROW>
        end
    elseif strncmp(txt, 'Test Date:', 10)
        log.test_date = strtrim(txt(11:end));
    elseif strncmp(txt, 'Target Speed:', 13)
        log.target_mph = sscanf(txt(14:end), '%f');
    elseif strncmp(txt, 'Gain:', 5)
        log.gain = sscanf(txt(6:end), '%f');
    elseif strncmp(txt, 'Bias:', 5)
        log.bias = sscanf(txt(6:end), '%f');
    elseif strncmp(txt, 'Timestamp', 9)
        in_data = true;        % everything after this line is CSV data
    end
    line = fgetl(fid);
end
fclose(fid);

if isempty(data)
    data = zeros(0, 3);
end
log.t_s       = data(:, 1);
log.volts     = data(:, 2);
log.force_lbf = data(:, 3);
end
