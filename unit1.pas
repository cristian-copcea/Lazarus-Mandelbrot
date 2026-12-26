unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, Buttons,
  StdCtrls, ComCtrls, LCLIntf, LCLType, ActnList, Menus, Math, Types, unit2 {$IFDEF UNIX},initc,ctypes {$ENDIF};

type
  // 128-bit Double-Double (~31-32 decimal digits of precision)
  TDDouble = record
    hi, lo: Double;
  end;
   TComplexD = record
    re, im: Double;
  end;
  TDouble4 = array[0..3] of Double;
  TInt4    = array[0..3] of Integer;
  TPerturbData = record
    Active: Boolean;
    RefC_Re, RefC_Im: TDDouble;
    RefOrbit: array of TComplexD; // Z_n = (X_n, Y_n) in hardware Double
    RefMag2: array of Double;     // |Z_n|^2 for fast Pauldelbrot glitch detection
    MaxRefIter: Integer;          // Number of valid steps in RefOrbit
    SkipIter: Integer;            // Iterations skipped via Series Approximation
    SkipA, SkipB, SkipC: TComplexD; // Taylor series coefficients at SkipIter
  end;

  TBGR = packed record
    B, G, R: Byte;
  end;
  PBGR = ^TBGR;
  TBGRPalette = array of TBGR;

  // composite data used to initialize Mandelbrot threads
  TMInitParam = record
    CPU:           integer;    // thread number
    Fcxmin:        TDDouble;   // c values to plot
    Fcxmax:        TDDouble;
    Fcymin:        TDDouble;
    Fcymax:        TDDouble;
    Fixmax:        int64;      // pixels to plot on X axis
    Fiymax:        int64;      // pixels to plot on Y axis
    SaveZoom:      integer;    // zoom multiplier when saving an image
    Pallette:      integer;    // color palette
    MaxIterations: integer;    // max iterations for divergence
    SSAA:          Boolean;    // 2x2 Supersampling Anti-Aliasing
  end;

  TJInitParam = record
    CPU:            integer;   // thread number
    SaveZoom:       integer;   // zoom multiplier when saving an image
    Fixmax:         int64;     // pixels to plot on X axis
    Fiymax:         int64;     // pixels to plot on Y axis
    jcx:            TDDouble;  // c value to plot for
    jcy:            TDDouble;
    zoom:           TDDouble;  // computed zoom to display a detail
    MoveX:          TDDouble;  // computed DX and DY to display a detail
    MoveY:          TDDouble;
    jmaxiterations: integer;   // max iterations for divergence
    Pallette:       integer;   // color palette
    SSAA:           Boolean;   // 2x2 Adaptive Supersampling Anti-Aliasing
  end;

   { TMyMandelbrotThread }

  TMyMandelbrotThread = class(TThread)
    procedure DoMandelBrot;
  private
    fThreadNumber: integer;
    fmyiymin, fmyiymax: int64;
    fMInitParam: TMInitParam;
    fForceTerminate: boolean;
    fProgressPercent: integer;
    procedure ThreadFinished;
  protected
    procedure Execute; override;
  public
    constructor Create(CreateSuspended: boolean; ParamThreadNumber: integer; MInitRecord: TMInitParam);
    procedure InitTerminate;
    property CPU:             integer  read fMInitParam.CPU           write fMInitParam.CPU;
    property Fcxmin:          TDDouble read fMInitParam.Fcxmin        write fMInitParam.Fcxmin;
    property Fcxmax:          TDDouble read fMInitParam.Fcxmax        write fMInitParam.Fcxmax;
    property Fcymin:          TDDouble read fMInitParam.Fcymin        write fMInitParam.Fcymin;
    property Fcymax:          TDDouble read fMInitParam.Fcymax        write fMInitParam.Fcymax;
    property Fixmax:          int64    read fMInitParam.Fixmax        write fMInitParam.Fixmax;
    property Fiymax:          int64    read fMInitParam.Fiymax        write fMInitParam.Fiymax;
    property MaxIterations:   integer  read fMInitParam.MaxIterations write fMInitParam.MaxIterations;
    property SaveZoom:        integer  read fMInitParam.SaveZoom      write fMInitParam.SaveZoom;
    property Pallette:        integer  read fMInitParam.Pallette      write fMInitParam.Pallette;
    property SSAA:            Boolean  read fMInitParam.SSAA          write fMInitParam.SSAA;
    property ThreadNumber:    integer  read fThreadNumber             write fThreadNumber;
    property ForceTerminate:  boolean  read fForceTerminate           write fForceTerminate;
    property ProgressPercent: integer  read fProgressPercent;
  end;

  { TMyJuliaThread }

  TMyJuliaThread = class(TThread)
    procedure DoJulia;
  private
    fJInitParam: TJInitParam;
    fThreadNumber: integer;
    fmyiymin, fmyiymax: int64;
    fForceTerminate: boolean;
    fProgressPercent: integer;
    procedure ThreadFinished;
  protected
    procedure Execute; override;
  public
    constructor Create(CreateSuspended: boolean; ParamThreadNumber: integer; JInitRecord: TJInitParam);
    procedure InitTerminate;
    property CPU:             integer  read fJInitParam.CPU            write fJInitParam.CPU;
    property SaveZoom:        integer  read fJInitParam.SaveZoom       write fJInitParam.SaveZoom;
    property Fixmax:          int64    read fJInitParam.Fixmax         write fJInitParam.Fixmax;
    property Fiymax:          int64    read fJInitParam.Fiymax         write fJInitParam.Fiymax;
    property jcx:             TDDouble read fJInitParam.jcx            write fJInitParam.jcx;
    property jcy:             TDDouble read fJInitParam.jcy            write fJInitParam.jcy;
    property zoom:            TDDouble read fJInitParam.zoom           write fJInitParam.zoom;
    property MoveX:           TDDouble read fJInitParam.MoveX          write fJInitParam.MoveX;
    property MoveY:           TDDouble read fJInitParam.MoveY          write fJInitParam.MoveY;
    property jmaxiterations:  integer  read fJInitParam.jmaxiterations write fJInitParam.jmaxiterations;
    property Pallette:        integer  read fJInitParam.Pallette       write fJInitParam.Pallette;
    property SSAA:            Boolean  read fJInitParam.SSAA           write fJInitParam.SSAA;
    property ThreadNumber:    integer  read fThreadNumber              write fThreadNumber;
    property ForceTerminate:  boolean  read fForceTerminate            write fForceTerminate;
    property ProgressPercent: integer  read fProgressPercent;
  end;

  { TForm1 }

  TForm1 = class(TForm)
    BitBtn2: TBitBtn;
    BitBtn3: TBitBtn;
    MSSAACheckBox: TCheckBox;
    ColorDialog1: TColorDialog;
    Edit1: TEdit;
    ImageList1: TImageList;
    JuliaImage: TImage;
    Label1: TLabel;
    Mcy1curLabel: TLabel;
    Mcx2curLabel: TLabel;
    Mcy2curLabel: TLabel;
    Mcx1minLabel: TLabel;
    Mcy1minLabel: TLabel;
    Mcx2minLabel: TLabel;
    Mcy2minLabel: TLabel;
    MResolutionLabel: TLabel;
    Label18: TLabel;
    Label19: TLabel;
    Label2: TLabel;
    Label20: TLabel;
    JcxLabel: TLabel;
    JZoomLabel: TLabel;
    JPanXLabel: TLabel;
    JPanYLabel: TLabel;
    Label25: TLabel;
    MDivergenceLabel: TLabel;
    JcyLabel: TLabel;
    JDrawingLabel: TLabel;
    JX1Label: TLabel;
    Label3: TLabel;
    JX2Label: TLabel;
    Label31: TLabel;
    Label32: TLabel;
    JSSAACheckBox1: TCheckBox;
    MZoomLabel: TLabel;
    JDivergenceLabel: TLabel;
    Label35: TLabel;
    Label4: TLabel;
    MTopLeftCoordinatesLabel: TLabel;
    MCurrentCoordinatesLabel: TLabel;
    Label7: TLabel;
    Mcx1curLabel: TLabel;
    MandelbrotImage: TImage;
    Panel1: TPanel;
    Panel10: TPanel;
    Panel11: TPanel;
    Panel12: TPanel;
    Panel13: TPanel;
    Panel14: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    Panel5: TPanel;
    Panel6: TPanel;
    Panel7: TPanel;
    Panel8: TPanel;
    ProgressBar1: TProgressBar;
    ProgressBar2: TProgressBar;
    RadioGroup1: TRadioGroup;
    RadioGroup2: TRadioGroup;
    SaveDialog1: TSaveDialog;
    ScrollBox1: TScrollBox;
    Shape1: TShape;
    SpeedButton1: TSpeedButton;
    SpeedButton2: TSpeedButton;
    Timer1: TTimer;
    UpDown1: TUpDown;

    procedure BitBtn2Click(Sender: TObject);
    procedure BitBtn3Click(Sender: TObject);
    procedure MSSAACheckBoxChange(Sender: TObject);
    procedure Edit1Change(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormCreate(Sender: TObject);
    procedure MandelbrotImageMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure MandelbrotImageMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure MandelbrotImageMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure MandelbrotImageResize(Sender: TObject);

    procedure JuliaImageMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure JuliaImageMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure JuliaImageMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure JuliaImageResize(Sender: TObject);
    procedure Label32Click(Sender: TObject);
    procedure RadioGroup1SelectionChanged(Sender: TObject);
    procedure RadioGroup2SelectionChanged(Sender: TObject);
    procedure SaveDialog1TypeChange(Sender: TObject);
    procedure SpeedButton2Click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure UpDown1ChangingEx(Sender: TObject; var AllowChange: Boolean;
      NewValue: SmallInt; Direction: TUpDownDirection);

  private
    CPU: integer;                      // number of CPUs in the system
    MouseDownFromMandelbrot: boolean;  // tracks right-click switch from Mandelbrot to Julia
    MandelbrotDrawed: boolean;         // Mandelbrot was rendered prior to render Julia
    Saving: boolean;                   // the software is saving an image
    ASaveZoom: integer;                // zoom used for the saved image
    ThreadsDone: boolean;              // all threads terminated their job
    TimerSet: (tsJulia, tsMandelbrot); // needed to properly write the time elapsed for MSSAACheckBox or J
    VisibleControlPanel: boolean;

    // Mandelbrot specific variables
    x1, x2, y1, y2: integer;                           // viewport coordinates
    cxmin, cxmax, cymin, cymax: TDDouble;              // c range to plot
    acxmin, acxmax, acymin, acymax: TDDouble;          // c range to inform about
    cxminabs, cxmaxabs, cyminabs, cymaxabs: TDDouble;  // absolute c coordinates
    ixmax, iymax: int64;                               // max viewport coordinates
    MandelProgress: array of TProgressBar;             // Mandelbrot render progress
    MThreads: array of TMyMandelbrotThread;            // threads used to render Mandelbrot
    Mzoom: extended;                                   // Mandelbrot image zoom
    StartTime, StopTime: TDateTime;                    // time elapsed on rendering

    // Julia specific variables
    zoom: TDDouble;                                    // zoom for Julia detail
    moveX, moveY: TDDouble;                            // displacement for Julia detail
    jcx, jcy: TDDouble;                                // c for which Julia is rendered
    jx1, jx2, jy1, jy2: integer;                       // Julia viewport coordinates
    JuliaProgress: array of TProgressBar;              // Julia render progress
    JuliaSync: boolean;                                // Julia set is synced with Mandelbrot
    JThreads: array of TMyJuliaThread;                 // threads used to render Julia
    re_left, im_top: TDDouble;                         // temp values used to compute viewport coordinates
    re_right, im_bottom: TDDouble;
    zoom_x, zoom_y: TDDouble;
    Pallette: integer;
    // Shared target buffer & completion tracking
    CompletedRows: integer;            // atomic count of finished rows for smooth progress
    ActiveRenderThreads: integer;      // atomic count of threads still running
    RenderBitmap: TBitmap;             // single shared pf24bit buffer
    RowPointers: array of PBGR;        // pre-resolved ScanLine pointers (100% thread-safe)
    PerturbData: TPerturbData;         // reference orbit + series approximation for deep zooms

    procedure UpdateInfo();
    procedure UpdateInfoNonCommitted(const acx1, acx2, acy1, acy2: TDDouble);
    procedure UpdateDefaultParameters();
    //procedure UpdateMandelbrotImage(ABitmap: TBitmap; Amyixmin, Amyixmax, Amyiymax: integer);
    //procedure UpdateJuliaImage(ABitmap: TBitmap; Amyixmin, Amyixmax, Amyiymax: integer);
    procedure OnRenderThreadDone;
    procedure CleanupThreads;
    procedure DisableAllControls;
    procedure EnableAllControls;
  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}
{ TDDouble 128-bit Double-Double Arithmetic }

function DDFromDouble(a: Double): TDDouble; inline;
begin
  Result.hi := a;
  Result.lo := 0.0;
end;

function DDToDouble(const a: TDDouble): Double; inline;
begin
  Result := a.hi + a.lo;
end;

function QuickTwoSum(a, b: Double; out err: Double): Double; inline;
begin
  Result := a + b;
  err := b - (Result - a);
end;

function TwoSum(a, b: Double; out err: Double): Double; inline;
var
  bb: Double;
begin
  Result := a + b;
  bb := Result - a;
  err := (a - (Result - bb)) + (b - bb);
end;

procedure SplitDouble(a: Double; out hi, lo: Double); inline;
const
  SPLITTER = 134217729.0; // 2^27 + 1
var
  t: Double;
begin
  t := SPLITTER * a;
  hi := t - (t - a);
  lo := a - hi;
end;

function TwoProd(a, b: Double; out err: Double): Double; inline;
var
  ahi, alo, bhi, blo: Double;
begin
  Result := a * b;
  SplitDouble(a, ahi, alo);
  SplitDouble(b, bhi, blo);
  err := ((ahi * bhi - Result) + ahi * blo + alo * bhi) + alo * blo;
end;

function DDAdd(const a, b: TDDouble): TDDouble; inline;
var
  s1, s2, t1, t2: Double;
begin
  s1 := TwoSum(a.hi, b.hi, s2);
  t1 := TwoSum(a.lo, b.lo, t2);
  s2 := s2 + t1;
  s1 := QuickTwoSum(s1, s2, s2);
  s2 := s2 + t2;
  Result.hi := QuickTwoSum(s1, s2, Result.lo);
end;

function DDSub(const a, b: TDDouble): TDDouble; inline;
var
  nb: TDDouble;
begin
  nb.hi := -b.hi;
  nb.lo := -b.lo;
  Result := DDAdd(a, nb);
end;

function DDMul(const a, b: TDDouble): TDDouble; inline;
var
  p1, p2: Double;
begin
  p1 := TwoProd(a.hi, b.hi, p2);
  p2 := p2 + (a.hi * b.lo + a.lo * b.hi);
  Result.hi := QuickTwoSum(p1, p2, Result.lo);
end;

function DDSqr(const a: TDDouble): TDDouble; inline;
var
  p1, p2: Double;
begin
  p1 := TwoProd(a.hi, a.hi, p2);
  p2 := p2 + 2.0 * a.hi * a.lo;
  Result.hi := QuickTwoSum(p1, p2, Result.lo);
end;

function DDMulDouble(const a: TDDouble; b: Double): TDDouble; inline;
var
  p1, p2: Double;
begin
  p1 := TwoProd(a.hi, b, p2);
  p2 := p2 + a.lo * b;
  Result.hi := QuickTwoSum(p1, p2, Result.lo);
end;

function DDDivDouble(const a: TDDouble; b: Double): TDDouble; inline;
var
  q1, q2, p1, p2, s, e: Double;
begin
  q1 := a.hi / b;
  p1 := TwoProd(q1, b, p2);
  s := TwoSum(a.hi, -p1, e);
  e := e + a.lo - p2;
  q2 := (s + e) / b;
  Result.hi := QuickTwoSum(q1, q2, Result.lo);
end;

function DDInterp(const minVal, maxVal: TDDouble; pixel, totalPixels: Int64): TDDouble; inline;
begin
  if totalPixels <= 0 then
    Result := minVal
  else
    Result := DDAdd(minVal, DDDivDouble(DDMulDouble(DDSub(maxVal, minVal), pixel), totalPixels));
end;

function DDToFullString(const a: TDDouble): string;
begin
  Result := FloatToStrF(a.hi, ffNumber, 2, 16) + ' (lo=' + FloatToStrF(a.lo, ffExponent, 4, 2) + ')';
end;

function CMul(const a, b: TComplexD): TComplexD; inline;
begin
  Result.re := a.re * b.re - a.im * b.im;
  Result.im := a.re * b.im + a.im * b.re;
end;

function CAdd(const a, b: TComplexD): TComplexD; inline;
begin
  Result.re := a.re + b.re;
  Result.im := a.im + b.im;
end;

function CMag2(const a: TComplexD): Double; inline;
begin
  Result := a.re * a.re + a.im * a.im;
end;

// Computes the 128-bit center reference orbit + 3-term Series Approximation once per frame
procedure BuildMandelbrotPerturbationData(
  const cxmin, cxmax, cymin, cymax: TDDouble;
  MaxIter: Integer;
  out PData: TPerturbData);
var
  zxDD, zyDD, zx2DD, zy2DD: TDDouble;
  zCur, twoZ, A, B, C, nextA, nextB, nextC, A2, AB: TComplexD;
  halfW, halfH, maxDeltaR, maxDeltaR2, maxDeltaR3: Double;
  magA, magC: Double;
  n: Integer;
  seriesValid: Boolean;
begin
  PData.Active := True;
  PData.RefC_Re := DDDivDouble(DDAdd(cxmin, cxmax), 2.0);
  PData.RefC_Im := DDDivDouble(DDAdd(cymin, cymax), 2.0);

  // Maximum corner delta radius from screen center
  halfW := Abs(DDToDouble(DDSub(cxmax, cxmin))) * 0.5;
  halfH := Abs(DDToDouble(DDSub(cymax, cymin))) * 0.5;
  maxDeltaR := Sqrt(halfW * halfW + halfH * halfH);
  maxDeltaR2 := maxDeltaR * maxDeltaR;
  maxDeltaR3 := maxDeltaR2 * maxDeltaR;

  SetLength(PData.RefOrbit, MaxIter + 1);
  SetLength(PData.RefMag2, MaxIter + 1);

  zxDD  := DDFromDouble(0.0);
  zyDD  := DDFromDouble(0.0);
  zx2DD := DDFromDouble(0.0);
  zy2DD := DDFromDouble(0.0);

  A.re := 0.0; A.im := 0.0;
  B.re := 0.0; B.im := 0.0;
  C.re := 0.0; C.im := 0.0;

  PData.SkipIter := 0;
  PData.SkipA := A;
  PData.SkipB := B;
  PData.SkipC := C;
  seriesValid := True;

  n := 0;
  while (n < MaxIter) and ((zx2DD.hi + zy2DD.hi) < 256.0) do
  begin
    zCur.re := DDToDouble(zxDD);
    zCur.im := DDToDouble(zyDD);
    PData.RefOrbit[n] := zCur;
    PData.RefMag2[n]  := zCur.re * zCur.re + zCur.im * zCur.im;

    // Advance 3-term Series Approximation coefficients while truncation error < 1e-3
    if seriesValid and (n < MaxIter - 2) then
    begin
      twoZ.re := 2.0 * zCur.re;
      twoZ.im := 2.0 * zCur.im;

      // A_{n+1} = 2 * Z_n * A_n + 1
      nextA := CMul(twoZ, A);
      nextA.re := nextA.re + 1.0;

      // B_{n+1} = 2 * Z_n * B_n + A_n^2
      A2 := CMul(A, A);
      nextB := CAdd(CMul(twoZ, B), A2);

      // C_{n+1} = 2 * Z_n * C_n + 2 * A_n * B_n
      AB := CMul(A, B);
      AB.re := 2.0 * AB.re;
      AB.im := 2.0 * AB.im;
      nextC := CAdd(CMul(twoZ, C), AB);

      if n >= 4 then
      begin
        magA := Sqrt(CMag2(nextA)) * maxDeltaR;
        magC := Sqrt(CMag2(nextC)) * maxDeltaR3;
        if (magA > 0.0) and (magC < magA * 1e-3) and (magA < 1.0) then
        begin
          A := nextA;
          B := nextB;
          C := nextC;
          PData.SkipIter := n + 1;
          PData.SkipA := A;
          PData.SkipB := B;
          PData.SkipC := C;
        end
        else
          seriesValid := False;
      end
      else
      begin
        A := nextA;
        B := nextB;
        C := nextC;
      end;
    end;

    // Advance 128-bit reference orbit: Z_{n+1} = Z_n^2 + C_0
    zyDD  := DDAdd(DDMulDouble(DDMul(zxDD, zyDD), 2.0), PData.RefC_Im);
    zxDD  := DDAdd(DDSub(zx2DD, zy2DD), PData.RefC_Re);
    zx2DD := DDSqr(zxDD);
    zy2DD := DDSqr(zyDD);
    Inc(n);
  end;

  zCur.re := DDToDouble(zxDD);
  zCur.im := DDToDouble(zyDD);
  PData.RefOrbit[n] := zCur;
  PData.RefMag2[n]  := zCur.re * zCur.re + zCur.im * zCur.im;
  PData.MaxRefIter  := n;
end;

// Evaluates a single Mandelbrot pixel via Perturbation + Series Approximation.
// Returns iteration count (0..MaxIter), or -1 if glitch/rebasing requires 128-bit fallback.
function EvalMandelbrotPerturb(
  const PData: TPerturbData;
  dcRe, dcIm: Double;
  MaxIter: Integer): Integer; inline;
const
  GLITCH_TOL = 1e-6;
var
  dc, d2, d3, dz, zRef, zFull: TComplexD;
  dzRe, dzIm, nextDzRe, nextDzIm: Double;
  fullRe, fullIm, fullMag2, refMag2: Double;
  iter, maxRef: Integer;
begin
  dc.re := dcRe;
  dc.im := dcIm;

  // Evaluate initial delta at SkipIter: dz = A*dc + B*dc^2 + C*dc^3
  if PData.SkipIter > 0 then
  begin
    d2 := CMul(dc, dc);
    d3 := CMul(d2, dc);
    dz.re := (PData.SkipA.re * dc.re - PData.SkipA.im * dc.im) +
             (PData.SkipB.re * d2.re - PData.SkipB.im * d2.im) +
             (PData.SkipC.re * d3.re - PData.SkipC.im * d3.im);
    dz.im := (PData.SkipA.re * dc.im + PData.SkipA.im * dc.re) +
             (PData.SkipB.re * d2.im + PData.SkipB.im * d2.re) +
             (PData.SkipC.re * d3.im + PData.SkipC.im * d3.re);
    dzRe := dz.re;
    dzIm := dz.im;
    iter := PData.SkipIter;
  end
  else
  begin
    dzRe := 0.0;
    dzIm := 0.0;
    iter := 0;
  end;

  maxRef := PData.MaxRefIter;

  while iter < MaxIter do
  begin
    if iter > maxRef then
      Exit(-1); // Reference orbit escaped early; fall back to 128-bit for this pixel

    zRef := PData.RefOrbit[iter];
    fullRe := zRef.re + dzRe;
    fullIm := zRef.im + dzIm;
    fullMag2 := fullRe * fullRe + fullIm * fullIm;

    // Escape check (|Z_n + dz_n|^2 >= 4.0)
    if fullMag2 >= 4.0 then
      Exit(iter);

    // Pauldelbrot glitch check: |Z_n + dz_n|^2 < 1e-6 * |Z_n|^2
    refMag2 := PData.RefMag2[iter];
    if (refMag2 > 1e-12) and (fullMag2 < refMag2 * GLITCH_TOL) then
      Exit(-1);

    // Perturbation step in native 64-bit Double:
    // dz_{n+1} = 2 * Z_n * dz_n + dz_n^2 + dc
    nextDzRe := 2.0 * (zRef.re * dzRe - zRef.im * dzIm) + (dzRe * dzRe - dzIm * dzIm) + dcRe;
    nextDzIm := 2.0 * (zRef.re * dzIm + zRef.im * dzRe) + (2.0 * dzRe * dzIm) + dcIm;
    dzRe := nextDzRe;
    dzIm := nextDzIm;

    Inc(iter);
  end;

  Result := MaxIter;
end;
procedure Mandelbrot4xPascal(const cx4: TDouble4; cy: Double; MaxIter: Integer; out iters4: TInt4); inline;
var
  zx, zy, zx2, zy2, mag2: TDouble4;
  active: array[0..3] of Boolean;
  k, iter: Integer;
  anyActive: Boolean;
begin
  for k := 0 to 3 do
  begin
    zx[k] := 0.0;
    zy[k] := 0.0;
    zx2[k] := 0.0;
    zy2[k] := 0.0;
    iters4[k] := 0;
    active[k] := True;
  end;

  iter := 0;
  while iter < MaxIter do
  begin
    anyActive := False;
    for k := 0 to 3 do
    begin
      if active[k] then
      begin
        mag2[k] := zx2[k] + zy2[k];
        if mag2[k] < 4.0 then
        begin
          zy[k]  := 2.0 * zx[k] * zy[k] + cy;
          zx[k]  := zx2[k] - zy2[k] + cx4[k];
          zx2[k] := zx[k] * zx[k];
          zy2[k] := zy[k] * zy[k];
          Inc(iters4[k]);
          anyActive := True;
        end
        else
          active[k] := False;
      end;
    end;

    if not anyActive then
      Break;
    Inc(iter);
  end;
end;
{ Palette Lookup Table Builder }

function BuildPaletteLUT(MaxIter, PaletteIndex: Integer): TBGRPalette;
var
  k: Integer;
  t, angle: Double;
  r, g, b: Byte;
begin
  if MaxIter < 1 then MaxIter := 1;
  SetLength(Result, MaxIter + 1);

  for k := 0 to MaxIter - 1 do
  begin
    t := (k mod 256) / 255.0;
    angle := 2.0 * Pi * (k / 64.0);

    case PaletteIndex of
      1: // Palette 1: Classic Blue / Cyan / Gold
        begin
          r := Round(127.5 * (1.0 + Cos(angle + 3.0)));
          g := Round(127.5 * (1.0 + Cos(angle + 1.5)));
          b := Round(127.5 * (1.0 + Cos(angle + 0.0)));
        end;
      2: // Palette 2: Inferno / Fire
        begin
          t := (k mod 128) / 127.0;
          if t < 0.33 then
          begin
            r := Round(255 * (t / 0.33));
            g := 0;
            b := Round(60 * (t / 0.33));
          end
          else if t < 0.66 then
          begin
            r := 255;
            g := Round(210 * ((t - 0.33) / 0.33));
            b := 0;
          end
          else
          begin
            r := 255;
            g := 210 + Round(45 * ((t - 0.66) / 0.34));
            b := Round(255 * ((t - 0.66) / 0.34));
          end;
        end;
      3: // Palette 3: Emerald & Gold
        begin
          r := Round(127.5 * (1.0 + Sin(angle + 4.2)));
          g := Round(127.5 * (1.0 + Sin(angle + 0.5)));
          b := Round(127.5 * (1.0 + Sin(angle + 2.4)));
        end;
      else // Palette 4: Smooth Grayscale
        begin
          r := Round(255.0 * t);
          g := r;
          b := r;
        end;
    end;

    Result[k].R := r;
    Result[k].G := g;
    Result[k].B := b;
  end;

  // Interior of the set (did not diverge) = Pure Black
  Result[MaxIter].R := 0;
  Result[MaxIter].G := 0;
  Result[MaxIter].B := 0;
end;

{ Single-Point Iteration Calculators for Hover Readout }

function CalcMandelbrotIterations(const cxDD, cyDD: TDDouble; MaxIter: Integer): Integer;
var
  cx, cy, zx, zy, zx2, zy2: Double;
  cy2, dx, q: Double;
  zxDD, zyDD, zx2DD, zy2DD: TDDouble;
begin
  cx := DDToDouble(cxDD);
  cy := DDToDouble(cyDD);
  cy2 := cy * cy;

  // 1. Period-2 bulb check
  dx := cx + 1.0;
  if (dx * dx + cy2) < 0.0625 then
  begin
    Result := MaxIter;
    Exit;
  end;

  // 2. Main cardioid check
  dx := cx - 0.25;
  q := dx * dx + cy2;
  if (q * (q + dx)) < (0.25 * cy2) then
  begin
    Result := MaxIter;
    Exit;
  end;

  // 3. Use 128-bit TDDouble when zoomed past 1e12
  if (Abs(cxDD.lo) > 0.0) or (Abs(cyDD.lo) > 0.0) then
  begin
    zxDD := DDFromDouble(0.0);
    zyDD := DDFromDouble(0.0);
    zx2DD := DDFromDouble(0.0);
    zy2DD := DDFromDouble(0.0);
    Result := 0;
    while (Result < MaxIter) and ((zx2DD.hi + zy2DD.hi) < 4.0) do
    begin
      zyDD := DDAdd(DDMulDouble(DDMul(zxDD, zyDD), 2.0), cyDD);
      zxDD := DDAdd(DDSub(zx2DD, zy2DD), cxDD);
      zx2DD := DDSqr(zxDD);
      zy2DD := DDSqr(zyDD);
      Inc(Result);
    end;
  end
  else
  begin
    zx := 0.0;
    zy := 0.0;
    zx2 := 0.0;
    zy2 := 0.0;
    Result := 0;
    while (Result < MaxIter) and (zx2 + zy2 < 4.0) do
    begin
      zy := 2.0 * zx * zy + cy;
      zx := zx2 - zy2 + cx;
      zx2 := zx * zx;
      zy2 := zy * zy;
      Inc(Result);
    end;
  end;
end;

function CalcJuliaIterations(const zx0DD, zy0DD, cxDD, cyDD: TDDouble; MaxIter: Integer): Integer;
var
  zx, zy, cx, cy, tmp: Double;
  zxDD, zyDD, zx2DD, zy2DD: TDDouble;
begin
  if (Abs(zx0DD.lo) > 0.0) or (Abs(zy0DD.lo) > 0.0) or (Abs(cxDD.lo) > 0.0) or (Abs(cyDD.lo) > 0.0) then
  begin
    zxDD := zx0DD;
    zyDD := zy0DD;
    zx2DD := DDSqr(zxDD);
    zy2DD := DDSqr(zyDD);
    Result := 0;
    while ((zx2DD.hi + zy2DD.hi) < 4.0) and (Result < MaxIter) do
    begin
      zyDD := DDAdd(DDMulDouble(DDMul(zxDD, zyDD), 2.0), cyDD);
      zxDD := DDAdd(DDSub(zx2DD, zy2DD), cxDD);
      zx2DD := DDSqr(zxDD);
      zy2DD := DDSqr(zyDD);
      Inc(Result);
    end;
  end
  else
  begin
    zx := DDToDouble(zx0DD);
    zy := DDToDouble(zy0DD);
    cx := DDToDouble(cxDD);
    cy := DDToDouble(cyDD);
    Result := 0;
    while (zx * zx + zy * zy < 4.0) and (Result < MaxIter) do
    begin
      tmp := zx * zx - zy * zy + cx;
      zy := 2.0 * zx * zy + cy;
      zx := tmp;
      Inc(Result);
    end;
  end;
end;
{ TMyMandelbrotThread }

constructor TMyMandelbrotThread.Create(CreateSuspended: boolean; ParamThreadNumber: integer; MInitRecord: TMInitParam);
begin
  inherited Create(True);
  Self.FreeOnTerminate  := False;
  Self.CPU              := MInitRecord.CPU;
  Self.Fcxmin           := MInitRecord.Fcxmin;
  Self.Fcxmax           := MInitRecord.Fcxmax;
  Self.Fcymin           := MInitRecord.Fcymin;
  Self.Fcymax           := MInitRecord.Fcymax;
  Self.Fixmax           := MInitRecord.Fixmax;
  Self.Fiymax           := MInitRecord.Fiymax;
  Self.MaxIterations    := MInitRecord.MaxIterations;
  Self.Pallette         := MInitRecord.Pallette;
  Self.ThreadNumber     := ParamThreadNumber;
  Self.fForceTerminate  := False;
  Self.fProgressPercent := 0;
  Self.SSAA := MInitRecord.SSAA;
  if not CreateSuspended then
    Self.Start;
end;


procedure TMyMandelbrotThread.Execute;
begin
  Self.DoMandelBrot;
end;

procedure TMyMandelbrotThread.InitTerminate;
begin
  Self.fForceTerminate := True;
end;
procedure TMyMandelbrotThread.ThreadFinished;
begin
  Form1.OnRenderThreadDone;
end;

//procedure TMyMandelbrotThread.CopyImage;
//begin
//  if not Self.fForceTerminate then
//    Form1.UpdateMandelbrotImage(MyImage, myixmin, myixmax, myiymax);
//end;

procedure TMyMandelbrotThread.DoMandelBrot;
const
  escaperadius = 2.0;
  er2          = escaperadius * escaperadius;
  SUB_OFFSETS  : array[0..3] of Double = (0.25, 0.75, 0.25, 0.75);
  SUB_OFFSETS_Y: array[0..3] of Double = (0.25, 0.25, 0.75, 0.75);

  function ColorsEqual(const A, B: TBGR): Boolean; inline;
  begin
    Result := (A.B = B.B) and (A.G = B.G) and (A.R = B.R);
  end;

  function EvalDeepPoint(const cxDD, cyDD: TDDouble; maxIter: Integer): Integer; inline;
  var
    cx, cy, cy2, dx, q, dcRe, dcIm: Double;
    zxDD, zyDD, zx2DD, zy2DD: TDDouble;
  begin
    cx := DDToDouble(cxDD);
    cy := DDToDouble(cyDD);
    cy2 := cy * cy;

    // 1. Period-2 bulb check
    dx := cx + 1.0;
    if (dx * dx + cy2) < 0.0625 then
      Exit(maxIter);

    // 2. Main cardioid check
    dx := cx - 0.25;
    q := dx * dx + cy2;
    if (q * (q + dx)) < (0.25 * cy2) then
      Exit(maxIter);

    // 3. Fast Hardware-Double Perturbation + Series Approximation
    if Form1.PerturbData.Active then
    begin
      dcRe := DDToDouble(DDSub(cxDD, Form1.PerturbData.RefC_Re));
      dcIm := DDToDouble(DDSub(cyDD, Form1.PerturbData.RefC_Im));
      Result := EvalMandelbrotPerturb(Form1.PerturbData, dcRe, dcIm, maxIter);
      if Result >= 0 then
        Exit;
    end;

    // 4. Exact 128-bit TDDouble fallback for Pauldelbrot glitches or escaped reference
    zxDD  := DDFromDouble(0.0);
    zyDD  := DDFromDouble(0.0);
    zx2DD := DDFromDouble(0.0);
    zy2DD := DDFromDouble(0.0);
    Result := 0;

    while (Result < maxIter) and ((zx2DD.hi + zy2DD.hi) < er2) do
    begin
      zyDD  := DDAdd(DDMulDouble(DDMul(zxDD, zyDD), 2.0), cyDD);
      zxDD  := DDAdd(DDSub(zx2DD, zy2DD), cxDD);
      zx2DD := DDSqr(zxDD);
      zy2DD := DDSqr(zyDD);
      Inc(Result);
    end;
  end;

var
  localix, localiy     : integer;
  subIdx, k            : integer;
  chunkHeight          : int64;
  totalSteps           : int64;
  cx, cy               : Double;
  subCx, subCy         : Double;
  cy2, dx, q           : Double;
  pixelwidth           : Double;
  pixelheight          : Double;
  zx, zy               : Double;
  zx2, zy2             : Double;
  cx4                  : TDouble4;
  iters4               : TInt4;
  allInside            : Boolean;
  cxDD, cyDD           : TDDouble;
  subCxDD, subCyDD     : TDDouble;
  pixelwidthDD         : TDDouble;
  pixelheightDD        : TDDouble;
  useDoubleDouble      : Boolean;
  iteration            : integer;
  maxiteration         : integer;
  rowPtr, prevRow, nextRow: PBGR;
  edgeMask             : array of Boolean;
  curCol, sampleBGR    : TBGR;
  isEdge               : Boolean;
  LUT                  : TBGRPalette;
  sumR, sumG, sumB     : Integer;
begin
  Self.fmyiymin := (Self.Fiymax * Self.ThreadNumber) div Self.CPU;
  Self.fmyiymax := (Self.Fiymax * (Self.ThreadNumber + 1)) div Self.CPU;
  chunkHeight   := Self.fmyiymax - Self.fmyiymin;

  if (Self.Fixmax <= 0) or (chunkHeight <= 0) then
  begin
    InterlockedExchange(fProgressPercent, 100);
    if not Self.fForceTerminate then
      Self.Synchronize(@ThreadFinished);
    Exit;
  end;

  maxiteration := Self.MaxIterations;
  LUT := BuildPaletteLUT(maxiteration, Self.Pallette);

  pixelwidthDD  := DDDivDouble(DDSub(Self.Fcxmax, Self.Fcxmin), Self.Fixmax);
  pixelheightDD := DDDivDouble(DDSub(Self.Fcymax, Self.Fcymin), Self.Fiymax);
  pixelwidth    := DDToDouble(pixelwidthDD);
  pixelheight   := DDToDouble(pixelheightDD);

  useDoubleDouble := (Abs(pixelwidth) < 1e-12) or (Abs(pixelheight) < 1e-12);

  if Self.SSAA then
  begin
    totalSteps := chunkHeight * 2;
    SetLength(edgeMask, Self.Fixmax);
  end
  else
    totalSteps := chunkHeight;

  if not useDoubleDouble then
  begin
    // =========================================================================
    // PASS 1 (64-bit Double): 4-wide parallel base render
    // =========================================================================
    for localiy := Self.fmyiymin to Self.fmyiymax - 1 do
    begin
      if Self.fForceTerminate then Exit;

      cy := DDToDouble(Self.Fcymin) + localiy * pixelheight;
      if Abs(cy) < pixelheight * 0.5 then cy := 0.0;
      cy2 := cy * cy;

      rowPtr := Form1.RowPointers[localiy];
      localix := 0;

      while localix <= Self.Fixmax - 4 do
      begin
        if Self.fForceTerminate then Exit;

        allInside := True;
        for k := 0 to 3 do
        begin
          cx := DDToDouble(Self.Fcxmin) + (localix + k) * pixelwidth;
          cx4[k] := cx;

          dx := cx + 1.0;
          if (dx * dx + cy2) >= 0.0625 then
          begin
            dx := cx - 0.25;
            q := dx * dx + cy2;
            if (q * (q + dx)) >= (0.25 * cy2) then
              allInside := False;
          end;
        end;

        if allInside then
        begin
          rowPtr[localix]     := LUT[maxiteration];
          rowPtr[localix + 1] := LUT[maxiteration];
          rowPtr[localix + 2] := LUT[maxiteration];
          rowPtr[localix + 3] := LUT[maxiteration];
        end
        else
        begin
          Mandelbrot4xPascal(cx4, cy, maxiteration, iters4);
          rowPtr[localix]     := LUT[iters4[0]];
          rowPtr[localix + 1] := LUT[iters4[1]];
          rowPtr[localix + 2] := LUT[iters4[2]];
          rowPtr[localix + 3] := LUT[iters4[3]];
        end;

        Inc(localix, 4);
      end;

      // Scalar tail for remaining 0..3 pixels
      while localix < Self.Fixmax do
      begin
        if Self.fForceTerminate then Exit;

        cx := DDToDouble(Self.Fcxmin) + localix * pixelwidth;
        dx := cx + 1.0;
        if (dx * dx + cy2) < 0.0625 then
          iteration := maxiteration
        else
        begin
          dx := cx - 0.25;
          q := dx * dx + cy2;
          if (q * (q + dx)) < (0.25 * cy2) then
            iteration := maxiteration
          else
          begin
            zx := 0.0; zy := 0.0; zx2 := 0.0; zy2 := 0.0;
            iteration := 0;
            while (iteration < maxiteration) and (zx2 + zy2 < er2) do
            begin
              zy  := 2.0 * zx * zy + cy;
              zx  := zx2 - zy2 + cx;
              zx2 := zx * zx;
              zy2 := zy * zy;
              Inc(iteration);
            end;
          end;
        end;

        rowPtr[localix] := LUT[iteration];
        Inc(localix);
      end;

      InterlockedExchange(fProgressPercent, (100 * (localiy - Self.fmyiymin + 1)) div totalSteps);
      if not Self.SSAA then
        InterlockedIncrement(Form1.CompletedRows);
    end;

    // =========================================================================
    // PASS 2 (64-bit Adaptive SSAA): Supersample ONLY edge pixels
    // =========================================================================
    if Self.SSAA then
    begin
      for localiy := Self.fmyiymin to Self.fmyiymax - 1 do
      begin
        if Self.fForceTerminate then Exit;

        rowPtr := Form1.RowPointers[localiy];
        if localiy > Self.fmyiymin then
          prevRow := Form1.RowPointers[localiy - 1]
        else
          prevRow := nil;
        if localiy < Self.fmyiymax - 1 then
          nextRow := Form1.RowPointers[localiy + 1]
        else
          nextRow := nil;

        for localix := 0 to Self.Fixmax - 1 do
        begin
          if (prevRow = nil) or (nextRow = nil) or (localix = 0) or (localix = Self.Fixmax - 1) then
            isEdge := True
          else
          begin
            curCol := rowPtr[localix];
            isEdge := (not ColorsEqual(curCol, rowPtr[localix - 1])) or
                      (not ColorsEqual(curCol, rowPtr[localix + 1])) or
                      (not ColorsEqual(curCol, prevRow[localix])) or
                      (not ColorsEqual(curCol, nextRow[localix]));
          end;
          edgeMask[localix] := isEdge;
        end;

        cy := DDToDouble(Self.Fcymin) + localiy * pixelheight;

        for localix := 0 to Self.Fixmax - 1 do
        begin
          if not edgeMask[localix] then
            Continue;

          if Self.fForceTerminate then Exit;

          cx := DDToDouble(Self.Fcxmin) + localix * pixelwidth;
          sumR := 0;
          sumG := 0;
          sumB := 0;

          for subIdx := 0 to 3 do
          begin
            subCx := cx + SUB_OFFSETS[subIdx] * pixelwidth;
            subCy := cy + SUB_OFFSETS_Y[subIdx] * pixelheight;
            cy2 := subCy * subCy;

            dx := subCx + 1.0;
            if (dx * dx + cy2) < 0.0625 then
              iteration := maxiteration
            else
            begin
              dx := subCx - 0.25;
              q := dx * dx + cy2;
              if (q * (q + dx)) < (0.25 * cy2) then
                iteration := maxiteration
              else
              begin
                zx := 0.0; zy := 0.0; zx2 := 0.0; zy2 := 0.0;
                iteration := 0;
                while (iteration < maxiteration) and (zx2 + zy2 < er2) do
                begin
                  zy  := 2.0 * zx * zy + subCy;
                  zx  := zx2 - zy2 + subCx;
                  zx2 := zx * zx;
                  zy2 := zy * zy;
                  Inc(iteration);
                end;
              end;
            end;

            sampleBGR := LUT[iteration];
            Inc(sumR, sampleBGR.R);
            Inc(sumG, sampleBGR.G);
            Inc(sumB, sampleBGR.B);
          end;

          rowPtr[localix].R := Byte(sumR shr 2);
          rowPtr[localix].G := Byte(sumG shr 2);
          rowPtr[localix].B := Byte(sumB shr 2);
        end;

        InterlockedExchange(fProgressPercent, (100 * (chunkHeight + (localiy - Self.fmyiymin + 1))) div totalSteps);
        InterlockedIncrement(Form1.CompletedRows);
      end;
    end;
  end
  else
  begin
    // =========================================================================
    // PASS 1 (Deep Zoom): Perturbation + Series Approximation + 128-bit fallback
    // =========================================================================
    for localiy := Self.fmyiymin to Self.fmyiymax - 1 do
    begin
      if Self.fForceTerminate then Exit;

      cyDD := DDAdd(Self.Fcymin, DDMulDouble(pixelheightDD, localiy));
      rowPtr := Form1.RowPointers[localiy];

      for localix := 0 to Self.Fixmax - 1 do
      begin
        if Self.fForceTerminate then Exit;

        cxDD := DDAdd(Self.Fcxmin, DDMulDouble(pixelwidthDD, localix));
        iteration := EvalDeepPoint(cxDD, cyDD, maxiteration);
        rowPtr[localix] := LUT[iteration];
      end;

      InterlockedExchange(fProgressPercent, (100 * (localiy - Self.fmyiymin + 1)) div totalSteps);
      if not Self.SSAA then
        InterlockedIncrement(Form1.CompletedRows);
    end;

    // =========================================================================
    // PASS 2 (Deep Zoom Adaptive SSAA): Supersample ONLY edge pixels
    // =========================================================================
    if Self.SSAA then
    begin
      for localiy := Self.fmyiymin to Self.fmyiymax - 1 do
      begin
        if Self.fForceTerminate then Exit;

        rowPtr := Form1.RowPointers[localiy];
        if localiy > Self.fmyiymin then
          prevRow := Form1.RowPointers[localiy - 1]
        else
          prevRow := nil;
        if localiy < Self.fmyiymax - 1 then
          nextRow := Form1.RowPointers[localiy + 1]
        else
          nextRow := nil;

        for localix := 0 to Self.Fixmax - 1 do
        begin
          if (prevRow = nil) or (nextRow = nil) or (localix = 0) or (localix = Self.Fixmax - 1) then
            isEdge := True
          else
          begin
            curCol := rowPtr[localix];
            isEdge := (not ColorsEqual(curCol, rowPtr[localix - 1])) or
                      (not ColorsEqual(curCol, rowPtr[localix + 1])) or
                      (not ColorsEqual(curCol, prevRow[localix])) or
                      (not ColorsEqual(curCol, nextRow[localix]));
          end;
          edgeMask[localix] := isEdge;
        end;

        cyDD := DDAdd(Self.Fcymin, DDMulDouble(pixelheightDD, localiy));

        for localix := 0 to Self.Fixmax - 1 do
        begin
          if not edgeMask[localix] then
            Continue;

          if Self.fForceTerminate then Exit;

          cxDD := DDAdd(Self.Fcxmin, DDMulDouble(pixelwidthDD, localix));
          sumR := 0;
          sumG := 0;
          sumB := 0;

          for subIdx := 0 to 3 do
          begin
            subCxDD := DDAdd(cxDD, DDMulDouble(pixelwidthDD, SUB_OFFSETS[subIdx]));
            subCyDD := DDAdd(cyDD, DDMulDouble(pixelheightDD, SUB_OFFSETS_Y[subIdx]));
            iteration := EvalDeepPoint(subCxDD, subCyDD, maxiteration);

            sampleBGR := LUT[iteration];
            Inc(sumR, sampleBGR.R);
            Inc(sumG, sampleBGR.G);
            Inc(sumB, sampleBGR.B);
          end;

          rowPtr[localix].R := Byte(sumR shr 2);
          rowPtr[localix].G := Byte(sumG shr 2);
          rowPtr[localix].B := Byte(sumB shr 2);
        end;

        InterlockedExchange(fProgressPercent, (100 * (chunkHeight + (localiy - Self.fmyiymin + 1))) div totalSteps);
        InterlockedIncrement(Form1.CompletedRows);
      end;
    end;
  end;

  InterlockedExchange(fProgressPercent, 100);
  if not Self.fForceTerminate then
    Self.Synchronize(@ThreadFinished);
end;




{ TMyJuliaThread }

constructor TMyJuliaThread.Create(CreateSuspended: boolean; ParamThreadNumber: integer; JInitRecord: TJInitParam);
begin
  inherited Create(True);
  Self.FreeOnTerminate  := False;
  Self.CPU              := JInitRecord.CPU;
  Self.SaveZoom         := JInitRecord.SaveZoom;
  Self.jcx              := JInitRecord.jcx;
  Self.jcy              := JInitRecord.jcy;
  Self.zoom             := JInitRecord.zoom;
  Self.MoveX            := JInitRecord.moveX;
  Self.MoveY            := JInitRecord.moveY;
  Self.jmaxiterations   := JInitRecord.jmaxiterations;
  Self.Pallette         := JInitRecord.Pallette;
  Self.Fixmax           := JInitRecord.Fixmax;
  Self.Fiymax           := JInitRecord.Fiymax;
  Self.ThreadNumber     := ParamThreadNumber;
  Self.SSAA             := JInitRecord.SSAA;
  Self.fForceTerminate  := False;
  Self.fProgressPercent := 0;
  if not CreateSuspended then
    Self.Start;
end;

procedure TMyJuliaThread.Execute;
begin
  Self.DoJulia;
end;

procedure TMyJuliaThread.InitTerminate;
begin
  Self.fForceTerminate := True;
end;
procedure TMyJuliaThread.ThreadFinished;
begin
  Form1.OnRenderThreadDone;
end;
procedure TMyJuliaThread.DoJulia;
const
  SUB_OFFSETS  : array[0..3] of Double = (0.25, 0.75, 0.25, 0.75);
  SUB_OFFSETS_Y: array[0..3] of Double = (0.25, 0.25, 0.75, 0.75);

  function ColorsEqual(const A, B: TBGR): Boolean; inline;
  begin
    Result := (A.B = B.B) and (A.G = B.G) and (A.R = B.R);
  end;

var
  jzx, jzy, tmp        : Double;
  cx, cy               : Double;
  moveXVal, moveYVal   : Double;
  x, y, subIdx         : integer;
  chunkHeight          : int64;
  totalSteps           : int64;
  i                    : integer;
  rowPtr, prevRow, nextRow: PBGR;
  edgeMask             : array of Boolean;
  curCol, sampleBGR    : TBGR;
  isEdge               : Boolean;
  sumR, sumG, sumB     : Integer;
  invHalfZoomX         : Double;
  invHalfZoomY         : Double;
  halfFixmax           : Double;
  halfFiymax           : Double;
  zoomVal              : Double;
  stepXDD, stepYDD     : TDDouble;
  jzxDD, jzyDD         : TDDouble;
  zx2DD, zy2DD         : TDDouble;
  useDoubleDouble      : Boolean;
  LUT                  : TBGRPalette;
begin
  Self.fmyiymin := (Self.Fiymax * Self.ThreadNumber) div Self.CPU;
  Self.fmyiymax := (Self.Fiymax * (Self.ThreadNumber + 1)) div Self.CPU;
  chunkHeight   := Self.fmyiymax - Self.fmyiymin;

  if (Self.Fixmax <= 0) or (chunkHeight <= 0) then
  begin
    InterlockedExchange(fProgressPercent, 100);
    if not Self.fForceTerminate then
      Self.Synchronize(@ThreadFinished);
    Exit;
  end;

  halfFixmax := Self.Fixmax * 0.5;
  halfFiymax := Self.Fiymax * 0.5;
  zoomVal    := DDToDouble(Self.zoom);
  if zoomVal = 0.0 then zoomVal := 1.0;

  invHalfZoomX := 2.0 / (0.5 * zoomVal * Self.Fixmax);
  invHalfZoomY := 2.0 / (0.5 * zoomVal * Self.Fiymax);

  useDoubleDouble := (Abs(invHalfZoomX) < 1e-12) or (Abs(invHalfZoomY) < 1e-12) or
                     (Abs(Self.jcx.lo) > 0.0) or (Abs(Self.jcy.lo) > 0.0);

  LUT := BuildPaletteLUT(Self.jmaxiterations, Self.Pallette);

  if Self.SSAA then
  begin
    totalSteps := chunkHeight * 2;
    SetLength(edgeMask, Self.Fixmax);
  end
  else
    totalSteps := chunkHeight;

  if not useDoubleDouble then
  begin
    cx := DDToDouble(Self.jcx);
    cy := DDToDouble(Self.jcy);
    moveXVal := DDToDouble(Self.moveX);
    moveYVal := DDToDouble(Self.moveY);

    // =========================================================================
    // PASS 1: Fast 1x base render
    // =========================================================================
    for y := Self.fmyiymin to Self.fmyiymax - 1 do
    begin
      if Self.fForceTerminate then Exit;

      rowPtr := Form1.RowPointers[y];

      for x := 0 to Self.Fixmax - 1 do
      begin
        if Self.fForceTerminate then Exit;

        jzx := (x - halfFixmax) * invHalfZoomX + moveXVal;
        jzy := (y - halfFiymax) * invHalfZoomY + moveYVal;
        i := 0;

        while (jzx * jzx + jzy * jzy < 4.0) and (i < Self.jmaxiterations) do
        begin
          tmp := jzx * jzx - jzy * jzy + cx;
          jzy := 2.0 * jzx * jzy + cy;
          jzx := tmp;
          Inc(i);
        end;

        rowPtr[x] := LUT[i];
      end;

      InterlockedExchange(fProgressPercent, (100 * (y - Self.fmyiymin + 1)) div totalSteps);
      if not Self.SSAA then
        InterlockedIncrement(Form1.CompletedRows);
    end;

    // =========================================================================
    // PASS 2 (Adaptive SSAA): Supersample ONLY edge pixels where neighbors differ
    // =========================================================================
    if Self.SSAA then
    begin
      for y := Self.fmyiymin to Self.fmyiymax - 1 do
      begin
        if Self.fForceTerminate then Exit;

        rowPtr := Form1.RowPointers[y];
        if y > Self.fmyiymin then
          prevRow := Form1.RowPointers[y - 1]
        else
          prevRow := nil;
        if y < Self.fmyiymax - 1 then
          nextRow := Form1.RowPointers[y + 1]
        else
          nextRow := nil;

        for x := 0 to Self.Fixmax - 1 do
        begin
          if (prevRow = nil) or (nextRow = nil) or (x = 0) or (x = Self.Fixmax - 1) then
            isEdge := True
          else
          begin
            curCol := rowPtr[x];
            isEdge := (not ColorsEqual(curCol, rowPtr[x - 1])) or
                      (not ColorsEqual(curCol, rowPtr[x + 1])) or
                      (not ColorsEqual(curCol, prevRow[x])) or
                      (not ColorsEqual(curCol, nextRow[x]));
          end;
          edgeMask[x] := isEdge;
        end;

        for x := 0 to Self.Fixmax - 1 do
        begin
          if not edgeMask[x] then
            Continue;

          if Self.fForceTerminate then Exit;

          sumR := 0;
          sumG := 0;
          sumB := 0;

          for subIdx := 0 to 3 do
          begin
            jzx := ((x + SUB_OFFSETS[subIdx]) - halfFixmax) * invHalfZoomX + moveXVal;
            jzy := ((y + SUB_OFFSETS_Y[subIdx]) - halfFiymax) * invHalfZoomY + moveYVal;
            i := 0;

            while (jzx * jzx + jzy * jzy < 4.0) and (i < Self.jmaxiterations) do
            begin
              tmp := jzx * jzx - jzy * jzy + cx;
              jzy := 2.0 * jzx * jzy + cy;
              jzx := tmp;
              Inc(i);
            end;

            sampleBGR := LUT[i];
            Inc(sumR, sampleBGR.R);
            Inc(sumG, sampleBGR.G);
            Inc(sumB, sampleBGR.B);
          end;

          rowPtr[x].R := Byte(sumR shr 2);
          rowPtr[x].G := Byte(sumG shr 2);
          rowPtr[x].B := Byte(sumB shr 2);
        end;

        InterlockedExchange(fProgressPercent, (100 * (chunkHeight + (y - Self.fmyiymin + 1))) div totalSteps);
        InterlockedIncrement(Form1.CompletedRows);
      end;
    end;
  end
  else
  begin
    stepXDD := DDDivDouble(DDFromDouble(4.0), zoomVal * Self.Fixmax);
    stepYDD := DDDivDouble(DDFromDouble(4.0), zoomVal * Self.Fiymax);

    // =========================================================================
    // PASS 1 (128-bit TDDouble): Fast 1x base render
    // =========================================================================
    for y := Self.fmyiymin to Self.fmyiymax - 1 do
    begin
      if Self.fForceTerminate then Exit;

      rowPtr := Form1.RowPointers[y];

      for x := 0 to Self.Fixmax - 1 do
      begin
        if Self.fForceTerminate then Exit;

        jzxDD := DDAdd(Self.moveX, DDMulDouble(stepXDD, x - halfFixmax));
        jzyDD := DDAdd(Self.moveY, DDMulDouble(stepYDD, y - halfFiymax));
        zx2DD := DDSqr(jzxDD);
        zy2DD := DDSqr(jzyDD);
        i := 0;

        while ((zx2DD.hi + zy2DD.hi) < 4.0) and (i < Self.jmaxiterations) do
        begin
          jzyDD := DDAdd(DDMulDouble(DDMul(jzxDD, jzyDD), 2.0), Self.jcy);
          jzxDD := DDAdd(DDSub(zx2DD, zy2DD), Self.jcx);
          zx2DD := DDSqr(jzxDD);
          zy2DD := DDSqr(jzyDD);
          Inc(i);
        end;

        rowPtr[x] := LUT[i];
      end;

      InterlockedExchange(fProgressPercent, (100 * (y - Self.fmyiymin + 1)) div totalSteps);
      if not Self.SSAA then
        InterlockedIncrement(Form1.CompletedRows);
    end;

    // =========================================================================
    // PASS 2 (128-bit Adaptive SSAA): Supersample ONLY edge pixels
    // =========================================================================
    if Self.SSAA then
    begin
      for y := Self.fmyiymin to Self.fmyiymax - 1 do
      begin
        if Self.fForceTerminate then Exit;

        rowPtr := Form1.RowPointers[y];
        if y > Self.fmyiymin then
          prevRow := Form1.RowPointers[y - 1]
        else
          prevRow := nil;
        if y < Self.fmyiymax - 1 then
          nextRow := Form1.RowPointers[y + 1]
        else
          nextRow := nil;

        for x := 0 to Self.Fixmax - 1 do
        begin
          if (prevRow = nil) or (nextRow = nil) or (x = 0) or (x = Self.Fixmax - 1) then
            isEdge := True
          else
          begin
            curCol := rowPtr[x];
            isEdge := (not ColorsEqual(curCol, rowPtr[x - 1])) or
                      (not ColorsEqual(curCol, rowPtr[x + 1])) or
                      (not ColorsEqual(curCol, prevRow[x])) or
                      (not ColorsEqual(curCol, nextRow[x]));
          end;
          edgeMask[x] := isEdge;
        end;

        for x := 0 to Self.Fixmax - 1 do
        begin
          if not edgeMask[x] then
            Continue;

          if Self.fForceTerminate then Exit;

          sumR := 0;
          sumG := 0;
          sumB := 0;

          for subIdx := 0 to 3 do
          begin
            jzxDD := DDAdd(Self.moveX, DDMulDouble(stepXDD, (x + SUB_OFFSETS[subIdx]) - halfFixmax));
            jzyDD := DDAdd(Self.moveY, DDMulDouble(stepYDD, (y + SUB_OFFSETS_Y[subIdx]) - halfFiymax));
            zx2DD := DDSqr(jzxDD);
            zy2DD := DDSqr(jzyDD);
            i := 0;

            while ((zx2DD.hi + zy2DD.hi) < 4.0) and (i < Self.jmaxiterations) do
            begin
              jzyDD := DDAdd(DDMulDouble(DDMul(jzxDD, jzyDD), 2.0), Self.jcy);
              jzxDD := DDAdd(DDSub(zx2DD, zy2DD), Self.jcx);
              zx2DD := DDSqr(jzxDD);
              zy2DD := DDSqr(jzyDD);
              Inc(i);
            end;

            sampleBGR := LUT[i];
            Inc(sumR, sampleBGR.R);
            Inc(sumG, sampleBGR.G);
            Inc(sumB, sampleBGR.B);
          end;

          rowPtr[x].R := Byte(sumR shr 2);
          rowPtr[x].G := Byte(sumG shr 2);
          rowPtr[x].B := Byte(sumB shr 2);
        end;

        InterlockedExchange(fProgressPercent, (100 * (chunkHeight + (y - Self.fmyiymin + 1))) div totalSteps);
        InterlockedIncrement(Form1.CompletedRows);
      end;
    end;
  end;

  InterlockedExchange(fProgressPercent, 100);
  if not Self.fForceTerminate then
    Self.Synchronize(@ThreadFinished);
end;



{ TForm1 }

procedure TForm1.CleanupThreads;
var
  i: integer;
  AnyRunning: boolean;
begin
  for i := 0 to CPU - 1 do
  begin
    if Assigned(MThreads[i]) then MThreads[i].InitTerminate;
    if Assigned(JThreads[i]) then JThreads[i].InitTerminate;
  end;

  repeat
    AnyRunning := False;
    CheckSynchronize(5);
    for i := 0 to CPU - 1 do
    begin
      if Assigned(MThreads[i]) and (not MThreads[i].Finished) then AnyRunning := True;
      if Assigned(JThreads[i]) and (not JThreads[i].Finished) then AnyRunning := True;
    end;
  until not AnyRunning;

  for i := 0 to CPU - 1 do
  begin
    FreeAndNil(MThreads[i]);
    FreeAndNil(JThreads[i]);
  end;

  FreeAndNil(RenderBitmap);
end;

procedure TForm1.OnRenderThreadDone;
var
  remaining: integer;
begin
  remaining := InterlockedDecrement(ActiveRenderThreads);
  if remaining <= 0 then
  begin
    if Assigned(RenderBitmap) then
    begin
      case TimerSet of
        tsMandelbrot:
          begin
            if not saving then
              MandelbrotImage.Picture.Bitmap.Assign(RenderBitmap)
            else
              Form2.SaveImage.Picture.Bitmap.Assign(RenderBitmap);
            JuliaSync := False;
          end;
        tsJulia:
          begin
            if not saving then
              JuliaImage.Picture.Bitmap.Assign(RenderBitmap)
            else
              Form2.SaveImage.Picture.Bitmap.Assign(RenderBitmap);
          end;
      end;
      FreeAndNil(RenderBitmap);
    end;

    Form1.StopTime := now;
    EnableAllControls;
    ThreadsDone := True;
  end;
end;



procedure TForm1.EnableAllControls;
begin
  Form1.BorderIcons := [biMaximize, biMinimize, biSystemMenu];
  RadioGroup1.Enabled := True;
  Edit1.Enabled := True;
  UpDown1.Enabled := True;
  BitBtn2.Enabled := True;
  BitBtn3.Enabled := True;
  Timer1.Enabled := False;
  MSSAACheckBox.Enabled := True;
  JSSAACheckBox1.Enabled := True;
  Timer1Timer(nil);
end;

procedure TForm1.DisableAllControls;
begin
  Form1.BorderIcons := [biSystemMenu];
  RadioGroup1.Enabled := False;
  Edit1.Enabled := False;
  UpDown1.Enabled := False;
  BitBtn2.Enabled := False;
  BitBtn3.Enabled := False;
  MSSAACheckBox.Enabled := False;
  JSSAACheckBox1.Enabled := False;
  Timer1.Enabled := True;
end;

{$IFDEF UNIX}
function sysconf(i: cint): clong; cdecl; external name 'sysconf';
{$ENDIF}

procedure TForm1.FormCreate(Sender: TObject);
var
  LocalCPU, i: integer;
begin
  LocalCPU := {$IFDEF WINDOWS} GetCPUCount(); {$ENDIF}
              {$IFDEF UNIX}    sysconf(83);   {$ENDIF}
  if LocalCPU > 2 then
    CPU := LocalCPU - 2
  else
    CPU := LocalCPU;
  try
    if Paramcount <> 0 then
    begin
      if (StrToInt(paramstr(1)) <= 2 * (CPU + 2)) and
         (StrToInt(paramstr(1)) <> 0) then
        CPU := StrToInt(paramstr(1));
    end;
  except
  end;
  VisibleControlPanel := True;
  Timer1.Interval := 50;

  Caption := 'Fractals on ' + IntToStr(CPU) + ' threads (128-bit DD)';
  SetLength(MThreads, CPU);
  SetLength(JThreads, CPU);

  JuliaImage.Picture.Bitmap.PixelFormat := pf24bit;
  MandelbrotImage.Picture.Bitmap.PixelFormat := pf24bit;
  JuliaImage.Align := alClient;
  MandelbrotImage.Align := alClient;

  ASaveZoom := StrToInt(Label32.Caption);
  ThreadsDone := True;
  JuliaImage.Hide;
  JuliaSync := False;

  SetLength(MandelProgress, CPU);
  ProgressBar2.Max := CPU;
  SetLength(JuliaProgress, CPU);
  ProgressBar1.Max := CPU;

  for i := 0 to CPU - 1 do
  begin
    MandelProgress[i] := TProgressBar.Create(Self);
    MandelProgress[i].Parent := Form1.Panel5;
    MandelProgress[i].Left := (Panel5.Width - 5) div CPU * i + 5;
    MandelProgress[i].Width := (Panel5.Width - 5) div CPU - 1;
    MandelProgress[i].Height := 18;
    MandelProgress[i].Top := ProgressBar2.Top - 22;
    MandelProgress[i].Enabled := True;
    MandelProgress[i].Visible := True;
    MandelProgress[i].Style := pbstNormal;
    MandelProgress[i].Smooth := False;
    MandelProgress[i].Hint := 'Thread #' + IntToStr(i + 1) + ' progress';
    MandelProgress[i].ShowHint := True;
    MandelProgress[i].BorderWidth := 1;
    MandelProgress[i].Orientation := pbVertical;
  end;

  for i := 0 to CPU - 1 do
  begin
    JuliaProgress[i] := TProgressBar.Create(Self);
    JuliaProgress[i].Parent := Form1.Panel7;
    JuliaProgress[i].Left := (Panel7.Width - 5) div CPU * i + 5;
    JuliaProgress[i].Width := (Panel7.Width - 5) div CPU - 1;
    JuliaProgress[i].Height := 18;
    JuliaProgress[i].Top := ProgressBar1.Top - 22;
    JuliaProgress[i].Enabled := True;
    JuliaProgress[i].Visible := True;
    JuliaProgress[i].Style := pbstNormal;
    JuliaProgress[i].Smooth := False;
    JuliaProgress[i].Hint := 'Thread #' + IntToStr(i + 1) + ' progress';
    JuliaProgress[i].ShowHint := True;
    JuliaProgress[i].BorderWidth := 1;
    JuliaProgress[i].Orientation := pbVertical;
  end;

  MandelbrotImage.Canvas.Brush.Color := clWhite;
  MandelbrotImage.Canvas.AutoRedraw := True;
  JuliaImage.Canvas.Brush.Color := clWhite;
  JuliaImage.Canvas.AutoRedraw := True;
  UpdateDefaultParameters();
  UpdateInfo();
  x1 := 1;
  x2 := 1;
  y1 := 1;
  y2 := 1;
  MandelbrotDrawed := False;
  Pallette := 1;
end;

procedure TForm1.UpdateInfo();
begin
  // Mandelbrot
  Mcx1minLabel.Caption := 'cx1=' + FloatToStrF(DDToDouble(cxminabs), ffnumber, 2, 6);
  Mcx2minLabel.Caption := 'cx2=' + FloatToStrF(DDToDouble(cxmaxabs), ffnumber, 2, 6);
  Mcy1minLabel.Caption := 'cy1=' + FloatToStrF(DDToDouble(cyminabs), ffnumber, 2, 6);
  Mcy2minLabel.Caption := 'cy2=' + FloatToStrF(DDToDouble(cymaxabs), ffnumber, 2, 6);
  Mcx1minLabel.Hint := 'cx1=' + DDToFullString(cxminabs);
  Mcx2minLabel.Hint := 'cx2=' + DDToFullString(cxmaxabs);
  Mcy1minLabel.Hint := 'cy1=' + DDToFullString(cyminabs);
  Mcy2minLabel.Hint := 'cy2=' + DDToFullString(cymaxabs);

  Mcx1curLabel.Caption := 'cx1=' + FloatToStrF(DDToDouble(cxmin), ffnumber, 2, 4);
  Mcx2curLabel.Caption := 'cx2=' + FloatToStrF(DDToDouble(cxmax), ffnumber, 2, 4);
  Mcy1curLabel.Caption := 'cy1=' + FloatToStrF(DDToDouble(cymin), ffnumber, 2, 4);
  Mcy2curLabel.Caption := 'cy2=' + FloatToStrF(DDToDouble(cymax), ffnumber, 2, 4);
  Mcx1curLabel.Hint := 'cx1=' + DDToFullString(cxmin);
  Mcx2curLabel.Hint := 'cx2=' + DDToFullString(cxmax);
  Mcy1curLabel.Hint := 'cy1=' + DDToFullString(cymin);
  Mcy2curLabel.Hint := 'cy2=' + DDToFullString(cymax);

  MTopLeftCoordinatesLabel.Caption := 'Top Left: (' + IntToStr(x1) + ', ' + IntToStr(y1) + ')';
  MCurrentCoordinatesLabel.Caption := 'Current:  (' + IntToStr(x2) + ', ' + IntToStr(y2) + ')';
  MResolutionLabel.Caption := 'Resolution: ' + IntToStr(ixmax) + ' x ' + IntToStr(iymax) + ' pixels';
  MZoomLabel.Caption := 'Zoom=' + FloatToStrF(MZoom, ffExponent, 4, 2);

  // Julia
  JcxLabel.Caption := 'cx=' + FloatToStrF(DDToDouble(jcx), ffnumber, 2, 16);
  JcyLabel.Caption := 'cy=' + FloatToStrF(DDToDouble(jcy), ffnumber, 2, 16);
  JcxLabel.Hint := 'cx=' + DDToFullString(jcx);
  JcyLabel.Hint := 'cy=' + DDToFullString(jcy);

  JX1Label.Caption := 'Top Left: (' + IntToStr(jx1) + ', ' + IntToStr(jy1) + ')';
  JX2Label.Caption := 'Current:  (' + IntToStr(jx2) + ', ' + IntToStr(jy2) + ')';
  JZoomLabel.Caption := 'Zoom=' + FloatToStrF(DDToDouble(zoom), ffExponent, 4, 2);
  JPanXLabel.Caption := 'Pan X=' + FloatToStrF(DDToDouble(MoveX), ffnumber, 2, 4);
  JPanYLabel.Caption := 'Pan Y=' + FloatToStrF(DDToDouble(MoveY), ffnumber, 2, 4);
  JPanXLabel.Hint := 'Pan X=' + DDToFullString(MoveX);
  JPanYLabel.Hint := 'Pan Y=' + DDToFullString(MoveY);

  if JuliaSync then
  begin
    JDrawingLabel.Caption := 'Drawing Corresponding Julia Set With:';
    RadioGroup1.Items[1] := 'Corresponding Julia Set';
    Panel8.Font.Color := clRed;
    Panel7.BevelColor := clRed;
    Panel8.BevelColor := clRed;
    Panel13.BevelColor := clRed;
    Panel14.BevelColor := clRed;
    Label7.Font.Color := clRed;
    Label20.Font.Color := clRed;
    JDrawingLabel.Font.Color := clRed;
  end
  else
  begin
    JDrawingLabel.Caption := 'Drawing Default Julia Set With:';
    RadioGroup1.Items[1] := 'Default Julia Set';
    Panel8.Font.Color := clGreen;
    Panel7.BevelColor := clGreen;
    Panel8.BevelColor := clGreen;
    Panel13.BevelColor := clGreen;
    Panel14.BevelColor := clGreen;
    Label7.Font.Color := clGreen;
    Label20.Font.Color := clGreen;
    JDrawingLabel.Font.Color := clGreen;
  end;
end;

procedure TForm1.UpdateInfoNonCommitted(const acx1, acx2, acy1, acy2: TDDouble);
begin
  Mcx1curLabel.Caption := 'cx1=' + FloatToStrF(DDToDouble(acx1), ffnumber, 2, 4);
  Mcx2curLabel.Caption := 'cx2=' + FloatToStrF(DDToDouble(acx2), ffnumber, 2, 4);
  Mcy1curLabel.Caption := 'cy1=' + FloatToStrF(DDToDouble(acy1), ffnumber, 2, 4);
  Mcy2curLabel.Caption := 'cy2=' + FloatToStrF(DDToDouble(acy2), ffnumber, 2, 4);
  Mcx1curLabel.Hint := 'cx1=' + DDToFullString(acx1);
  Mcx2curLabel.Hint := 'cx2=' + DDToFullString(acx2);
  Mcy1curLabel.Hint := 'cy1=' + DDToFullString(acy1);
  Mcy2curLabel.Hint := 'cy2=' + DDToFullString(acy2);
end;

procedure TForm1.UpdateDefaultParameters();
begin
  // Julia
  jcx   := DDFromDouble(-0.7);
  jcy   := DDFromDouble(0.27015);
  zoom  := DDFromDouble(1.0);
  moveX := DDFromDouble(0.0);
  moveY := DDFromDouble(0.0);

  // Mandelbrot
  cxmin    := DDFromDouble(-2.01);
  cxmax    := DDFromDouble(2.01);
  cymin    := DDFromDouble(-2.01);
  cymax    := DDFromDouble(2.01);
  cxminabs := cxmin;
  cxmaxabs := cxmax;
  cyminabs := cymin;
  cymaxabs := cymax;
  MZoom    := 1.0;
end;

procedure TForm1.MandelbrotImageMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if saving then exit;
  case Button of
    mbleft:
      begin
        if Shift = [ssShift, ssLeft] then
        begin
          x1 := X;
          y1 := Y;
          x2 := X + 1;
          y2 := Y + 1;
          Shape1.Height := 0;
          Shape1.Width := 0;
          Shape1.Left := x1;
          Shape1.Top := y1;
          Shape1.Show;
          if (DDToDouble(DDSub(cxmaxabs, cxminabs)) = 0.0) or (DDToDouble(DDSub(cymaxabs, cyminabs)) = 0.0) then
          begin
            MessageBox(0, PChar('Max zoom reached.'), PChar('The end'), MB_ICONWARNING);
            Shape1.Hide;
            Exit;
          end
          else
          begin
            cxmin := DDInterp(cxminabs, cxmaxabs, x1, MandelbrotImage.Width);
            cxmax := DDInterp(cxminabs, cxmaxabs, x2, MandelbrotImage.Width);
            cymin := DDInterp(cyminabs, cymaxabs, y1, MandelbrotImage.Height);
            cymax := DDInterp(cyminabs, cymaxabs, y2, MandelbrotImage.Height);
            UpdateInfo();
          end;
        end;
      end;
    mbRight:
      begin
        jcx := DDInterp(cxminabs, cxmaxabs, X, MandelbrotImage.Width);
        jcy := DDInterp(cyminabs, cymaxabs, Y, MandelbrotImage.Height);
        zoom := DDFromDouble(1.0);
        MoveX := DDFromDouble(0.0);
        MoveY := DDFromDouble(0.0);
        JuliaSync := True;
        Form1.MouseDownFromMandelbrot := True;
        RadioGroup1.ItemIndex := 1;
        ixmax := JuliaImage.Width;
        iymax := JuliaImage.Height;
        UpdateInfo();
        BitBtn2Click(Nil);
      end;
  end;
end;


procedure TForm1.MandelbrotImageMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  divergence: string;
  iterCount, maxIter: integer;
  curCx, curCy: TDDouble;
begin
  if saving then exit;
  if (DDToDouble(DDSub(cxmaxabs, cxminabs)) = 0.0) or (DDToDouble(DDSub(cymaxabs, cyminabs)) = 0.0) then
    exit;

  maxIter := StrToIntDef(Edit1.Text, 200);
  if maxIter <= 0 then maxIter := 1;

  if (X >= 0) and (X < MandelbrotImage.Width) and (Y >= 0) and (Y < MandelbrotImage.Height) then
  begin
    curCx := DDInterp(cxminabs, cxmaxabs, X, MandelbrotImage.Width);
    curCy := DDInterp(cyminabs, cymaxabs, Y, MandelbrotImage.Height);
    iterCount := CalcMandelbrotIterations(curCx, curCy, maxIter);
    if iterCount >= maxIter then
      divergence := 'none'
    else
      divergence := IntToStr(iterCount);
    MDivergenceLabel.Caption := 'Divergence: ' + divergence;
  end;

  x2 := X;
  y2 := Y;
  if (x2 > ixmax) then x2 := ixmax;
  if (y2 > iymax) then y2 := iymax;
  if (x2 = x1) then inc(x2);
  if (y2 = y1) then inc(y2);
  if (x2 <= 0) then x2 := 1;
  if (y2 <= 0) then y2 := 1;

  if Shift = [ssShift, ssLeft] then
  begin
    cxmin := DDInterp(cxminabs, cxmaxabs, x1, MandelbrotImage.Width);
    cxmax := DDInterp(cxminabs, cxmaxabs, x2, MandelbrotImage.Width);
    cymin := DDInterp(cyminabs, cymaxabs, y1, MandelbrotImage.Height);
    cymax := DDInterp(cyminabs, cymaxabs, y2, MandelbrotImage.Height);
    UpdateInfo();
    Shape1.Left := Min(x1, x2);
    Shape1.Top := Min(y1, y2);
    Shape1.Width := Abs(x2 - x1);
    Shape1.Height := Abs(y2 - y1);
  end
  else
  begin
    acxmin := DDInterp(cxminabs, cxmaxabs, x1, MandelbrotImage.Width);
    acxmax := DDInterp(cxminabs, cxmaxabs, x2, MandelbrotImage.Width);
    acymin := DDInterp(cyminabs, cymaxabs, y1, MandelbrotImage.Height);
    acymax := DDInterp(cyminabs, cymaxabs, y2, MandelbrotImage.Height);
    UpdateInfo();
    UpdateInfoNonCommitted(acxmin, acxmax, acymin, acymax);
  end;
end;

procedure TForm1.MandelbrotImageMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  tmp: TDDouble;
begin
  if saving then exit;
  if (Button = mbLeft) and (Shift = [ssShift]) then
  begin
    Shape1.Hide;
    if DDToDouble(cxmin) > DDToDouble(cxmax) then
    begin
      tmp := cxmin;
      cxmin := cxmax;
      cxmax := tmp;
    end;
    if DDToDouble(cymin) > DDToDouble(cymax) then
    begin
      tmp := cymin;
      cymin := cymax;
      cymax := tmp;
    end;

    cxminabs := cxmin;
    cxmaxabs := cxmax;
    cyminabs := cymin;
    cymaxabs := cymax;

    if (DDToDouble(DDSub(cxmaxabs, cxminabs)) = 0.0) or (DDToDouble(DDSub(cymaxabs, cyminabs)) = 0.0) then
    begin
      MessageBox(0, PChar('Max zoom reached.'), PChar('The end'), MB_ICONWARNING);
      Exit;
    end;

    if (Abs(x2 - x1) > 2) and (Abs(y2 - y1) > 2) and MandelbrotDrawed then
    begin
      MZoom := MZoom * Min(ixmax / Abs(x2 - x1), iymax / Abs(y2 - y1));
      UpdateInfo();
      BitBtn2Click(Nil);
    end;
  end;
end;

procedure TForm1.MandelbrotImageResize(Sender: TObject);
begin
  ixmax := MandelbrotImage.Width;
  iymax := MandelbrotImage.Height;
  MandelbrotImage.Picture.Bitmap.SetSize(ixmax, iymax);
end;
procedure TForm1.JuliaImageMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if saving then exit;
  case Button of
    mbleft:
      begin
        if Shift = [SSShift, ssLeft] then
        begin
          jx1 := X;
          jy1 := Y;
          Shape1.Height := 0;
          Shape1.Width := 0;
          Shape1.Left := jx1;
          Shape1.Top := jy1;
          Shape1.Show;
          UpdateInfo();
        end;
      end;
    mbright: Form1.MouseDownFromMandelbrot := False;
  end;
end;

procedure TForm1.JuliaImageMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  divergence: String;
  iterCount, maxIter: integer;
  curZxDD, curZyDD: TDDouble;
  stepXDD, stepYDD: TDDouble;
  zoomVal: Double;
begin
  if saving then exit;
  jx2 := X;
  jy2 := Y;
  if (jx2 > ixmax) then jx2 := ixmax;
  if (jy2 > iymax) then jy2 := iymax;
  if (jx2 = jx1) then inc(jx2);
  if (jy2 = jy1) then inc(jy2);
  if (jx2 <= 0) then jx2 := 1;
  if (jy2 <= 0) then jy2 := 1;

  maxIter := StrToIntDef(Edit1.Text, 200);
  if maxIter <= 0 then maxIter := 1;

  if (X >= 0) and (X < JuliaImage.Width) and (Y >= 0) and (Y < JuliaImage.Height) and (ixmax > 0) and (iymax > 0) then
  begin
    zoomVal := DDToDouble(zoom);
    if zoomVal = 0.0 then zoomVal := 1.0;
    stepXDD := DDDivDouble(DDFromDouble(4.0), zoomVal * ixmax);
    stepYDD := DDDivDouble(DDFromDouble(4.0), zoomVal * iymax);
    curZxDD := DDAdd(moveX, DDMulDouble(stepXDD, X - ixmax * 0.5));
    curZyDD := DDAdd(moveY, DDMulDouble(stepYDD, Y - iymax * 0.5));

    iterCount := CalcJuliaIterations(curZxDD, curZyDD, jcx, jcy, maxIter);
    if iterCount >= maxIter then
      divergence := 'none'
    else
      divergence := IntToStr(iterCount);
    JDivergenceLabel.Caption := 'Divergence: ' + divergence;
  end;

  UpdateInfo();
  Shape1.Left := Min(jx1, jx2);
  Shape1.Top := Min(jy1, jy2);
  Shape1.Width := Abs(jx2 - jx1);
  Shape1.Height := Abs(jy2 - jy1);
end;

procedure TForm1.JuliaImageMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  zoomVal, newZoomVal: Double;
  stepXDD, stepYDD: TDDouble;
begin
  if saving then exit;
  case Button of
    mbleft:
      begin
        if Shift = [ssShift] then
        begin
          if ((Abs(jx2 - jx1) > 10) and (Abs(jy2 - jy1) > 10)) then
          begin
            zoomVal := DDToDouble(zoom);
            if zoomVal = 0.0 then zoomVal := 1.0;

            stepXDD := DDDivDouble(DDFromDouble(4.0), zoomVal * ixmax);
            stepYDD := DDDivDouble(DDFromDouble(4.0), zoomVal * iymax);

            re_left   := DDAdd(MoveX, DDMulDouble(stepXDD, Min(jx1, jx2) - ixmax * 0.5));
            im_top    := DDAdd(MoveY, DDMulDouble(stepYDD, Min(jy1, jy2) - iymax * 0.5));
            re_right  := DDAdd(MoveX, DDMulDouble(stepXDD, Max(jx1, jx2) - ixmax * 0.5));
            im_bottom := DDAdd(MoveY, DDMulDouble(stepYDD, Max(jy1, jy2) - iymax * 0.5));

            MoveX := DDDivDouble(DDAdd(re_left, re_right), 2.0);
            MoveY := DDDivDouble(DDAdd(im_top, im_bottom), 2.0);

            zoom_x := DDFromDouble(zoomVal * ixmax / Abs(jx2 - jx1));
            zoom_y := DDFromDouble(zoomVal * iymax / Abs(jy2 - jy1));
            newZoomVal := Min(DDToDouble(zoom_x), DDToDouble(zoom_y)) * 0.95;
            zoom := DDFromDouble(newZoomVal);

            UpdateInfo();
            BitBtn2Click(Nil);
          end;
          Shape1.Hide;
        end;
      end;
    mbRight:
      begin
        if Form1.MouseDownFromMandelbrot then
        begin
          // Ignore the MouseUp triggered by the right-click that started on MandelbrotImage
          Form1.MouseDownFromMandelbrot := False;
        end
        else
        begin
          // Right-clicking directly on JuliaImage switches back to Mandelbrot
          JuliaSync := False;
          RadioGroup1.ItemIndex := 0;
          UpdateInfo();
          if MandelbrotDrawed then
          begin
            JuliaImage.Hide;
            MandelbrotImage.Show;
          end
          else
            BitBtn2Click(Nil);
        end;
      end;
  end;
end;


procedure TForm1.JuliaImageResize(Sender: TObject);
begin
  ixmax := JuliaImage.Width;
  iymax := JuliaImage.Height;
  JuliaImage.Picture.Bitmap.SetSize(ixmax, iymax);
end;

procedure TForm1.Label32Click(Sender: TObject);
begin
end;

procedure TForm1.RadioGroup1SelectionChanged(Sender: TObject);
begin
  case RadioGroup1.ItemIndex of
    1:
      begin
        MandelbrotImage.Hide;
        JuliaImage.Show;
      end;
    0:
      begin
        MandelbrotImage.Show;
        JuliaImage.Hide;
      end;
  end;
end;

procedure TForm1.RadioGroup2SelectionChanged(Sender: TObject);
begin
  Form1.Pallette := RadioGroup2.ItemIndex + 1;
end;

procedure TForm1.SaveDialog1TypeChange(Sender: TObject);
var
  sa: TStringArray;
  index: Integer;
begin
  sa := SaveDialog1.Filter.Split('|');
  index := (SaveDialog1.FilterIndex - 1) * 2;
  SaveDialog1.DefaultExt := sa[index];
end;

procedure TForm1.SpeedButton2Click(Sender: TObject);
begin
  VisibleControlPanel := not VisibleControlPanel;
  Panel4.Visible := VisibleControlPanel;

  if Panel4.Visible then
  begin
    Panel3.Width := 382;
    SpeedButton2.Left := 345;
    SpeedButton2.ImageIndex := 1;
    SpeedButton2.Hint := 'Hide Control Panel';
  end
  else
  begin
    Panel3.Width := 50;
    SpeedButton2.Left := 10;
    SpeedButton2.ImageIndex := 0;
    SpeedButton2.Hint := 'Show Control Panel';
  end;
end;
procedure TForm1.Timer1Timer(Sender: TObject);
var
  i, pos, doneRows, totalRows: integer;
  pct: Double;
begin
  case TimerSet of
    tsJulia:
      begin
        totalRows := ProgressBar1.Max;
        if totalRows <= 0 then totalRows := 1;
        doneRows := CompletedRows;
        if doneRows > totalRows then doneRows := totalRows;
        ProgressBar1.Position := doneRows;

        for i := 0 to CPU - 1 do
        begin
          if Assigned(JThreads[i]) then
          begin
            pos := JThreads[i].ProgressPercent;
            JuliaProgress[i].Position := pos;
            JuliaProgress[i].Hint := 'Thread #' + IntToStr(i + 1) + ' chunk progress: ' + IntToStr(pos) + '%';
          end;
        end;

        StopTime := now;
        pct := (doneRows * 100.0) / totalRows;
        Label31.Font.Color := clWhite - ColorToRGB(JuliaImage.canvas.Pixels[10, 10]);
        Label31.Caption := 'Rendering Julia set: ' + FloatToStrF(pct, ffNumber, 3, 2) + '%; Time: ' + FormatDateTime('h"h "n"m "s"s"', Form1.StopTime - Form1.StartTime);
        ProgressBar1.Hint := Label31.Caption;
      end;
    tsMandelbrot:
      begin
        totalRows := ProgressBar2.Max;
        if totalRows <= 0 then totalRows := 1;
        doneRows := CompletedRows;
        if doneRows > totalRows then doneRows := totalRows;
        ProgressBar2.Position := doneRows;

        for i := 0 to CPU - 1 do
        begin
          if Assigned(MThreads[i]) then
          begin
            pos := MThreads[i].ProgressPercent;
            MandelProgress[i].Position := pos;
            MandelProgress[i].Hint := 'Thread #' + IntToStr(i + 1) + ' chunk progress: ' + IntToStr(pos) + '%';
          end;
        end;

        StopTime := now;
        pct := (doneRows * 100.0) / totalRows;
        Label31.Font.Color := clWhite - ColorToRGB(MandelbrotImage.canvas.Pixels[10, 10]);
        Label31.Caption := 'Rendering Mandelbrot set: ' + FloatToStrF(pct, ffNumber, 3, 2) + '%; Time: ' + FormatDateTime('h"h "n"m "s"s"', Form1.StopTime - Form1.StartTime);
        ProgressBar2.Hint := Label31.Caption;
      end;
  end;
end;

procedure TForm1.UpDown1ChangingEx(Sender: TObject; var AllowChange: Boolean;
  NewValue: SmallInt; Direction: TUpDownDirection);
const
  clOrange: TColor = $00A5FF;
var
  i: integer;
begin
  i := StrToInt(Label32.Caption);

  case Direction of
    updUp: inc(i);
    updDown: dec(i);
  end;
  if (i < 1)  then i := 1;
  if (i > 35) then i := 35;
  ASaveZoom := i;
  Label32.Caption := i.ToString;
  case i of
    1..5:
      begin
        Label32.Font.Color := clGreen;
        Label35.Font.Color := clGreen;
      end;
    6..10:
      begin
        Label32.Font.Color := clOrange;
        Label35.Font.Color := clOrange;
      end;
    11..99:
      begin
        Label32.Font.Color := clRed;
        Label35.Font.Color := clRed;
      end;
  end;
end;

procedure TForm1.BitBtn2Click(Sender: TObject);
var
  i: integer;
  MP: TMInitParam;
  JP: TJInitParam;
  targetW, targetH: int64;
  pixelW: Double;
begin
  CleanupThreads;

  StartTime := now;
  DisableAllControls;
  ThreadsDone := False;
  if (Sender <> Nil) then
  begin
    if not JuliaSync then
      UpdateDefaultParameters()
    else
    begin
      zoom := DDFromDouble(1.0);
      moveX := DDFromDouble(0.0);
      moveY := DDFromDouble(0.0);
    end;
    UpdateInfo();
  end;

  if Form1.Saving then
  begin
    targetW := Form2.SaveImage.Width;
    targetH := Form2.SaveImage.Height;
  end
  else
  begin
    targetW := Form1.ixmax;
    targetH := Form1.iymax;
  end;

  CompletedRows := 0;
  ActiveRenderThreads := CPU;

  RenderBitmap := TBitmap.Create;
  RenderBitmap.PixelFormat := pf24bit;
  RenderBitmap.SetSize(targetW, targetH);

  // Pre-resolve every ScanLine pointer on the main thread before starting workers
  SetLength(RowPointers, targetH);
  for i := 0 to targetH - 1 do
    RowPointers[i] := PBGR(RenderBitmap.ScanLine[i]);

  case RadioGroup1.ItemIndex of
    1:
      begin
        PerturbData.Active := False;
        Label31.Caption := 'Rendering Julia set: 0%';
        Form1.ProgressBar1.Max := targetH;
        Form1.ProgressBar1.Position := 0;
        for i := 0 to CPU - 1 do
          JuliaProgress[i].Position := 0;

        TimerSet := tsJulia;
        JP.CPU := Form1.CPU;
        JP.SaveZoom := Form1.ASaveZoom;
        JP.jcx := Form1.jcx;
        JP.jcy := Form1.jcy;
        JP.zoom := Form1.zoom;
        JP.MoveX := Form1.moveX;
        JP.MoveY := Form1.moveY;
        JP.jmaxiterations := StrToIntDef(Form1.Edit1.Text, 200);
        JP.Pallette := Form1.Pallette;
        JP.SSAA := Form1.JSSAACheckBox1.Checked;
        JP.Fixmax := targetW;
        JP.Fiymax := targetH;

        for i := Low(JThreads) to High(JThreads) do
          JThreads[i] := TMyJuliaThread.Create(False, i, JP);
      end;
    0:
      begin
        MandelbrotDrawed := True;
        Label31.Caption := 'Rendering Mandelbrot set: 0%';
        Form1.ProgressBar2.Max := targetH;
        Form1.ProgressBar2.Position := 0;
        for i := 0 to CPU - 1 do
          MandelProgress[i].Position := 0;

        TimerSet := tsMandelbrot;
        MP.CPU := Form1.CPU;
        MP.Fcxmax := Form1.cxmax;
        MP.Fcxmin := Form1.cxmin;
        MP.Fcymax := Form1.cymax;
        MP.Fcymin := Form1.cymin;
        MP.MaxIterations := StrToIntDef(Form1.Edit1.Text, 200);
        MP.SaveZoom := Form1.ASaveZoom;
        MP.Pallette := Form1.Pallette;
        MP.SSAA := Form1.MSSAACheckBox.Checked;
        MP.Fixmax := targetW;
        MP.Fiymax := targetH;

        // Precompute 128-bit center reference orbit + Series Approximation on deep zooms
        if targetW > 0 then
          pixelW := Abs(DDToDouble(DDSub(Form1.cxmax, Form1.cxmin))) / targetW
        else
          pixelW := 1.0;

        if pixelW < 1e-12 then
          BuildMandelbrotPerturbationData(Form1.cxmin, Form1.cxmax, Form1.cymin, Form1.cymax, MP.MaxIterations, PerturbData)
        else
          PerturbData.Active := False;

        for i := Low(MThreads) to High(MThreads) do
          MThreads[i] := TMyMandelbrotThread.Create(False, i, MP);
      end;
  end;
end;


procedure TForm1.BitBtn3Click(Sender: TObject);
var
  Jpg: TJPEGImage;
  oldixmax, oldiymax: integer;
  targetWidth, targetHeight: integer;
begin
  DisableAllControls;
  Form1.BorderIcons := [];
  Saving := True;
  Jpg := TJPEGImage.Create;
  try
    if MandelbrotImage.Visible then
    begin
      SaveDialog1.FileName := 'Mandelbrot Set with ' +
        Edit1.Text +
        ' iterations, at viewport [( ' +
        FloatToStrF(DDToDouble(cxminabs), ffnumber, 2, 2) +
        ' , ' +
        FloatToStrF(DDToDouble(cyminabs), ffnumber, 2, 2) +
        ' ) , ( ' +
        FloatToStrF(DDToDouble(cxmaxabs), ffnumber, 2, 2) +
        ' , ' +
        FloatToStrF(DDToDouble(cymaxabs), ffnumber, 2, 2) +
        ' )] ';
      Label31.Caption := 'Rendering Mandelbrot set: 0%';
    end
    else
    begin
      SaveDialog1.FileName := 'Julia Set with ' +
        Edit1.Text +
        ' iterations, c =  [( ' +
        FloatToStrF(DDToDouble(jcx), ffnumber, 2, 2) +
        ' , ' +
        FloatToStrF(DDToDouble(jcy), ffnumber, 2, 2) +
        ' ) , Pan ( ' +
        FloatToStrF(DDToDouble(MoveX), ffnumber, 2, 2) +
        ' , ' +
        FloatToStrF(DDToDouble(MoveY), ffnumber, 2, 2) +
        ' )], Zoom = ' +
        FloatToStrF(DDToDouble(zoom), ffnumber, 2, 2);
      Label31.Caption := 'Rendering Julia set: 0%';
    end;

    if ASaveZoom <> 1 then
    begin
      SaveDialog1.Title := 'Save zoomed x' + ASaveZoom.ToString + ' (' + (MandelbrotImage.Width * ASaveZoom).ToString() + 'x' + (MandelbrotImage.Height * ASaveZoom).ToString() + ') image';
      SaveDialog1.FileName := SaveDialog1.FileName + ' zoomed x' + ASaveZoom.ToString;
    end
    else
      SaveDialog1.Title := 'Save original (' + MandelbrotImage.Width.ToString() + 'x' + MandelbrotImage.Height.ToString() + ') image';

    if SaveDialog1.Execute then
    begin
      if ASaveZoom <> 1 then
      begin
        oldixmax := ixmax;
        oldiymax := iymax;
        targetWidth := MandelbrotImage.Width * ASaveZoom;
        targetHeight := MandelbrotImage.Height * ASaveZoom;

        Form2.Width := targetWidth + Form2.BorderWidth * 2;
        Form2.Height := targetHeight + Form2.BorderWidth * 2;
        Form2.SaveImage.Width := targetWidth;
        Form2.SaveImage.Height := targetHeight;
        Form2.SaveImage.Picture.Bitmap.PixelFormat := pf24bit;
        Form2.SaveImage.Picture.Bitmap.SetSize(targetWidth, targetHeight);
        Form2.button.Left := Form2.Width + 1;
        Form2.button.Top := Form2.Height + 1;

        ThreadsDone := False;
        BitBtn2Click(nil);
        repeat
          Application.ProcessMessages;
        until ThreadsDone;

        ixmax := oldixmax;
        iymax := oldiymax;

        case SaveDialog1.FilterIndex of
          1: Form2.SaveImage.Picture.Bitmap.SaveToFile(SaveDialog1.FileName);
          2:
            begin
              Jpg.Assign(Form2.SaveImage.Picture.Graphic);
              Jpg.CompressionQuality := 100;
              Jpg.SaveToFile(SaveDialog1.FileName);
            end;
        end;

        Form2.Width := 800;
        Form2.Height := 600;
        Form2.SaveImage.Width := 800;
        Form2.SaveImage.Height := 600;
        Form2.SaveImage.Picture.Bitmap.SetSize(800, 600);
        Form2.button.Left := Form2.Width + 1;
        Form2.button.Top := Form2.Height + 1;
      end
      else
      begin
        case SaveDialog1.FilterIndex of
          1:
            begin
              if MandelbrotImage.Visible then
                MandelbrotImage.Picture.Bitmap.SaveToFile(SaveDialog1.FileName)
              else
                JuliaImage.Picture.Bitmap.SaveToFile(SaveDialog1.FileName);
            end;
          2:
            begin
              if MandelbrotImage.Visible then
                Jpg.Assign(MandelbrotImage.Picture.Graphic)
              else
                Jpg.Assign(JuliaImage.Picture.Graphic);
              Jpg.CompressionQuality := 100;
              Jpg.SaveToFile(SaveDialog1.FileName);
            end;
        end;
      end;

      MessageBox(0, PChar('The file ' + SaveDialog1.FileName + ' was created.'), PChar('Image saved'), MB_ICONINFORMATION);
    end;
  finally
    Jpg.Free;
    Saving := False;
    EnableAllControls;
  end;
end;

procedure TForm1.MSSAACheckBoxChange(Sender: TObject);
begin

end;

procedure TForm1.Edit1Change(Sender: TObject);
var
  val: integer;
begin
  if Edit1.Text = '' then
  begin
    Edit1.Text := '1';
    Edit1.SelectAll;
    Exit;
  end;

  if not TryStrToInt(Edit1.Text, val) then
  begin
    Edit1.Text := '200';
    Exit;
  end;

  if val < 1 then
  begin
    Edit1.Text := '1';
    val := 1;
  end
  else if val > 10000000 then
  begin
    Edit1.Text := '10000000';
    val := 10000000;
  end;

  case val of
    0..5000: Edit1.Font.Color := clGreen;
    5001..10000: Edit1.Font.Color := clTeal;
    10001..20000: Edit1.Font.Color := clMaroon;
    20001..100000000: Edit1.Font.Color := clRed;
  end;
end;

procedure TForm1.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  Timer1.Enabled := False;
  CleanupThreads;
  CanClose := True;
end;

end.


