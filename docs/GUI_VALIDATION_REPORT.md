# GUI Validation Report — `MedicalImageEnhancer.mlapp`

**Environment:** `MATLAB 9.10.0.1602886 (R2021a)`, Image Processing Toolbox `11.3`, Statistics and Machine Learning Toolbox `12.1`

**App Archive:** `app/MedicalImageEnhancer.mlapp` (refactored via App Designer `MLAPPDeserializer` / `MLAPPSerializer`)

## Automated UI Verification (`tests/TestMedicalImageEnhancerGUI.m`)

Executed under MATLAB `R2021a` `-batch` (`Swing enabled = 1`) using `matlab.uitest.TestCase` (`choose`, `press`) against the live `uifigure` instance:

| Test Method | Verified Behavior | Result |
| :--- | :--- | :---: |
| `testAppInstantiationAndStartupPaths` | `MedicalImageEnhancer()` instantiates with valid `UIFigure`; `startup()` adds project-relative paths without altering `userpath`; no duplicate dropdown items; `'Exponential'` present; zero `global` workspace variables. | **PASS** |
| `testEmptyImageCallbacksSafe` | Pressing **Apply Filter** (`filtrerButton`) or **Apply Transform** (`egaliserButton`) before loading an image sets `LastError` cleanly without crashing. | **PASS** |
| `testFileLoadingAndErrorHandling` | `loadMedicalImageFile` loads grayscale & RGB `.png`/`.jpg`, `.tif`, `.bmp`, constant `32x32` `.png`, tiny `2x2` `.png`, and synthetic single/multi-frame `.dcm` files while rejecting patient/institution DICOM metadata, unsupported extensions, missing files, and corrupt image data. | **PASS** |
| `testFilterSelectionAndMetricsViaUI` | Interactive dropdown selection + button press across all 7 filter options (`None`, `Gaussian Smoothing`, `Median`, `Wiener`, `Low-Pass Butterworth`, `Anisotropic Diffusion`, `Gabor Texture`); confirms Reference PSNR/SSIM and CNR report `Unavailable` when no clean ground truth / ROI masks are supplied, and populate only when explicitly supplied (withheld for Gabor texture output). | **PASS** |
| `testTransformSelectionAndBinaryThresholdViaUI` | Interactive selection + execution across all 7 options (`None`, `Linear Contrast Stretch`, `Logarithmic`, `Exponential`, `Gamma`, `Histogram Equalization`, `Adaptive Thresholding (Binary)`); confirms 2D `logical` segmentation output and `'N/A for binary segmentation output'` BRISQUE indicator. | **PASS** |
| `testInvalidParametersViaUI` | Negative Gaussian `sigma`, unstable Perona-Malik `dt = 0.50`, and out-of-range threshold sensitivity `1.8` report `LastError` without unhandled exceptions. | **PASS** |
| `testConstantImageAndResetOnImageSwitch` | Handles constant `0.5` images (`Uniforme` heuristic, `BRISQUE` unavailable); resets downstream axes/state when switching images or pressing `ResetButton`. | **PASS** |

## Scope Boundaries (What Was Not Exercised Interactively)

- **Interactive `uigetfile` Native OS Picker & Live Desktop App Designer Canvas:** In `-batch` mode (`usejava('desktop') == 0`), the OS `uigetfile` modal dialog (`chargerButton`) and interactive mouse drag inside the MATLAB App Designer IDE window were not opened interactively; file loading logic (`loadMedicalImageFile`) and `.mlapp` structural loading (`appdesigner.internal.application.loadApp`) were both verified programmatically instead.
- **Live Clinical DICOM Rendering in Visual Desktop:** Only synthetic test images were rendered through UI tests; clinical datasets remain intentionally excluded from this repository.
