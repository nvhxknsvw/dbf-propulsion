function [thrust_lbf, power_W, Ct, Cp] = apc_lookup(prop, rpm, v_mph, rho_ratio)
%APC_LOOKUP Thrust and absorbed power of an APC prop at any RPM and airspeed.
%
%   [T, P] = apc_lookup(prop, rpm, v_mph)
%   [T, P] = apc_lookup(prop, rpm, v_mph, rho_ratio)
%
%   prop       struct from read_apc_per3
%   rpm        propeller speed [rev/min] (scalar)
%   v_mph      airspeed [mph] (scalar)
%   rho_ratio  air density / sea-level density (default 1). Use
%              air_density_ratio() for a hot day or a high field.
%
%   Method: compute the advance ratio J = V/(n*D), read Ct(J) and Cp(J)
%   from the two APC tables on either side of this RPM, blend them
%   linearly in RPM, then scale back up:
%       T = Ct * rho * n^2 * D^4        P = Cp * rho * n^3 * D^5
%   Working in coefficients (instead of interpolating pounds directly)
%   keeps the n^2 and n^3 scaling right between the 1000-rpm table steps.
%   Past the end of APC's table (prop windmilling) thrust and power are 0.
%
%   Optional correction factors: if prop.power_factor or prop.thrust_factor
%   exist they multiply the APC numbers. Real props usually absorb more
%   power than APC's simulation says (MotoCalc's own APC 14x12E entry uses
%   Pconst = 1.37 and Tconst = 0.947), so these let you calibrate the
%   model to test data. Both default to 1.

if nargin < 4
    rho_ratio = 1;
end

RHO_SL = 1.225;                      % kg/m^3, APC's standard air
D = prop.diam_in * 0.0254;           % m
n = rpm / 60;                        % rev/s
V = v_mph * 0.44704;                 % m/s

if n <= 0
    thrust_lbf = 0; power_W = 0; Ct = 0; Cp = 0;
    return
end
J = V / (n * D);

% Find the two RPM tables that bracket this RPM (clamp at the ends)
rpms = prop.rpm;
if rpm <= rpms(1)
    k1 = 1; k2 = 1; w = 0;
elseif rpm >= rpms(end)
    k1 = numel(rpms); k2 = k1; w = 0;
else
    k1 = find(rpms <= rpm, 1, 'last');
    k2 = k1 + 1;
    w = (rpm - rpms(k1)) / (rpms(k2) - rpms(k1));
end

[Ct1, Cp1] = coeffs_at_J(prop.block(k1), J);
[Ct2, Cp2] = coeffs_at_J(prop.block(k2), J);
Ct = (1 - w) * Ct1 + w * Ct2;
Cp = (1 - w) * Cp1 + w * Cp2;

rho = RHO_SL * rho_ratio;
thrust_N = Ct * rho * n^2 * D^4;
power_W  = Cp * rho * n^3 * D^5;
thrust_lbf = thrust_N / 4.44822;

if isfield(prop, 'power_factor'),  power_W    = power_W * prop.power_factor;     end
if isfield(prop, 'thrust_factor'), thrust_lbf = thrust_lbf * prop.thrust_factor; end
end

function [Ct, Cp] = coeffs_at_J(block, J)
% Linear interpolation of one APC table in advance ratio
if J > block.J(end)
    Ct = 0; Cp = 0;          % beyond the table: prop is unloaded
    return
end
Ct = interp1(block.J, block.Ct, J, 'linear');
Cp = interp1(block.J, block.Cp, J, 'linear');
Ct = max(Ct, 0);
Cp = max(Cp, 0);
end
