# System & Mathematical Architecture (`ARCHITECTURE.md`)

This document details the numerical algorithms, memory structures, and multi-threaded rendering pipeline implemented in `unit1.pas`.

---

## 1. Precision Tiers & Adaptive Switching

Standard IEEE-754 64-bit `Double` arithmetic provides 53 bits of significand ($\approx 1.11 \times 10^{-16}$ relative precision). Once pixel spacing drops below $\sim 10^{-13}$, adjacent pixels round to identical coordinates and exhibit severe blockiness.

The engine dynamically switches between two precision pipelines based on pixel spacing:

* **Standard Precision Path (`pixelwidth >= 1e-12` for Mandelbrot, `invHalfZoom >= 1e-13` for Julia):**
  * Executes directly in hardware 64-bit `Double`.
  * Mandelbrot rows are evaluated 4 pixels simultaneously via `Mandelbrot4xPascal` when DEM shading is inactive.
* **Deep-Zoom Precision Path (`< 1e-12` / `< 1e-13`, up to $\sim 10^{60}$):**
  * Coordinates are represented using custom **256-bit Quad-Double (`TQDouble`)** arithmetic.
  * A single high-precision reference orbit is computed per frame, while individual pixels are evaluated via **Perturbation Theory + 3-Term Series Approximation** in native 64-bit `Double`.

---

## 2. 256-Bit Quad-Double (`TQDouble`) Arithmetic

`TQDouble` represents a real number $x$ as an unevaluated, non-overlapping sum of four IEEE-754 `Double` components:

$$x = x_0 + x_1 + x_2 + x_3, \quad |x_{i+1}| \le \frac{1}{2}\text{ulp}(x_i)$$

This provides **212 bits of significand** ($\approx 63\text{ decimal digits}$), extending zoom capacity from $\sim 10^{13}$ to $\sim 10^{60}$ in pure Free Pascal without external arbitrary-precision libraries.

### Error-Free Floating-Point Primitives
* **`QuickTwoSum(a, b, out err)`:** Computes $s = \text{fl}(a + b)$ and exact rounding error $e = b - (s - a)$ assuming $|a| \ge |b|$ (3 FLOPs).
* **`TwoSum(a, b, out err)`:** Knuth/Møller branchless error-free addition for arbitrary magnitudes (6 FLOPs).
* **`SplitDouble(a, out hi, lo)` & `TwoProd(a, b, out err)`:** Veltkamp–Dekker splitting ($2^{27} + 1$) to compute exact $a \times b = p + e$ without hardware FMA instructions (17 FLOPs).
* **`QDRenorm` & Three-Sum Carry Reduction (`QDAdd`):** Re-normalizes 5-limb intermediate sums back into 4 strictly non-overlapping limbs while propagating second-limb carries (`t1`) through a 3-sum reduction so no precision is lost across the $10^{-45}$ limb boundary.

---

## 3. Perturbation Theory & Series Approximation

Evaluating full 256-bit arithmetic on every pixel for thousands of iterations is computationally expensive. Instead, we perturb around a single 256-bit reference orbit.

### 3.1 Mandelbrot Perturbation
Let $Z_n$ be the 256-bit reference orbit starting at $Z_0 = 0$ for viewport center $C_0$, and let $z_n = Z_n + \Delta z_n$ be a neighboring pixel at $c = C_0 + \delta_c$:

$$\Delta z_{n+1} = (Z_n + \Delta z_n)^2 + (C_0 + \delta_c) - (Z_n^2 + C_0) = 2 Z_n \Delta z_n + \Delta z_n^2 + \delta_c$$

Because $Z_n$ is stored in a 64-bit lookup array (`RefOrbit[n]`) and $\Delta z_n, \delta_c$ are small $O(10^{-15}\text{ to }10^{-60})$ numbers, all per-pixel iterations execute in native hardware `Double`.

### 3.2 Julia Perturbation & 5×5 Reference Selection
For Julia sets, $C = (jcx, jcy)$ is constant ($\delta_c = 0$), while the initial point $z_0 = Z_0 + \delta_0$ varies per pixel:

$$\Delta z_{n+1} = 2 Z_n \Delta z_n + \Delta z_n^2$$

* **5×5 Grid Reference Search (`BuildJuliaPerturbationData`):** Before launching worker threads, the engine samples a 5×5 grid across the viewport in 256-bit `TQDouble` to select the longest-surviving starting point $Z_0$ (maximizing `MaxRefIter`).
* **Hybrid 64-Bit Continuation (`EvalJuliaPerturb`):** Because chaotic Julia spirals often escape before `MaxIter`, if an orbit survives past `MaxRefIter` (at which point neighboring orbits have already expanded past $O(10^{-2})$ separation), `EvalJuliaPerturb` seamlessly hands off $z_n = Z_n + \Delta z_n$ to a native 64-bit `Double` escape loop rather than restarting from iteration 0 in 256-bit math.

### 3.3 3-Term Taylor Series Approximation (Iteration Skipping)
Early iterations are smooth across the viewport and can be approximated by a 3rd-order Taylor polynomial in $\delta$ ($\delta = \delta_c$ for Mandelbrot; $\delta = \delta_0$ for Julia):

$$\Delta z_n \approx A_n \delta + B_n \delta^2 + C_n \delta^3$$

| Coefficient | Initialization | Mandelbrot Recurrence ($\delta_c \neq 0$) | Julia Recurrence ($\delta_c = 0$) |
| :--- | :--- | :--- | :--- |
| **$A_n$** | $A_0 = 0$ (M) / $1$ (J) | $A_{n+1} = 2 Z_n A_n + 1$ | $A_{n+1} = 2 Z_n A_n$ |
| **$B_n$** | $B_0 = 0$ | $B_{n+1} = 2 Z_n B_n + A_n^2$ | $B_{n+1} = 2 Z_n B_n + A_n^2$ |
| **$C_n$** | $C_0 = 0$ | $C_{n+1} = 2 Z_n C_n + 2 A_n B_n$ | $C_{n+1} = 2 Z_n C_n + 2 A_n B_n$ |

* **Termination & Overflow Guards:** Series advancement halts at `SkipIter` as soon as the cubic truncation error approaches the linear term ($|C_n| r_{\max}^3 \ge 10^{-4} |A_n| r_{\max}$), $|A_n| r_{\max} \ge 0.1$, or any coefficient exceeds `1e150` (preventing IEEE-754 `1e308` exponent overflow). Every pixel jumps directly to `SkipIter` in $O(1)$ time.

### 3.4 Pauldelbrot Glitch Detection & Exact Fallback
When a perturbed orbit passes very close to a critical point ($|Z_n + \Delta z_n|^2 < 10^{-12} |Z_n|^2$), catastrophic cancellation can corrupt $\Delta z_n$. `Eval*Perturb*` detects this condition and returns `-1`, triggering an exact per-pixel fallback in 256-bit `TQDouble` (equipped with **Brent's periodicity cycle detection** in Julia mode to exit trapped orbits early).

---

## 4. Coloring, Distance Estimation, & Anti-Aliasing

### 4.1 Normalized Continuous Coloring (`ComputeSmoothIter`)
To eliminate integer escape bands, orbits use a bailout radius of $R^2 = 256.0$ ($R = 16.0$) and compute the fractional escape count:

$$\nu = n + 1 - \log_2\left(\frac{\ln |z_n|^2}{2 \ln 2}\right)$$

`BuildPaletteLUT` precomputes an **8× oversampled lookup table** (`LUT_SUBSTEPS = 8`) incorporating `ColorDensity` and `PhaseOffset`, allowing `LookupSmoothLUT` to resolve smooth gradients via a single integer array index.

### 4.2 Distance Estimator (DEM) Filament Highlighting
To resolve infinitely thin exterior filaments without thickening solid cardioid shorelines:
1. **Complex Derivative Tracking:** Tracks $z'_{n+1} = 2 z_n z'_n + 1$ (Mandelbrot) or $z'_{n+1} = 2 z_n z'_n$ (Julia) alongside $z_n$.
2. **Hubbard–Douady Distance (`ComputeDEMShade`):**
   $$d_{\text{pixels}} = \frac{2 |z_n| \ln |z_n|}{|z'_n| \cdot \Delta_{\text{pixel}}}$$
   Pixels within `FILAMENT_RADIUS = 0.65` pixels receive a quadratic glow factor $t^2 = (d_{\text{pixels}} / 0.65)^2$, blending toward `FilamentColor` (`RGB(255, 20, 30)`).
3. **Neighborhood Filtering (`ShouldHighlightFilament`):** Suppresses DEM shading on any pixel whose 3×3 neighborhood touches an interior pixel (`IterBuffer >= MaxIter`) or exhibits chaotic boundary iteration jumps ($|\Delta_x \text{iter}| + |\Delta_y \text{iter}| > 24$), isolating pure exterior filaments.

### 4.3 3×3 Adaptive Edge-Only SSAA
When `SSAA` is enabled, each worker thread executes two passes:
* **Pass 1:** Renders the 1× base image and populates `IterBuffer`, `SmoothIterBuffer`, and `DEMFactorBuffer`.
* **Pass 2:** Scans `IterBuffer` for high-contrast boundaries ($|\text{iter}(x,y) - \text{iter}_{\text{neighbor}}| \ge 2$). Only edge pixels are evaluated on a **3×3 (9-sample) sub-pixel grid** at offsets $\left(\frac{1}{6}, \frac{3}{6}, \frac{5}{6}\right)$ and averaged (`sum div 9`).

---

## 5. Threading & Memory Data Flow

TForm1.BitBtn2Click
├── CleanupThreads() ──► Graceful cooperative termination (fForceTerminate)
├── Allocate RenderBitmap (pf24bit) & pre-resolve RowPointers[0..H-1]
├── Allocate cache buffers: IterBuffer, SmoothIterBuffer, DEMFactorBuffer
├── Precompute PerturbData (256-bit reference orbit + Taylor A, B, C)
└── Launch N worker threads (TMyMandelbrotThread / TMyJuliaThread)
├── Pass 1: Lock-free writes to RowPointers[y][x] + cache buffers
├── Pass 2 (if SSAA): 3×3 supersampling on IterBuffer edge pixels
└── Synchronize(@ThreadFinished) ──► OnRenderThreadDone()
└── Assign RenderBitmap to TImage

### Real-Time Post-Processing (`RecolorActiveFractal`)
Because `IterBuffer`, `SmoothIterBuffer`, and `DEMFactorBuffer` remain resident in RAM after rendering completes:
* Switching palettes (`RadioGroup2`), cycling phase (`PaletteTrackBar` / `Left`–`Right` arrows), 
scaling frequency (`DensityTrackBar` / `Up`–`Down` arrows), or toggling `SmoothColorCheckBox` / `DEMCheckBox` 
executes purely in memory (~3 ms for 1080p) without restarting worker threads.