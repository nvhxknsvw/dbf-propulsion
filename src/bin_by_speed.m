function bins = bin_by_speed(v_mph, y, edges)
%BIN_BY_SPEED Average a noisy signal in airspeed bins.
%
%   bins = bin_by_speed(v_mph, y, edges)
%
%   During a car run the airspeed sweeps up and down, so the raw log is a
%   cloud of (airspeed, thrust) points. Binning turns that cloud into one
%   curve with an error bar per bin, which is what gets compared to the
%   prediction. Points outside the edges are dropped.
%
%   bins.center, bins.mean, bins.std, bins.count   (one entry per bin)

nb = numel(edges) - 1;
bins.center = zeros(nb, 1);
bins.mean   = NaN(nb, 1);
bins.std    = NaN(nb, 1);
bins.count  = zeros(nb, 1);

for k = 1:nb
    bins.center(k) = 0.5 * (edges(k) + edges(k+1));
    if k < nb
        in = v_mph >= edges(k) & v_mph < edges(k+1);
    else
        in = v_mph >= edges(k) & v_mph <= edges(k+1);   % include last edge
    end
    bins.count(k) = sum(in);
    if bins.count(k) > 0
        bins.mean(k) = mean(y(in));
        bins.std(k)  = std(y(in));
    end
end
end
