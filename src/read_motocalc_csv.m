function mc = read_motocalc_csv(filename)
%READ_MOTOCALC_CSV Read a MotoCalc 8 "In-flight Analysis" CSV export.
%
%   mc = read_motocalc_csv('data/motocalc/motocalc_SII-4025-520_14x12E.csv')
%
%   Pulls the setup out of the header (motor constants, battery, ESC, field
%   altitude and temperature) and the table of operating points.
%
%   mc.motor.Kv, mc.motor.I0_A, mc.motor.R_ohm
%   mc.batt.cells, mc.batt.R_ohm (pack), mc.esc_R_ohm
%   mc.alt_ft, mc.temp_F, mc.prop_name
%   mc.v_mph, mc.batt_A, mc.motor_V, mc.rpm, mc.thrust_lbf, mc.input_W

txt = fileread(filename);
lines = regexp(txt, '\r?\n', 'split');

mc.v_mph = []; mc.batt_A = []; mc.motor_V = []; mc.rpm = [];
mc.thrust_lbf = []; mc.input_W = [];

for i = 1:numel(lines)
    L = strrep(lines{i}, '"', '');

    tok = regexp(L, '(\d+)ft above Sea Level.*?([\d.]+)inHg,\s*(\d+)', 'tokens', 'once');
    if ~isempty(tok)
        mc.alt_ft = str2double(tok{1});
        mc.temp_F = str2double(tok{3});
    end

    if strncmp(L, 'Motor:', 6)
        tok = regexp(L, '([\d.]+)rpm/V;\s*([\d.]+)A no-load;\s*([\d.]+) Ohms', 'tokens', 'once');
        mc.motor.Kv = str2double(tok{1});
        mc.motor.I0_A = str2double(tok{2});
        mc.motor.R_ohm = str2double(tok{3});
    elseif strncmp(L, 'Battery:', 8)
        tok = regexp(L, '(\d+) cells.*?([\d.]+) Ohms/cell', 'tokens', 'once');
        mc.batt.cells = str2double(tok{1});
        mc.batt.R_ohm = mc.batt.cells * str2double(tok{2});
    elseif strncmp(L, 'Speed Control:', 14)
        tok = regexp(L, '([\d.]+) Ohms', 'tokens', 'once');
        mc.esc_R_ohm = str2double(tok{1});
    elseif strncmp(L, 'Drive System:', 13)
        tok = regexp(L, 'APC\s+(\S+);', 'tokens', 'once');
        mc.prop_name = tok{1};
    end

    % Data rows start with a number, e.g. "0.0,0.0,0.0,84.3,..."
    if ~isempty(regexp(L, '^\d', 'once'))
        f = strsplit(L, ',');
        if numel(f) >= 16
            v = str2double(f(1:16));
            mc.v_mph(end+1, 1)      = v(1);
            mc.batt_A(end+1, 1)     = v(4);
            mc.motor_V(end+1, 1)    = v(6);
            mc.input_W(end+1, 1)    = v(7);
            mc.rpm(end+1, 1)        = v(12);
            mc.thrust_lbf(end+1, 1) = v(13) / 16;     % oz -> lbf
        end
    end
end
end
