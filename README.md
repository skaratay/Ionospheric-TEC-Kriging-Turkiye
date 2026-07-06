# TEC-Storm-Kriging

GPR-based Ordinary Kriging for spatio-temporal mapping of regional ionospheric TEC perturbations over Türkiye during geomagnetic storms (Solar Cycles 24 and 25).

This repository accompanies the manuscript:

> Karatay, S. et al., "Spatio-Temporal Mapping of Regional Ionospheric TEC Perturbations During Solar Cycles 24 and 25 via GPR-Based Ordinary Kriging over Türkiye," submitted to \*Computers \& Geosciences\*.

## What this code does

For 22 GNSS stations of the Turkish National Permanent GNSS Network (TNPGN-Active), the code:

1. Loads hourly-averaged Total Electron Content (TEC) time series for 14 geomagnetic storm days and one quiet reference day.
2. Computes percentage ΔTEC deviations and z-scores relative to the quiet-day baseline for each station and storm.
3. Detects TEC anomalies using a z-score threshold (|z| > 2.0).
4. Spatially interpolates station-level detection counts and peak z-scores onto a regular grid over Türkiye using Gaussian Process Regression with a Matérn 5/2 kernel (mathematically equivalent to Ordinary Kriging under a stationary covariance assumption).
5. Produces the manuscript's map, correlation, and seasonal-analysis figures, and saves the derived variables to a `.mat` file.

## Repository structure

```
code/
  TEC\_storm\_kriging\_analysis.m   Main analysis script (loads data, runs
                                  detection + kriging, generates all figures)
  ordinary\_krig.m                Standalone GPR/Ordinary Kriging function
                                  used by both the main script and the
                                  quick test below
  quick\_test.m                   Self-contained example that runs
                                  ordinary\_krig.m on small synthetic data
                                  (no dataset download required)
data/
  TEC\_ALL.xlsx                   Storm-day TEC data (one sheet per station)
  TEC\_quiet.xlsx                 Quiet-day reference TEC data
figures\_TSP/                     Output folder for generated figures
                                  (created automatically on first run)
```

## Requirements

* MATLAB (R2020a or later recommended)
* Statistics and Machine Learning Toolbox (`fitrgp`)
* Mapping Toolbox (`axesm`, `geoshow`, `plotm`, `shaperead`, and the
bundled `landareas.shp` coastline data)

No non-MATLAB dependencies are required.

## How to run the full analysis

1. Clone this repository.
2. Make sure `TEC\_ALL.xlsx` and `TEC\_quiet.xlsx` are present in the `data/` folder (see **Data description** below).
3. In MATLAB, `cd` into the `code/` folder (or add both `code/` and `data/` to the MATLAB path).
4. Run:

```matlab
   TEC\_storm\_kriging\_analysis
   ```

5. Figures are written to `figures\_TSP/` (as both displayed figure windows and `.fig` files), and derived variables are saved to `TEC\_TSP\_results.mat` in the working directory.

Runtime is a few minutes on a standard laptop, dominated by the Gaussian Process fits over the full grid for each of the 14 storms.

## Quick test (recommended first step)

To verify your MATLAB environment can run the core interpolation method without downloading or preparing the full dataset:

```matlab
cd code
quick\_test
```

This generates 5 synthetic "station" values at fixed coordinates, interpolates them with `ordinary\_krig.m` onto a coarse grid over Türkiye, checks that the output has the expected size and value range, and plots the resulting surface. Expected output:

```
=== quick\_test: ordinary\_krig smoke test ===
Synthetic stations: 5 points
PASS: ordinary\_krig produced a valid grid of the expected size in 0.XX s.
=== quick\_test complete ===
```

along with a figure window showing the interpolated test surface.

## Data description

* **`TEC\_ALL.xlsx`** — one worksheet per GNSS station (22 sheets, named by station ID: AKLE, ANTL, APK1, ARTV, BIN1, CES1, DEI1, EDIR, EMR2, GEM1, GIRS, HAT2, INE3, ISTN, IZMT, KIS1, MUG1, MUR1, NSY1, SAM1, SILF, SEM1). Each sheet contains 576 rows (2.5-minute resolution over 24 hours) by 14 columns (one per storm day), with one header row.
* **`TEC\_quiet.xlsx`** — a single reference sheet (`07May2022`) with the same 576-row structure, giving quiet-day TEC values for all 22 stations.

TEC values are derived using the IONOLAB-TEC / Reg-Est algorithm (Arıkan et al., 2003, 2004) from dual-frequency GNSS RINEX observations; see the manuscript's Methodology section for full processing details.

## Citation

If you use this code, please cite the manuscript above. The full citation and DOI will be added here upon publication.

## License

MIT License — see `LICENSE`.

## Contact

Assoc. Prof. Dr. Seçil Karatay
Department of Electrical-Electronics Engineering, Kastamonu Üniversitesi, Türkiye
IONOLAB Research Group

