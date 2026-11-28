function ratio = air_density_ratio(alt_ft, temp_F)
%AIR_DENSITY_RATIO Air density divided by sea-level standard (1.225 kg/m^3).
%
%   ratio = air_density_ratio(alt_ft, temp_F)
%
%   Pressure comes from the standard atmosphere at the field altitude, and
%   the temperature is the actual air temperature. A hot day at a high
%   field (like Tucson) can be 10-15% thinner than sea level, and thrust
%   and power scale directly with density.

h = alt_ft * 0.3048;                                  % m
p = 101325 * (1 - 2.25577e-5 * h)^5.25588;            % Pa (ISA)
T = (temp_F - 32) * 5/9 + 273.15;                     % K
rho = p / (287.05 * T);                               % kg/m^3
ratio = rho / 1.225;
end
