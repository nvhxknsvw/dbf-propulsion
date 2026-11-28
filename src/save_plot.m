function saved = save_plot(f, filename)
%SAVE_PLOT Save a figure as PNG in MATLAB or Octave.
%
%   saved = save_plot(f, filename)
%
%   MATLAB uses its normal PNG driver. Octave without a screen (for
%   example on a server) falls back to gnuplot's cairo PNG driver.
%   Returns false, with a note, if no graphics are available at all.

saved = false;
try
    if exist('OCTAVE_VERSION', 'builtin') ~= 0 && strcmp(graphics_toolkit(), 'gnuplot')
        print(f, filename, '-dpngcairo', '-S1200,720');
    else
        print(f, filename, '-dpng', '-r150');
    end
    saved = true;
catch err
    fprintf('(plot not saved: %s)\n', err.message);
end
end
