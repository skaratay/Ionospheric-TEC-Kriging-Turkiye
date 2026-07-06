function Z = ordinary_krig(lons,lats,vals,lon_f,lat_f,vmin,vmax)
%ORDINARY_KRIG  Gaussian Process Regression (Ordinary Kriging).
%   Z = ORDINARY_KRIG(LONS,LATS,VALS,LON_F,LAT_F,VMIN,VMAX)
%
%   Interpolates scattered station values VALS at coordinates (LONS,LATS)
%   onto a regular grid (LON_F,LAT_F) using Gaussian Process Regression
%   (MATLAB's fitrgp), which is mathematically equivalent to Ordinary
%   Kriging under a stationary covariance assumption. A Matern 5/2 kernel
%   is used by default; if fitting with this kernel fails (e.g. due to
%   numerical issues with very few points), the function falls back to a
%   squared-exponential kernel.
%
%   Inputs:
%       lons, lats   - column/row vectors of station longitudes/latitudes
%       vals         - vector of observed values at each station (NaNs
%                      and Infs are automatically excluded)
%       lon_f, lat_f - meshgrid matrices defining the prediction grid
%       vmin, vmax   - lower/upper bounds used to clip the predicted
%                      surface (for display/colormap consistency)
%
%   Output:
%       Z            - interpolated surface, same size as lon_f/lat_f
%
%   Requires the Statistics and Machine Learning Toolbox (fitrgp).
%
%   Used in: Karatay, S. et al., "Spatio-Temporal Mapping of Regional
%   Ionospheric TEC Perturbations During Solar Cycles 24 and 25 via
%   GPR-Based Ordinary Kriging over Turkiye", Computers & Geosciences.

    valid = ~isnan(vals) & ~isinf(vals);
    if sum(valid) < 5
        Z = NaN(size(lon_f));
        return
    end
    X = [lons(valid) lats(valid)];
    Y = vals(valid);
    try
        mdl = fitrgp(X, Y, ...
                     'KernelFunction','matern52', ...
                     'BasisFunction','constant', ...
                     'FitMethod','exact', ...
                     'PredictMethod','exact', ...
                     'KernelParameters',[5.0, std(Y)+eps], ...
                     'Standardize',true);
    catch
        mdl = fitrgp(X, Y, ...
                     'KernelFunction','squaredexponential', ...
                     'BasisFunction','constant', ...
                     'Standardize',true);
    end
    Xpred = [lon_f(:) lat_f(:)];
    [Z_vec,~] = predict(mdl, Xpred);
    Z = reshape(Z_vec, size(lon_f));
    Z(Z < vmin) = vmin;
    Z(Z > vmax) = vmax;
end
