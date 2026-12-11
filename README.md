# Medical Image Enhancement (MATLAB App Designer)

A classical MATLAB image-processing application and modular toolkit for interactive noise estimation, spatial/frequency filtering, contrast transformation, binary adaptive thresholding, and reproducible synthetic phantom benchmarking.

> **Academic & Clinical Disclaimer:** Originally developed as a first-year Biomedical Engineering academic project at **INTeK** (*Institut National des Technologies et des sciences du Kef*), then refactored for reproducibility and automated validation. This is a classical signal- and image-processing tool—**not** an AI/deep-learning system—and has **not** been clinically validated or approved for diagnostic use.

---

## 1. Objectives & Main Features

Medical imaging modalities (CT, MRI, X-ray, ultrasound) are susceptible to acquisition noise and low contrast. This project provides a structured MATLAB environment to inspect and compare enhancement operations across a 3-stage interactive workflow:

1. **Image Loading & Non-Diagnostic Noise Estimation:** Supports `.dcm` (DICOM), `.png`, `.jpg`/`.jpeg`, `.tif`/`.tiff`, and `.bmp` across `uint8`, `uint16`, `single`, and `double` grayscale or RGB inputs, paired with a heuristic single-image noise estimator (`analyzeNoise`).
2. **Spatial & Frequency Filtering:** Applies validated smoothing, edge-preserving, or texture extraction filters (`Gaussian`, `Median`, `Wiener`, `Low-Pass Butterworth`, `Perona–Malik Anisotropic Diffusion`, and `Gabor Texture`) with configurable UI parameters.
3. **Intensity Transformations & Segmentation:** Applies bounded contrast mappings (`Linear`, `Logarithmic`, `Exponential`, `Gamma`, `Histogram Equalization`) and `Adaptive Thresholding` binary segmentation (`2D logical` output).
4. **Honest Quality Evaluation & Benchmarks:** Separates no-reference perceptual indicators (`BRISQUE`) from reference-dependent metrics (`PSNR`, `SSIM`) and ROI-based Contrast-to-Noise Ratio (`CNR`), alongside deterministic synthetic phantom benchmarks.

---

## 2. Processing Pipeline & Architecture

```mermaid
flowchart LR
    Load["Load Image (.dcm / raster)"] --> Prep["Validate & Normalize [0,1] (prepareImage)"]
    Prep --> Noise["Heuristic Noise Analysis (analyzeNoise)"]
    Prep --> Filter["Stage 2: Filtering / Gabor Feature Map"]
    Filter --> Transform["Stage 3: Intensity Mapping / Adaptive Thresholding"]
    Filter --> Metrics["Quality Metrics (BRISQUE / Ref PSNR-SSIM / ROI CNR)"]
    Transform --> Metrics
```

The GUI layer (`app/MedicalImageEnhancer.mlapp`) delegates image I/O, validation, filtering dispatch, transform dispatch, and metric formatting to pure MATLAB modules under `src/`:

- **State Encapsulation:** All application state lives in private properties inside `MedicalImageEnhancer` (zero `global` workspace variables). Switching images or clicking **Reset Workspace** clears downstream filtered/transformed states cleanly.
- **DICOM Privacy Guard:** `src/gui/loadMedicalImageFile.m` reads pixel data (`dicomread`) and strictly limits optional metadata display to technical attributes (`Modality`, `BitsAllocated`, `PhotometricInterpretation`), never extracting or rendering patient identifiers or institutional names.

---

## 3. Algorithms, Transformations & Metric Boundaries

### Noise Analysis (`src/analysis/analyzeNoise.m`)

- Uses Immerkær's 3×3 residual operator (excluding dilated impulse stencils), local 3×3 median-residual spike isolation, and smooth-patch intensity-vs-variance correlation to estimate noise amplitude (`EstimatedNoiseStd`) and impulse fraction (`ImpulseRatio`).
- Explicitly returns heuristic confidence and uncertainty (`noiseDetails.IsUncertain`, `Notes`). Single-image statistical analysis **is heuristic and is not a clinical diagnosis**; models such as Poisson shot noise vs. speckle cannot be separated definitively without sensor gain metadata.

### Filters (`src/filters/`)

| UI Label | Implementation | Purpose & Scope |
| :--- | :--- | :--- |
| `Gaussian Smoothing` | [`Gaussian.m`](src/filters/Gaussian.m) | Symmetric 2D Gaussian convolution (`sigma`, odd `kernelSize`). |
| `Median (Impulse Noise)` | [`Median.m`](src/filters/Median.m) | Symmetric-padded `medfilt2` (`windowSize`); strong suppression of salt-and-pepper spikes. |
| `Wiener (Local Adaptive)` | [`Wiener.m`](src/filters/Wiener.m) | Adaptive local MSE `wiener2` smoothing (`windowSize`). |
| `Low-Pass Butterworth` | [`LowPassFilter.m`](src/filters/LowPassFilter.m) | Smooth 2D FFT Butterworth low-pass (`cutoff`, `order`) centered for both even and odd dimensions. |
| `Anisotropic Diffusion` | [`anisotropic_diffusion_auto.m`](src/filters/anisotropic_diffusion_auto.m) | 4-neighbor explicit Perona–Malik diffusion (`I(t+1) = I(t) + dt * div(c(|grad(I)|) * grad(I))`) with stability enforcement (`0 < dt <= 0.25`) and MAD-based gradient threshold. |
| `Gabor Texture (Oriented)` | [`GaborFilter.m`](src/filters/GaborFilter.m) | Zero-DC real 2D Gabor bandpass filter (`wavelength`, `orientationDeg`). **Intended for oriented texture/feature extraction—not general-purpose denoising.** |

### Intensity Transformations & Segmentation (`src/transformations/`)

- **Linear Contrast Stretch (`TransformationLinear.m`):** `clip(a*I + b, 0, 1)` (auto `[1%, 99%]` percentile stretch when `a, b` are omitted).
- **Logarithmic (`transformationLogarithmique.m`):** `clip(c * log(1 + I) / log(2), 0, 1)` where scale `c > 0` modulates output contrast directly.
- **Exponential (`TransformationExponential.m`):** `clip(c * (exp(k*I) - 1) / (exp(k) - 1), 0, 1)` (`|k| <= 20`, linear limit as `k -> 0`).
- **Gamma Power-Law (`TransformationGamma.m`):** `clip(c * I^gamma, 0, 1)` (`gamma > 0`, `c > 0`).
- **Histogram Equalization (`applyGuiTransform.m`):** Per-channel `histeq` on `[0, 1]` intensity planes.
- **Adaptive Thresholding (`seuil_adaptatif.m`):** Local mean `adaptthresh` + `imbinarize`, explicitly labeled as a **2D binary segmentation mask** (`logical` output).

### Quality Metrics & Limitations (`src/metrics/`, `src/gui/computeQualityMetrics.m`)

- **PSNR & SSIM:** Computed **only** when an explicit clean ground-truth reference image is supplied (e.g., synthetic phantom verification). Never compares filtered images against the noisy input as ground truth; displays `Unavailable` when no clean reference exists.
- **CNR (`calculateCNR.m`):** Uses `|mean(S) - mean(N)| / sqrt(var(S) + var(N))` strictly with explicit `signalMask` and `noiseMask` logical ROIs (or explicit signal/noise region arrays); displays `Unavailable` when ROI masks are absent.
- **BRISQUE (`safeBrisque.m`):** No-reference perceptual indicator (lower is better), reported as `Unavailable` on constant images, images smaller than `16×16`, or binary segmentation masks. BRISQUE is calibrated on natural-scene statistics and is **not** a definitive measure of diagnostic medical image quality.

---

## 4. Graphical Interface Snapshots (Synthetic Phantoms)

Captured directly from the live `MedicalImageEnhancer` window using programmatic synthetic phantoms (`seed = 42`, non-clinical test data):

| Main UI & Heuristic Noise Estimate | Wiener Filter + Gamma Transform | Perona–Malik Diffusion + Binary Threshold |
| :---: | :---: | :---: |
| ![Main UI and noise analysis](docs/images/01_main_noise_analysis.png) | ![Wiener filter and gamma transform](docs/images/02_filter_and_transform.png) | ![Anisotropic diffusion and adaptive thresholding](docs/images/03_anisotropic_and_thresholding.png) |

---

## 5. Requirements & Execution

### Environment

- **MATLAB:** `R2021a` (tested on `9.10.0.1602886`)
- **Required Toolboxes:**
  - `Image Processing Toolbox` (`v11.3` verified)
  - `Statistics and Machine Learning Toolbox` (`v12.1` verified)

### Installation & Launch

1. Clone or copy the repository to any workstation path.
2. Open MATLAB inside the repository root and run:
   ```matlab
   startup
   app = MedicalImageEnhancer;
   ```
   `startup.m` adds `src/` (recursively), `app/`, and `examples/` relative to its own file location without modifying your global MATLAB `userpath` or saved preferences.

---

## 6. Repository Structure

```text
Medical-Image-Enhancement/
├── app/
│   └── MedicalImageEnhancer.mlapp         # App Designer 3-stage GUI application
├── src/
│   ├── analysis/analyzeNoise.m            # Heuristic noise estimator & uncertainty details
│   ├── filters/                           # Gaussian, Median, Wiener, LowPassFilter, GaborFilter, anisotropic_diffusion_auto
│   ├── transformations/                   # Linear, Logarithmic, Exponential, Gamma, Adaptive Thresholding
│   ├── metrics/calculateCNR.m             # Validated mask/array Contrast-to-Noise Ratio
│   ├── gui/                               # Decoupled file loader, dispatchers, noise & metric formatters
│   └── utils/                             # prepareImage, restoreImageType, safeBrisque
├── examples/
│   ├── generateSyntheticPhantom.m         # Deterministic clean + noisy test phantoms & ROI masks
│   └── benchmarkFilters.m                 # Quantitative PSNR/SSIM/runtime evaluation vs. clean phantom
├── tests/
│   ├── TestMedicalImageEnhancement.m      # Unit tests for types, edge cases, diffusion stability & math
│   ├── TestMedicalImageEnhancerGUI.m      # Interactive matlab.uitest.TestCase & file-loading suite
│   └── runAllTests.m                      # Combined checkcode + full unit/GUI test runner
├── docs/
│   ├── GUI_VALIDATION_REPORT.md           # Automated & scope notes for GUI verification
│   └── images/                            # Genuine synthetic UI captures
├── startup.m                              # Project-relative path setup
├── .gitignore
├── LICENSE
└── README.md
```

---

## 7. Testing & Synthetic Benchmark Results

Run static analysis (`checkcode`), automated tests, and deterministic benchmarks in MATLAB:

```matlab
startup
addpath('tests')
results = runAllTests();
benchmarkFilters(256, 42);
```

- **Static Analysis (`checkcode`):** `0` issues across all `27` project `.m` files (`startup.m`, `src/`, `examples/`, and `tests/`); all function declarations match filenames.
- **Automated Tests (`runAllTests()`):** `17 / 17` passed (`10` core algorithm/metric tests in `TestMedicalImageEnhancement` + `7` `matlab.uitest.TestCase` UI/file-loading tests in `TestMedicalImageEnhancerGUI`, covering grayscale/RGB PNG & JPEG, TIFF, BMP, single/multi-frame synthetic DICOM, constant images, invalid parameters, and workspace resets).
- **MATLAB R2021a Desktop & App Designer Verification (Scripted Automation):** Opened, saved, closed, and reopened `app/MedicalImageEnhancer.mlapp` in MATLAB `R2021a` App Designer, confirming instantiation and persistent connection of all six component callbacks (`chargerButton`, `ResetButton`, `filtrerButton`, `egaliserButton`, `LesfiltresDropDown`, `lestransformationsDropDown`). Scripted Desktop execution (`matlab.uitest.TestCase.forInteractiveUse` with automated selection in the native Windows `uigetfile` dialog) verified loading synthetic `256×256` grayscale PNG images, Gaussian and Median filtering, Linear Contrast Stretch and Adaptive Thresholding transformations, filter/transform dropdown switching, and `Reset Workspace`. *(Automated UI/OS testing; not human-operated manual testing.)*
- **Selected Synthetic Benchmark Highlights (`256×256` phantom, `seed = 42`):**
  - **Gaussian noise (`24.439` dB / `0.2963` SSIM):** `Wiener` (`34.131` dB / `0.9006` SSIM), `Gaussian` (`31.431` dB / `0.8150` SSIM), `AnisoDiffusion` (`27.683` dB / `0.4899` SSIM).
  - **Salt-and-pepper (`17.255` dB / `0.2685` SSIM):** `Median` (`37.899` dB / `0.9920` SSIM).
  - **Poisson (`25.810` dB / `0.4520` SSIM):** `Wiener` (`32.261` dB / `0.8812` SSIM).
  - **Speckle (`25.134` dB / `0.6004` SSIM):** `Gaussian` (`31.679` dB / `0.8843` SSIM).
  - *Note:* `GaborFilter` produces an oriented bandpass texture map (`8.85–9.85` dB) rather than intensity-preserving denoising.

---

## 8. Known Limitations & Future Improvements

- **Automated vs. Human-Operated Manual Testing:** The `17/17` `runAllTests()` suite (including `TestMedicalImageEnhancerGUI` in `-batch`), App Designer save/reopen checks, and the MATLAB `R2021a` Desktop workflow (including the native Windows `uigetfile` file picker) were executed through scripted MATLAB UI and OS dialog automation rather than a human operator manually clicking every control. Human-operated manual testing and live clinical DICOM evaluation were not performed.
- **File-Picker Metric Scope:** Loading arbitrary raster/DICOM files via `Load Image` has no clean ground truth or ROI masks, so reference `PSNR`/`SSIM` and `CNR` stay `Unavailable` unless passed programmatically or via synthetic examples.
- **Future Improvements:** Add interactive ROI rectangle/ellipse drawing on `UIAxes` for user-defined `CNR` computation, add an optional "Load Clean Reference" button for phantom evaluation, and support before/after image export.

---

## 9. License

This project is licensed under the **MIT License** — see [LICENSE](LICENSE).
