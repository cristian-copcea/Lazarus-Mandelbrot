# Mandelbrot & Julia Fractal Explorer

A high-performance, deep-zoom fractal explorer, high-resolution image renderer, and zoom/color-cycle video generator written in **Object Pascal / Lazarus (Free Pascal)** with **256-bit Quad-Double (`TQDouble`) perturbation arithmetic** and **OpenCL multi-GPU acceleration**.

---

## Table of Contents
1. [Overview](#overview)
2. [Mathematical & Rendering Architecture](#mathematical--rendering-architecture)
3. [Supported Fractal Formulas & Built-In Presets](#supported-fractal-formulas--built-in-presets)
4. [Coloring, Shading & Anti-Aliasing](#coloring-shading--anti-aliasing)
5. [Interactive Navigation & UI Tools](#interactive-navigation--ui-tools)
6. [Bookmarks, High-Res Images & Video Export](#bookmarks-high-res-images--video-export)
7. [Controls & Keyboard Shortcuts](#controls--keyboard-shortcuts)
8. [Project Structure](#project-structure)
9. [Building & System Requirements](#building--system-requirements)

---

## Overview

Standard 64-bit IEEE-754 floating-point (`double`) precision breaks down around $10^{13}\times$ magnification, causing severe pixelation because neighboring screen pixels map to identical representable numbers.

**Mandelbrot & Julia Fractal Explorer** solves this by combining:
* **Software 256-bit Quad-Double (`TQDouble`) arithmetic** (~64 decimal digits of precision) for arbitrary-depth viewport coordinates and reference orbits.
* **Perturbation Theory with 3rd-order Series Approximation** to evaluate millions of perturbed pixels using fast hardware `double` math on both **OpenCL GPUs** and **multi-core CPUs**.
* **10 Escape-Time & Root-Finding Fractal Formulas** supported across both Mandelbrot parameter space and Julia dynamical space on CPU and GPU.
* **Real-time interactive exploration** with mouse-wheel zoom-to-cursor, a draggable/toggleable dual-mode (Mandelbrot & Julia) overview mini-map, live palette cycling (`P`), auto-discovered `.fbm` bookmarks, RAM-aware ultra-high-resolution image export, and customizable FPS `.avi` / `.mkv` zoom and palette-cycle video generation with built-in FFmpeg discovery and one-click installation.

---

## Mathematical & Rendering Architecture

### 1. 256-Bit Quad-Double (`TQDouble`) Arithmetic
* Represents each real coordinate as an unevaluated sum of four IEEE-754 `double` components (`x0 + x1 + x2 + x3`) maintained in non-overlapping normalized form via error-free transformations (`QuickTwoSum`, `TwoSum`, `SplitDouble`, `TwoProd`, and `QDRenorm`).
* Provides **~212 bits (~64 decimal digits)** of mantissa precision without external arbitrary-precision libraries, keeping viewport boundaries, pan offsets, and reference points exact past $10^{60}\times$ zoom.

### 2. Perturbation Theory & Series Approximation
* When pixel spacing drops below $10^{-13}$ (Mandelbrot) or $10^{-12}$ (Julia), the engine automatically switches to **Perturbation Mode**:
  1. **5×5 Reference Orbit Search:** Samples a 25-point grid across the active viewport in 256-bit `TQDouble` precision to select the longest-surviving reference point $C_{\text{ref}}$ (or $Z_{0,\text{ref}}$ for Julia sets).
  2. **3rd-Order Taylor Series Skipping:** Computes series coefficients $A_n, B_n, C_n$ along the reference orbit so that $\Delta z_n \approx A_n \delta + B_n \delta^2 + C_n \delta^3$, skipping early iterations safely while $|A_n| < 10^{12}$, $|C_n \delta^3| < 10^{-6}|A_n \delta|$, and $|A_n \delta| < 10^{-3}$.
  3. **Per-Pixel Perturbation Delta Iteration:** Evaluates $\Delta z_{n+1} = 2 Z_n \Delta z_n + \Delta z_n^2 + \Delta c$ in full 64-bit `double` precision on both GPU and CPU (with full 64-bit `double2` reference orbits on `fp64` GPUs), detecting potential precision loss (`fullMag2 < refMag2 * 1e-12`) and automatically falling back to direct 256-bit `TQDouble` evaluation for glitched pixels.

### 3. OpenCL Multi-GPU Engine (`uOpenCLFractal.pas`)
* Dynamically loads `OpenCL.dll` (Windows) or `libOpenCL.so.1` (Linux) at runtime—no hard dependency if OpenCL is absent.
* Queries `CL_DEVICE_DOUBLE_FP_CONFIG` and `CL_DEVICE_MAX_COMPUTE_UNITS` for every GPU:
  * **64-bit (`fp64`) GPUs:** Compiles `OPENCL_KERNEL_FP64_SRC` with full `double` coordinates, `double2` reference orbits, and `double` perturbation deltas (`dcRe`, `dcIm`, `dzRe`, `dzIm`, `scaleD`, `invScaleD`).
  * **32-bit (`fp32`-only) GPUs:** Compiles `OPENCL_KERNEL_FP32_SRC` and enforces a safe `fp32` zoom ceiling (`step >= 1e-7`), automatically warning or switching to CPU when exceeded.
  * **Multi-GPU Load Balancing (`All GPUs`):** Splits image scanlines proportionally across all detected GPUs according to each device's compute-unit count.
  * **Smart Default Selection & Marquee Feedback:** Automatically selects the strongest `fp64` GPU at startup (`GetBestGPUIndex`) and displays an animated marquee progress bar while GPU kernels execute.

### 4. Multi-Threaded CPU Engine
* Spawns worker threads (`TMyMandelbrotThread` / `TMyJuliaThread`) across available CPU cores with individual per-thread vertical progress bars.
* Uses **4-pixel horizontal batch evaluation (`Mandelbrot4xPascal`)** and **exact hyperbolic cardioid & period-2 bulb interior rejection** ($(x + 1)^2 + y^2 < \frac{1}{16}$ and $q(q + x - \frac{1}{4}) < \frac{y^2}{4}$) to skip interior Mandelbrot pixels in $O(1)$ time.
* Uses **Brent-style adaptive cycle detection** (`periodLimit` doubling up to `1024`) during deep Julia rendering to terminate trapped interior orbits early.
---

## Supported Fractal Formulas & Built-In Presets

Switch between **Mandelbrot** and **Julia** modes at any time, or choose from **10 escape-time and root-finding formulas** via the **Formula** selector (executed identically across OpenCL GPUs, multi-threaded CPU, hover divergence, and the Mini-Map):

| # | Formula | Recurrence Relation | Visual Character |
| :- | :--- | :--- | :--- |
| **0** | **Mandelbrot** | $z_{n+1} = z_n^2 + c$ | Classic cardioid & bulbs; supports 256-bit perturbation & series skipping |
| **1** | **Burning Ship** | $z_{n+1} = (\vert\text{Re}(z_n)\vert + i\vert\text{Im}(z_n)\vert)^2 + c$ | Non-analytic folding; asymmetric ships, masts, and spires |
| **2** | **Tricorn (Mandelbar)** | $z_{n+1} = \bar{z}_n^2 + c$ | Complex-conjugate recurrence with 3-fold symmetric horns |
| **3** | **Multibrot 3** | $z_{n+1} = z_n^3 + c$ | Cubic symmetry with double-cusp bulbs and analytical DEM support |
| **4** | **Multibrot 4** | $z_{n+1} = z_n^4 + c$ | Quartic 3-fold rotational symmetry with analytical DEM support |
| **5** | **Celtic** | $x_{n+1} = \vert x_n^2 - y_n^2\vert + c_x,\; y_{n+1} = 2x_n y_n + c_y$ | Stained-glass symmetry and gothic spire structures |
| **6** | **Buffalo** | $x_{n+1} = \vert x_n^2 - y_n^2\vert + c_x,\; y_{n+1} = 2\vert x_n y_n\vert + c_y$ | Charging bison silhouette with delicate vertical filigree spires |
| **7** | **Phoenix** | $z_{n+1} = z_n^2 + \text{Re}(c) + \text{Im}(c)\cdot z_{n-1}$ | Two-step memory recurrence producing feather-like plumes |
| **8** | **Newton ($z^3 - 1$)** | $z_{n+1} = \frac{2z_n^3 + 1}{3z_n^2} + c_{\text{offset}}$ | Root-finding convergence basins forming kaleidoscopic stained glass |
| **9** | **Magnet Type I** | $z_{n+1} = \left(\frac{z_n^2 + c - 1}{2z_n + c - 2}\right)^2$ | Renormalization lattice map with escape & attractor coral basins |

### Built-In Famous Location Presets (`PresetComboBox`)
* **Mandelbrot & Julia Classics (`1–10`):** *Full Overview (1×)*, *Seahorse Valley*, *Elephant Valley*, *Double Spiral*, *Scepter Valley (Triple Spiral)*, *Antenna Mini-Mandelbrot*, *Julia: Dendrite Filaments*, *Julia: Golden Dragon Spiral*, *Julia: Douady's Rabbit*, and *Julia: Siegel Disk Spiral*.
* **Extended Formula Landmarks (`11–18`):** *Burning Ship: Armada Spire*, *Tricorn: Three-Horned Valley*, *Multibrot 3: Cubic Twin Spirals*, *Celtic: Stained Glass Cathedral*, *Buffalo: Horned Filigree*, *Phoenix: Feather Plumes (Julia)*, *Newton: 3-Root Kaleidoscope (Julia)*, and *Magnet Type I: Magnetic Coral*.
* **Auto-Discovered Saved Bookmarks:** Any `.fbm` file found in the application directory at startup (or saved during a session) is automatically appended to `PresetComboBox` with the prefix **`Saved <Filename>`**.

---

## Coloring, Shading & Anti-Aliasing

* **Smooth Continuous Iteration Coloring:** Uses normalized escape-time potential $\nu = n + 1 - \log_2(\log_2 |z_n|)$ mapped onto an 8× sub-stepped lookup table (`LUT_SUBSTEPS = 8`) to eliminate discrete color banding.
* **4 Built-In Palettes + Live Phase, Density & Color Cycling:**
  * *Trigonometric RGB Cosine*, *Thermal Fire / Gold*, *Sine Spectrum*, and *Oceanic / Emerald* palettes.
  * Adjusting **Palette Phase (`0–255`)**, **Color Density**, or **Smooth Coloring** recolors immediately from cached `IterBuffer` and `SmoothIterBuffer` arrays in milliseconds without recomputing fractal iterations.
  * **Live Palette Cycling (`Cycle / Pause` button or `P` key):** Smoothly animates the color phase (`0–255` wrap-around) in real time at any zoom depth.
* **Distance Estimator (DEM) Filament Highlighting:**
  * Computes analytical complex derivatives $z'_n$ alongside $z_n$ to estimate pixel distance to the fractal boundary: $d \approx \frac{2|z_n| \ln|z_n|}{|z'_n| \cdot \Delta_{\text{pixel}}}$.
  * Highlights sub-pixel filaments (`FILAMENT_RADIUS = 0.65`) while filtering out interior cardioid edges and chaotic agglomeration (`grad > 24`).
  * Click the **Filament Color** swatch to pick any RGB highlight color (or right-click to reset to ruby red).
* **Adaptive 3×3 Edge Super-Sampling (SSAA):**
  * Detects high-contrast boundaries where adjacent pixel iteration counts differ by `>= 2` and supersamples only those edge pixels on a `3×3` sub-pixel grid (9× samples per edge pixel).

---

## Interactive Navigation & UI Tools

* **Multi-Monitor Active-Screen Startup Centering:** Automatically detects whichever monitor holds the mouse cursor at startup (`Screen.MonitorFromPoint(Mouse.CursorPos)`) and centers the main window within its work area.
* **Mouse-Wheel Zoom-to-Cursor:** Scrolling up or down over the fractal canvas zooms by `2×` per notch while keeping the exact complex point under your cursor anchored to the same screen pixel, displaying an instant stretched preview while the sharp frame renders.
* **Aspect-Locked Box Zoom (`Shift + Left Drag`):** Draws a proportional selection rectangle matching the viewport aspect ratio and zooms cleanly into the selected region.
* **Dual-Mode Overview Mini-Map (`MiniMapPaintBox`):**
  * Automatically renders a `1×` reference overview of the active **Mandelbrot** set (in Mandelbrot mode) or the active **Julia** set $(j_{cx}, j_{cy})$ (in Julia mode) using the currently selected formula, updating dynamically with palette, phase, density, formula, and mode changes.
  * Displays a **yellow viewport rectangle + green crosshair** in Mandelbrot mode, or a **yellow viewport rectangle + aqua pan crosshair** in Julia mode.
  * **Drag** anywhere inside the canvas to reposition the mini-map, **Left-Click** to jump/pan to that coordinate, **Right-Click** to launch the corresponding Julia set, or press **`M`** to show/hide it at any time.
* **Live Hover Divergence Readout:** Moving the mouse across the canvas evaluates the exact escape iteration count under the cursor in real time.
* **64-Digit Coordinate Tooltips & Clipboard Export:** Hovering over any coordinate or zoom label displays its full 64-digit `TQDouble` representation; **Right-Clicking** any coordinate or zoom label copies the entire set of coordinates and plain-decimal zoom level to the clipboard.
* **Full Undo / Redo Zoom History:** Stores complete `TZoomState` snapshots (fractal mode, formula, 256-bit viewport, Julia $c$, pan, and zoom) for instant backward/forward navigation, resetting `PresetComboBox` to its neutral item automatically.

---

## Bookmarks, High-Res Images & Video Export

### `.fbm` Fractal Bookmarks
* Saves and loads complete exploration states in human-readable `.fbm` INI format with overwrite confirmation (`ofOverwritePrompt`), preserving both decimal and bit-exact 64-bit IEEE-754 hex limbs (`_h0`..`_h3`, renormalized via `QDRenorm` on load), fractal type, formula index, max iterations, palette, phase, density, SSAA, DEM toggle, and custom filament RGB color.
* Automatically scans for `.fbm` files on startup and lists each one in `PresetComboBox` as **`Saved <Filename>`** for one-click recall.

### RAM-Aware High-Resolution Image Export
* Queries live free physical RAM (`GlobalMemoryStatusEx` on Windows, `/proc/meminfo` on Linux) to compute the maximum safe resolution multiplier (`UpDown1`, up to `100×` screen size) and exports lossless **PNG**, **JPEG (100% quality)**, or **BMP** images via `Unit2`.
### Zoom & Palette-Cycle Video Export (`.avi` & `.mkv`)
* **Four Video Sequence Modes:**
  * **Zoom-In (`1× → Deep`):** 2-second hold on the `1×` overview → logarithmic zoom into your deep bookmark → 2-second hold on the deepest zoomed frame.
  * **Zoom-Out (`Deep → 1×`):** 2-second hold on the deepest zoomed frame → smooth zoom-out back to `1×` → 2-second hold on the `1×` overview.
  * **Both / Round-Trip (`1× → Deep → 1×`):** 2-second hold at the start → zoom into deep target → 2-second hold at peak zoom → instant reverse-frame mirroring back to `1×` without re-rendering → 2-second hold at the end.
  * **Palette Cycle (`0 → 255` Loop):** Prompts for **1 to 100 complete cycles**, generates the **256 frames of a single cycle once** from cached iteration buffers, and repeats them instantaneously for all remaining cycles—works at any zoom depth including `1×` overview.
* **Dead-Center Focal Point Locking:** Keeps your deep fractal target locked strictly at the center of the screen (`50%, 50%`) throughout the entire zoom trajectory.
* **Custom Frame Count / Cycles, FPS & Abbreviated Coordinate Filenames:**
  * Choose any playback frame rate (`1–120 FPS`, e.g., `15`, `24`, `30`, or `60 FPS`) to control video smoothness and total duration.
  * Proposed filenames automatically encode the active formula, mode/cycle count, abbreviated high-precision coordinates (`first4...last4`), target magnification, and FPS.
* **Zero-Dependency Native `.avi` + Automatic Silent FFmpeg Discovery & In-App Downloader (`.mkv`):**
  * Includes a built-in 24-bit uncompressed RIFF **`.avi` writer (`TSimpleAVIWriter`)** with full `idx1` seek indexing—works out-of-the-box with no external codecs.
  * On startup, verifies all cached `ffmpeg` paths in `<AppName>.ini` (`[FFmpegCandidates]`) via a silent 1-frame H.264 `.mkv` probe (`VerifyFFmpegEncoder`).
  * Only if none of the cached entries work, spawns a background discovery thread (`TFFmpegFinderThread`) to scan `PATH` and standard installation directories while animating `Label5` every 0.5s (`" "`, `" ."`, `" .."`, `" ..."`).
  * If no working `ffmpeg.exe` is found on Windows, prompts the user to **automatically download and extract `ffmpeg.exe`** into the application folder (`TFFmpegDownloadThread`) with live progress on `Label5`.
  * Once verified, dynamically unlocks **Matroska Video (`.mkv`)** (`libx264`, `yuv420p`, `-crf 15`, even-dimension auto-scaling) in the Save dialog and turns `Label5` blue (`Presets/AVI export(mkv)/Undo/Redo`).
  * Displays live percentage progress in `VideoRenderingLabel` while exporting and supports instant cancellation via **`Esc`**.

---

## Controls & Keyboard Shortcuts

| Action | Input / Shortcut |
| :--- | :--- |
| **Zoom In / Out at Cursor (`2×`)** | `Mouse Wheel Up / Down` |
| **Proportional Box Zoom** | `Shift + Left Drag` on canvas |
| **Inspect Julia Set for Point** | `Right-Click` on Mandelbrot canvas or Mini-Map |
| **Return from Julia to Mandelbrot** | `Right-Click` on Julia canvas |
| **Start / Pause Live Palette Cycling** | `P` (or click `Cycle / Pause` button) |
| **Show / Hide Mini-Map** | `M` |
| **Reposition Mini-Map** | `Left Drag` on Mini-Map |
| **Jump / Pan to Point on Mini-Map** | `Left-Click` on Mini-Map |
| **Undo / Redo Zoom** | `Ctrl+Z` (or `Backspace`) · `Ctrl+Y` (or `Ctrl+Shift+Z`) |
| **Shift Palette Phase (`±4` / `±1`)** | `Left / Right Arrow` (`Hold Shift` for fine step) |
| **Adjust Color Density (`±2` / `±1`)** | `Up / Down Arrow` (`Hold Shift` for fine step) |
| **Pick / Reset DEM Filament Color** | `Left-Click` / `Right-Click` Filament Color swatch |
| **Copy All Coordinates (64-Digit)** | `Right-Click` any coordinate or zoom label |
| **Cancel Active Video Export** | `Esc` |

---

## Project Structure

* **`Mandelbrot-Julia.lpr` / `.lpi`:** Lazarus project entry point and build configuration.
* **`unit1.pas` / `unit1.lfm`:** Main application window, 256-bit `TQDouble` math library, 10-formula CPU evaluators, perturbation & series approximation builders, multi-threaded CPU workers, palette LUTs & live cycling, DEM renderer, dual-mode interactive mini-map, `.fbm` bookmark I/O and auto-loader, `TSimpleAVIWriter`, `TFFmpegFinderThread`, and `TFFmpegDownloadThread`.
* **`uOpenCLFractal.pas`:** Dynamic OpenCL 1.2+ loader, multi-GPU device enumerator, `fp64` (`double2` reference orbit) and `fp32` OpenCL C kernels supporting all 10 fractal formulas, and compute-unit-weighted workload splitter.
* **`unit2.pas` / `unit2.lfm`:** Off-screen high-resolution render canvas used during multi-megapixel image exports.

---

## Building & System Requirements

* **Compiler / IDE:** Lazarus IDE `2.2+` / `3.x` with Free Pascal (`FPC 3.2.2+`), targeting 64-bit Windows (`x86_64-win64`) or Linux (`x86_64-linux`).
* **GPU Acceleration (Optional):** Any OpenCL 1.2+ compatible GPU driver (NVIDIA, AMD, or Intel). Discrete GPUs with hardware `cl_khr_fp64` support are preferred automatically for deep zooms.
* **MKV Export (Optional):** `ffmpeg.exe` (Windows — auto-detected or downloaded in-app) or `ffmpeg` (Linux — install via package manager) with `libx264` support. Native `.avi` export works with zero external dependencies.

### Build Steps
1. Open `Mandelbrot-Julia.lpi` in **Lazarus**.
2. Select the **Release** build mode (`Run → Build Modes → Release`).
3. Press **`Ctrl+F9`** to compile `Mandelbrot-Julia.exe`.
4. *(Optional)* Pass a custom CPU thread count as the first command-line argument (e.g., `Mandelbrot-Julia.exe 16`).
