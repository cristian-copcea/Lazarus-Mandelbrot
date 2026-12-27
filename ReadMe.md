# Lazarus Mandelbrot & Julia Deep-Zoom Explorer

A high-performance, multi-threaded **Mandelbrot and Julia set fractal renderer** written in pure Object Pascal (Free Pascal / Lazarus) with **zero external dependencies**.

Designed for interactive deep-zoom exploration up to **~10⁶⁰ magnification**, it combines custom **256-bit Quad-Double (`TQDouble`) arithmetic**, **Perturbation Theory with 3-Term Series Approximation**, **3×3 Adaptive Edge-Only Supersampling (SSAA)**, **Distance Estimator (DEM) Filament Highlighting**, and **real-time cached post-processing**.

---

## Key Features

### 1. Deep-Zoom Numerical Engine (Up to `~10⁶⁰`)
* **256-Bit Quad-Double (`TQDouble`) Precision:** Built from scratch using error-free floating-point primitives (`QuickTwoSum`, `TwoSum`, `TwoProd`, `QDRenorm`), providing **212 bits of significand (~63 decimal digits)** across four IEEE-754 `Double` limbs (`x0..x3`).
* **Perturbation Theory + 3-Term Series Approximation:**
  * **Mandelbrot:** Computes a single 256-bit reference orbit at the viewport center and skips early iterations using a 3-term Taylor polynomial ($\Delta z_n \approx A_n \delta + B_n \delta^2 + C_n \delta^3$) with exponent-overflow guards (`1e150`), evaluating pixels in native hardware 64-bit `Double` deltas.
  * **Julia:** Samples a 5×5 viewport grid in 256-bit `TQDouble` to select the longest-surviving reference orbit, tracks Taylor series skipping, and seamlessly hands off remaining iterations past `MaxRefIter` to native 64-bit `Double`.
* **Pauldelbrot Glitch Detection & Exact Fallback:** Automatically detects potential precision loss near critical points (`|z| ≈ 0`) and falls back per-pixel to full 256-bit `TQDouble` iteration (with Brent periodicity cycle detection for trapped Julia orbits).

### 2. Multi-Threaded Rendering Architecture
* **Lock-Free Parallelism (`TMyMandelbrotThread` & `TMyJuliaThread`):** Automatically detects physical/logical CPU cores (`GetCPUCount` on Windows, `sysconf` on Unix/Linux; overridable via command-line parameter) and splits the viewport across worker threads.
* **Direct `ScanLine` Access:** Pre-resolves `pf24bit` `TBitmap.ScanLine` row pointers (`RowPointers`) before thread launch, eliminating GDI/LCL canvas contention while updating per-thread vertical progress bars in real time.
* **Fast Analytical & SIMD-Style Kernels:**
  * Skips the main Mandelbrot cardioid and period-2 bulb analytically in $O(1)$ time.
  * Evaluates standard-precision Mandelbrot rows 4 pixels at a time (`Mandelbrot4xPascal`).

### 3. Visual Quality & Real-Time Post-Processing
* **3×3 (9-Sample) Adaptive Edge-Only SSAA (`MSSAACheckBox` / `JSSAACheckBox1`):** Identifies high-contrast boundaries from the cached 1× iteration buffer (`|Δiter| ≥ 2`) and supersamples only edge pixels on a 3×3 sub-pixel grid (`1/6, 3/6, 5/6`).
* **Smooth Continuous Coloring (`SmoothColorCheckBox`):** Uses normalized fractional escape counts ($\nu = n + 1 - \log_2 \log_2 |z_n|$) mapped through an **8× oversampled lookup table (`LUT_SUBSTEPS = 8`)** to eliminate stair-step color bands.
* **Distance Estimator (DEM) Filament Highlighting (`DEMCheckBox`):** Tracks the complex derivative $z'_n$ to highlight razor-thin exterior filaments (`FILAMENT_RADIUS = 0.65`) in customizable ruby red (`FilamentColor`), automatically excluding solid cardioid shorelines and chaotic boundary foam (`ShouldHighlightFilament`).
* **Zero-Latency Palette & Density Controls (`RecolorActiveFractal`):** Caches integer iterations (`IterBuffer`), smooth fractional escape values (`SmoothIterBuffer`), and DEM shading factors (`DEMFactorBuffer`) in memory—allowing instant (~3 ms) palette switching, phase cycling (`PaletteTrackBar`), density scaling (`DensityTrackBar`), and smooth/stepped toggling without recalculating the fractal.

### 4. Navigation & High-Resolution Export
* **Full 256-Bit Undo / Redo Zoom History:** Stores complete viewport snapshots (`TZoomState`) so you can step backward and forward through deep zooms at any time.
* **Aspect-Locked Zoom Selection (`Shape1`):** Constrains zoom selection boxes to match the viewport aspect ratio so circles and bulbs never stretch.
* **High-Resolution Export (`BitBtn3`):** Supports **BMP**, **JPEG** (100% quality), and **Lossless PNG** (`TPortableNetworkGraphic`) up to `35×` super-resolution multipliers, protected by Windows GDI dimension and RAM safety guards (`32,000 px` / `250 MP`).

---

## Controls & Keyboard Shortcuts

### Mouse Controls

| Action | Mandelbrot Mode | Julia Mode |
| :--- | :--- | :--- |
| **Hover** | Displays real-time escape divergence & coordinates | Displays real-time escape divergence |
| **`Shift` + Left Drag** | Draws aspect-locked zoom rectangle and renders | Draws zoom rectangle and renders |
| **Right Click** | Generates the **Corresponding Julia Set** for the clicked $c = (c_x, c_y)$ point | Returns to the Mandelbrot Set |

### Keyboard Shortcuts
*(Active whenever the iteration input box `Edit1` is not focused)*

| Key / Shortcut | Action |
| :--- | :--- |
| **`Backspace`** or **`Ctrl + Z`** | **Undo Zoom** (step back one viewport in history) |
| **`Ctrl + Y`** or **`Ctrl + Shift + Z`** | **Redo Zoom** (step forward one viewport in history) |
| **`Left` / `Right` Arrow** | Cycle **Palette Phase Offset** (`±4` steps, wraps `0..255`) |
| **`Shift` + `Left` / `Right`** | Fine-tune **Palette Phase Offset** (`±1` step) |
| **`Up` / `Down` Arrow** | Increase / Decrease **Color Density / Frequency** (`0.1×` to `5.0×`) |
| **`Shift` + `Up` / `Down`** | Fine-tune **Color Density** (`±0.1×`) |

---

## Building from Source

1. Open **`Mandelbrot-Julia.lpi`** in **Lazarus IDE** (tested with Free Pascal 3.2.2+ / Lazarus 2.2+).
2. Select the **Release** build mode (`Project -> Project Options -> Compiler Options -> Build Modes -> Release`) for full inlining and loop optimizations.
3. Press **`Ctrl + F9`** to compile or **`F9`** to run.
4. *(Optional)* Pass a custom worker thread count via command line:
   ```bash
   Mandelbrot-Julia.exe 8
   ```

---

## Code Architecture (`unit1.pas`)

* **Error-Free & 256-Bit Math (`QuickTwoSum` .. `QDInterp`):** Quad-double addition, subtraction, multiplication, squaring, and division.
* **Color & Smoothing (`ComputeSmoothIter`, `LookupSmoothLUT`, `ComputeDEMShade`, `BuildPaletteLUT`):** 8× sub-step palette generator with smooth interior color morphing.
* **Perturbation & Series Engine (`BuildMandelbrotPerturbationData`, `BuildJuliaPerturbationData`, `Eval*Perturb*`):** Reference orbit generators, Taylor series skipping, and DEM derivative evaluators.
* **Worker Threads (`TMyMandelbrotThread`, `TMyJuliaThread`):** 2-pass parallel renderers (Pass 1: base render + buffer caching; Pass 2: 3×3 edge-only SSAA).
* **UI & State Controller (`TForm1`):** Thread lifecycle management (`CleanupThreads`, `OnRenderThreadDone`), real-time recoloring (`RecolorActiveFractal`), Undo/Redo stack (`PushZoomHistory`, `ApplyZoomState`), and image export (`BitBtn3Click`).
