function prop = read_apc_per3(filename)
%READ_APC_PER3 Read an APC propeller performance file (PER3_*.dat).
%
%   prop = read_apc_per3('data/apc/PER3_14x14E.dat')
%
%   APC publishes one table per RPM (1000, 2000, ... rpm). Each row of a
%   table is one airspeed. This function keeps the columns we need:
%
%     prop.name          e.g. '14x14E'
%     prop.diam_in       propeller diameter [in]
%     prop.pitch_in      propeller pitch [in]
%     prop.rpm           RPM of each table, 1 x N
%     prop.block(k)      struct with v_mph, J, Ct, Cp, thrust_lbf, power_W
%
%   APC data is for sea-level standard air (rho = 1.225 kg/m^3).

fid = fopen(filename, 'r');
if fid < 0
    error('read_apc_per3:fileNotFound', 'Could not open %s', filename);
end

prop.name = '';
prop.rpm = [];
prop.block = struct('v_mph', {}, 'J', {}, 'Ct', {}, 'Cp', {}, ...
                    'thrust_lbf', {}, 'power_W', {});
rows = [];

line = fgetl(fid);
while ischar(line)
    txt = strtrim(line);

    % The first non-empty line holds the prop name, e.g. "14x14E   (14x14E.dat)"
    if isempty(prop.name) && ~isempty(txt)
        parts = strsplit(txt);
        prop.name = parts{1};
    end

    if ~isempty(strfind(txt, 'PROP RPM ='))
        % Starting a new RPM table: save the previous one first
        prop = save_block(prop, rows);
        rows = [];
        prop.rpm(end+1) = sscanf(txt(strfind(txt, '=')+1:end), '%f');
    elseif ~isempty(prop.rpm)
        nums = sscanf(txt, '%f')';
        % A data row has 15 numbers: V J Pe Ct Cp PWR(hp) Q(in-lbf) T(lbf) PWR(W) ...
        if numel(nums) == 15
            rows(end+1, :) = nums; %#ok<AGROW>
        end
    end
    line = fgetl(fid);
end
fclose(fid);
prop = save_block(prop, rows);

% Diameter and pitch from the name, e.g. '14x14E' -> 14 and 14
tok = regexp(prop.name, '^([\d.]+)x([\d.]+)', 'tokens', 'once');
prop.diam_in = str2double(tok{1});
prop.pitch_in = str2double(tok{2});
end

function prop = save_block(prop, rows)
% Store one RPM table (only once it has rows)
if isempty(rows)
    return
end
k = numel(prop.block) + 1;
prop.block(k).v_mph      = rows(:, 1);
prop.block(k).J          = rows(:, 2);
prop.block(k).Ct         = rows(:, 4);
prop.block(k).Cp         = rows(:, 5);
prop.block(k).thrust_lbf = rows(:, 8);
prop.block(k).power_W    = rows(:, 9);
end
