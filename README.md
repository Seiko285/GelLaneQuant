# GelLaneQuant

**Batch, editable SDS-PAGE lane and target-band densitometry for Fiji/ImageJ.**

[简体中文](README.zh-CN.md) | [English macro](macros/GelLaneQuant_V5.1_EN.ijm) | [中文宏](macros/GelLaneQuant_V5.1_CN.ijm)

## Overview
Originally developed for PU9 mutant screening. GelLaneQuant estimates the target band’s fraction of total lane staining intensity. Automatic lane and peak proposals are editable in ROI Manager; no AI model, Python or GPU is required. Both language editions use the same numerical code and English CSV column names.

## Installation
1. Install an up-to-date [Fiji](https://fiji.sc/) (macro declares ImageJ 1.53t or later; minimum version not independently runtime-tested).
2. Download either `.ijm` file from `macros/`. Open via Plugins > Macros > Run, or use Plugins > Macros > Install for a menu entry. You can also place it in the Fiji plugins folder and restart; menu behavior depends on Fiji version.
3. Open an original, unmodified single-plane TIFF or other supported image. Prefer original grayscale data; RGB is converted to 8-bit on a duplicate.

## Workflow
1. Set lane count including any internal marker, and other parameters.
2. Draw a rectangle around all sample lanes; exclude labels and large gaps. Split discontinuous gels into separate analyses.
3. Draw a horizontal search rectangle covering the full thickest target bands.
4. Edit all proposals together: blue `L_` is whole lane, green `B_` is target. In ROI Manager select an entry, drag its rectangle, then **Update**. Do not rename or add entries. Delete either entry in a pair to exclude the entire lane (e.g., marker); a name of M alone does not exclude it. Adjust both rectangles if lane width changes.
5. Click OK in the instruction dialog to validate and calculate. Save Results as CSV and ROI Manager entries as ZIP. Save old ROIs before starting another run.

## Quantification
A duplicate is background-corrected using ImageJ's rolling-ball command (light-background option for dark bands), sign-adjusted and clipped at zero. Column projections propose lane boundaries near expected equal spacing. Smoothed row projections locate the strongest peak in the target search range; consecutive low rows determine proposed boundaries. Final integration uses unsmoothed corrected pixels within the manually saved rectangles. Deleted pairs are excluded by name, retaining original lane indices and BCA alignment.

`Target_Percent = 100 × Target_IntDen / Total_IntDen`.

Optional: `Estimated_Target_mg_mL = Total_Protein_mg_mL × Target_Percent / 100`; `Lysate_uL = reaction_volume_uL × final_target_mg_mL / Estimated_Target_mg_mL`. Enter one BCA value per original lane, with 0 for markers. Leave blank to calculate percentages only.

## Defaults
Lane count 12; background radius 250 px; lane search ±30% of pitch; horizontal/vertical smoothing radii 8/5 px; peak threshold 5%; consecutive low rows 6; padding 3 px. These are starting values, not validated universal settings. Use consistent validated settings across comparable samples.

## Limitations and validation status
- Rectangular ROIs and approximately evenly spaced lanes are assumed for proposals. Review every gel; faint bands can be mistaken for neighboring proteins.
- Gray intensity fraction is not absolute protein purity or concentration. Stain response, co-migration, saturation and background correction can bias estimates. Use unsaturated images, appropriate standards and independent confirmation. No saturation detector is implemented.
- The original V5.0 workflow was used by the developer in Fiji; this release packaging and localized scripts have not been independently GUI-tested. Parameters were moved before selection dialogs as a precaution for a reported macOS focus problem; this is not a confirmed fix.
- The Results table and ROI Manager are shared ImageJ resources; save previous work before clearing or appending. Appending can duplicate samples if rerun.

See [manual test checklist](docs/VALIDATION.md) and [changelog](CHANGELOG.md).

## License and citation
MIT (replace copyright holder placeholder before public release). If using this software in research, cite the repository URL, release tag and commit after publication; no DOI has been assigned. ImageJ/Fiji are separate projects: [macro documentation](https://imagej.net/ij/developer/macro/functions.html).
