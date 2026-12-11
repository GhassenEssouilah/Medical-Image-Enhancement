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

## MATLAB R2021a Desktop & File-Picker Verification (Scripted Automation)

Executed in a live MATLAB `R2021a` Desktop session (`desktop('-inuse') == 1`, `usejava('desktop') == 1`) after reconnecting and saving all six component callbacks in App Designer:

- **App Designer Persistence & Callback Wiring:** Opening, saving, closing, and reopening `app/MedicalImageEnhancer.mlapp` in App Designer preserved all six connections (`chargerButton.ButtonPushedFcn -> charger`, `ResetButton.ButtonPushedFcn -> ResetButtonPushed`, `filtrerButton.ButtonPushedFcn -> filtrerButtonPushed`, `egaliserButton.ButtonPushedFcn -> egaliserButtonPushed`, `LesfiltresDropDown.ValueChangedFcn -> LesfiltresDropDownValueChanged`, `lestransformationsDropDown.ValueChangedFcn -> lestransformationsDropDownValueChanged`) on newly instantiated `MedicalImageEnhancer` objects.
- **Native File Picker & Workflow (`matlab.uitest.TestCase.forInteractiveUse` + Win32 Dialog Automation):**
  - Clicking **Load Image (.dcm / raster)** (`chargerButton`) opened the native Windows `#32770` `uigetfile` modal (`Select a Medical Image`) and loaded synthetic `256x256` `uint8` grayscale PNG phantoms.
  - Verified Gaussian filtering, Linear Contrast Stretch transformation, **Reset Workspace** (`ResetButton`), filter/transform dropdown switching (`Median`, `Anisotropic Diffusion`, `Gamma`, `Adaptive Thresholding`), and chained Median + Adaptive Thresholding execution.
- **Static Analysis & Suite Re-run:** `checkcode` reported `0` issues across all `27` `.m` files and `tests/runAllTests.m` passed `17 / 17` tests.

## Scope Boundaries

- **Automated UI Testing vs. Human-Operated Manual Testing:** Both the `-batch` `matlab.uitest.TestCase` suite and the MATLAB `R2021a` Desktop / `uigetfile` end-to-end checks were driven via scripted UI and OS dialog automation rather than a human operator manually clicking every control with a physical mouse.
- **Live Clinical DICOM Rendering in Visual Desktop:** Only synthetic test images were rendered through UI tests; clinical datasets remain intentionally excluded from this repository.
