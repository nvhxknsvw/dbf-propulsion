function stats = compare_curves(measured, predicted)
%COMPARE_CURVES Error statistics between a measured and a predicted curve.
%
%   stats = compare_curves(measured, predicted)
%
%   Both inputs are vectors at the same airspeeds. Error is
%   measured - predicted, so a negative number means the hardware made
%   less than the model said.
%
%   stats.mean_err, stats.rms_err, stats.max_abs_err  (same units as input)
%   stats.mean_pct    mean of (measured - predicted) / predicted * 100
%   stats.ratio       mean of measured ./ predicted (a single "correction
%                     factor" you could apply to the model)

measured = measured(:);
predicted = predicted(:);
ok = ~isnan(measured) & ~isnan(predicted) & predicted ~= 0;
e = measured(ok) - predicted(ok);

stats.n           = sum(ok);
stats.mean_err    = mean(e);
stats.rms_err     = sqrt(mean(e.^2));
stats.max_abs_err = max(abs(e));
stats.mean_pct    = mean(e ./ predicted(ok)) * 100;
stats.ratio       = mean(measured(ok) ./ predicted(ok));
end
