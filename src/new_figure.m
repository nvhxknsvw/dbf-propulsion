function f = new_figure()
%NEW_FIGURE Open an invisible figure that works in MATLAB and in Octave.
%
%   f = new_figure()   returns [] if this Octave install has no graphics.

f = [];
if exist('OCTAVE_VERSION', 'builtin') ~= 0
    kits = available_graphics_toolkits();
    if isempty(kits)
        fprintf('(no graphics toolkit: plot skipped)\n');
        return
    end
    if isempty(getenv('DISPLAY')) && any(strcmp(kits, 'gnuplot'))
        warning('off', 'Octave:gnuplot-graphics');
        graphics_toolkit('gnuplot');      % works without a screen
    end
end
f = figure('visible', 'off');
end
