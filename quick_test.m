%% ============================================================
%  quick_test.m
%
%  Minimal example / smoke test for ordinary_krig.m
%
%  Purpose:
%    Verifies that the Ordinary Kriging (GPR-based) interpolation
%    function used in the main analysis (TEC_storm_kriging_analysis.m)
%    runs correctly and produces output of the expected size, WITHOUT
%    requiring the full GNSS TEC dataset (TEC_ALL.xlsx / TEC_quiet.xlsx).
%
%    Instead, it generates a small synthetic set of "station" values at
%    known coordinates and interpolates them onto a grid covering
%    Turkiye, exactly as done in the main script.
%
%  How to run:
%    1. Open MATLAB.
%    2. cd into the "code" folder of this repository.
%    3. Run:  quick_test
%    4. Expected console output: "PASS: ordinary_krig produced a valid
%       grid of the expected size in <t> seconds." and a figure window
%       showing the interpolated synthetic surface.
%
%  Requirements:
%    - MATLAB (R2020a or later recommended)
%    - Statistics and Machine Learning Toolbox (for fitrgp)
%% ============================================================

clear; clc; close all;

fprintf('=== quick_test: ordinary_krig smoke test ===\n');

%% 1. Synthetic "stations" (5 points, roughly spread over Turkiye)
station_lons = [29.0; 32.5; 35.0; 38.5; 41.0];
station_lats = [41.0; 39.5; 37.5; 38.0; 40.5];
station_vals = [1.2; 3.4; 5.6; 2.1; 4.0];   % e.g. a mock peak z-score

fprintf('Synthetic stations: %d points\n', numel(station_lons));

%% 2. Prediction grid (same convention as the main script)
GRID_F = 0.5;   % coarser than main script (0.1) for a fast test
[lon_f, lat_f] = meshgrid(25.0:GRID_F:45.0, 35.0:GRID_F:42.5);

%% 3. Run the kriging function and time it
t0 = tic;
Z = ordinary_krig(station_lons, station_lats, station_vals, ...
                   lon_f, lat_f, 0, 6);
elapsed = toc(t0);

%% 4. Basic checks
assert(isequal(size(Z), size(lon_f)), ...
    'FAIL: output grid size does not match input grid size.');
assert(any(~isnan(Z(:))), ...
    'FAIL: output grid is entirely NaN.');
assert(all(Z(~isnan(Z)) >= 0 & Z(~isnan(Z)) <= 6), ...
    'FAIL: output values fall outside the specified [vmin,vmax] bounds.');

fprintf('PASS: ordinary_krig produced a valid grid of the expected size in %.2f s.\n', elapsed);

%% 5. Visual check
figure('Color','w','Name','quick_test_output');
pcolor(lon_f, lat_f, Z); shading interp; colorbar;
hold on;
scatter(station_lons, station_lats, 60, station_vals, 'filled', 'MarkerEdgeColor','k');
title('quick\_test: synthetic Ordinary Kriging surface');
xlabel('Longitude'); ylabel('Latitude');

fprintf('=== quick_test complete ===\n');
