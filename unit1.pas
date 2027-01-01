unit Unit1;

{$mode objfpc}{$H+}

interface


uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, Buttons,
  StdCtrls, ComCtrls, LCLIntf, LCLType, ActnList, Menus, Math, Types,
  IniFiles, Clipbrd, Process, fphttpclient, opensslsockets, zipper,
  unit2, FileUtil, uOpenCLFractal
  {$IFDEF UNIX}, initc, ctypes {$ENDIF};

type
  TQDouble = record
    x0, x1, x2, x3: double;
  end;

  TBGR = packed record
    B, G, R: byte;
  end;
  PBGR = ^TBGR;
  TBGRPalette = array of TBGR;

  TComplexD = record
    re, im: double;
  end;

  TPerturbData = record
    Active: boolean;
    RefC_Re, RefC_Im: TQDouble;
    RefOrbit: array of TComplexD;
    RefMag2: array of double;
    MaxRefIter: integer;
    SkipIter: integer;
    SkipA, SkipB, SkipC: TComplexD;
  end;

  TZoomState = record
    IsMandelbrot: boolean;
    // Mandelbrot viewport (256-bit TQDouble)
    cxmin, cxmax, cymin, cymax: TQDouble;
    FormulaType: integer;
    MZoom: extended;
    // Julia viewport (256-bit TQDouble)
    jcx, jcy, zoom, moveX, moveY: TQDouble;
    JuliaSync: boolean;
  end;

  TMInitParam = record
    CPU: integer;
    FormulaType: integer;
    Fcxmin: TQDouble;
    Fcxmax: TQDouble;
    Fcymin: TQDouble;
    Fcymax: TQDouble;
    Fixmax: int64;
    Fiymax: int64;
    SaveZoom: integer;
    Pallette: integer;
    PhaseOffset: integer;
    MaxIterations: integer;
    SSAA: boolean;
    DEM: boolean;
    SmoothColor: boolean;
    ColorDensity: double;
  end;

  TJInitParam = record
    CPU: integer;
    FormulaType: integer;
    SaveZoom: integer;
    Fixmax: int64;
    Fiymax: int64;
    jcx: TQDouble;
    jcy: TQDouble;
    zoom: TQDouble;
    MoveX: TQDouble;
    MoveY: TQDouble;
    jmaxiterations: integer;
    Pallette: integer;
    PhaseOffset: integer;
    SSAA: boolean;
    DEM: boolean;
    SmoothColor: boolean;
    ColorDensity: double;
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
    constructor Create(CreateSuspended: boolean; ParamThreadNumber: integer;
      MInitRecord: TMInitParam);
    procedure InitTerminate;
    property CPU: integer read fMInitParam.CPU write fMInitParam.CPU;
    property Fcxmin: TQDouble read fMInitParam.Fcxmin write fMInitParam.Fcxmin;
    property Fcxmax: TQDouble read fMInitParam.Fcxmax write fMInitParam.Fcxmax;
    property Fcymin: TQDouble read fMInitParam.Fcymin write fMInitParam.Fcymin;
    property Fcymax: TQDouble read fMInitParam.Fcymax write fMInitParam.Fcymax;
    property Fixmax: int64 read fMInitParam.Fixmax write fMInitParam.Fixmax;
    property Fiymax: int64 read fMInitParam.Fiymax write fMInitParam.Fiymax;
    property MaxIterations: integer read fMInitParam.MaxIterations
      write fMInitParam.MaxIterations;
    property SaveZoom: integer read fMInitParam.SaveZoom write fMInitParam.SaveZoom;
    property Pallette: integer read fMInitParam.Pallette write fMInitParam.Pallette;
    property SSAA: boolean read fMInitParam.SSAA write fMInitParam.SSAA;
    property DEM: boolean read fMInitParam.DEM write fMInitParam.DEM;
    property ThreadNumber: integer read fThreadNumber write fThreadNumber;
    property ForceTerminate: boolean read fForceTerminate write fForceTerminate;
    property ProgressPercent: integer read fProgressPercent;
    property PhaseOffset: integer read fMInitParam.PhaseOffset
      write fMInitParam.PhaseOffset;
    property SmoothColor: boolean read fMInitParam.SmoothColor
      write fMInitParam.SmoothColor;
    property ColorDensity: double read fMInitParam.ColorDensity
      write fMInitParam.ColorDensity;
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
    constructor Create(CreateSuspended: boolean; ParamThreadNumber: integer;
      JInitRecord: TJInitParam);
    procedure InitTerminate;
    property CPU: integer read fJInitParam.CPU write fJInitParam.CPU;
    property SaveZoom: integer read fJInitParam.SaveZoom write fJInitParam.SaveZoom;
    property Fixmax: int64 read fJInitParam.Fixmax write fJInitParam.Fixmax;
    property Fiymax: int64 read fJInitParam.Fiymax write fJInitParam.Fiymax;
    property jcx: TQDouble read fJInitParam.jcx write fJInitParam.jcx;
    property jcy: TQDouble read fJInitParam.jcy write fJInitParam.jcy;
    property zoom: TQDouble read fJInitParam.zoom write fJInitParam.zoom;
    property MoveX: TQDouble read fJInitParam.MoveX write fJInitParam.MoveX;
    property MoveY: TQDouble read fJInitParam.MoveY write fJInitParam.MoveY;
    property jmaxiterations: integer read fJInitParam.jmaxiterations
      write fJInitParam.jmaxiterations;
    property Pallette: integer read fJInitParam.Pallette write fJInitParam.Pallette;
    property SSAA: boolean read fJInitParam.SSAA write fJInitParam.SSAA;
    property DEM: boolean read fJInitParam.DEM write fJInitParam.DEM;
    property ThreadNumber: integer read fThreadNumber write fThreadNumber;
    property ForceTerminate: boolean read fForceTerminate write fForceTerminate;
    property ProgressPercent: integer read fProgressPercent;
    property PhaseOffset: integer read fJInitParam.PhaseOffset
      write fJInitParam.PhaseOffset;
    property SmoothColor: boolean read fJInitParam.SmoothColor
      write fJInitParam.SmoothColor;
    property ColorDensity: double read fJInitParam.ColorDensity
      write fJInitParam.ColorDensity;
  end;

  TFFmpegFinderThread = class(TThread)
  private
    fForceTerminate: boolean;
    fFoundPaths: TStringList;
    procedure SearchDirAll(const BaseDir: string; MaxDepth: integer);
    procedure NotifyFinished;
  protected
    procedure Execute; override;
  public
    constructor Create;
    destructor Destroy; override;
    procedure InitTerminate;
  end;

  TFFmpegDownloadThread = class(TThread)
  private
    fForceTerminate: boolean;
    fStatusText: string;
    fSuccess: boolean;
    fInstalledPath: string;
    fErrorMsg: string;
    procedure SyncStatus;
    procedure SyncFinished;
    procedure OnHttpDataReceived(Sender: TObject;
      const ContentLength, CurrentPos: int64);
  protected
    procedure Execute; override;
  public
    constructor Create;
    procedure InitTerminate;
  end;

  { TForm1 }

  TForm1 = class(TForm)
    BitBtn2: TBitBtn;
    BitBtn3: TBitBtn;
    BookmarkOpenDialog: TOpenDialog;
    Formula: TComboBox;
    EngineSelection: TComboBox;
    PaletteCycleBtn: TSpeedButton;
    VideoRenderingLabel: TLabel;
    MiniMapPaintBox: TPaintBox;
    PresetComboBox: TComboBox;
    FilamentColorBtn: TPanel;
    Label5: TLabel;
    BookmarkSaveDialog: TSaveDialog;
    ExportZoomSeqBtn: TSpeedButton;
    VideoSaveDialog: TSaveDialog;
    SmoothColorCheckBox: TCheckBox;
    DEMCheckBox: TCheckBox;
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
    LoadBookmarkBtn: TSpeedButton;
    SpeedButton2: TSpeedButton;
    SaveBookmarkBtn: TSpeedButton;
    SpeedButton3: TSpeedButton;
    SpeedButton4: TSpeedButton;
    Timer1: TTimer;
    PaletteTrackBar: TTrackBar;
    DensityTrackBar: TTrackBar;
    UpDown1: TUpDown;

    procedure BitBtn2Click(Sender: TObject);
    procedure BitBtn3Click(Sender: TObject);
    procedure DEMCheckBoxChange(Sender: TObject);
    procedure DensityTrackBarChange(Sender: TObject);
    procedure Edit1Change(Sender: TObject);
    procedure FilamentColorBtnMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure LoadBookmarkBtnClick(Sender: TObject);
    procedure MandelbrotImageMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure MandelbrotImageMouseMove(Sender: TObject; Shift: TShiftState;
      X, Y: integer);
    procedure MandelbrotImageMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure MandelbrotImageResize(Sender: TObject);
    procedure JuliaImageMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure JuliaImageMouseMove(Sender: TObject; Shift: TShiftState; X, Y: integer);
    procedure JuliaImageMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure JuliaImageResize(Sender: TObject);
    procedure PaletteCycleBtnClick(Sender: TObject);
    procedure PaletteTrackBarChange(Sender: TObject);
    procedure PresetComboBoxChange(Sender: TObject);
    procedure RadioGroup1SelectionChanged(Sender: TObject);
    procedure RadioGroup2SelectionChanged(Sender: TObject);
    procedure RedoZoom(Sender: TObject);
    procedure SaveBookmarkBtnClick(Sender: TObject);
    procedure SaveDialog1TypeChange(Sender: TObject);
    procedure SmoothColorCheckBoxChange(Sender: TObject);
    procedure SpeedButton2Click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure UndoZoom(Sender: TObject);
    procedure UpDown1ChangingEx(Sender: TObject; var AllowChange: boolean;
      NewValue: smallint; Direction: TUpDownDirection);
    procedure CoordLabelMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure FilamentColorBtnClick(Sender: TObject);
    procedure EngineSelectionChange(Sender: TObject);
    procedure MiniMapPaintBoxPaint(Sender: TObject);
    procedure MiniMapPaintBoxMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure MiniMapPaintBoxMouseMove(Sender: TObject; Shift: TShiftState;
      X, Y: integer);
    procedure MiniMapPaintBoxMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure FormulaChange(Sender: TObject);
    procedure FractalImageMouseWheel(Sender: TObject; Shift: TShiftState;
      WheelDelta: integer; MousePos: TPoint; var Handled: boolean);

  private
    CPU: integer;
    SysTotalRAMBytes: uint64;
    SysAvailRAMBytes: uint64;
    SysIs64Bit: boolean;
    SysMaxSaveZoom: integer;
    MouseDownFromMandelbrot: boolean;
    MandelbrotDrawed: boolean;
    Saving: boolean;
    ASaveZoom: integer;
    ThreadsDone: boolean;
    TimerSet: (tsJulia, tsMandelbrot);
    VisibleControlPanel: boolean;
    FadeTimer: TTimer;
    FadingOut: boolean;
    FadeDone: boolean;
    BaseColorBuffer: array of TBGR;
    BaseColorsDirty: boolean;

    x1, x2, y1, y2: integer;
    cxmin, cxmax, cymin, cymax: TQDouble;
    acxmin, acxmax, acymin, acymax: TQDouble;
    cxminabs, cxmaxabs, cyminabs, cymaxabs: TQDouble;
    ixmax, iymax: int64;
    MandelProgress: array of TProgressBar;
    MThreads: array of TMyMandelbrotThread;
    Mzoom: extended;
    StartTime, StopTime: TDateTime;

    zoom: TQDouble;
    moveX, moveY: TQDouble;
    jcx, jcy: TQDouble;
    jx1, jx2, jy1, jy2: integer;
    JuliaProgress: array of TProgressBar;
    JuliaSync: boolean;
    JThreads: array of TMyJuliaThread;
    re_left, im_top: TQDouble;
    re_right, im_bottom: TQDouble;
    zoom_x, zoom_y: TQDouble;
    Pallette: integer;
    IterBuffer: array of integer;
    IterBufWidth, IterBufHeight: integer;
    IterBufMaxIter: integer;
    IterBufIsMandelbrot: boolean;
    DEMFactorBuffer: array of single; // 0.0..1.0 filament shade factor per pixel
    DEMHasValidData: boolean;
    SmoothIterBuffer: array of single;

    ZoomHistory: array of TZoomState;
    ZoomHistoryIndex: integer;


    CompletedRows: integer;
    ActiveRenderThreads: integer;
    RenderBitmap: TBitmap;
    RowPointers: array of PBGR;
    PerturbData: TPerturbData;

    OpenCLEngine: TOpenCLFractalEngine;

    MiniMapBitmap: TBitmap;
    MiniMapLastPalette: integer;
    MiniMapLastPhase: integer;
    MiniMapLastDensity: integer;
    MiniMapDragging: boolean;
    MiniMapMoved: boolean;
    MiniMapDragStartX: integer;
    MiniMapDragStartY: integer;
    MiniMapLastFormula: integer;
    HasFFmpeg: boolean;
    CancelBatchExport: boolean;
    FFmpegPath: string;
    FFmpegThread: TFFmpegFinderThread;
    FFmpegAnimTimer: TTimer;
    FFmpegAnimStep: integer;
    FFmpegSearching: boolean;
    FFmpegDownloadThread: TFFmpegDownloadThread;
    FFmpegDownloadStatus: string;
    SavedBookmarkFiles: TStringList;
    BuiltinPresetCount: integer;
    MiniMapLastIsJulia: boolean;
    MiniMapLastJcx: double;
    MiniMapLastJcy: double;
    PaletteCycleTimer: TTimer;

    procedure PaletteCycleTimerTimer(Sender: TObject);

    procedure PopulateSavedBookmarks;
    procedure ApplyBookmarkFromFile(const FileName: string; ResetPresetIndex: boolean);

    procedure OnFFmpegDownloadProgress(const AStatus: string);
    procedure OnFFmpegDownloadFinished(ASuccess: boolean; const APath, AError: string);

    procedure FFmpegAnimTimerTimer(Sender: TObject);
    procedure OnFFmpegSearchFinished(const APaths: TStrings);
    function BuildProposedVideoFileName(DirChoice, VideoFPS: integer;
      CycleCount: integer = 0): string;
    procedure SyncVideoSaveDialogFilter;
    function TryRenderOnGPU(targetW, targetH: int64): boolean;
    procedure UpdateHistoryButtons;
    procedure DetectSystemCapabilities;
    function GetMaxSafePixels(IsPNG: boolean): int64;
    procedure UpdateInfo();
    procedure UpdateInfoNonCommitted(const acx1, acx2, acy1, acy2: TQDouble);
    procedure UpdateDefaultParameters();
    procedure OnRenderThreadDone;
    procedure CleanupThreads;
    procedure DisableAllControls;
    procedure EnableAllControls;
    procedure RecolorActiveFractal;
    procedure PushZoomHistory;
    procedure ApplyZoomState(const State: TZoomState);
    procedure UndoZoom;
    procedure RedoZoom;
    function ShouldHighlightFilament(x, y: integer): boolean;
    procedure FadeTimerTimer(Sender: TObject);
    procedure UpdateFilamentColorSwatch;
    procedure ApplyDEMOverlayToBitmap(Bmp: TBitmap);
    procedure UpdateFormTitle;
    function ExceedsSelectedGPUZoomLimit(const nextStepW, nextStepH: double): boolean;

    procedure BuildMiniMapBitmap;
    procedure UpdateMiniMap;
    procedure VideoSaveDialogTypeChange(Sender: TObject);
    procedure ExportZoomSeqBtnClick(Sender: TObject);
  public
  end;

var
  Form1: TForm1;
  FilamentColor: TBGR = (B: 30; G: 20; R: 255); // Vivid ruby red (change anytime!)
  FilamentGlow: single = 0.85;                   // 0.0..1.0 highlight intensity

implementation

{$R *.lfm}

{$IFDEF WINDOWS}
type
  TMemoryStatusEx = packed record
    dwLength: DWORD;
    dwMemoryLoad: DWORD;
    ullTotalPhys: UInt64;
    ullAvailPhys: UInt64;
    ullTotalPageFile: UInt64;
    ullAvailPageFile: UInt64;
    ullTotalVirtual: UInt64;
    ullAvailVirtual: UInt64;
    ullAvailExtendedVirtual: UInt64;
  end;


function GlobalMemoryStatusEx(var lpBuffer: TMemoryStatusEx): LongBool; stdcall; external 'kernel32.dll';
{$ENDIF}

function GetAppSettingsIniPath: string;
begin
  Result := ChangeFileExt(Application.ExeName, '.ini');
end;

function VerifyFFmpegEncoder(const ExePath: string): boolean;
var
  TestOutFile: string;
  Proc: TProcess;
begin
  Result := False;
  if (ExePath = '') or (not FileExists(ExePath)) then Exit;

  TestOutFile := IncludeTrailingPathDelimiter(GetTempDir) + 'ffmpeg_probe_' +
    IntToStr(GetTickCount64) + '_' + IntToStr(Random(100000)) + '.mkv';

  Proc := TProcess.Create(nil);
  try
    Proc.Executable := ExePath;
    Proc.Parameters.Add('-hide_banner');
    Proc.Parameters.Add('-loglevel');
    Proc.Parameters.Add('quiet');
    Proc.Parameters.Add('-y');
    Proc.Parameters.Add('-f');
    Proc.Parameters.Add('lavfi');
    Proc.Parameters.Add('-i');
    Proc.Parameters.Add('color=c=black:s=16x16:d=0.04:r=25');
    Proc.Parameters.Add('-frames:v');
    Proc.Parameters.Add('1');
    Proc.Parameters.Add('-c:v');
    Proc.Parameters.Add('libx264');
    Proc.Parameters.Add(TestOutFile);

    Proc.Options := [poNoConsole, poWaitOnExit, poUsePipes];
    Proc.ShowWindow := swoHIDE;
    Proc.Execute;

    Result := (Proc.ExitStatus = 0) and FileExists(TestOutFile);
  except
    Result := False;
  end;

  Proc.Free;
  if FileExists(TestOutFile) then
    DeleteFile(TestOutFile);
end;


constructor TFFmpegFinderThread.Create;
begin
  inherited Create(True);
  FreeOnTerminate := False;
  fForceTerminate := False;
  fFoundPaths := TStringList.Create;
  fFoundPaths.Duplicates := dupIgnore;
  fFoundPaths.CaseSensitive :=
  {$IFDEF WINDOWS}
False
    {$ELSE}
    True
  {$ENDIF}
  ;
  Start;
end;

destructor TFFmpegFinderThread.Destroy;
begin
  fFoundPaths.Free;
  inherited Destroy;
end;

procedure TFFmpegFinderThread.InitTerminate;
begin
  fForceTerminate := True;
end;

procedure TFFmpegFinderThread.NotifyFinished;
begin
  if not fForceTerminate then
    Form1.OnFFmpegSearchFinished(fFoundPaths);
end;


procedure TFFmpegFinderThread.SearchDirAll(const BaseDir: string; MaxDepth: integer);
var
  SR: TSearchRec;
  CleanDir, TargetExe, CandidateExe: string;
begin
  if fForceTerminate or (MaxDepth < 0) or (BaseDir = '') then Exit;

  CleanDir := IncludeTrailingPathDelimiter(BaseDir);
  if not DirectoryExists(CleanDir) then Exit;

  {$IFDEF WINDOWS}
  TargetExe := 'ffmpeg.exe';
  {$ELSE}
  TargetExe := 'ffmpeg';
  {$ENDIF}

  CandidateExe := CleanDir + TargetExe;
  if FileExists(CandidateExe) and (fFoundPaths.IndexOf(CandidateExe) < 0) then
  begin
    if VerifyFFmpegEncoder(CandidateExe) then
      fFoundPaths.Add(CandidateExe);
  end;

  if MaxDepth = 0 then Exit;

  if FindFirst(CleanDir + '*', faDirectory, SR) = 0 then
  begin
    try
      repeat
        if fForceTerminate then Break;
        if ((SR.Attr and faDirectory) <> 0) and (SR.Name <> '.') and
          (SR.Name <> '..') then
          SearchDirAll(CleanDir + SR.Name, MaxDepth - 1);
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
end;

procedure TFFmpegFinderThread.Execute;
var
  SearchRoots: TStringList;
  i: integer;
  ExeName, Candidate, LocalApp, UserProf: string;
begin
  {$IFDEF WINDOWS}
  ExeName := 'ffmpeg.exe';
  {$ELSE}
  ExeName := 'ffmpeg';
  {$ENDIF}

  // 1. Check executable folder and system PATH
  Candidate := ExtractFilePath(Application.ExeName) + ExeName;
  if FileExists(Candidate) and (fFoundPaths.IndexOf(Candidate) < 0) and
    VerifyFFmpegEncoder(Candidate) then
    fFoundPaths.Add(Candidate);

  Candidate := FindDefaultExecutablePath(ExeName);
  if (Candidate <> '') and FileExists(Candidate) and
    (fFoundPaths.IndexOf(Candidate) < 0) and VerifyFFmpegEncoder(Candidate) then
    fFoundPaths.Add(Candidate);

  // 2. Search all well-known installation directories up to 3 levels deep
  SearchRoots := TStringList.Create;
  try
    {$IFDEF WINDOWS}
    SearchRoots.Add('C:\ffmpeg');
    SearchRoots.Add('C:\Program Files\ffmpeg');
    SearchRoots.Add('C:\Program Files (x86)\ffmpeg');
    LocalApp := GetEnvironmentVariable('LOCALAPPDATA');
    if LocalApp <> '' then
    begin
      SearchRoots.Add(LocalApp + '\Microsoft\WinGet\Packages');
      SearchRoots.Add(LocalApp + '\Programs');
    end;
    UserProf := GetEnvironmentVariable('USERPROFILE');
    if UserProf <> '' then
      SearchRoots.Add(UserProf + '\scoop\apps\ffmpeg');
    SearchRoots.Add('C:\ProgramData\chocolatey\lib\ffmpeg');
    SearchRoots.Add('C:\Program Files');
    SearchRoots.Add('C:\Program Files (x86)');
    {$ELSE}
    SearchRoots.Add('/usr/bin');
    SearchRoots.Add('/usr/local/bin');
    SearchRoots.Add('/opt');
    {$ENDIF}

    for i := 0 to SearchRoots.Count - 1 do
    begin
      if fForceTerminate then Exit;
      SearchDirAll(SearchRoots[i], 3);
    end;
  finally
    SearchRoots.Free;
  end;

  if not fForceTerminate then
    Synchronize(@NotifyFinished);
end;

constructor TFFmpegDownloadThread.Create;
begin
  inherited Create(True);
  FreeOnTerminate := False;
  fForceTerminate := False;
  fSuccess := False;
  fInstalledPath := '';
  fErrorMsg := '';
  Start;
end;

procedure TFFmpegDownloadThread.InitTerminate;
begin
  fForceTerminate := True;
end;

procedure TFFmpegDownloadThread.SyncStatus;
begin
  if not fForceTerminate then
    Form1.OnFFmpegDownloadProgress(fStatusText);
end;

procedure TFFmpegDownloadThread.SyncFinished;
begin
  if not fForceTerminate then
    Form1.OnFFmpegDownloadFinished(fSuccess, fInstalledPath, fErrorMsg);
end;

procedure TFFmpegDownloadThread.OnHttpDataReceived(Sender: TObject;
  const ContentLength, CurrentPos: int64);
var
  pct: double;
begin
  if fForceTerminate then
    Abort;
  if ContentLength > 0 then
  begin
    pct := (CurrentPos * 100.0) / ContentLength;
    fStatusText := Format('Downloading FFmpeg: %.0f%% (%.1f / %.1f MB)',
      [pct, CurrentPos / 1048576.0, ContentLength / 1048576.0]);
  end
  else
    fStatusText := Format('Downloading FFmpeg: %.1f MB', [CurrentPos / 1048576.0]);
  Synchronize(@SyncStatus);
end;

procedure TFFmpegDownloadThread.Execute;
const
  FFMPEG_WIN_URL = 'https://' +
    'www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip';
var
  appDir, tempDir, zipFile, targetExe, extractedExe: string;
  HTTP: TFPHTTPClient;
  Unzip: TUnZipper;
  i: integer;
  downloaded: boolean;
  Proc: TProcess;
begin
  {$IFDEF WINDOWS}
  appDir := IncludeTrailingPathDelimiter(ExtractFilePath(Application.ExeName));
  targetExe := appDir + 'ffmpeg.exe';
  tempDir := IncludeTrailingPathDelimiter(GetTempDir) + 'FFmpegDL_' + IntToStr(GetTickCount64) + PathDelim;
  ForceDirectories(tempDir);
  zipFile := tempDir + 'ffmpeg.zip';
  downloaded := False;

  try
    fStatusText := 'Downloading FFmpeg...';
    Synchronize(@SyncStatus);

    // 1. Try native TFPHTTPClient first
    HTTP := TFPHTTPClient.Create(nil);
    try
      HTTP.AllowRedirect := True;
      HTTP.AddHeader('User-Agent', 'Mandelbrot-Julia-Fractal-Explorer/1.0');
      HTTP.OnDataReceived := @OnHttpDataReceived;
      HTTP.Get(FFMPEG_WIN_URL, zipFile);
      downloaded := FileExists(zipFile);
    except
      downloaded := False;
    end;
    HTTP.Free;

    // 2. Fallback to built-in Windows curl.exe if OpenSSL DLLs are not present
    if (not downloaded) and (not fForceTerminate) then
    begin
      fStatusText := 'Downloading FFmpeg via curl...';
      Synchronize(@SyncStatus);
      Proc := TProcess.Create(nil);
      try
        Proc.Executable := 'curl.exe';
        Proc.Parameters.Add('-L');
        Proc.Parameters.Add('-s');
        Proc.Parameters.Add('-f');
        Proc.Parameters.Add('-o');
        Proc.Parameters.Add(zipFile);
        Proc.Parameters.Add(FFMPEG_WIN_URL);
        Proc.Options := [poNoConsole, poWaitOnExit];
        Proc.ShowWindow := swoHIDE;
        Proc.Execute;
        downloaded := (Proc.ExitStatus = 0) and FileExists(zipFile);
      except
        downloaded := False;
      end;
      Proc.Free;
    end;

    if fForceTerminate then Exit;

    if not downloaded then
    begin
      fErrorMsg := 'Could not download FFmpeg archive from gyan.dev.';
      Exit;
    end;

    // 3. Extract only ffmpeg.exe from the ZIP archive into the application folder
    fStatusText := 'Extracting ffmpeg.exe...';
    Synchronize(@SyncStatus);

    Unzip := TUnZipper.Create;
    try
      Unzip.FileName := zipFile;
      Unzip.OutputPath := tempDir;
      Unzip.Examine;
      extractedExe := '';
      for i := 0 to Unzip.Entries.Count - 1 do
      begin
        if SameText(ExtractFileName(Unzip.Entries[i].ArchiveFileName), 'ffmpeg.exe') then
        begin
          Unzip.Files.Add(Unzip.Entries[i].ArchiveFileName);
          extractedExe := tempDir + StringReplace(Unzip.Entries[i].ArchiveFileName, '/', PathDelim, [rfReplaceAll]);
          Break;
        end;
      end;

      if extractedExe = '' then
      begin
        fErrorMsg := 'ffmpeg.exe was not found inside the downloaded archive.';
        Exit;
      end;

      Unzip.UnZipAllFiles;
      if not FileExists(extractedExe) then
      begin
        fErrorMsg := 'Failed to extract ffmpeg.exe from archive.';
        Exit;
      end;

      if FileExists(targetExe) then
        DeleteFile(targetExe);
      if not CopyFile(extractedExe, targetExe) then
      begin
        fErrorMsg := 'Could not copy ffmpeg.exe to application folder: ' + appDir;
        Exit;
      end;
    finally
      Unzip.Free;
    end;

    if fForceTerminate then Exit;

    // 4. Silently verify that the extracted ffmpeg.exe can encode H.264 MKV
    fStatusText := 'Verifying ffmpeg.exe...';
    Synchronize(@SyncStatus);

    if VerifyFFmpegEncoder(targetExe) then
    begin
      fInstalledPath := targetExe;
      fSuccess := True;
    end
    else
    begin
      if FileExists(targetExe) then DeleteFile(targetExe);
      fErrorMsg := 'Downloaded ffmpeg.exe failed H.264 encoder verification.';
    end;
  finally
    if FileExists(zipFile) then DeleteFile(zipFile);
    if (extractedExe <> '') and FileExists(extractedExe) then DeleteFile(extractedExe);
    DeleteDirectory(tempDir, False);
  end;
  {$ELSE}
  fErrorMsg :=
    'Automatic binary download is supported on Windows. On Linux, install ffmpeg via your package manager.';
  {$ENDIF}

  if not fForceTerminate then
    Synchronize(@SyncFinished);
end;

procedure TForm1.SyncVideoSaveDialogFilter;
const
  DOT_SUFFIXES: array[0..3] of string = (' ', ' .', ' ..', ' ...');
var
  baseCaption: string;
begin
  if HasFFmpeg and (FFmpegPath <> '') and FileExists(FFmpegPath) then
  begin
    if Assigned(VideoSaveDialog) then
      VideoSaveDialog.Filter := 'AVI Video (*.avi)|*.avi|Matroska Video (*.mkv)|*.mkv';
    baseCaption := 'Presets/AVI export(mkv)/Undo/Redo';
  end
  else
  begin
    HasFFmpeg := False;
    if Assigned(VideoSaveDialog) then
    begin
      VideoSaveDialog.Filter := 'AVI Video (*.avi)|*.avi';
      VideoSaveDialog.DefaultExt := 'avi';
      VideoSaveDialog.FilterIndex := 1;
    end;
    baseCaption := 'Presets/AVI export/Undo/Redo';
  end;

  if Assigned(Label5) then
  begin
    if FFmpegDownloadStatus <> '' then
    begin
      Label5.Font.Color := clTeal;
      Label5.Caption := FFmpegDownloadStatus;
    end
    else if FFmpegSearching then
    begin
      Label5.Font.Color := clDefault;
      Label5.Caption := baseCaption + DOT_SUFFIXES[FFmpegAnimStep and 3];
    end
    else
    begin
      Label5.Caption := baseCaption;
      if HasFFmpeg then
        Label5.Font.Color := clBlue
      else
        Label5.Font.Color := clDefault;
    end;
  end;
end;

procedure TForm1.OnFFmpegDownloadProgress(const AStatus: string);
begin
  FFmpegDownloadStatus := AStatus;
  SyncVideoSaveDialogFilter;
end;

procedure TForm1.OnFFmpegDownloadFinished(ASuccess: boolean;
  const APath, AError: string);
var
  Ini: TIniFile;
begin
  FFmpegDownloadStatus := '';
  if ASuccess and (APath <> '') and FileExists(APath) then
  begin
    FFmpegPath := APath;
    HasFFmpeg := True;

    Ini := TIniFile.Create(GetAppSettingsIniPath);
    try
      Ini.EraseSection('FFmpegCandidates');
      Ini.WriteInteger('FFmpegCandidates', 'Count', 1);
      Ini.WriteString('FFmpegCandidates', 'Path0', FFmpegPath);
      Ini.WriteBool('FFmpegCandidates', 'Verified0', True);
    finally
      Ini.Free;
    end;

    SyncVideoSaveDialogFilter;
    MessageBox(0,
      PChar('FFmpeg was downloaded, extracted, and verified in:' +
      LineEnding + FFmpegPath + LineEnding + LineEnding +
      'Matroska (.mkv) video export is now enabled!'),
      PChar('FFmpeg Ready'), MB_ICONINFORMATION);
  end
  else
  begin
    SyncVideoSaveDialogFilter;
    if AError <> '' then
      MessageBox(0, PChar('FFmpeg download failed:' + LineEnding + AError),
        PChar('FFmpeg Download Error'), MB_ICONWARNING);
  end;
end;

procedure TForm1.OnFFmpegSearchFinished(const APaths: TStrings);
var
  Ini: TIniFile;
  i, choice: integer;
begin
  FFmpegSearching := False;
  if Assigned(FFmpegAnimTimer) then
    FFmpegAnimTimer.Enabled := False;

  if (APaths <> nil) and (APaths.Count > 0) then
  begin
    FFmpegPath := APaths[0];
    HasFFmpeg := True;

    Ini := TIniFile.Create(GetAppSettingsIniPath);
    try
      Ini.EraseSection('FFmpegCandidates');
      Ini.WriteInteger('FFmpegCandidates', 'Count', APaths.Count);
      for i := 0 to APaths.Count - 1 do
      begin
        Ini.WriteString('FFmpegCandidates', 'Path' + IntToStr(i), APaths[i]);
        Ini.WriteBool('FFmpegCandidates', 'Verified' + IntToStr(i), True);
      end;
    finally
      Ini.Free;
    end;

    SyncVideoSaveDialogFilter;
  end
  else
  begin
    SyncVideoSaveDialogFilter;
    {$IFDEF WINDOWS}
    choice := MessageBox(0,
      PChar('FFmpeg was not found on your system.' + LineEnding +
            'Without FFmpeg, zoom videos can only be exported as uncompressed .avi files.' + LineEnding + LineEnding +
            'Would you like to automatically download and install FFmpeg into the application folder now to enable compressed .mkv export?'),
      PChar('Download FFmpeg?'), MB_YESNO or MB_ICONQUESTION);
    if choice = IDYES then
    begin
      FFmpegDownloadStatus := 'Starting FFmpeg download...';
      SyncVideoSaveDialogFilter;
      FFmpegDownloadThread := TFFmpegDownloadThread.Create;
    end;
    {$ENDIF}
  end;
end;


procedure TForm1.FFmpegAnimTimerTimer(Sender: TObject);
begin
  if not FFmpegSearching then
  begin
    FFmpegAnimTimer.Enabled := False;
    SyncVideoSaveDialogFilter;
    Exit;
  end;

  FFmpegAnimStep := (FFmpegAnimStep + 1) mod 4; // 0: " ", 1: " .", 2: " ..", 3: " ..."
  SyncVideoSaveDialogFilter;
end;



{ Error-Free Floating-Point Primitives }

function QuickTwoSum(a, b: double; out err: double): double; inline;
begin
  Result := a + b;
  err := b - (Result - a);
end;

function TwoSum(a, b: double; out err: double): double; inline;
var
  bb: double;
begin
  Result := a + b;
  bb := Result - a;
  err := (a - (Result - bb)) + (b - bb);
end;

procedure SplitDouble(a: double; out hi, lo: double); inline;
const
  SPLITTER = 134217729.0; // 2^27 + 1
var
  t: double;
begin
  t := SPLITTER * a;
  hi := t - (t - a);
  lo := a - hi;
end;

function TwoProd(a, b: double; out err: double): double; inline;
var
  ahi, alo, bhi, blo: double;
begin
  Result := a * b;
  SplitDouble(a, ahi, alo);
  SplitDouble(b, bhi, blo);
  err := ((ahi * bhi - Result) + ahi * blo + alo * bhi) + alo * blo;
end;

{ 256-Bit Quad-Double (TQDouble) Arithmetic }

function QDFromDouble(a: double): TQDouble; inline;
begin
  Result.x0 := a;
  Result.x1 := 0.0;
  Result.x2 := 0.0;
  Result.x3 := 0.0;
end;

function QDToDouble(const a: TQDouble): double; inline;
begin
  Result := a.x0 + a.x1 + a.x2 + a.x3;
end;


procedure QDRenorm(var c0, c1, c2, c3, c4: double); inline;
var
  s0, s1, s2, s3: double;
begin
  s0 := QuickTwoSum(c3, c4, c4);
  s0 := QuickTwoSum(c2, s0, c3);
  s0 := QuickTwoSum(c1, s0, c2);
  c0 := QuickTwoSum(c0, s0, c1);

  s0 := c0;
  s1 := c1;
  s2 := 0.0;
  s3 := 0.0;

  s0 := QuickTwoSum(s0, s1, s1);
  if s1 <> 0.0 then
  begin
    s1 := QuickTwoSum(s1, c2, s2);
    if s2 <> 0.0 then
    begin
      s2 := QuickTwoSum(s2, c3, s3);
      if s3 <> 0.0 then
        s3 := s3 + c4
      else
        s2 := QuickTwoSum(s2, c4, s3);
    end
    else
    begin
      s1 := QuickTwoSum(s1, c3, s2);
      if s2 <> 0.0 then
        s2 := QuickTwoSum(s2, c4, s3)
      else
        s1 := QuickTwoSum(s1, c4, s2);
    end;
  end
  else
  begin
    s0 := QuickTwoSum(s0, c2, s1);
    if s1 <> 0.0 then
    begin
      s1 := QuickTwoSum(s1, c3, s2);
      if s2 <> 0.0 then
        s2 := QuickTwoSum(s2, c4, s3)
      else
        s1 := QuickTwoSum(s1, c4, s2);
    end
    else
    begin
      s0 := QuickTwoSum(s0, c3, s1);
      if s1 <> 0.0 then
        s1 := QuickTwoSum(s1, c4, s2)
      else
        s0 := QuickTwoSum(s0, c4, s1);
    end;
  end;

  c0 := s0;
  c1 := s1;
  c2 := s2;
  c3 := s3;
end;

function QDAdd(const a, b: TQDouble): TQDouble;
var
  s0, s1, s2, s3: double;
  t0, t1, t2, t3: double;
  u0, u1: double;
begin
  s0 := TwoSum(a.x0, b.x0, t0);
  s1 := TwoSum(a.x1, b.x1, t1);
  s2 := TwoSum(a.x2, b.x2, t2);
  s3 := TwoSum(a.x3, b.x3, t3);

  // Add carry t0 into s1
  s1 := TwoSum(s1, t0, t0);

  // Three-sum reduction for (s2, t1, t0) -> (s2, u0, u1)
  u0 := TwoSum(t1, t0, u1);
  s2 := TwoSum(s2, u0, t0);
  t0 := t0 + u1;

  // Fold remaining errors into s3 and renormalize
  s3 := s3 + t2 + t0 + t3;
  t0 := 0.0;
  QDRenorm(s0, s1, s2, s3, t0);

  Result.x0 := s0;
  Result.x1 := s1;
  Result.x2 := s2;
  Result.x3 := s3;
end;

function QDNeg(const a: TQDouble): TQDouble; inline;
begin
  Result.x0 := -a.x0;
  Result.x1 := -a.x1;
  Result.x2 := -a.x2;
  Result.x3 := -a.x3;
end;

function QDSub(const a, b: TQDouble): TQDouble; inline;
begin
  Result := QDAdd(a, QDNeg(b));
end;

function QDMulDouble(const a: TQDouble; b: double): TQDouble;
var
  p0, p1, p2, p3: double;
  q0, q1, q2: double;
  s0, s1, s2, s3, s4: double;
begin
  p0 := TwoProd(a.x0, b, q0);
  p1 := TwoProd(a.x1, b, q1);
  p2 := TwoProd(a.x2, b, q2);
  p3 := a.x3 * b;

  s0 := p0;
  s1 := TwoSum(p1, q0, q0);
  s2 := TwoSum(p2, q1, q1);
  s2 := TwoSum(s2, q0, q0);
  s3 := p3 + q2 + q1 + q0;
  s4 := 0.0;

  QDRenorm(s0, s1, s2, s3, s4);
  Result.x0 := s0;
  Result.x1 := s1;
  Result.x2 := s2;
  Result.x3 := s3;
end;

function QDMul(const a, b: TQDouble): TQDouble;
var
  p0, p1, p2, p3, p4, p5: double;
  q0, q1, q2, q3, q4, q5: double;
  t0, t1, s0, s1, s2, s3, s4: double;
begin
  p0 := TwoProd(a.x0, b.x0, q0);

  p1 := TwoProd(a.x0, b.x1, q1);
  p2 := TwoProd(a.x1, b.x0, q2);

  p3 := TwoProd(a.x0, b.x2, q3);
  p4 := TwoProd(a.x1, b.x1, q4);
  p5 := TwoProd(a.x2, b.x0, q5);

  s1 := TwoSum(p1, p2, t0);
  s1 := TwoSum(s1, q0, t1);

  s2 := TwoSum(p3, p4, q0);
  s2 := TwoSum(s2, p5, p1);
  s2 := TwoSum(s2, q1, p2);
  s2 := TwoSum(s2, q2, p3);
  s2 := TwoSum(s2, t0, p4);
  s2 := TwoSum(s2, t1, p5);

  s3 := a.x0 * b.x3 + a.x1 * b.x2 + a.x2 * b.x1 + a.x3 * b.x0 + q3 +
    q4 + q5 + q0 + p1 + p2 + p3 + p4 + p5;

  s0 := p0;
  s4 := 0.0;
  QDRenorm(s0, s1, s2, s3, s4);
  Result.x0 := s0;
  Result.x1 := s1;
  Result.x2 := s2;
  Result.x3 := s3;
end;

function QDSqr(const a: TQDouble): TQDouble;
var
  p0, p1, p2, p3, p4: double;
  q0, q1, q2, q3: double;
  s0, s1, s2, s3, s4: double;
begin
  p0 := TwoProd(a.x0, a.x0, q0);
  p1 := TwoProd(2.0 * a.x0, a.x1, q1);
  p2 := TwoProd(2.0 * a.x0, a.x2, q2);
  p3 := TwoProd(a.x1, a.x1, q3);

  s1 := TwoSum(p1, q0, p4);

  s2 := TwoSum(p2, p3, q0);
  s2 := TwoSum(s2, q1, p1);
  s2 := TwoSum(s2, p4, p2);

  s3 := 2.0 * a.x0 * a.x3 + 2.0 * a.x1 * a.x2 + q2 + q3 + q0 + p1 + p2;

  s0 := p0;
  s4 := 0.0;
  QDRenorm(s0, s1, s2, s3, s4);
  Result.x0 := s0;
  Result.x1 := s1;
  Result.x2 := s2;
  Result.x3 := s3;
end;

function QDDivDouble(const a: TQDouble; b: double): TQDouble;
var
  q0, q1, q2, q3, q4: double;
  r: TQDouble;
begin
  q0 := a.x0 / b;
  r := QDSub(a, QDMulDouble(QDFromDouble(q0), b));

  q1 := r.x0 / b;
  r := QDSub(r, QDMulDouble(QDFromDouble(q1), b));

  q2 := r.x0 / b;
  r := QDSub(r, QDMulDouble(QDFromDouble(q2), b));

  q3 := r.x0 / b;
  q4 := 0.0;

  QDRenorm(q0, q1, q2, q3, q4);
  Result.x0 := q0;
  Result.x1 := q1;
  Result.x2 := q2;
  Result.x3 := q3;
end;

function QDInterp(const minVal, maxVal: TQDouble;
  pixel, totalPixels: int64): TQDouble; inline;
begin
  if totalPixels <= 0 then
    Result := minVal
  else
    Result := QDAdd(minVal, QDDivDouble(QDMulDouble(QDSub(maxVal, minVal), pixel),
      totalPixels));
end;

function QDToFullString(const a: TQDouble): string;
var
  r, scaled: TQDouble;
  isNeg: boolean;
  exp10, digit, i, maxDigits: integer;
  d: double;
  digits: string;
begin
  d := QDToDouble(a);
  if d = 0.0 then
    Exit('0.0000000000000000000000000000000000000000000000000000000000000000');

  isNeg := (d < 0.0);
  if isNeg then
    r := QDNeg(a)
  else
    r := a;

  exp10 := Floor(Log10(QDToDouble(r)));
  if exp10 > 0 then
    r := QDMulDouble(r, Power(10.0, -exp10))
  else if exp10 < 0 then
    r := QDMulDouble(r, Power(10.0, -exp10));

  // Normalize so 1.0 <= r < 10.0
  while QDToDouble(r) >= 10.0 do
  begin
    r := QDMulDouble(r, 0.1);
    Inc(exp10);
  end;
  while (QDToDouble(r) > 0.0) and (QDToDouble(r) < 1.0) do
  begin
    r := QDMulDouble(r, 10.0);
    Dec(exp10);
  end;

  maxDigits := 64;
  digits := '';
  for i := 1 to maxDigits do
  begin
    digit := Trunc(QDToDouble(r));
    if digit < 0 then digit := 0
    else if digit > 9 then digit := 9;
    digits := digits + Chr(Ord('0') + digit);
    r := QDSub(r, QDFromDouble(digit));
    if QDToDouble(r) <= 0.0 then
    begin
      digits := digits + StringOfChar('0', maxDigits - i);
      Break;
    end;
    r := QDMulDouble(r, 10.0);
  end;

  if isNeg then
    Result := '-'
  else
    Result := '';

  // Format as standard decimal if |exp10| < 12, otherwise scientific notation
  if (exp10 >= 0) and (exp10 < 12) then
    Result := Result + Copy(digits, 1, exp10 + 1) + '.' +
      Copy(digits, exp10 + 2, maxDigits - exp10 - 1)
  else if (exp10 < 0) and (exp10 > -12) then
    Result := Result + '0.' + StringOfChar('0', -exp10 - 1) + digits
  else
    Result := Result + digits[1] + '.' + Copy(digits, 2, maxDigits - 1) +
      'e' + IntToStr(exp10);

  Result := Result + LineEnding + '(Right-click to copy all coordinates)';
end;

function QDToPlainDecimal(const a: TQDouble; Decimals: integer = 6): string;
var
  r: TQDouble;
  isNeg: boolean;
  exp10, digit, i, sigDigits, totalNeeded, intLen: integer;
  d: double;
  digits: string;
begin
  d := QDToDouble(a);
  if d = 0.0 then
    Exit('0.' + StringOfChar('0', Max(1, Decimals)));

  isNeg := (d < 0.0);
  if isNeg then
    r := QDNeg(a)
  else
    r := a;

  exp10 := Floor(Log10(QDToDouble(r)));
  if exp10 <> 0 then
    r := QDMulDouble(r, Power(10.0, -exp10));

  while QDToDouble(r) >= 10.0 do
  begin
    r := QDMulDouble(r, 0.1);
    Inc(exp10);
  end;
  while (QDToDouble(r) > 0.0) and (QDToDouble(r) < 1.0) do
  begin
    r := QDMulDouble(r, 10.0);
    Dec(exp10);
  end;

  if exp10 >= 0 then
    intLen := exp10 + 1
  else
    intLen := 1;

  totalNeeded := intLen + Max(1, Decimals);
  sigDigits := Min(64, totalNeeded);

  digits := '';
  for i := 1 to sigDigits do
  begin
    digit := Trunc(QDToDouble(r));
    if digit < 0 then digit := 0
    else if digit > 9 then digit := 9;
    digits := digits + Chr(Ord('0') + digit);
    r := QDSub(r, QDFromDouble(digit));
    if QDToDouble(r) <= 0.0 then
    begin
      digits := digits + StringOfChar('0', sigDigits - i);
      Break;
    end;
    r := QDMulDouble(r, 10.0);
  end;

  if Length(digits) < totalNeeded then
    digits := digits + StringOfChar('0', totalNeeded - Length(digits));

  if isNeg then
    Result := '-'
  else
    Result := '';

  if exp10 >= 0 then
    Result := Result + Copy(digits, 1, exp10 + 1) + '.' +
      Copy(digits, exp10 + 2, Max(1, Decimals))
  else
    Result := Result + '0.' + StringOfChar('0', -exp10 - 1) +
      Copy(digits, 1, Max(1, Decimals));
end;

procedure SaveQDToIni(Ini: TIniFile; const Section, KeyPrefix: string;
  const Val: TQDouble);
var
  FS: TFormatSettings;
begin
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';
  // Human-readable decimal values
  Ini.WriteString(Section, KeyPrefix + '_x0', FloatToStrF(Val.x0,
    ffExponent, 15, 2, FS));
  Ini.WriteString(Section, KeyPrefix + '_x1', FloatToStrF(Val.x1,
    ffExponent, 15, 2, FS));
  Ini.WriteString(Section, KeyPrefix + '_x2', FloatToStrF(Val.x2,
    ffExponent, 15, 2, FS));
  Ini.WriteString(Section, KeyPrefix + '_x3', FloatToStrF(Val.x3,
    ffExponent, 15, 2, FS));
  // Exact 64-bit IEEE-754 hex representations for 100% bit-for-bit lossless restoration
  Ini.WriteString(Section, KeyPrefix + '_h0', IntToHex(PUInt64(@Val.x0)^, 16));
  Ini.WriteString(Section, KeyPrefix + '_h1', IntToHex(PUInt64(@Val.x1)^, 16));
  Ini.WriteString(Section, KeyPrefix + '_h2', IntToHex(PUInt64(@Val.x2)^, 16));
  Ini.WriteString(Section, KeyPrefix + '_h3', IntToHex(PUInt64(@Val.x3)^, 16));
end;

function LoadQDFromIni(Ini: TIniFile; const Section, KeyPrefix: string;
  const DefaultVal: TQDouble): TQDouble;
var
  FS: TFormatSettings;
  hStr: string;
  rawBits: QWord;
  c4: double;
begin
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';

  hStr := Trim(Ini.ReadString(Section, KeyPrefix + '_h0', ''));
  if (Length(hStr) = 16) and TryStrToQWord('$' + hStr, rawBits) then
    PUInt64(@Result.x0)^ := rawBits
  else
    Result.x0 := StrToFloatDef(Ini.ReadString(Section, KeyPrefix + '_x0', ''),
      DefaultVal.x0, FS);

  hStr := Trim(Ini.ReadString(Section, KeyPrefix + '_h1', ''));
  if (Length(hStr) = 16) and TryStrToQWord('$' + hStr, rawBits) then
    PUInt64(@Result.x1)^ := rawBits
  else
    Result.x1 := StrToFloatDef(Ini.ReadString(Section, KeyPrefix + '_x1', ''),
      DefaultVal.x1, FS);

  hStr := Trim(Ini.ReadString(Section, KeyPrefix + '_h2', ''));
  if (Length(hStr) = 16) and TryStrToQWord('$' + hStr, rawBits) then
    PUInt64(@Result.x2)^ := rawBits
  else
    Result.x2 := StrToFloatDef(Ini.ReadString(Section, KeyPrefix + '_x2', ''),
      DefaultVal.x2, FS);

  hStr := Trim(Ini.ReadString(Section, KeyPrefix + '_h3', ''));
  if (Length(hStr) = 16) and TryStrToQWord('$' + hStr, rawBits) then
    PUInt64(@Result.x3)^ := rawBits
  else
    Result.x3 := StrToFloatDef(Ini.ReadString(Section, KeyPrefix + '_x3', ''),
      DefaultVal.x3, FS);

  c4 := 0.0;
  QDRenorm(Result.x0, Result.x1, Result.x2, Result.x3, c4);
end;

function QDFromHighLow(hi, lo: double): TQDouble; inline;
begin
  Result := QDAdd(QDFromDouble(hi), QDFromDouble(lo));
end;

{ Palette Lookup Table Builder }

const
  LUT_SUBSTEPS = 8;

function ComputeSmoothIter(iter, maxIter: integer; mag2: double): single; inline;
const
  INV_LN2 = 1.4426950408889634;
var
  logZn, nu: double;
begin
  if iter >= maxIter then
    Exit(single(maxIter));
  if mag2 <= 1.0 then
    Exit(single(iter));

  logZn := 0.5 * Ln(mag2) * INV_LN2;
  if logZn <= 0.0 then
    nu := iter
  else
    nu := iter + 1.0 - (Ln(logZn) * INV_LN2);

  if nu < 0.0 then nu := 0.0
  else if nu > maxIter - 0.001 then nu := maxIter - 0.001;
  Result := single(nu);
end;

function LookupSmoothLUT(const LUT: TBGRPalette; smoothIter: single;
  maxIter: integer): TBGR; inline;
var
  idx, maxIdx: integer;
begin
  maxIdx := maxIter * LUT_SUBSTEPS;
  if smoothIter >= maxIter then
    Exit(LUT[maxIdx]);
  idx := Round(smoothIter * LUT_SUBSTEPS);
  if idx < 0 then idx := 0
  else if idx >= maxIdx then idx := maxIdx - 1;
  Result := LUT[idx];
end;

function ComputeDEMShade(magZ2, magDZ2, pixelSize: double): single; inline;
const
  FILAMENT_RADIUS = 0.65; // Razor-thin sub-pixel filament width
var
  magZ, magDZ, distPixels, t: double;
begin
  if (magDZ2 <= 0.0) or (pixelSize <= 0.0) then
    Exit(1.0);
  magZ := Sqrt(magZ2);
  magDZ := Sqrt(magDZ2);
  distPixels := (2.0 * magZ * Ln(magZ)) / (magDZ * pixelSize);
  if distPixels >= FILAMENT_RADIUS then
    Result := 1.0
  else if distPixels <= 0.0 then
    Result := 0.0
  else
  begin
    t := distPixels / FILAMENT_RADIUS;
    Result := single(t * t); // Smooth quadratic falloff keeps edges crisp and delicate
  end;
end;


function BuildPaletteLUT(MaxIter, PaletteIndex: integer; PhaseOffset: integer = 0;
  ColorDensity: double = 1.0): TBGRPalette;
var
  k, totalEntries: integer;
  shiftedPos, t, angle, interiorAngle: double;
  r, g, b: byte;
begin
  if MaxIter < 1 then MaxIter := 1;
  if ColorDensity <= 0.01 then ColorDensity := 1.0;

  totalEntries := MaxIter * LUT_SUBSTEPS;
  SetLength(Result, totalEntries + 1);

  for k := 0 to totalEntries - 1 do
  begin
    shiftedPos := ((k / LUT_SUBSTEPS) * ColorDensity) + PhaseOffset;
    t := Frac(shiftedPos / 256.0);
    if t < 0.0 then t := t + 1.0;
    angle := 2.0 * Pi * (shiftedPos / 64.0);

    case PaletteIndex of
      1:
      begin
        r := Round(127.5 * (1.0 + Cos(angle + 3.0)));
        g := Round(127.5 * (1.0 + Cos(angle + 1.5)));
        b := Round(127.5 * (1.0 + Cos(angle + 0.0)));
      end;
      2:
      begin
        t := Frac(shiftedPos / 128.0);
        if t < 0.0 then t := t + 1.0;
        if t < 0.33 then
        begin
          r := Round(255 * (t / 0.33));
          g := 0;
          b := Round(40 * (t / 0.33));
        end
        else if t < 0.66 then
        begin
          r := 255;
          g := Round(200 * ((t - 0.33) / 0.33));
          b := 0;
        end
        else
        begin
          r := 255;
          g := 200 + Round(55 * ((t - 0.66) / 0.34));
          b := Round(255 * ((t - 0.66) / 0.34));
        end;
      end;
      3:
      begin
        r := Round(127.5 * (1.0 + Sin(angle + 0.0)));
        g := Round(127.5 * (1.0 + Sin(angle + 4.2)));
        b := Round(127.5 * (1.0 + Sin(angle + 2.1)));
      end;
      4:
      begin
        r := Round(127.5 * (1.0 + Sin(angle + 4.5)));
        g := Round(127.5 * (1.0 + Sin(angle + 0.4)));
        b := Round(127.5 * (1.0 + Sin(angle + 2.8)));
      end;
      else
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

  if PhaseOffset = 0 then
  begin
    Result[totalEntries].R := 0;
    Result[totalEntries].G := 0;
    Result[totalEntries].B := 0;
  end
  else
  begin
    interiorAngle := 2.0 * Pi * (PhaseOffset / 256.0);
    case PaletteIndex of
      1:
      begin
        Result[totalEntries].R := Round(90.0 * (1.0 - Cos(interiorAngle)));
        Result[totalEntries].G := Round(90.0 * (1.0 - Cos(interiorAngle + 2.1)));
        Result[totalEntries].B := Round(110.0 * (1.0 - Cos(interiorAngle + 4.2)));
      end;
      2:
      begin
        Result[totalEntries].R := Round(127.5 * (1.0 - Cos(interiorAngle)));
        Result[totalEntries].G := Round(60.0 * (1.0 - Cos(interiorAngle)));
        Result[totalEntries].B := Round(30.0 * (1.0 - Cos(interiorAngle + 1.5)));
      end;
      3:
      begin
        Result[totalEntries].R := Round(100.0 * (1.0 - Cos(interiorAngle + 1.0)));
        Result[totalEntries].G := Round(80.0 * (1.0 - Cos(interiorAngle + 3.1)));
        Result[totalEntries].B := Round(120.0 * (1.0 - Cos(interiorAngle + 5.2)));
      end;
      4:
      begin
        Result[totalEntries].R := Round(80.0 * (1.0 - Cos(interiorAngle + 2.0)));
        Result[totalEntries].G := Round(110.0 * (1.0 - Cos(interiorAngle)));
        Result[totalEntries].B := Round(70.0 * (1.0 - Cos(interiorAngle + 4.0)));
      end;
      else
      begin
        r := Round(127.5 * (1.0 - Cos(interiorAngle)));
        Result[totalEntries].R := r;
        Result[totalEntries].G := r;
        Result[totalEntries].B := r;
      end;
    end;
  end;
end;


{ Perturbation Theory + Series Approximation (256-Bit Reference Orbit) }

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

function CMag2(const a: TComplexD): double; inline;
begin
  Result := a.re * a.re + a.im * a.im;
end;

procedure BuildMandelbrotPerturbationData(const cxmin, cxmax, cymin, cymax: TQDouble;
  MaxIter: integer; out PData: TPerturbData);
var
  zxQD, zyQD, zx2QD, zy2QD: TQDouble;
  candXQD, candYQD, bestXQD, bestYQD, spanXQD, spanYQD: TQDouble;
  zCur, twoZ, A, B, C, nextA, nextB, nextC, A2, AB: TComplexD;
  halfW, halfH, maxDeltaR, maxDeltaR2, maxDeltaR3: double;
  magA, magC: double;
  n, gx, gy, candIter, bestIter: integer;
  seriesValid: boolean;
begin
  PData.Active := True;
  spanXQD := QDSub(cxmax, cxmin);
  spanYQD := QDSub(cymax, cymin);

  // Sample a 5x5 grid across the viewport to find the longest-surviving reference orbit
  bestXQD := QDDivDouble(QDAdd(cxmin, cxmax), 2.0);
  bestYQD := QDDivDouble(QDAdd(cymin, cymax), 2.0);
  bestIter := -1;

  for gy := 1 to 5 do
  begin
    for gx := 1 to 5 do
    begin
      candXQD := QDAdd(cxmin, QDMulDouble(QDDivDouble(spanXQD, 6.0), gx));
      candYQD := QDAdd(cymin, QDMulDouble(QDDivDouble(spanYQD, 6.0), gy));
      zxQD := QDFromDouble(0.0);
      zyQD := QDFromDouble(0.0);
      zx2QD := QDFromDouble(0.0);
      zy2QD := QDFromDouble(0.0);
      candIter := 0;

      while (candIter < MaxIter) and ((zx2QD.x0 + zy2QD.x0) < 256.0) do
      begin
        zyQD := QDAdd(QDMulDouble(QDMul(zxQD, zyQD), 2.0), candYQD);
        zxQD := QDAdd(QDSub(zx2QD, zy2QD), candXQD);
        zx2QD := QDSqr(zxQD);
        zy2QD := QDSqr(zyQD);
        Inc(candIter);
      end;

      if candIter > bestIter then
      begin
        bestIter := candIter;
        bestXQD := candXQD;
        bestYQD := candYQD;
      end;
      if bestIter >= MaxIter then Break;
    end;
    if bestIter >= MaxIter then Break;
  end;

  PData.RefC_Re := bestXQD;
  PData.RefC_Im := bestYQD;

  halfW := Abs(QDToDouble(spanXQD));
  halfH := Abs(QDToDouble(spanYQD));
  maxDeltaR := Sqrt(halfW * halfW + halfH * halfH);
  maxDeltaR2 := maxDeltaR * maxDeltaR;
  maxDeltaR3 := maxDeltaR2 * maxDeltaR;


  SetLength(PData.RefOrbit, MaxIter + 1);
  SetLength(PData.RefMag2, MaxIter + 1);

  zxQD := QDFromDouble(0.0);
  zyQD := QDFromDouble(0.0);
  zx2QD := QDFromDouble(0.0);
  zy2QD := QDFromDouble(0.0);

  A.re := 0.0;
  A.im := 0.0;
  B.re := 0.0;
  B.im := 0.0;
  C.re := 0.0;
  C.im := 0.0;

  PData.SkipIter := 0;
  PData.SkipA := A;
  PData.SkipB := B;
  PData.SkipC := C;
  seriesValid := True;

  n := 0;
  while (n < MaxIter) and ((zx2QD.x0 + zy2QD.x0) < 256.0) do
  begin
    zCur.re := QDToDouble(zxQD);
    zCur.im := QDToDouble(zyQD);
    PData.RefOrbit[n] := zCur;
    PData.RefMag2[n] := zCur.re * zCur.re + zCur.im * zCur.im;

    if seriesValid and (n < MaxIter - 2) then
    begin
      twoZ.re := 2.0 * zCur.re;
      twoZ.im := 2.0 * zCur.im;

      nextA := CMul(twoZ, A);
      nextA.re := nextA.re + 1.0;

      A2 := CMul(A, A);
      nextB := CAdd(CMul(twoZ, B), A2);

      AB := CMul(A, B);
      AB.re := 2.0 * AB.re;
      AB.im := 2.0 * AB.im;
      nextC := CAdd(CMul(twoZ, C), AB);

      if n >= 4 then
      begin
        if (CMag2(nextA) < 1e24) and (CMag2(nextB) < 1e48) and (CMag2(nextC) < 1e72) then
        begin
          magA := Sqrt(CMag2(nextA)) * maxDeltaR;
          magC := Sqrt(CMag2(nextC)) * maxDeltaR3;
          if (magA > 0.0) and (magC < magA * 1e-6) and (magA < 1e-3) then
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
          seriesValid := False;
      end
      else
      begin
        A := nextA;
        B := nextB;
        C := nextC;
      end;
    end;

    zyQD := QDAdd(QDMulDouble(QDMul(zxQD, zyQD), 2.0), PData.RefC_Im);
    zxQD := QDAdd(QDSub(zx2QD, zy2QD), PData.RefC_Re);
    zx2QD := QDSqr(zxQD);
    zy2QD := QDSqr(zyQD);
    Inc(n);
  end;

  zCur.re := QDToDouble(zxQD);
  zCur.im := QDToDouble(zyQD);
  PData.RefOrbit[n] := zCur;
  PData.RefMag2[n] := zCur.re * zCur.re + zCur.im * zCur.im;
  PData.MaxRefIter := n;
end;


function EvalMandelbrotPerturb(const PData: TPerturbData; dcRe, dcIm: double;
  MaxIter: integer; out outSmooth: single): integer; inline;
const
  GLITCH_TOL = 1e-12;
  BAILOUT2 = 256.0;
var
  dc, d2, d3, dz, zRef: TComplexD;
  dzRe, dzIm, nextDzRe, nextDzIm: double;
  fullRe, fullIm, fullMag2, refMag2: double;
  iter, maxRef: integer;
begin
  outSmooth := single(MaxIter);
  dc.re := dcRe;
  dc.im := dcIm;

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
      Exit(-1);

    zRef := PData.RefOrbit[iter];
    fullRe := zRef.re + dzRe;
    fullIm := zRef.im + dzIm;
    fullMag2 := fullRe * fullRe + fullIm * fullIm;

    if fullMag2 >= BAILOUT2 then
    begin
      outSmooth := ComputeSmoothIter(iter, MaxIter, fullMag2);
      Exit(iter);
    end;

    refMag2 := PData.RefMag2[iter];
    if (refMag2 > 1e-12) and (fullMag2 < refMag2 * GLITCH_TOL) then
      Exit(-1);

    nextDzRe := 2.0 * (zRef.re * dzRe - zRef.im * dzIm) +
      (dzRe * dzRe - dzIm * dzIm) + dcRe;
    nextDzIm := 2.0 * (zRef.re * dzIm + zRef.im * dzRe) + (2.0 * dzRe * dzIm) + dcIm;
    dzRe := nextDzRe;
    dzIm := nextDzIm;

    Inc(iter);
  end;

  Result := MaxIter;
end;

function EvalJuliaPerturb(const PData: TPerturbData; dz0Re, dz0Im: double;
  const jcxVal, jcyVal: double; MaxIter: integer; out outSmooth: single): integer;
  inline;
const
  GLITCH_TOL = 1e-12;
  BAILOUT2 = 256.0;
var
  d0, d2, d3, dz, zRef: TComplexD;
  dzRe, dzIm, nextDzRe, nextDzIm: double;
  fullRe, fullIm, fullMag2, refMag2, tmp: double;
  iter, maxRef: integer;
begin
  outSmooth := single(MaxIter);
  d0.re := dz0Re;
  d0.im := dz0Im;

  if PData.SkipIter > 0 then
  begin
    d2 := CMul(d0, d0);
    d3 := CMul(d2, d0);
    dz.re := (PData.SkipA.re * d0.re - PData.SkipA.im * d0.im) +
      (PData.SkipB.re * d2.re - PData.SkipB.im * d2.im) +
      (PData.SkipC.re * d3.re - PData.SkipC.im * d3.im);
    dz.im := (PData.SkipA.re * d0.im + PData.SkipA.im * d0.re) +
      (PData.SkipB.re * d2.im + PData.SkipB.im * d2.re) +
      (PData.SkipC.re * d3.im + PData.SkipC.im * d3.re);
    dzRe := dz.re;
    dzIm := dz.im;
    iter := PData.SkipIter;
  end
  else
  begin
    dzRe := dz0Re;
    dzIm := dz0Im;
    iter := 0;
  end;

  maxRef := PData.MaxRefIter;

  while iter < MaxIter do
  begin
    if iter > maxRef then
    begin
      while (iter < MaxIter) and (dzRe * dzRe + dzIm * dzIm < BAILOUT2) do
      begin
        tmp := dzRe * dzRe - dzIm * dzIm + jcxVal;
        dzIm := 2.0 * dzRe * dzIm + jcyVal;
        dzRe := tmp;
        Inc(iter);
      end;
      if iter < MaxIter then
        outSmooth := ComputeSmoothIter(iter, MaxIter, dzRe * dzRe + dzIm * dzIm);
      Exit(iter);
    end;

    zRef := PData.RefOrbit[iter];
    fullRe := zRef.re + dzRe;
    fullIm := zRef.im + dzIm;
    fullMag2 := fullRe * fullRe + fullIm * fullIm;

    if fullMag2 >= BAILOUT2 then
    begin
      outSmooth := ComputeSmoothIter(iter, MaxIter, fullMag2);
      Exit(iter);
    end;

    refMag2 := PData.RefMag2[iter];
    if (refMag2 > 1e-12) and (fullMag2 < refMag2 * GLITCH_TOL) then
    begin
      while (iter < MaxIter) and (fullRe * fullRe + fullIm * fullIm < BAILOUT2) do
      begin
        tmp := fullRe * fullRe - fullIm * fullIm + jcxVal;
        fullIm := 2.0 * fullRe * fullIm + jcyVal;
        fullRe := tmp;
        Inc(iter);
      end;
      if iter < MaxIter then
        outSmooth := ComputeSmoothIter(iter, MaxIter, fullRe * fullRe + fullIm * fullIm);
      Exit(iter);
    end;

    nextDzRe := 2.0 * (zRef.re * dzRe - zRef.im * dzIm) + (dzRe * dzRe - dzIm * dzIm);
    nextDzIm := 2.0 * (zRef.re * dzIm + zRef.im * dzRe) + (2.0 * dzRe * dzIm);
    dzRe := nextDzRe;
    dzIm := nextDzIm;

    Inc(iter);

    if iter > maxRef then
    begin
      dzRe := fullRe;
      dzIm := fullIm;
      tmp := dzRe * dzRe - dzIm * dzIm + jcxVal;
      dzIm := 2.0 * dzRe * dzIm + jcyVal;
      dzRe := tmp;
    end;
  end;

  Result := MaxIter;
end;

function EvalMandelbrotPerturbDEM(const PData: TPerturbData;
  dcRe, dcIm, pixelSize: double; MaxIter: integer;
  out outShade, outSmooth: single): integer; inline;
const
  GLITCH_TOL = 1e-12;
  BAILOUT2 = 256.0;
var
  dc, d2, d3, dz, zRef: TComplexD;
  dzRe, dzIm, nextDzRe, nextDzIm: double;
  derRe, derIm, nextDerRe, nextDerIm: double;
  fullRe, fullIm, fullMag2, refMag2: double;
  iter, maxRef: integer;
begin
  outShade := 1.0;
  outSmooth := single(MaxIter);
  dc.re := dcRe;
  dc.im := dcIm;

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
    derRe := PData.SkipA.re + 2.0 * (PData.SkipB.re * dc.re - PData.SkipB.im * dc.im) +
      3.0 * (PData.SkipC.re * d2.re - PData.SkipC.im * d2.im);
    derIm := PData.SkipA.im + 2.0 * (PData.SkipB.re * dc.im + PData.SkipB.im * dc.re) +
      3.0 * (PData.SkipC.re * d2.im + PData.SkipC.im * d2.re);
    iter := PData.SkipIter;
  end
  else
  begin
    dzRe := 0.0;
    dzIm := 0.0;
    derRe := 0.0;
    derIm := 0.0;
    iter := 0;
  end;

  maxRef := PData.MaxRefIter;

  while iter < MaxIter do
  begin
    if iter > maxRef then
      Exit(-1);

    zRef := PData.RefOrbit[iter];
    fullRe := zRef.re + dzRe;
    fullIm := zRef.im + dzIm;
    fullMag2 := fullRe * fullRe + fullIm * fullIm;

    if fullMag2 >= BAILOUT2 then
    begin
      outShade := ComputeDEMShade(fullMag2, derRe * derRe + derIm * derIm, pixelSize);
      outSmooth := ComputeSmoothIter(iter, MaxIter, fullMag2);
      Exit(iter);
    end;

    refMag2 := PData.RefMag2[iter];
    if (refMag2 > 1e-12) and (fullMag2 < refMag2 * GLITCH_TOL) then
      Exit(-1);

    nextDerRe := 2.0 * (fullRe * derRe - fullIm * derIm) + 1.0;
    nextDerIm := 2.0 * (fullRe * derIm + fullIm * derRe);
    derRe := nextDerRe;
    derIm := nextDerIm;

    nextDzRe := 2.0 * (zRef.re * dzRe - zRef.im * dzIm) +
      (dzRe * dzRe - dzIm * dzIm) + dcRe;
    nextDzIm := 2.0 * (zRef.re * dzIm + zRef.im * dzRe) + (2.0 * dzRe * dzIm) + dcIm;
    dzRe := nextDzRe;
    dzIm := nextDzIm;

    Inc(iter);
  end;

  Result := MaxIter;
end;

function StepFractalFormula(FormulaType: integer; IsJulia: boolean;
  var zx, zy, prevX, prevY, dzx, dzy: double;
  cx, cy: double; UseDEM: boolean): boolean; inline;
const
  CONV_EPS2 = 1e-12;
var
  ax, ay, nx, ny, tmpD, r2, r4, denR, denI, denM2, numR, numI, qR, qI, dAdd: double;
begin
  Result := False;
  if IsJulia then dAdd := 0.0 else dAdd := 1.0;

  case FormulaType of
    1: // Burning Ship
    begin
      ax := Abs(zx);
      ay := Abs(zy);
      if UseDEM then
      begin
        tmpD := 2.0 * (ax * dzx - ay * dzy) + dAdd;
        dzy := 2.0 * (ax * dzy + ay * dzx);
        dzx := tmpD;
      end;
      ny := 2.0 * ax * ay + cy;
      nx := ax * ax - ay * ay + cx;
      zx := nx;
      zy := ny;
    end;
    2: // Tricorn (Mandelbar)
    begin
      ax := zx;
      ay := -zy;
      if UseDEM then
      begin
        tmpD := 2.0 * (ax * dzx - ay * dzy) + dAdd;
        dzy := 2.0 * (ax * dzy + ay * dzx);
        dzx := tmpD;
      end;
      ny := 2.0 * ax * ay + cy;
      nx := ax * ax - ay * ay + cx;
      zx := nx;
      zy := ny;
    end;
    3: // Multibrot 3 (z^3 + c)
    begin
      if UseDEM then
      begin
        qR := 3.0 * (zx * zx - zy * zy);
        qI := 6.0 * zx * zy;
        tmpD := (qR * dzx - qI * dzy) + dAdd;
        dzy := (qR * dzy + qI * dzx);
        dzx := tmpD;
      end;
      nx := zx * (zx * zx - 3.0 * zy * zy) + cx;
      ny := zy * (3.0 * zx * zx - zy * zy) + cy;
      zx := nx;
      zy := ny;
    end;
    4: // Multibrot 4 (z^4 + c)
    begin
      if UseDEM then
      begin
        qR := 4.0 * zx * (zx * zx - 3.0 * zy * zy);
        qI := 4.0 * zy * (3.0 * zx * zx - zy * zy);
        tmpD := (qR * dzx - qI * dzy) + dAdd;
        dzy := (qR * dzy + qI * dzx);
        dzx := tmpD;
      end;
      nx := zx * zx * zx * zx - 6.0 * zx * zx * zy * zy + zy * zy * zy * zy + cx;
      ny := 4.0 * zx * zy * (zx * zx - zy * zy) + cy;
      zx := nx;
      zy := ny;
    end;
    5: // Celtic
    begin
      if UseDEM then
      begin
        tmpD := 2.0 * (zx * dzx - zy * dzy) + dAdd;
        dzy := 2.0 * (zx * dzy + zy * dzx);
        dzx := tmpD;
      end;
      nx := Abs(zx * zx - zy * zy) + cx;
      ny := 2.0 * zx * zy + cy;
      zx := nx;
      zy := ny;
    end;
    6: // Buffalo
    begin
      if UseDEM then
      begin
        tmpD := 2.0 * (Abs(zx) * dzx - Abs(zy) * dzy) + dAdd;
        dzy := 2.0 * (Abs(zx) * dzy + Abs(zy) * dzx);
        dzx := tmpD;
      end;
      nx := Abs(zx * zx - zy * zy) + cx;
      ny := 2.0 * Abs(zx * zy) + cy;
      zx := nx;
      zy := ny;
    end;
    7: // Phoenix
    begin
      if UseDEM then
      begin
        tmpD := 2.0 * (zx * dzx - zy * dzy) + dAdd;
        dzy := 2.0 * (zx * dzy + zy * dzx);
        dzx := tmpD;
      end;
      nx := zx * zx - zy * zy + cx + cy * prevX;
      ny := 2.0 * zx * zy + cy * prevY;
      prevX := zx;
      prevY := zy;
      zx := nx;
      zy := ny;
    end;
    8: // Newton (z^3 - 1)
    begin
      if (not IsJulia) and (zx = 0.0) and (zy = 0.0) then
      begin
        zx := cx;
        zy := cy;
      end;
      r2 := zx * zx - zy * zy;
      r4 := 2.0 * zx * zy;
      denR := 3.0 * r2;
      denI := 3.0 * r4;
      denM2 := denR * denR + denI * denI;
      if denM2 < 1e-24 then
        Exit(True);
      numR := 2.0 * (zx * r2 - zy * r4) + 1.0;
      numI := 2.0 * (zx * r4 + zy * r2);
      if IsJulia then
      begin
        nx := (numR * denR + numI * denI) / denM2 + cx;
        ny := (numI * denR - numR * denI) / denM2 + cy;
      end
      else
      begin
        nx := (numR * denR + numI * denI) / denM2 + 0.15 * cx;
        ny := (numI * denR - numR * denI) / denM2 + 0.15 * cy;
      end;
      if ((nx - zx) * (nx - zx) + (ny - zy) * (ny - zy)) < CONV_EPS2 then
      begin
        zx := nx;
        zy := ny;
        Exit(True);
      end;
      zx := nx;
      zy := ny;
    end;
    9: // Magnet Type I
    begin
      numR := zx * zx - zy * zy + cx - 1.0;
      numI := 2.0 * zx * zy + cy;
      denR := 2.0 * zx + cx - 2.0;
      denI := 2.0 * zy + cy;
      denM2 := denR * denR + denI * denI;
      if denM2 < 1e-24 then
      begin
        zx := 100.0;
        zy := 0.0;
        Exit(False);
      end;
      qR := (numR * denR + numI * denI) / denM2;
      qI := (numI * denR - numR * denI) / denM2;
      nx := qR * qR - qI * qI;
      ny := 2.0 * qR * qI;
      if ((nx - 1.0) * (nx - 1.0) + ny * ny) < CONV_EPS2 then
      begin
        zx := nx;
        zy := ny;
        Exit(True);
      end;
      zx := nx;
      zy := ny;
    end;
    else // 0: Mandelbrot
    begin
      if UseDEM then
      begin
        tmpD := 2.0 * (zx * dzx - zy * dzy) + dAdd;
        dzy := 2.0 * (zx * dzy + zy * dzx);
        dzx := tmpD;
      end;
      ny := 2.0 * zx * zy + cy;
      nx := zx * zx - zy * zy + cx;
      zx := nx;
      zy := ny;
    end;
  end;
end;


function EvalJuliaPerturbDEM(const PData: TPerturbData;
  dz0Re, dz0Im, pixelSize: double; const jcxVal, jcyVal: double;
  MaxIter: integer; out outShade, outSmooth: single): integer; inline;
const
  GLITCH_TOL = 1e-12;
  BAILOUT2 = 256.0;
var
  d0, d2, d3, dz, zRef: TComplexD;
  dzRe, dzIm, nextDzRe, nextDzIm: double;
  derRe, derIm, nextDerRe, nextDerIm: double;
  fullRe, fullIm, fullMag2, refMag2, tmp: double;
  iter, maxRef: integer;
begin
  outShade := 1.0;
  outSmooth := single(MaxIter);
  d0.re := dz0Re;
  d0.im := dz0Im;

  if PData.SkipIter > 0 then
  begin
    d2 := CMul(d0, d0);
    d3 := CMul(d2, d0);
    dz.re := (PData.SkipA.re * d0.re - PData.SkipA.im * d0.im) +
      (PData.SkipB.re * d2.re - PData.SkipB.im * d2.im) +
      (PData.SkipC.re * d3.re - PData.SkipC.im * d3.im);
    dz.im := (PData.SkipA.re * d0.im + PData.SkipA.im * d0.re) +
      (PData.SkipB.re * d2.im + PData.SkipB.im * d2.re) +
      (PData.SkipC.re * d3.im + PData.SkipC.im * d3.re);
    dzRe := dz.re;
    dzIm := dz.im;
    derRe := PData.SkipA.re + 2.0 * (PData.SkipB.re * d0.re - PData.SkipB.im * d0.im) +
      3.0 * (PData.SkipC.re * d2.re - PData.SkipC.im * d2.im);
    derIm := PData.SkipA.im + 2.0 * (PData.SkipB.re * d0.im + PData.SkipB.im * d0.re) +
      3.0 * (PData.SkipC.re * d2.im + PData.SkipC.im * d2.re);
    iter := PData.SkipIter;
  end
  else
  begin
    dzRe := dz0Re;
    dzIm := dz0Im;
    derRe := 1.0;
    derIm := 0.0;
    iter := 0;
  end;

  maxRef := PData.MaxRefIter;

  while iter < MaxIter do
  begin
    if iter > maxRef then
    begin
      while (iter < MaxIter) and (dzRe * dzRe + dzIm * dzIm < BAILOUT2) do
      begin
        nextDerRe := 2.0 * (dzRe * derRe - dzIm * derIm);
        derIm := 2.0 * (dzRe * derIm + dzIm * derRe);
        derRe := nextDerRe;

        tmp := dzRe * dzRe - dzIm * dzIm + jcxVal;
        dzIm := 2.0 * dzRe * dzIm + jcyVal;
        dzRe := tmp;
        Inc(iter);
      end;
      if iter < MaxIter then
      begin
        outShade := ComputeDEMShade(dzRe * dzRe + dzIm * dzIm, derRe *
          derRe + derIm * derIm, pixelSize);
        outSmooth := ComputeSmoothIter(iter, MaxIter, dzRe * dzRe + dzIm * dzIm);
      end;
      Exit(iter);
    end;

    zRef := PData.RefOrbit[iter];
    fullRe := zRef.re + dzRe;
    fullIm := zRef.im + dzIm;
    fullMag2 := fullRe * fullRe + fullIm * fullIm;

    if fullMag2 >= BAILOUT2 then
    begin
      outShade := ComputeDEMShade(fullMag2, derRe * derRe + derIm * derIm, pixelSize);
      outSmooth := ComputeSmoothIter(iter, MaxIter, fullMag2);
      Exit(iter);
    end;

    refMag2 := PData.RefMag2[iter];
    if (refMag2 > 1e-12) and (fullMag2 < refMag2 * GLITCH_TOL) then
    begin
      while (iter < MaxIter) and (fullRe * fullRe + fullIm * fullIm < BAILOUT2) do
      begin
        nextDerRe := 2.0 * (fullRe * derRe - fullIm * derIm);
        derIm := 2.0 * (fullRe * derIm + fullIm * derRe);
        derRe := nextDerRe;
        tmp := fullRe * fullRe - fullIm * fullIm + jcxVal;
        fullIm := 2.0 * fullRe * fullIm + jcyVal;
        fullRe := tmp;
        Inc(iter);
      end;
      if iter < MaxIter then
      begin
        outShade := ComputeDEMShade(fullRe * fullRe + fullIm * fullIm,
          derRe * derRe + derIm * derIm, pixelSize);
        outSmooth := ComputeSmoothIter(iter, MaxIter, fullRe * fullRe + fullIm * fullIm);
      end;
      Exit(iter);
    end;
    nextDerRe := 2.0 * (fullRe * derRe - fullIm * derIm);
    nextDerIm := 2.0 * (fullRe * derIm + fullIm * derRe);
    derRe := nextDerRe;
    derIm := nextDerIm;
    nextDzRe := 2.0 * (zRef.re * dzRe - zRef.im * dzIm) +
      (dzRe * dzRe - dzIm * dzIm);
    nextDzIm := 2.0 * (zRef.re * dzIm + zRef.im * dzRe) + (2.0 * dzRe * dzIm);
    dzRe := nextDzRe;
    dzIm := nextDzIm;
    Inc(iter);
    if iter > maxRef then
    begin
      nextDerRe := 2.0 * (fullRe * derRe - fullIm * derIm);
      derIm := 2.0 * (fullRe * derIm + fullIm * derRe);
      derRe := nextDerRe;
      dzRe := fullRe;
      dzIm := fullIm;
      tmp := dzRe * dzRe - dzIm * dzIm + jcxVal;
      dzIm := 2.0 * dzRe * dzIm + jcyVal;
      dzRe := tmp;
    end;
  end;
  Result := MaxIter;
end;

type
  TDouble4 = array[0..3] of double;
  TInt4 = array[0..3] of integer;
  TSingle4 = array[0..3] of single;

procedure Mandelbrot4xPascal(const cx4: TDouble4; cy: double;
  MaxIter, FormulaType: integer; out iters4: TInt4; out smooth4: TSingle4); inline;
const
  BAILOUT2 = 256.0;
var
  zx, zy, zx2, zy2, prevX, prevY, mag2: TDouble4;
  dummyDzx, dummyDzy: double;
  active: array[0..3] of boolean;
  k, iter: integer;
  anyActive: boolean;
begin
  dummyDzx := 0.0;
  dummyDzy := 0.0;
  for k := 0 to 3 do
  begin
    zx[k] := 0.0;
    zy[k] := 0.0;
    zx2[k] := 0.0;
    zy2[k] := 0.0;
    prevX[k] := 0.0;
    prevY[k] := 0.0;
    iters4[k] := 0;
    smooth4[k] := single(MaxIter);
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
        if mag2[k] < BAILOUT2 then
        begin
          if StepFractalFormula(FormulaType, False, zx[k], zy[k],
            prevX[k], prevY[k], dummyDzx, dummyDzy, cx4[k], cy, False) then
          begin
            Inc(iters4[k]);
            smooth4[k] := ComputeSmoothIter(iters4[k], MaxIter,
              zx[k] * zx[k] + zy[k] * zy[k]);
            active[k] := False;
          end
          else
          begin
            zx2[k] := zx[k] * zx[k];
            zy2[k] := zy[k] * zy[k];
            Inc(iters4[k]);
            anyActive := True;
          end;
        end
        else
        begin
          smooth4[k] := ComputeSmoothIter(iters4[k], MaxIter, mag2[k]);
          active[k] := False;
        end;
      end;
    end;
    if not anyActive then
      Break;
    Inc(iter);
  end;
  for k := 0 to 3 do
    if active[k] then
      smooth4[k] := single(MaxIter);
end;


procedure BuildJuliaPerturbationData(const moveX, moveY, jcx, jcy: TQDouble;
  zoomVal: double; MaxIter: integer; out PData: TPerturbData);
var
  zxQD, zyQD, zx2QD, zy2QD: TQDouble;
  bestXQD, bestYQD, candXQD, candYQD: TQDouble;
  stepQD: TQDouble;
  zCur, twoZ, A, B, C, nextA, nextB, nextC, A2, AB: TComplexD;
  maxDeltaR, maxDeltaR2, maxDeltaR3: double;
  magA, magC: double;
  n, gx, gy, candIter, bestIter: integer;
  seriesValid: boolean;
begin
  PData.Active := True;
  if zoomVal = 0.0 then zoomVal := 1.0;

  bestXQD := moveX;
  bestYQD := moveY;
  bestIter := -1;
  stepQD := QDDivDouble(QDFromDouble(0.8), zoomVal);

  for gy := -2 to 2 do
  begin
    for gx := -2 to 2 do
    begin
      candXQD := QDAdd(moveX, QDMulDouble(stepQD, gx));
      candYQD := QDAdd(moveY, QDMulDouble(stepQD, gy));
      zxQD := candXQD;
      zyQD := candYQD;
      zx2QD := QDSqr(zxQD);
      zy2QD := QDSqr(zyQD);
      candIter := 0;

      while (candIter < MaxIter) and ((zx2QD.x0 + zy2QD.x0) < 256.0) do
      begin
        zyQD := QDAdd(QDMulDouble(QDMul(zxQD, zyQD), 2.0), jcy);
        zxQD := QDAdd(QDSub(zx2QD, zy2QD), jcx);
        zx2QD := QDSqr(zxQD);
        zy2QD := QDSqr(zyQD);
        Inc(candIter);
      end;

      if candIter > bestIter then
      begin
        bestIter := candIter;
        bestXQD := candXQD;
        bestYQD := candYQD;
      end;

      if bestIter >= MaxIter then Break;
    end;
    if bestIter >= MaxIter then Break;
  end;

  PData.RefC_Re := bestXQD;
  PData.RefC_Im := bestYQD;

  maxDeltaR := 5.6568542494923806 / zoomVal;
  maxDeltaR2 := maxDeltaR * maxDeltaR;
  maxDeltaR3 := maxDeltaR2 * maxDeltaR;

  SetLength(PData.RefOrbit, MaxIter + 1);
  SetLength(PData.RefMag2, MaxIter + 1);

  zxQD := bestXQD;
  zyQD := bestYQD;
  zx2QD := QDSqr(zxQD);
  zy2QD := QDSqr(zyQD);

  A.re := 1.0;
  A.im := 0.0;
  B.re := 0.0;
  B.im := 0.0;
  C.re := 0.0;
  C.im := 0.0;

  PData.SkipIter := 0;
  PData.SkipA := A;
  PData.SkipB := B;
  PData.SkipC := C;
  seriesValid := True;

  n := 0;
  while (n < MaxIter) and ((zx2QD.x0 + zy2QD.x0) < 256.0) do
  begin
    zCur.re := QDToDouble(zxQD);
    zCur.im := QDToDouble(zyQD);
    PData.RefOrbit[n] := zCur;
    PData.RefMag2[n] := zCur.re * zCur.re + zCur.im * zCur.im;

    if seriesValid and (n < MaxIter - 2) then
    begin
      twoZ.re := 2.0 * zCur.re;
      twoZ.im := 2.0 * zCur.im;

      nextA := CMul(twoZ, A);

      A2 := CMul(A, A);
      nextB := CAdd(CMul(twoZ, B), A2);

      AB := CMul(A, B);
      AB.re := 2.0 * AB.re;
      AB.im := 2.0 * AB.im;
      nextC := CAdd(CMul(twoZ, C), AB);

      if n >= 4 then
      begin
        if (CMag2(nextA) < 1e24) and (CMag2(nextB) < 1e48) and (CMag2(nextC) < 1e72) then
        begin
          magA := Sqrt(CMag2(nextA)) * maxDeltaR;
          magC := Sqrt(CMag2(nextC)) * maxDeltaR3;
          if (magA > 0.0) and (magC < magA * 1e-6) and (magA < 1e-3) then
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
          seriesValid := False;
      end
      else
      begin
        A := nextA;
        B := nextB;
        C := nextC;
      end;
    end;

    zyQD := QDAdd(QDMulDouble(QDMul(zxQD, zyQD), 2.0), jcy);
    zxQD := QDAdd(QDSub(zx2QD, zy2QD), jcx);
    zx2QD := QDSqr(zxQD);
    zy2QD := QDSqr(zyQD);
    Inc(n);
  end;

  zCur.re := QDToDouble(zxQD);
  zCur.im := QDToDouble(zyQD);
  PData.RefOrbit[n] := zCur;
  PData.RefMag2[n] := zCur.re * zCur.re + zCur.im * zCur.im;
  PData.MaxRefIter := n;
end;


function CalcMandelbrotIterations(const cxQD, cyQD: TQDouble;
  MaxIter: integer; FormulaType: integer = 0): integer;
var
  cx, cy, zx, zy, prevX, prevY, dummyDzx, dummyDzy: double;
  cy2, dx, q: double;
  zxQD, zyQD, axQD, ayQD, zx2QD, zy2QD: TQDouble;
begin
  cx := QDToDouble(cxQD);
  cy := QDToDouble(cyQD);
  if FormulaType = 0 then
  begin
    cy2 := cy * cy;
    dx := cx + 1.0;
    if (dx * dx + cy2) < 0.0625 then
      Exit(MaxIter);
    dx := cx - 0.25;
    q := dx * dx + cy2;
    if (q * (q + dx)) < (0.25 * cy2) then
      Exit(MaxIter);
  end;

  if (FormulaType in [0..2]) and ((Abs(cxQD.x1) > 0.0) or (Abs(cyQD.x1) > 0.0)) then
  begin
    zxQD := QDFromDouble(0.0);
    zyQD := QDFromDouble(0.0);
    zx2QD := QDFromDouble(0.0);
    zy2QD := QDFromDouble(0.0);
    Result := 0;
    while (Result < MaxIter) and ((zx2QD.x0 + zy2QD.x0) < 4.0) do
    begin
      case FormulaType of
        1:
        begin
          if QDToDouble(zxQD) < 0.0 then axQD := QDNeg(zxQD) else axQD := zxQD;
          if QDToDouble(zyQD) < 0.0 then ayQD := QDNeg(zyQD) else ayQD := zyQD;
        end;
        2:
        begin
          axQD := zxQD;
          ayQD := QDNeg(zyQD);
        end;
        else
        begin
          axQD := zxQD;
          ayQD := zyQD;
        end;
      end;
      zyQD := QDAdd(QDMulDouble(QDMul(axQD, ayQD), 2.0), cyQD);
      zxQD := QDAdd(QDSub(QDSqr(axQD), QDSqr(ayQD)), cxQD);
      zx2QD := QDSqr(zxQD);
      zy2QD := QDSqr(zyQD);
      Inc(Result);
    end;
  end
  else
  begin
    zx := 0.0;
    zy := 0.0;
    prevX := 0.0;
    prevY := 0.0;
    dummyDzx := 0.0;
    dummyDzy := 0.0;
    Result := 0;
    while (Result < MaxIter) and (zx * zx + zy * zy < 256.0) do
    begin
      if StepFractalFormula(FormulaType, False, zx, zy, prevX, prevY,
        dummyDzx, dummyDzy, cx, cy, False) then
      begin
        Inc(Result);
        Break;
      end;
      Inc(Result);
    end;
  end;
end;

function CalcJuliaIterations(const zx0QD, zy0QD, cxQD, cyQD: TQDouble;
  MaxIter: integer; FormulaType: integer = 0): integer;
var
  zx, zy, cx, cy, prevX, prevY, dummyDzx, dummyDzy: double;
  zxQD, zyQD, axQD, ayQD, zx2QD, zy2QD: TQDouble;
begin
  if (FormulaType in [0..2]) and ((Abs(zx0QD.x1) > 0.0) or (Abs(zy0QD.x1) > 0.0) or
    (Abs(cxQD.x1) > 0.0) or (Abs(cyQD.x1) > 0.0)) then
  begin
    zxQD := zx0QD;
    zyQD := zy0QD;
    zx2QD := QDSqr(zxQD);
    zy2QD := QDSqr(zyQD);
    Result := 0;
    while ((zx2QD.x0 + zy2QD.x0) < 4.0) and (Result < MaxIter) do
    begin
      case FormulaType of
        1:
        begin
          if QDToDouble(zxQD) < 0.0 then axQD := QDNeg(zxQD) else axQD := zxQD;
          if QDToDouble(zyQD) < 0.0 then ayQD := QDNeg(zyQD) else ayQD := zyQD;
        end;
        2:
        begin
          axQD := zxQD;
          ayQD := QDNeg(zyQD);
        end;
        else
        begin
          axQD := zxQD;
          ayQD := zyQD;
        end;
      end;
      zyQD := QDAdd(QDMulDouble(QDMul(axQD, ayQD), 2.0), cyQD);
      zxQD := QDAdd(QDSub(QDSqr(axQD), QDSqr(ayQD)), cxQD);
      zx2QD := QDSqr(zxQD);
      zy2QD := QDSqr(zyQD);
      Inc(Result);
    end;
  end
  else
  begin
    zx := QDToDouble(zx0QD);
    zy := QDToDouble(zy0QD);
    cx := QDToDouble(cxQD);
    cy := QDToDouble(cyQD);
    prevX := 0.0;
    prevY := 0.0;
    dummyDzx := 0.0;
    dummyDzy := 0.0;
    Result := 0;
    while (zx * zx + zy * zy < 256.0) and (Result < MaxIter) do
    begin
      if StepFractalFormula(FormulaType, True, zx, zy, prevX, prevY,
        dummyDzx, dummyDzy, cx, cy, False) then
      begin
        Inc(Result);
        Break;
      end;
      Inc(Result);
    end;
  end;
end;


procedure AdjustZoomBoxAspect(ax1, ay1: integer; var ax2, ay2: integer;
  canvasW, canvasH: integer);
var
  dx, dy, absDx, absDy, aspect: double;
  signX, signY: integer;
begin
  if (canvasW <= 0) or (canvasH <= 0) then Exit;
  dx := ax2 - ax1;
  dy := ay2 - ay1;
  absDx := Abs(dx);
  absDy := Abs(dy);
  if (absDx < 2) and (absDy < 2) then Exit;

  if dx >= 0 then signX := 1
  else
    signX := -1;
  if dy >= 0 then signY := 1
  else
    signY := -1;

  aspect := canvasW / canvasH;
  if (absDx / absDy) > aspect then
    absDy := absDx / aspect
  else
    absDx := absDy * aspect;

  ax2 := ax1 + Round(signX * absDx);
  ay2 := ay1 + Round(signY * absDy);
end;

procedure TForm1.FractalImageMouseWheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: integer; MousePos: TPoint; var Handled: boolean);
const
  ZOOM_STEP = 2.0;
var
  factor, zoomVal, nextZoomVal, nextStepW, nextStepH: double;
  targetX, targetY, w, h: integer;
  cursorReQD, cursorImQD, newSpanX, newSpanY, spanX, spanY: TQDouble;
  stepXQD, stepYQD, newStepXQD, newStepYQD: TQDouble;
  previewBmp: TBitmap;
  srcRect, dstRect: TRect;
  img: TImage;
begin
  Handled := True;
  if saving or (not ThreadsDone) or (WheelDelta = 0) then Exit;

  if WheelDelta > 0 then
    factor := ZOOM_STEP      // Scroll up -> Zoom in 2x
  else
    factor := 1.0 / ZOOM_STEP; // Scroll down -> Zoom out 2x

  if RadioGroup1.ItemIndex = 0 then
  begin
    img := MandelbrotImage;
    w := img.Width;
    h := img.Height;
    if (w <= 0) or (h <= 0) then Exit;

    targetX := EnsureRange(MousePos.X, 0, w - 1);
    targetY := EnsureRange(MousePos.Y, 0, h - 1);

    spanX := QDSub(cxmaxabs, cxminabs);
    spanY := QDSub(cymaxabs, cyminabs);
    newSpanX := QDDivDouble(spanX, factor);
    newSpanY := QDDivDouble(spanY, factor);

    nextStepW := Abs(QDToDouble(newSpanX)) / w;
    nextStepH := Abs(QDToDouble(newSpanY)) / h;
    if (nextStepW = 0.0) or (nextStepH = 0.0) then Exit;
    if ExceedsSelectedGPUZoomLimit(nextStepW, nextStepH) then Exit;

    // Anchor complex coordinate under cursor so it stays fixed on screen
    cursorReQD := QDInterp(cxminabs, cxmaxabs, targetX, w);
    cursorImQD := QDInterp(cyminabs, cymaxabs, targetY, h);

    cxminabs := QDSub(cursorReQD, QDMulDouble(newSpanX, targetX / w));
    cxmaxabs := QDAdd(cxminabs, newSpanX);
    cyminabs := QDSub(cursorImQD, QDMulDouble(newSpanY, targetY / h));
    cymaxabs := QDAdd(cyminabs, newSpanY);

    cxmin := cxminabs;
    cxmax := cxmaxabs;
    cymin := cyminabs;
    cymax := cymaxabs;
    MZoom := MZoom * factor;
  end
  else
  begin
    img := JuliaImage;
    w := img.Width;
    h := img.Height;
    if (w <= 0) or (h <= 0) then Exit;

    targetX := EnsureRange(MousePos.X, 0, w - 1);
    targetY := EnsureRange(MousePos.Y, 0, h - 1);

    zoomVal := QDToDouble(zoom);
    if zoomVal = 0.0 then zoomVal := 1.0;
    nextZoomVal := zoomVal * factor;

    nextStepW := 4.0 / (nextZoomVal * w);
    nextStepH := 4.0 / (nextZoomVal * h);
    if (nextStepW = 0.0) or (nextStepH = 0.0) then Exit;
    if ExceedsSelectedGPUZoomLimit(nextStepW, nextStepH) then Exit;

    // Compute complex point under cursor before zoom
    stepXQD := QDDivDouble(QDDivDouble(QDFromDouble(4.0), zoomVal), w);
    stepYQD := QDDivDouble(QDDivDouble(QDFromDouble(4.0), zoomVal), h);
    cursorReQD := QDAdd(moveX, QDMulDouble(stepXQD, targetX - w * 0.5));
    cursorImQD := QDAdd(moveY, QDMulDouble(stepYQD, targetY - h * 0.5));

    // Update zoom and solve new (moveX, moveY) so cursorReQD/ImQD stays at (targetX, targetY)
    zoom := QDMulDouble(zoom, factor);
    newStepXQD := QDDivDouble(stepXQD, factor);
    newStepYQD := QDDivDouble(stepYQD, factor);
    moveX := QDSub(cursorReQD, QDMulDouble(newStepXQD, targetX - w * 0.5));
    moveY := QDSub(cursorImQD, QDMulDouble(newStepYQD, targetY - h * 0.5));
  end;

  // Instant visual zoom preview around (targetX, targetY) before full render finishes
  if Assigned(img.Picture.Bitmap) and (img.Picture.Bitmap.Width = w) and
    (img.Picture.Bitmap.Height = h) then
  begin
    previewBmp := TBitmap.Create;
    try
      previewBmp.SetSize(w, h);
      previewBmp.PixelFormat := pf24bit;
      previewBmp.Canvas.Brush.Color := clBlack;
      previewBmp.Canvas.FillRect(0, 0, w, h);

      if factor > 1.0 then
      begin
        srcRect := Rect(Round(targetX - targetX / factor),
          Round(targetY - targetY / factor), Round(targetX +
          (w - targetX) / factor), Round(targetY + (h - targetY) / factor));
        dstRect := Rect(0, 0, w, h);
      end
      else
      begin
        srcRect := Rect(0, 0, w, h);
        dstRect := Rect(Round(targetX - targetX * factor),
          Round(targetY - targetY * factor), Round(targetX +
          (w - targetX) * factor), Round(targetY + (h - targetY) * factor));
      end;

      previewBmp.Canvas.StretchDraw(dstRect, img.Picture.Bitmap);
      img.Picture.Bitmap.Assign(previewBmp);
      img.Repaint;
    finally
      previewBmp.Free;
    end;
  end;

  UpdateInfo();
  PushZoomHistory;
  BitBtn2Click(nil);
end;

procedure TForm1.PopulateSavedBookmarks;
var
  SR: TSearchRec;
  SearchDirs: TStringList;
  d, idx: integer;
  dirPath, fullPath, dispName: string;
begin
  if not Assigned(SavedBookmarkFiles) then
  begin
    SavedBookmarkFiles := TStringList.Create;
    SavedBookmarkFiles.Duplicates := dupIgnore;
    SavedBookmarkFiles.CaseSensitive :=
    {$IFDEF WINDOWS}
False
      {$ELSE}
      True
    {$ENDIF}
    ;
  end;

  if BuiltinPresetCount <= 0 then
    BuiltinPresetCount := PresetComboBox.Items.Count;

  // Trim any previously added "Saved ..." items before rebuilding
  while PresetComboBox.Items.Count > BuiltinPresetCount do
    PresetComboBox.Items.Delete(PresetComboBox.Items.Count - 1);
  SavedBookmarkFiles.Clear;

  SearchDirs := TStringList.Create;
  try
    SearchDirs.Duplicates := dupIgnore;
    SearchDirs.CaseSensitive :=
    {$IFDEF WINDOWS}
False
      {$ELSE}
      True
    {$ENDIF}
    ;
    SearchDirs.Add(IncludeTrailingPathDelimiter(ExtractFilePath(Application.ExeName)));
    SearchDirs.Add(IncludeTrailingPathDelimiter(GetCurrentDir));
    if BookmarkOpenDialog.InitialDir <> '' then
      SearchDirs.Add(IncludeTrailingPathDelimiter(BookmarkOpenDialog.InitialDir));

    for d := 0 to SearchDirs.Count - 1 do
    begin
      dirPath := SearchDirs[d];
      if not DirectoryExists(dirPath) then Continue;

      if FindFirst(dirPath + '*.fbm', faAnyFile and not faDirectory, SR) = 0 then
      begin
        try
          repeat
            fullPath := dirPath + SR.Name;
            if SavedBookmarkFiles.IndexOf(fullPath) < 0 then
            begin
              SavedBookmarkFiles.Add(fullPath);
              dispName := ChangeFileExt(SR.Name, '');
              PresetComboBox.Items.Add('Saved ' + dispName);
            end;
          until FindNext(SR) <> 0;
        finally
          FindClose(SR);
        end;
      end;
    end;
  finally
    SearchDirs.Free;
  end;

  // Keep valid selection if currently on a saved bookmark
  idx := PresetComboBox.ItemIndex;
  if idx >= PresetComboBox.Items.Count then
    PresetComboBox.ItemIndex := 0;
end;

procedure TForm1.ApplyBookmarkFromFile(const FileName: string;
  ResetPresetIndex: boolean);
var
  Ini: TIniFile;
  FS: TFormatSettings;
  fType, formIdx: integer;
  mzoomStr: string;
begin
  if (FileName = '') or (not FileExists(FileName)) then Exit;

  FS := DefaultFormatSettings;
  Ini := TIniFile.Create(FileName);
  try
    fType := Ini.ReadInteger('General', 'FractalType', 0);
    formIdx := Ini.ReadInteger('General', 'FormulaType', 0);
    Formula.ItemIndex := EnsureRange(formIdx, 0, Formula.Items.Count - 1);
    Edit1.Text := IntToStr(Ini.ReadInteger('General', 'MaxIterations', 200));
    RadioGroup2.ItemIndex := Ini.ReadInteger('General', 'Palette', 0);
    PaletteTrackBar.Position := Ini.ReadInteger('General', 'PhaseOffset', 0);
    DensityTrackBar.Position :=
      Ini.ReadInteger('General', 'DensityPos', DensityTrackBar.Position);
    SmoothColorCheckBox.Checked := Ini.ReadBool('General', 'SmoothColor', True);
    MSSAACheckBox.Checked := Ini.ReadBool('General', 'MandelSSAA', False);
    JSSAACheckBox1.Checked := Ini.ReadBool('General', 'JuliaSSAA', False);
    DEMCheckBox.Checked := Ini.ReadBool('General', 'DEM', False);
    FilamentColor.R := byte(Ini.ReadInteger('General', 'FilamentR', 255));
    FilamentColor.G := byte(Ini.ReadInteger('General', 'FilamentG', 20));
    FilamentColor.B := byte(Ini.ReadInteger('General', 'FilamentB', 30));
    UpdateFilamentColorSwatch;

    cxminabs := LoadQDFromIni(Ini, 'Mandelbrot', 'cxmin', QDFromDouble(-2.01));
    cxmaxabs := LoadQDFromIni(Ini, 'Mandelbrot', 'cxmax', QDFromDouble(2.01));
    cyminabs := LoadQDFromIni(Ini, 'Mandelbrot', 'cymin', QDFromDouble(-2.01));
    cymaxabs := LoadQDFromIni(Ini, 'Mandelbrot', 'cymax', QDFromDouble(2.01));
    cxmin := cxminabs;
    cxmax := cxmaxabs;
    cymin := cyminabs;
    cymax := cymaxabs;
    FS := DefaultFormatSettings;
    FS.DecimalSeparator := '.';
    mzoomStr := StringReplace(Trim(Ini.ReadString('Mandelbrot', 'MZoom', '1.0')),
      ',', '.', [rfReplaceAll]);
    MZoom := StrToFloatDef(mzoomStr, 1.0, FS);


    jcx := LoadQDFromIni(Ini, 'Julia', 'jcx', QDFromDouble(-0.7));
    jcy := LoadQDFromIni(Ini, 'Julia', 'jcy', QDFromDouble(0.27015));
    zoom := LoadQDFromIni(Ini, 'Julia', 'zoom', QDFromDouble(1.0));
    moveX := LoadQDFromIni(Ini, 'Julia', 'moveX', QDFromDouble(0.0));
    moveY := LoadQDFromIni(Ini, 'Julia', 'moveY', QDFromDouble(0.0));
    JuliaSync := Ini.ReadBool('Julia', 'JuliaSync', False);

    if fType = 1 then
    begin
      RadioGroup1.ItemIndex := 1;
      MandelbrotImage.Hide;
      JuliaImage.Show;
      ixmax := JuliaImage.Width;
      iymax := JuliaImage.Height;
    end
    else
    begin
      RadioGroup1.ItemIndex := 0;
      JuliaImage.Hide;
      MandelbrotImage.Show;
      ixmax := MandelbrotImage.Width;
      iymax := MandelbrotImage.Height;
    end;

    if RadioGroup2.ItemIndex >= 0 then
      Form1.Pallette := RadioGroup2.ItemIndex + 1;

    if ResetPresetIndex then
      PresetComboBox.ItemIndex := 0;

    UpdateInfo();
    PushZoomHistory;
    BitBtn2Click(nil);
  finally
    Ini.Free;
  end;
end;

procedure TForm1.PresetComboBoxChange(Sender: TObject);
var
  cxCenter, cyCenter, halfSpan: TQDouble;
  savedIdx: integer;
begin
  if (not ThreadsDone) or (PresetComboBox.ItemIndex <= 0) then Exit;

  if PresetComboBox.ItemIndex >= BuiltinPresetCount then
  begin
    savedIdx := PresetComboBox.ItemIndex - BuiltinPresetCount;
    if Assigned(SavedBookmarkFiles) and (savedIdx >= 0) and
      (savedIdx < SavedBookmarkFiles.Count) then
      ApplyBookmarkFromFile(SavedBookmarkFiles[savedIdx], False);
    Exit;
  end;

  case PresetComboBox.ItemIndex of
    // ... existing built-in presets 1..10 ...

    1: // Mandelbrot: Full Overview (1x)
    begin
      Formula.ItemIndex := 0;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '250';
      UpdateDefaultParameters();
    end;
    2: // Mandelbrot: Seahorse Valley
    begin
      Formula.ItemIndex := 0;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '1200';
      cxCenter := QDFromDouble(-0.743643887037151);
      cyCenter := QDFromDouble(0.131825904205330);
      halfSpan := QDFromDouble(0.00015);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 0.00015;
    end;
    3: // Mandelbrot: Elephant Valley
    begin
      Formula.ItemIndex := 0;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '1500';
      cxCenter := QDFromDouble(0.281717921930775);
      cyCenter := QDFromDouble(0.5771052841488505);
      halfSpan := QDFromDouble(0.00012);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 0.00012;
    end;
    4: // Mandelbrot: Double Spiral
    begin
      Formula.ItemIndex := 0;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '2500';
      cxCenter := QDFromDouble(-0.7436438870371587);
      cyCenter := QDFromDouble(0.1318259042053119);
      halfSpan := QDFromDouble(1.5e-8);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 1.5e-8;
    end;
    5: // Mandelbrot: Scepter Valley (Triple Spiral)
    begin
      Formula.ItemIndex := 0;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '1500';
      cxCenter := QDFromDouble(-1.25066);
      cyCenter := QDFromDouble(0.02012);
      halfSpan := QDFromDouble(1.5e-6);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 1.5e-6;
    end;
    6: // Mandelbrot: Antenna Mini-Mandelbrot
    begin
      Formula.ItemIndex := 0;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '1200';
      cxCenter := QDFromDouble(-1.768778833);
      cyCenter := QDFromDouble(0.001738996);
      halfSpan := QDFromDouble(1.0e-5);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 1.0e-5;
    end;
    7: // Julia: Dendrite Filaments (try with DEMCheckBox enabled!)
    begin
      Formula.ItemIndex := 0;
      RadioGroup1.ItemIndex := 1;
      JuliaSync := False;
      Edit1.Text := '800';
      jcx := QDFromDouble(0.0);
      jcy := QDFromDouble(1.0);
      zoom := QDFromDouble(1.0);
      moveX := QDFromDouble(0.0);
      moveY := QDFromDouble(0.0);
    end;
    8: // Julia: Golden Dragon Spiral
    begin
      Formula.ItemIndex := 0;
      RadioGroup1.ItemIndex := 1;
      JuliaSync := False;
      Edit1.Text := '1500';
      jcx := QDFromDouble(-0.8);
      jcy := QDFromDouble(0.156);
      zoom := QDFromDouble(1.8);
      moveX := QDFromDouble(0.0);
      moveY := QDFromDouble(0.0);
    end;
    9: // Julia: Douady's Rabbit
    begin
      Formula.ItemIndex := 0;
      RadioGroup1.ItemIndex := 1;
      JuliaSync := False;
      Edit1.Text := '800';
      jcx := QDFromDouble(-0.1225611669);
      jcy := QDFromDouble(0.7448617666);
      zoom := QDFromDouble(1.0);
      moveX := QDFromDouble(0.0);
      moveY := QDFromDouble(0.0);
    end;
    10: // Julia: Siegel Disk Spiral
    begin
      Formula.ItemIndex := 0;
      RadioGroup1.ItemIndex := 1;
      JuliaSync := False;
      Edit1.Text := '1200';
      jcx := QDFromDouble(-0.3905408702);
      jcy := QDFromDouble(-0.5867879073);
      zoom := QDFromDouble(1.2);
      moveX := QDFromDouble(0.0);
      moveY := QDFromDouble(0.0);
    end;
    11: // Burning Ship: Armada Spire
    begin
      Formula.ItemIndex := 1;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '1200';
      cxCenter := QDFromDouble(-1.755);
      cyCenter := QDFromDouble(-0.03);
      halfSpan := QDFromDouble(0.035);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 0.035;
    end;
    12: // Tricorn: Three-Horned Valley
    begin
      Formula.ItemIndex := 2;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '1200';
      cxCenter := QDFromDouble(0.365);
      cyCenter := QDFromDouble(-0.632);
      halfSpan := QDFromDouble(0.14);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 0.14;
    end;    13: // Multibrot 3: Cubic Twin Spirals
    begin
      Formula.ItemIndex := 3;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '1500';
      cxCenter := QDFromDouble(0.0);
      cyCenter := QDFromDouble(0.768);
      halfSpan := QDFromDouble(0.04);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 0.04;
    end;
    14: // Celtic: Stained Glass Cathedral
    begin
      Formula.ItemIndex := 5;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '1200';
      cxCenter := QDFromDouble(-1.15);
      cyCenter := QDFromDouble(0.24);
      halfSpan := QDFromDouble(0.12);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 0.12;
    end;
    15: // Buffalo: Horned Filigree
    begin
      Formula.ItemIndex := 6;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '1200';
      cxCenter := QDFromDouble(-1.48);
      cyCenter := QDFromDouble(-0.04);
      halfSpan := QDFromDouble(0.08);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 0.08;
    end;
    16: // Phoenix: Feather Plumes (Classic Julia Phoenix p = -0.5, c = 0.5667)
    begin
      Formula.ItemIndex := 7;
      RadioGroup1.ItemIndex := 1;
      JuliaSync := False;
      Edit1.Text := '1000';
      UpdateDefaultParameters();
      jcx := QDFromDouble(0.5667);
      jcy := QDFromDouble(-0.5);
      zoom := QDFromDouble(1.3);
      moveX := QDFromDouble(0.0);
      moveY := QDFromDouble(0.0);
    end;
    17: // Newton: 3-Root Kaleidoscope (Julia z^3 - 1 = 0)
    begin
      Formula.ItemIndex := 8;
      RadioGroup1.ItemIndex := 1;
      JuliaSync := False;
      Edit1.Text := '400';
      UpdateDefaultParameters();
      jcx := QDFromDouble(0.0);
      jcy := QDFromDouble(0.0);
      zoom := QDFromDouble(1.0);
      moveX := QDFromDouble(0.0);
      moveY := QDFromDouble(0.0);
    end;
    18: // Magnet Type I: Magnetic Coral
    begin
      Formula.ItemIndex := 9;
      RadioGroup1.ItemIndex := 0;
      JuliaSync := False;
      Edit1.Text := '1200';
      cxCenter := QDFromDouble(1.65);
      cyCenter := QDFromDouble(0.32);
      halfSpan := QDFromDouble(0.45);
      cxminabs := QDSub(cxCenter, halfSpan);
      cxmaxabs := QDAdd(cxCenter, halfSpan);
      cyminabs := QDSub(cyCenter, halfSpan);
      cymaxabs := QDAdd(cyCenter, halfSpan);
      MZoom := 2.01 / 0.45;
    end;
  end;


  MiniMapLastFormula := -1;
  cxmin := cxminabs;
  cxmax := cxmaxabs;
  cymin := cyminabs;
  cymax := cymaxabs;

  if RadioGroup1.ItemIndex = 0 then
  begin
    JuliaImage.Hide;
    MandelbrotImage.Show;
    ixmax := MandelbrotImage.Width;
    iymax := MandelbrotImage.Height;
  end
  else
  begin
    MandelbrotImage.Hide;
    JuliaImage.Show;
    ixmax := JuliaImage.Width;
    iymax := JuliaImage.Height;
  end;

  UpdateInfo();
  PushZoomHistory;
  BitBtn2Click(nil);
end;

procedure TForm1.SaveBookmarkBtnClick(Sender: TObject);
var
  Ini: TIniFile;
  FS: TFormatSettings;
begin
  if not ThreadsDone then Exit;

  if RadioGroup1.ItemIndex = 0 then
    BookmarkSaveDialog.FileName :=
      'Mandelbrot_Zoom_' + FloatToStrF(MZoom, ffExponent, 2, 2) + '.fbm'
  else
    BookmarkSaveDialog.FileName :=
      'Julia_Zoom_' + FloatToStrF(QDToDouble(zoom), ffExponent, 2, 2) + '.fbm';

  if BookmarkSaveDialog.Execute then
  begin
    FS := DefaultFormatSettings;
    FS.DecimalSeparator := '.';
    Ini := TIniFile.Create(BookmarkSaveDialog.FileName);
    try
      Ini.WriteInteger('General', 'FractalType', RadioGroup1.ItemIndex);
      Ini.WriteInteger('General', 'FormulaType', Formula.ItemIndex);
      Ini.WriteInteger('General', 'MaxIterations', StrToIntDef(Edit1.Text, 200));
      Ini.WriteInteger('General', 'Palette', RadioGroup2.ItemIndex);
      Ini.WriteInteger('General', 'PhaseOffset', PaletteTrackBar.Position);
      Ini.WriteInteger('General', 'DensityPos', DensityTrackBar.Position);
      Ini.WriteBool('General', 'SmoothColor', SmoothColorCheckBox.Checked);
      Ini.WriteBool('General', 'MandelSSAA', MSSAACheckBox.Checked);
      Ini.WriteBool('General', 'JuliaSSAA', JSSAACheckBox1.Checked);
      Ini.WriteBool('General', 'DEM', DEMCheckBox.Checked);
      Ini.WriteInteger('General', 'FilamentR', FilamentColor.R);
      Ini.WriteInteger('General', 'FilamentG', FilamentColor.G);
      Ini.WriteInteger('General', 'FilamentB', FilamentColor.B);

      SaveQDToIni(Ini, 'Mandelbrot', 'cxmin', cxminabs);
      SaveQDToIni(Ini, 'Mandelbrot', 'cxmax', cxmaxabs);
      SaveQDToIni(Ini, 'Mandelbrot', 'cymin', cyminabs);
      SaveQDToIni(Ini, 'Mandelbrot', 'cymax', cymaxabs);
      Ini.WriteString('Mandelbrot', 'MZoom', FloatToStrF(MZoom, ffExponent, 17, 2, FS));

      SaveQDToIni(Ini, 'Julia', 'jcx', jcx);
      SaveQDToIni(Ini, 'Julia', 'jcy', jcy);
      SaveQDToIni(Ini, 'Julia', 'zoom', zoom);
      SaveQDToIni(Ini, 'Julia', 'moveX', moveX);
      SaveQDToIni(Ini, 'Julia', 'moveY', moveY);
      Ini.WriteBool('Julia', 'JuliaSync', JuliaSync);
    finally
      Ini.Free;
    end;

    PopulateSavedBookmarks;
    MessageBox(0, PChar('Bookmark saved to ' + BookmarkSaveDialog.FileName),
      PChar('Bookmark Saved'), MB_ICONINFORMATION);
  end;
end;

procedure TForm1.LoadBookmarkBtnClick(Sender: TObject);
begin
  if not ThreadsDone then Exit;

  if BookmarkOpenDialog.Execute then
    ApplyBookmarkFromFile(BookmarkOpenDialog.FileName, True);
end;



{ TMyMandelbrotThread }

constructor TMyMandelbrotThread.Create(CreateSuspended: boolean;
  ParamThreadNumber: integer; MInitRecord: TMInitParam);
begin
  inherited Create(True);
  Self.FreeOnTerminate := False;
  Self.CPU := MInitRecord.CPU;
  Self.Fcxmin := MInitRecord.Fcxmin;
  Self.Fcxmax := MInitRecord.Fcxmax;
  Self.Fcymin := MInitRecord.Fcymin;
  Self.Fcymax := MInitRecord.Fcymax;
  Self.Fixmax := MInitRecord.Fixmax;
  Self.Fiymax := MInitRecord.Fiymax;
  Self.MaxIterations := MInitRecord.MaxIterations;
  Self.Pallette := MInitRecord.Pallette;
  Self.SSAA := MInitRecord.SSAA;
  Self.PhaseOffset := MInitRecord.PhaseOffset;
  Self.DEM := MInitRecord.DEM;
  Self.SmoothColor := MInitRecord.SmoothColor;
  Self.ColorDensity := MInitRecord.ColorDensity;
  Self.ThreadNumber := ParamThreadNumber;
  Self.fForceTerminate := False;
  Self.fProgressPercent := 0;
  Self.fMInitParam.FormulaType := MInitRecord.FormulaType;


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

procedure TMyMandelbrotThread.DoMandelBrot;
const
  BAILOUT2 = 256.0;

  function EvalDeepPoint(const cxQD, cyQD: TQDouble; pixelSize: double;
    maxIter: integer; out outShade, outSmooth: single): integer; inline;
  var
    cx, cy, cy2, dx, q, dcRe, dcIm: double;
    zxQD, zyQD, axQD, ayQD, zx2QD, zy2QD: TQDouble;
    derRe, derIm, tmpD: double;
  begin
    outShade := 1.0;
    outSmooth := single(maxIter);
    cx := QDToDouble(cxQD);
    cy := QDToDouble(cyQD);
    if fMInitParam.FormulaType = 0 then
    begin
      cy2 := cy * cy;
      dx := cx + 1.0;
      if (dx * dx + cy2) < 0.0625 then
        Exit(maxIter);
      dx := cx - 0.25;
      q := dx * dx + cy2;
      if (q * (q + dx)) < (0.25 * cy2) then
        Exit(maxIter);
    end;

    if (fMInitParam.FormulaType = 0) and Form1.PerturbData.Active then
    begin
      dcRe := QDToDouble(QDSub(cxQD, Form1.PerturbData.RefC_Re));
      dcIm := QDToDouble(QDSub(cyQD, Form1.PerturbData.RefC_Im));
      if fMInitParam.DEM then
        Result := EvalMandelbrotPerturbDEM(Form1.PerturbData, dcRe,
          dcIm, pixelSize, maxIter, outShade, outSmooth)
      else
        Result := EvalMandelbrotPerturb(Form1.PerturbData, dcRe, dcIm,
          maxIter, outSmooth);
      if Result >= 0 then
        Exit;
    end;

    zxQD := QDFromDouble(0.0);
    zyQD := QDFromDouble(0.0);
    zx2QD := QDFromDouble(0.0);
    zy2QD := QDFromDouble(0.0);
    derRe := 0.0;
    derIm := 0.0;
    Result := 0;

    while (Result < maxIter) and ((zx2QD.x0 + zy2QD.x0) < BAILOUT2) do
    begin
      case fMInitParam.FormulaType of
        1:
        begin
          if QDToDouble(zxQD) < 0.0 then axQD := QDNeg(zxQD)
          else
            axQD := zxQD;
          if QDToDouble(zyQD) < 0.0 then ayQD := QDNeg(zyQD)
          else
            ayQD := zyQD;
        end;
        2:
        begin
          axQD := zxQD;
          ayQD := QDNeg(zyQD);
        end;
        else
        begin
          axQD := zxQD;
          ayQD := zyQD;
        end;
      end;

      if fMInitParam.DEM then
      begin
        cx := QDToDouble(axQD);
        cy := QDToDouble(ayQD);
        tmpD := 2.0 * (cx * derRe - cy * derIm) + 1.0;
        derIm := 2.0 * (cx * derIm + cy * derRe);
        derRe := tmpD;
      end;
      zyQD := QDAdd(QDMulDouble(QDMul(axQD, ayQD), 2.0), cyQD);
      zxQD := QDAdd(QDSub(QDSqr(axQD), QDSqr(ayQD)), cxQD);
      zx2QD := QDSqr(zxQD);
      zy2QD := QDSqr(zyQD);
      Inc(Result);
    end;

    if Result < maxIter then
    begin
      outSmooth := ComputeSmoothIter(Result, maxIter, zx2QD.x0 + zy2QD.x0);
      if fMInitParam.DEM then
        outShade := ComputeDEMShade(zx2QD.x0 + zy2QD.x0, derRe *
          derRe + derIm * derIm, pixelSize);
    end;
  end;

var
  localix, localiy: integer;
  subIdx, k: integer;
  chunkHeight: int64;
  totalSteps: int64;
  rowOffset: int64;
  saveIter: boolean;
  cx, cy, ax, ay: double;
  subCx, subCy: double;
  cy2, dx, q: double;
  pixelwidth: double;
  pixelheight: double;
  zx, zy: double;
  zx2, zy2: double;
  prevX, prevY: double;
  dzx, dzy, tmpD: double;
  shade, smoothVal: single;
  cx4: TDouble4;
  iters4: TInt4;
  smooth4: TSingle4;
  allInside, insideCardioid: boolean;
  cxQD, cyQD: TQDouble;
  subCxQD, subCyQD: TQDouble;
  pixelwidthQD: TQDouble;
  pixelheightQD: TQDouble;
  useHighPrec: boolean;
  iteration: integer;
  maxiteration: integer;
  rowPtr: PBGR;
  curCol, sampleBGR: TBGR;
  isEdge: boolean;
  LUT: TBGRPalette;
  sumR, sumG, sumB: integer;
begin
  Self.fmyiymin := (Self.Fiymax * Self.ThreadNumber) div Self.CPU;
  Self.fmyiymax := (Self.Fiymax * (Self.ThreadNumber + 1)) div Self.CPU;
  chunkHeight := Self.fmyiymax - Self.fmyiymin;

  if (Self.Fixmax <= 0) or (chunkHeight <= 0) then
  begin
    InterlockedExchange(fProgressPercent, 100);
    if not Self.fForceTerminate then
      Self.Synchronize(@ThreadFinished);
    Exit;
  end;

  maxiteration := Self.MaxIterations;
  LUT := BuildPaletteLUT(maxiteration, Self.Pallette, Self.PhaseOffset,
    Self.ColorDensity);
  saveIter := (not Form1.Saving) and (Length(Form1.IterBuffer) =
    Self.Fixmax * Self.Fiymax);

  pixelwidthQD := QDDivDouble(QDSub(Self.Fcxmax, Self.Fcxmin), Self.Fixmax);
  pixelheightQD := QDDivDouble(QDSub(Self.Fcymax, Self.Fcymin), Self.Fiymax);
  pixelwidth := QDToDouble(pixelwidthQD);
  pixelheight := QDToDouble(pixelheightQD);

  useHighPrec := (Abs(pixelwidth) < 1e-12) or (Abs(pixelheight) < 1e-12);

  if Self.SSAA then
    totalSteps := chunkHeight * 2
  else
    totalSteps := chunkHeight;

  if not useHighPrec then
  begin
    for localiy := Self.fmyiymin to Self.fmyiymax - 1 do
    begin
      if Self.fForceTerminate then Exit;

      cy := QDToDouble(Self.Fcymin) + localiy * pixelheight;
      if Abs(cy) < pixelheight * 0.5 then cy := 0.0;
      cy2 := cy * cy;

      rowPtr := Form1.RowPointers[localiy];
      rowOffset := localiy * Self.Fixmax;
      localix := 0;

      if not Self.DEM then
      begin
        while localix <= Self.Fixmax - 4 do
        begin
          if Self.fForceTerminate then Exit;

          allInside := (fMInitParam.FormulaType = 0);
          for k := 0 to 3 do
          begin
            cx := QDToDouble(Self.Fcxmin) + (localix + k) * pixelwidth;
            cx4[k] := cx;

            if allInside then
            begin
              dx := cx + 1.0;
              if (dx * dx + cy2) >= 0.0625 then
              begin
                dx := cx - 0.25;
                q := dx * dx + cy2;
                if (q * (q + dx)) >= (0.25 * cy2) then
                  allInside := False;
              end;
            end;
          end;

          if allInside then
          begin
            curCol := LookupSmoothLUT(LUT, maxiteration, maxiteration);
            for k := 0 to 3 do
            begin
              rowPtr[localix + k] := curCol;
              if saveIter then
              begin
                Form1.IterBuffer[rowOffset + localix + k] := maxiteration;
                Form1.SmoothIterBuffer[rowOffset + localix + k] := single(maxiteration);
                Form1.DEMFactorBuffer[rowOffset + localix + k] := 1.0;
              end;
            end;
          end
          else
          begin
            Mandelbrot4xPascal(cx4, cy, maxiteration, fMInitParam.FormulaType,
              iters4, smooth4);
            for k := 0 to 3 do
            begin
              if Self.SmoothColor then
                rowPtr[localix + k] := LookupSmoothLUT(LUT, smooth4[k], maxiteration)
              else
                rowPtr[localix + k] := LookupSmoothLUT(LUT, iters4[k], maxiteration);

              if saveIter then
              begin
                Form1.IterBuffer[rowOffset + localix + k] := iters4[k];
                Form1.SmoothIterBuffer[rowOffset + localix + k] := smooth4[k];
                Form1.DEMFactorBuffer[rowOffset + localix + k] := 1.0;
              end;
            end;
          end;

          Inc(localix, 4);
        end;
      end;

      while localix < Self.Fixmax do
      begin
        if Self.fForceTerminate then Exit;

        cx := QDToDouble(Self.Fcxmin) + localix * pixelwidth;
        shade := 1.0;
        smoothVal := single(maxiteration);
        insideCardioid := False;
        if fMInitParam.FormulaType = 0 then
        begin
          dx := cx + 1.0;
          if (dx * dx + cy2) < 0.0625 then
            insideCardioid := True
          else
          begin
            dx := cx - 0.25;
            q := dx * dx + cy2;
            if (q * (q + dx)) < (0.25 * cy2) then
              insideCardioid := True;
          end;
        end;

        if insideCardioid then
          iteration := maxiteration
        else
        begin
          zx := 0.0;
          zy := 0.0;
          prevX := 0.0;
          prevY := 0.0;
          dzx := 0.0;
          dzy := 0.0;
          iteration := 0;
          while (iteration < maxiteration) and ((zx * zx + zy * zy) < BAILOUT2) do
          begin
            if StepFractalFormula(fMInitParam.FormulaType, False,
              zx, zy, prevX, prevY, dzx, dzy, cx, cy, Self.DEM) then
            begin
              Inc(iteration);
              Break;
            end;
            Inc(iteration);
          end;
          zx2 := zx * zx;
          zy2 := zy * zy;
          if iteration < maxiteration then
          begin
            smoothVal := ComputeSmoothIter(iteration, maxiteration, zx2 + zy2);
            if Self.DEM then
              shade := ComputeDEMShade(zx2 + zy2, dzx * dzx + dzy * dzy, pixelwidth);
          end;
        end;

        if Self.SmoothColor then
          curCol := LookupSmoothLUT(LUT, smoothVal, maxiteration)
        else
          curCol := LookupSmoothLUT(LUT, iteration, maxiteration);

        rowPtr[localix] := curCol;
        if saveIter then
        begin
          Form1.IterBuffer[rowOffset + localix] := iteration;
          Form1.SmoothIterBuffer[rowOffset + localix] := smoothVal;
          Form1.DEMFactorBuffer[rowOffset + localix] := shade;
        end;
        Inc(localix);
      end;

      InterlockedExchange(fProgressPercent, (100 * (localiy - Self.fmyiymin + 1)) div
        totalSteps);
      if not Self.SSAA then
        InterlockedIncrement(Form1.CompletedRows);
    end;

    if Self.SSAA then
    begin
      for localiy := Self.fmyiymin to Self.fmyiymax - 1 do
      begin
        if Self.fForceTerminate then Exit;

        rowPtr := Form1.RowPointers[localiy];
        rowOffset := localiy * Self.Fixmax;
        cy := QDToDouble(Self.Fcymin) + localiy * pixelheight;

        for localix := 0 to Self.Fixmax - 1 do
        begin
          if Self.fForceTerminate then Exit;

          if (localiy = 0) or (localiy >= Self.Fiymax - 1) or
            (localix = 0) or (localix >= Self.Fixmax - 1) or (not saveIter) then
            isEdge := True
          else
          begin
            iteration := Form1.IterBuffer[rowOffset + localix];
            isEdge := (Abs(iteration - Form1.IterBuffer[rowOffset + localix - 1]) >=
              2) or (Abs(iteration - Form1.IterBuffer[rowOffset +
              localix + 1]) >= 2) or
              (Abs(iteration - Form1.IterBuffer[rowOffset - Self.Fixmax + localix]) >=
              2) or (Abs(iteration - Form1.IterBuffer[rowOffset +
              Self.Fixmax + localix]) >= 2);
          end;
          if not isEdge then Continue;
          cx := QDToDouble(Self.Fcxmin) + localix * pixelwidth;
          sumR := 0;
          sumG := 0;
          sumB := 0;
          for k := 0 to 2 do
          begin
            subCy := cy + ((2 * k + 1) / 6.0) * pixelheight;
            cy2 := subCy * subCy;
            for subIdx := 0 to 2 do
            begin
              subCx := cx + ((2 * subIdx + 1) / 6.0) * pixelwidth;
              shade := 1.0;
              smoothVal := single(maxiteration);
              insideCardioid := False;
              if fMInitParam.FormulaType = 0 then
              begin
                dx := subCx + 1.0;
                if (dx * dx + cy2) < 0.0625 then
                  insideCardioid := True
                else
                begin
                  dx := subCx - 0.25;
                  q := dx * dx + cy2;
                  if (q * (q + dx)) < (0.25 * cy2) then
                    insideCardioid := True;
                end;
              end;
              if insideCardioid then
                iteration := maxiteration
              else
              begin
                zx := 0.0;
                zy := 0.0;
                prevX := 0.0;
                prevY := 0.0;
                dzx := 0.0;
                dzy := 0.0;
                iteration := 0;
                while (iteration < maxiteration) and ((zx * zx + zy * zy) < BAILOUT2) do
                begin
                  if StepFractalFormula(fMInitParam.FormulaType, False,
                    zx, zy, prevX, prevY, dzx, dzy, subCx, subCy, Self.DEM) then
                  begin
                    Inc(iteration);
                    Break;
                  end;
                  Inc(iteration);
                end;
                zx2 := zx * zx;
                zy2 := zy * zy;
                if iteration < maxiteration then
                begin
                  smoothVal := ComputeSmoothIter(iteration, maxiteration, zx2 + zy2);
                  if Self.DEM then
                    shade :=
                      ComputeDEMShade(zx2 + zy2, dzx * dzx + dzy * dzy, pixelwidth);
                end;
              end;

              if Self.SmoothColor then
                curCol := LookupSmoothLUT(LUT, smoothVal, maxiteration)
              else
                curCol := LookupSmoothLUT(LUT, iteration, maxiteration);
              sampleBGR := curCol;
              Inc(sumR, sampleBGR.R);
              Inc(sumG, sampleBGR.G);
              Inc(sumB, sampleBGR.B);
            end;
          end;
          rowPtr[localix].R := byte(sumR div 9);
          rowPtr[localix].G := byte(sumG div 9);
          rowPtr[localix].B := byte(sumB div 9);
        end;
        InterlockedExchange(fProgressPercent,
          (100 * (chunkHeight + (localiy - Self.fmyiymin + 1))) div totalSteps);
        InterlockedIncrement(Form1.CompletedRows);
      end;
    end;
  end
  else
  begin
    for localiy := Self.fmyiymin to Self.fmyiymax - 1 do
    begin
      if Self.fForceTerminate then Exit;
      cyQD := QDAdd(Self.Fcymin, QDMulDouble(pixelheightQD, localiy));
      rowPtr := Form1.RowPointers[localiy];
      rowOffset := localiy * Self.Fixmax;
      for localix := 0 to Self.Fixmax - 1 do
      begin
        if Self.fForceTerminate then Exit;
        cxQD := QDAdd(Self.Fcxmin, QDMulDouble(pixelwidthQD, localix));
        iteration := EvalDeepPoint(cxQD, cyQD, pixelwidth, maxiteration,
          shade, smoothVal);
        if Self.SmoothColor then
          curCol := LookupSmoothLUT(LUT, smoothVal, maxiteration)
        else
          curCol := LookupSmoothLUT(LUT, iteration, maxiteration);
        rowPtr[localix] := curCol;
        if saveIter then
        begin
          Form1.IterBuffer[rowOffset + localix] := iteration;
          Form1.SmoothIterBuffer[rowOffset + localix] := smoothVal;
          Form1.DEMFactorBuffer[rowOffset + localix] := shade;
        end;
      end;
      InterlockedExchange(fProgressPercent,
        (100 * (localiy - Self.fmyiymin + 1)) div totalSteps);
      if not Self.SSAA then
        InterlockedIncrement(Form1.CompletedRows);
    end;
    if Self.SSAA then
    begin
      for localiy := Self.fmyiymin to Self.fmyiymax - 1 do
      begin
        if Self.fForceTerminate then Exit;
        rowPtr := Form1.RowPointers[localiy];
        rowOffset := localiy * Self.Fixmax;
        cyQD := QDAdd(Self.Fcymin, QDMulDouble(pixelheightQD, localiy));
        for localix := 0 to Self.Fixmax - 1 do
        begin
          if Self.fForceTerminate then Exit;
          if (localiy = 0) or (localiy >= Self.Fiymax - 1) or
            (localix = 0) or (localix >= Self.Fixmax - 1) or (not saveIter) then
            isEdge := True
          else
          begin
            iteration := Form1.IterBuffer[rowOffset + localix];
            isEdge := (Abs(iteration - Form1.IterBuffer[rowOffset + localix - 1]) >=
              2) or (Abs(iteration - Form1.IterBuffer[rowOffset +
              localix + 1]) >= 2) or
              (Abs(iteration - Form1.IterBuffer[rowOffset - Self.Fixmax + localix]) >=
              2) or (Abs(iteration - Form1.IterBuffer[rowOffset +
              Self.Fixmax + localix]) >= 2);
          end;
          if not isEdge then Continue;
          cxQD := QDAdd(Self.Fcxmin, QDMulDouble(pixelwidthQD, localix));
          sumR := 0;
          sumG := 0;
          sumB := 0;
          for k := 0 to 2 do
          begin
            subCyQD := QDAdd(cyQD, QDMulDouble(pixelheightQD, (2 * k + 1) / 6.0));
            for subIdx := 0 to 2 do
            begin
              subCxQD := QDAdd(cxQD, QDMulDouble(pixelwidthQD, (2 * subIdx + 1) / 6.0));
              iteration := EvalDeepPoint(subCxQD, subCyQD, pixelwidth,
                maxiteration, shade, smoothVal);
              if Self.SmoothColor then
                curCol := LookupSmoothLUT(LUT, smoothVal, maxiteration)
              else
                curCol := LookupSmoothLUT(LUT, iteration, maxiteration);
              sampleBGR := curCol;
              Inc(sumR, sampleBGR.R);
              Inc(sumG, sampleBGR.G);
              Inc(sumB, sampleBGR.B);
            end;
          end;
          rowPtr[localix].R := byte(sumR div 9);
          rowPtr[localix].G := byte(sumG div 9);
          rowPtr[localix].B := byte(sumB div 9);
        end;
        InterlockedExchange(fProgressPercent,
          (100 * (chunkHeight + (localiy - Self.fmyiymin + 1))) div totalSteps);
        InterlockedIncrement(Form1.CompletedRows);
      end;
    end;
  end;
  InterlockedExchange(fProgressPercent, 100);
  if not Self.fForceTerminate then
    Self.Synchronize(@ThreadFinished);
end;


{ TMyJuliaThread }

constructor TMyJuliaThread.Create(CreateSuspended: boolean;
  ParamThreadNumber: integer; JInitRecord: TJInitParam);
begin
  inherited Create(True);
  Self.FreeOnTerminate := False;
  Self.CPU := JInitRecord.CPU;
  Self.SaveZoom := JInitRecord.SaveZoom;
  Self.jcx := JInitRecord.jcx;
  Self.jcy := JInitRecord.jcy;
  Self.zoom := JInitRecord.zoom;
  Self.MoveX := JInitRecord.moveX;
  Self.MoveY := JInitRecord.moveY;
  Self.jmaxiterations := JInitRecord.jmaxiterations;
  Self.Fixmax := JInitRecord.Fixmax;
  Self.Fiymax := JInitRecord.Fiymax;
  Self.Pallette := JInitRecord.Pallette;
  Self.PhaseOffset := JInitRecord.PhaseOffset;
  Self.SSAA := JInitRecord.SSAA;
  Self.DEM := JInitRecord.DEM;
  Self.SmoothColor := JInitRecord.SmoothColor;
  Self.ColorDensity := JInitRecord.ColorDensity;
  Self.ThreadNumber := ParamThreadNumber;
  Self.fForceTerminate := False;
  Self.fProgressPercent := 0;
  Self.fJInitParam.FormulaType := JInitRecord.FormulaType;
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
  BAILOUT2 = 256.0;

  function EvalDeepJuliaPoint(pxOffset, pyOffset, dz0Re, dz0Im, pixelSize: double;
  const stepXQD, stepYQD: TQDouble; maxIter: integer;
    out outShade, outSmooth: single): integer; inline;
  var
    zxQD, zyQD, axQD, ayQD, zx2QD, zy2QD, chkXQD, chkYQD: TQDouble;
    dx, dy, derRe, derIm, tmpD: double;
    steps, periodLimit: integer;
  begin
    outShade := 1.0;
    outSmooth := single(maxIter);
    if (fJInitParam.FormulaType = 0) and Form1.PerturbData.Active then
    begin
      if fJInitParam.DEM then
        Result := EvalJuliaPerturbDEM(Form1.PerturbData, dz0Re, dz0Im,
          pixelSize, QDToDouble(fJInitParam.jcx), QDToDouble(fJInitParam.jcy),
          maxIter, outShade, outSmooth)
      else
        Result := EvalJuliaPerturb(Form1.PerturbData, dz0Re, dz0Im,
          QDToDouble(fJInitParam.jcx), QDToDouble(fJInitParam.jcy), maxIter, outSmooth);
      if Result >= 0 then
        Exit;
    end;

    zxQD := QDAdd(fJInitParam.MoveX, QDMulDouble(stepXQD, pxOffset));
    zyQD := QDAdd(fJInitParam.MoveY, QDMulDouble(stepYQD, pyOffset));
    zx2QD := QDSqr(zxQD);
    zy2QD := QDSqr(zyQD);
    chkXQD := zxQD;
    chkYQD := zyQD;
    derRe := 1.0;
    derIm := 0.0;
    Result := 0;
    steps := 0;
    periodLimit := 8;

    while ((zx2QD.x0 + zy2QD.x0) < BAILOUT2) and (Result < maxIter) do
    begin
      case fJInitParam.FormulaType of
        1:
        begin
          if QDToDouble(zxQD) < 0.0 then axQD := QDNeg(zxQD)
          else
            axQD := zxQD;
          if QDToDouble(zyQD) < 0.0 then ayQD := QDNeg(zyQD)
          else
            ayQD := zyQD;
        end;
        2:
        begin
          axQD := zxQD;
          ayQD := QDNeg(zyQD);
        end;
        else
        begin
          axQD := zxQD;
          ayQD := zyQD;
        end;
      end;

      if fJInitParam.DEM then
      begin
        dx := QDToDouble(axQD);
        dy := QDToDouble(ayQD);
        tmpD := 2.0 * (dx * derRe - dy * derIm);
        derIm := 2.0 * (dx * derIm + dy * derRe);
        derRe := tmpD;
      end;

      zyQD := QDAdd(QDMulDouble(QDMul(axQD, ayQD), 2.0), fJInitParam.jcy);
      zxQD := QDAdd(QDSub(QDSqr(axQD), QDSqr(ayQD)), fJInitParam.jcx);
      zx2QD := QDSqr(zxQD);
      zy2QD := QDSqr(zyQD);
      Inc(Result);

      dx := zxQD.x0 - chkXQD.x0;
      dy := zyQD.x0 - chkYQD.x0;
      if (dx * dx + dy * dy) < 1e-30 then
        Exit(maxIter);

      Inc(steps);
      if steps >= periodLimit then
      begin
        steps := 0;
        if periodLimit < 1024 then periodLimit := periodLimit shl 1;
        chkXQD := zxQD;
        chkYQD := zyQD;
      end;
    end;

    if Result < maxIter then
    begin
      outSmooth := ComputeSmoothIter(Result, maxIter, zx2QD.x0 + zy2QD.x0);
      if fJInitParam.DEM then
        outShade := ComputeDEMShade(zx2QD.x0 + zy2QD.x0, derRe *
          derRe + derIm * derIm, pixelSize);
    end;
  end;

var
  jzx, jzy, ax, ay, tmp: double;
  prevX, prevY: double;
  dzx, dzy, tmpD: double;
  shade, smoothVal: single;
  cx, cy: double;
  moveXVal, moveYVal: double;
  x, y, subIdx, k: integer;
  chunkHeight: int64;
  totalSteps: int64;
  rowOffset: int64;
  saveIter: boolean;
  i: integer;
  rowPtr: PBGR;
  curCol, sampleBGR: TBGR;
  isEdge: boolean;
  sumR, sumG, sumB: integer;
  invHalfZoomX: double;
  invHalfZoomY: double;
  halfFixmax: double;
  halfFiymax: double;
  zoomVal: double;
  stepXQD, stepYQD: TQDouble;
  stepXVal, stepYVal: double;
  refOffX, refOffY: double;
  dz0Re, dz0Im: double;
  useHighPrec: boolean;
  LUT: TBGRPalette;
begin
  Self.fmyiymin := (Self.Fiymax * Self.ThreadNumber) div Self.CPU;
  Self.fmyiymax := (Self.Fiymax * (Self.ThreadNumber + 1)) div Self.CPU;
  chunkHeight := Self.fmyiymax - Self.fmyiymin;

  if (Self.Fixmax <= 0) or (chunkHeight <= 0) then
  begin
    InterlockedExchange(fProgressPercent, 100);
    if not Self.fForceTerminate then
      Self.Synchronize(@ThreadFinished);
    Exit;
  end;

  halfFixmax := Self.Fixmax * 0.5;
  halfFiymax := Self.Fiymax * 0.5;
  zoomVal := QDToDouble(Self.zoom);
  if zoomVal = 0.0 then zoomVal := 1.0;

  invHalfZoomX := 2.0 / (0.5 * zoomVal * Self.Fixmax);
  invHalfZoomY := 2.0 / (0.5 * zoomVal * Self.Fiymax);

  useHighPrec := (Abs(invHalfZoomX) < 1e-9) or (Abs(invHalfZoomY) < 1e-9);

  LUT := BuildPaletteLUT(Self.jmaxiterations, Self.Pallette, Self.PhaseOffset,
    Self.ColorDensity);
  saveIter := (not Form1.Saving) and (Length(Form1.IterBuffer) =
    Self.Fixmax * Self.Fiymax);

  if Self.SSAA then
    totalSteps := chunkHeight * 2
  else
    totalSteps := chunkHeight;

  if not useHighPrec then
  begin
    cx := QDToDouble(Self.jcx);
    cy := QDToDouble(Self.jcy);
    moveXVal := QDToDouble(Self.moveX);
    moveYVal := QDToDouble(Self.moveY);

    for y := Self.fmyiymin to Self.fmyiymax - 1 do
    begin
      if Self.fForceTerminate then Exit;

      rowPtr := Form1.RowPointers[y];
      rowOffset := y * Self.Fixmax;

      for x := 0 to Self.Fixmax - 1 do
      begin
        if Self.fForceTerminate then Exit;

        jzx := (x - halfFixmax) * invHalfZoomX + moveXVal;
        jzy := (y - halfFiymax) * invHalfZoomY + moveYVal;
         prevX := 0.0;
        prevY := 0.0;
        dzx := 1.0;
        dzy := 0.0;
        shade := 1.0;
        smoothVal := single(Self.jmaxiterations);
        i := 0;

        while ((jzx * jzx + jzy * jzy) < BAILOUT2) and (i < Self.jmaxiterations) do
        begin
          if StepFractalFormula(fJInitParam.FormulaType, True,
            jzx, jzy, prevX, prevY, dzx, dzy, cx, cy, Self.DEM) then
          begin
            Inc(i);
            Break;
          end;
          Inc(i);
        end;

        if i < Self.jmaxiterations then
        begin
          smoothVal := ComputeSmoothIter(i, Self.jmaxiterations, jzx * jzx + jzy * jzy);
          if Self.DEM then
            shade := ComputeDEMShade(jzx * jzx + jzy * jzy, dzx *
              dzx + dzy * dzy, invHalfZoomX);
        end;

        if Self.SmoothColor then
          curCol := LookupSmoothLUT(LUT, smoothVal, Self.jmaxiterations)
        else
          curCol := LookupSmoothLUT(LUT, i, Self.jmaxiterations);

        rowPtr[x] := curCol;
        if saveIter then
        begin
          Form1.IterBuffer[rowOffset + x] := i;
          Form1.SmoothIterBuffer[rowOffset + x] := smoothVal;
          Form1.DEMFactorBuffer[rowOffset + x] := shade;
        end;
      end;

      InterlockedExchange(fProgressPercent, (100 * (y - Self.fmyiymin + 1)) div
        totalSteps);
      if not Self.SSAA then
        InterlockedIncrement(Form1.CompletedRows);
    end;

    if Self.SSAA then
    begin
      for y := Self.fmyiymin to Self.fmyiymax - 1 do
      begin
        if Self.fForceTerminate then Exit;

        rowPtr := Form1.RowPointers[y];
        rowOffset := y * Self.Fixmax;

        for x := 0 to Self.Fixmax - 1 do
        begin
          if Self.fForceTerminate then Exit;

          if (y = 0) or (y >= Self.Fiymax - 1) or (x = 0) or
            (x >= Self.Fixmax - 1) or (not saveIter) then
            isEdge := True
          else
          begin
            i := Form1.IterBuffer[rowOffset + x];
            isEdge := (Abs(i - Form1.IterBuffer[rowOffset + x - 1]) >= 2) or
              (Abs(i - Form1.IterBuffer[rowOffset + x + 1]) >= 2) or
              (Abs(i - Form1.IterBuffer[rowOffset - Self.Fixmax + x]) >= 2) or
              (Abs(i - Form1.IterBuffer[rowOffset + Self.Fixmax + x]) >= 2);
          end;

          if not isEdge then Continue;

          sumR := 0;
          sumG := 0;
          sumB := 0;
          for k := 0 to 2 do
          begin
            for subIdx := 0 to 2 do
            begin
              jzx := ((x + ((2 * subIdx + 1) / 6.0)) - halfFixmax) *
                invHalfZoomX + moveXVal;
              jzy := ((y + ((2 * k + 1) / 6.0)) - halfFiymax) * invHalfZoomY + moveYVal;
              prevX := 0.0;
              prevY := 0.0;
              dzx := 1.0;
              dzy := 0.0;
              shade := 1.0;
              smoothVal := single(Self.jmaxiterations);
              i := 0;

              while ((jzx * jzx + jzy * jzy) < BAILOUT2) and (i < Self.jmaxiterations) do
              begin
                if StepFractalFormula(fJInitParam.FormulaType, True,
                  jzx, jzy, prevX, prevY, dzx, dzy, cx, cy, Self.DEM) then
                begin
                  Inc(i);
                  Break;
                end;
                Inc(i);
              end;

              if i < Self.jmaxiterations then
              begin
                smoothVal := ComputeSmoothIter(i, Self.jmaxiterations,
                  jzx * jzx + jzy * jzy);
                if Self.DEM then
                  shade := ComputeDEMShade(jzx * jzx + jzy * jzy,
                    dzx * dzx + dzy * dzy, invHalfZoomX);
              end;

              if Self.SmoothColor then
                curCol := LookupSmoothLUT(LUT, smoothVal, Self.jmaxiterations)
              else
                curCol := LookupSmoothLUT(LUT, i, Self.jmaxiterations);

              sampleBGR := curCol;
              Inc(sumR, sampleBGR.R);
              Inc(sumG, sampleBGR.G);
              Inc(sumB, sampleBGR.B);
            end;
          end;

          rowPtr[x].R := byte(sumR div 9);
          rowPtr[x].G := byte(sumG div 9);
          rowPtr[x].B := byte(sumB div 9);
        end;

        InterlockedExchange(fProgressPercent,
          (100 * (chunkHeight + (y - Self.fmyiymin + 1))) div totalSteps);
        InterlockedIncrement(Form1.CompletedRows);
      end;
    end;
  end
  else
  begin
    stepXQD := QDDivDouble(QDDivDouble(QDFromDouble(4.0), zoomVal), Self.Fixmax);
    stepYQD := QDDivDouble(QDDivDouble(QDFromDouble(4.0), zoomVal), Self.Fiymax);
    stepXVal := QDToDouble(stepXQD);
    stepYVal := QDToDouble(stepYQD);
    if Form1.PerturbData.Active then
    begin
      refOffX := QDToDouble(QDSub(Self.moveX, Form1.PerturbData.RefC_Re));
      refOffY := QDToDouble(QDSub(Self.moveY, Form1.PerturbData.RefC_Im));
    end
    else
    begin
      refOffX := 0.0;
      refOffY := 0.0;
    end;
    for y := Self.fmyiymin to Self.fmyiymax - 1 do
    begin
      if Self.fForceTerminate then Exit;
      rowPtr := Form1.RowPointers[y];
      rowOffset := y * Self.Fixmax;
      dz0Im := (y - halfFiymax) * stepYVal + refOffY;
      for x := 0 to Self.Fixmax - 1 do
      begin
        if Self.fForceTerminate then Exit;
        dz0Re := (x - halfFixmax) * stepXVal + refOffX;
        i := EvalDeepJuliaPoint(x - halfFixmax, y - halfFiymax, dz0Re,
          dz0Im, stepXVal, stepXQD, stepYQD, Self.jmaxiterations, shade, smoothVal);
        if Self.SmoothColor then
          curCol := LookupSmoothLUT(LUT, smoothVal, Self.jmaxiterations)
        else
          curCol := LookupSmoothLUT(LUT, i, Self.jmaxiterations);
        rowPtr[x] := curCol;
        if saveIter then
        begin
          Form1.IterBuffer[rowOffset + x] := i;
          Form1.SmoothIterBuffer[rowOffset + x] := smoothVal;
          Form1.DEMFactorBuffer[rowOffset + x] := shade;
        end;
      end;
      InterlockedExchange(fProgressPercent, (100 * (y - Self.fmyiymin + 1)) div
        totalSteps);
      if not Self.SSAA then
        InterlockedIncrement(Form1.CompletedRows);
    end;
    if Self.SSAA then
    begin
      for y := Self.fmyiymin to Self.fmyiymax - 1 do
      begin
        if Self.fForceTerminate then Exit;
        rowPtr := Form1.RowPointers[y];
        rowOffset := y * Self.Fixmax;
        for x := 0 to Self.Fixmax - 1 do
        begin
          if Self.fForceTerminate then Exit;
          if (y = 0) or (y >= Self.Fiymax - 1) or (x = 0) or
            (x >= Self.Fixmax - 1) or (not saveIter) then
            isEdge := True
          else
          begin
            i := Form1.IterBuffer[rowOffset + x];
            isEdge := (Abs(i - Form1.IterBuffer[rowOffset + x - 1]) >= 2) or
              (Abs(i - Form1.IterBuffer[rowOffset + x + 1]) >= 2) or
              (Abs(i - Form1.IterBuffer[rowOffset - Self.Fixmax + x]) >= 2) or
              (Abs(i - Form1.IterBuffer[rowOffset + Self.Fixmax + x]) >= 2);
          end;
          if not isEdge then Continue;
          sumR := 0;
          sumG := 0;
          sumB := 0;
          for k := 0 to 2 do
          begin
            for subIdx := 0 to 2 do
            begin
              dz0Re := ((x + ((2 * subIdx + 1) / 6.0)) - halfFixmax) *
                stepXVal + refOffX;
              dz0Im := ((y + ((2 * k + 1) / 6.0)) - halfFiymax) * stepYVal + refOffY;
              i := EvalDeepJuliaPoint((x + ((2 * subIdx + 1) / 6.0)) -
                halfFixmax, (y + ((2 * k + 1) / 6.0)) - halfFiymax,
                dz0Re, dz0Im, stepXVal, stepXQD, stepYQD, Self.jmaxiterations,
                shade, smoothVal);
              if Self.SmoothColor then
                curCol := LookupSmoothLUT(LUT, smoothVal, Self.jmaxiterations)
              else
                curCol := LookupSmoothLUT(LUT, i, Self.jmaxiterations);
              sampleBGR := curCol;
              Inc(sumR, sampleBGR.R);
              Inc(sumG, sampleBGR.G);
              Inc(sumB, sampleBGR.B);
            end;
          end;
          rowPtr[x].R := byte(sumR div 9);
          rowPtr[x].G := byte(sumG div 9);
          rowPtr[x].B := byte(sumB div 9);
        end;
        InterlockedExchange(fProgressPercent,
          (100 * (chunkHeight + (y - Self.fmyiymin + 1))) div totalSteps);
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
  remaining, y: integer;
  rowPtr: PBGR;
begin

  remaining := InterlockedDecrement(ActiveRenderThreads);
  if remaining <= 0 then
  begin
    if Assigned(RenderBitmap) then
    begin
      if not Saving then
      begin
        // Cache the clean 1x or 3x3 SSAA base image before overlaying DEM filaments
        SetLength(BaseColorBuffer, RenderBitmap.Width * RenderBitmap.Height);
        for y := 0 to RenderBitmap.Height - 1 do
        begin
          rowPtr := PBGR(RenderBitmap.ScanLine[y]);
          Move(rowPtr[0], BaseColorBuffer[y * RenderBitmap.Width],
            RenderBitmap.Width * SizeOf(TBGR));
        end;
        BaseColorsDirty := False;

        // Apply cardioid-filtered DEM filaments on top of the 3x3 SSAA image
        if DEMCheckBox.Checked then
          ApplyDEMOverlayToBitmap(RenderBitmap);
      end
      else if DEMCheckBox.Checked then
      begin
        // High-res export: populate IterBuffer/DEMFactorBuffer or apply DEM directly
        ApplyDEMOverlayToBitmap(RenderBitmap);
      end;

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
    ThreadsDone := True;
    EnableAllControls;
    UpdateMiniMap;
  end;
end;

procedure TForm1.ApplyDEMOverlayToBitmap(Bmp: TBitmap);
var
  x, y, idx: integer;
  rowPtr: PBGR;
  col: TBGR;
  shade, glow: single;
begin
  if (not DEMCheckBox.Checked) or (not DEMHasValidData) then Exit;
  if Length(DEMFactorBuffer) <> Bmp.Width * Bmp.Height then Exit;

  idx := 0;
  for y := 0 to Bmp.Height - 1 do
  begin
    rowPtr := PBGR(Bmp.ScanLine[y]);
    for x := 0 to Bmp.Width - 1 do
    begin
      shade := DEMFactorBuffer[idx];
      if (shade < 1.0) and ShouldHighlightFilament(x, y) then
      begin
        col := rowPtr[x];
        glow := (1.0 - shade) * FilamentGlow;
        col.R := byte(Round(col.R + (FilamentColor.R - col.R) * glow));
        col.G := byte(Round(col.G + (FilamentColor.G - col.G) * glow));
        col.B := byte(Round(col.B + (FilamentColor.B - col.B) * glow));
        rowPtr[x] := col;
      end;
      Inc(idx);
    end;
  end;
end;

procedure TForm1.UpdateFilamentColorSwatch;
begin
  FilamentColorBtn.ParentBackground := False;
  FilamentColorBtn.ParentColor := False;
  FilamentColorBtn.Caption := '';
  FilamentColorBtn.Color := RGBToColor(FilamentColor.R, FilamentColor.G,
    FilamentColor.B);
  FilamentColorBtn.Hint := Format(
    'Filament Color: RGB(%d, %d, %d) / #%2.2x%2.2x%2.2x' + LineEnding +
    'Left-click: pick new color | Right-click: reset to ruby red',
    [FilamentColor.R, FilamentColor.G, FilamentColor.B, FilamentColor.R,
    FilamentColor.G, FilamentColor.B]);
  FilamentColorBtn.Invalidate;
end;


procedure TForm1.FilamentColorBtnClick(Sender: TObject);
var
  rgbVal: longint;
begin
  if not ThreadsDone then Exit;

  ColorDialog1.Color := RGBToColor(FilamentColor.R, FilamentColor.G, FilamentColor.B);

  if ColorDialog1.Execute then
  begin
    rgbVal := ColorToRGB(ColorDialog1.Color);
    FilamentColor.R := Red(rgbVal);
    FilamentColor.G := Green(rgbVal);
    FilamentColor.B := Blue(rgbVal);
    UpdateFilamentColorSwatch;

    if not DEMCheckBox.Checked then
      DEMCheckBox.Checked := True
    else
      RecolorActiveFractal;
  end;
end;

procedure TForm1.FilamentColorBtnMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  if not ThreadsDone then Exit;

  if Button = mbRight then
  begin
    FilamentColor.R := 255;
    FilamentColor.G := 20;
    FilamentColor.B := 30;
    UpdateFilamentColorSwatch;
    if DEMCheckBox.Checked then
      RecolorActiveFractal;
  end;
end;

procedure TForm1.UpdateHistoryButtons;
begin
  SpeedButton3.Enabled := ThreadsDone and (ZoomHistoryIndex > 0);
  SpeedButton4.Enabled := ThreadsDone and (ZoomHistoryIndex < High(ZoomHistory));
end;

function StripHintFooter(const S: string): string;
var
  p: SizeInt;
begin
  Result := S;
  p := Pos(LineEnding + '(Right-click', Result);
  if p > 0 then
    Delete(Result, p, Length(Result) - p + 1);
end;


procedure TForm1.CoordLabelMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  if (Button = mbRight) and (Sender is TControl) then
  begin
    if (Sender = JcxLabel) or (Sender = JcyLabel) or (Sender = JPanXLabel) or
      (Sender = JPanYLabel) or (Sender = JZoomLabel) then
    begin
      Clipboard.AsText :=
        'Julia Set Coordinates:' + LineEnding + StripHintFooter(JcxLabel.Hint) +
        LineEnding + StripHintFooter(JcyLabel.Hint) + LineEnding +
        StripHintFooter(JPanXLabel.Hint) + LineEnding +
        StripHintFooter(JPanYLabel.Hint) + LineEnding + 'Zoom=' +
        QDToPlainDecimal(zoom, 6);
    end
    else
    begin
      Clipboard.AsText :=
        'Mandelbrot Set Coordinates:' + LineEnding +
        StripHintFooter(Mcx1minLabel.Hint) + LineEnding +
        StripHintFooter(Mcx2minLabel.Hint) + LineEnding +
        StripHintFooter(Mcy1minLabel.Hint) + LineEnding +
        StripHintFooter(Mcy2minLabel.Hint) + LineEnding + 'Zoom=' +
        QDToPlainDecimal(QDFromDouble(MZoom), 6);
    end;
  end;
end;


procedure TForm1.EnableAllControls;
begin
  Form1.BorderIcons := [biMaximize, biMinimize, biSystemMenu];
  RadioGroup1.Enabled := True;
  RadioGroup2.Enabled := True;
  MSSAACheckBox.Enabled := True;
  JSSAACheckBox1.Enabled := True;
  DEMCheckBox.Enabled := True;
  PaletteTrackBar.Enabled := True;
  SmoothColorCheckBox.Enabled := True;
  DensityTrackBar.Enabled := True;
  SpeedButton3.Enabled := True;
  SpeedButton4.Enabled := True;
  Edit1.Enabled := True;
  UpDown1.Enabled := True;
  BitBtn2.Enabled := True;
  BitBtn3.Enabled := True;
  UpdateHistoryButtons;
  FilamentColorBtn.Enabled := True;
  PresetComboBox.Enabled := True;
  SaveBookmarkBtn.Enabled := True;
  LoadBookmarkBtn.Enabled := True;
  EngineSelection.Enabled := Assigned(OpenCLEngine) and OpenCLEngine.Available;
  Formula.Enabled := True;
  ExportZoomSeqBtn.Enabled := True;
  ProgressBar1.Style := pbstNormal;
  ProgressBar2.Style := pbstNormal;
  PaletteCycleBtn.Enabled := True;

  Timer1.Enabled := False;
  Timer1Timer(nil);
  Screen.Cursor := crDefault;
end;

procedure TForm1.DisableAllControls;
begin
  Screen.Cursor := crHourGlass;
  Form1.BorderIcons := [biSystemMenu];
  RadioGroup1.Enabled := False;
  RadioGroup2.Enabled := False;
  MSSAACheckBox.Enabled := False;
  JSSAACheckBox1.Enabled := False;
  DEMCheckBox.Enabled := False;
  PaletteTrackBar.Enabled := False;
  SmoothColorCheckBox.Enabled := False;
  DensityTrackBar.Enabled := False;
  SpeedButton3.Enabled := False;
  SpeedButton4.Enabled := False;
  Edit1.Enabled := False;
  UpDown1.Enabled := False;
  BitBtn2.Enabled := False;
  BitBtn3.Enabled := False;
  UpdateHistoryButtons;
  FilamentColorBtn.Enabled := False;
  PresetComboBox.Enabled := False;
  SaveBookmarkBtn.Enabled := False;
  LoadBookmarkBtn.Enabled := False;
  EngineSelection.Enabled := False;
  Formula.Enabled := False;
  ExportZoomSeqBtn.Enabled := False;
  Timer1.Enabled := True;
  if Assigned(PaletteCycleTimer) and PaletteCycleTimer.Enabled then
  begin
    PaletteCycleTimer.Enabled := False;
    PaletteCycleBtn.Caption := 'Cycle';
    PaletteCycleBtn.Font.Color := clDefault;
  end;
  PaletteCycleBtn.Enabled := False;

end;

{$IFDEF UNIX}
function sysconf(i: cint): clong; cdecl; external name 'sysconf';
{$ENDIF}

procedure TForm1.DetectSystemCapabilities;
var
  baseW, baseH, basePixels, maxBmpPixels: int64;
  {$IFDEF WINDOWS}
  memStat: TMemoryStatusEx;
  {$ENDIF}
  {$IFDEF UNIX}
  F: TextFile;
  line: string;
  parts: TStringArray;
  kbVal: UInt64;
  {$ENDIF}
begin
  SysIs64Bit := (SizeOf(Pointer) = 8);
  SysTotalRAMBytes := 8589934592; // 8 GB fallback
  SysAvailRAMBytes := 4294967296; // 4 GB fallback

  {$IFDEF WINDOWS}
  memStat.dwLength := SizeOf(TMemoryStatusEx);
  if GlobalMemoryStatusEx(memStat) then
  begin
    SysTotalRAMBytes := memStat.ullTotalPhys;
    SysAvailRAMBytes := memStat.ullAvailPhys;
  end;
  {$ENDIF}

  {$IFDEF UNIX}
  if FileExists('/proc/meminfo') then
  begin
    AssignFile(F, '/proc/meminfo');
    try
      Reset(F);
      while not EOF(F) do
      begin
        ReadLn(F, line);
        if Pos('MemTotal:', line) = 1 then
        begin
          parts := line.Split([' '], TStringSplitOptions.ExcludeEmpty);
          if (Length(parts) >= 2) and TryStrToQWord(parts[1], kbVal) then
            SysTotalRAMBytes := kbVal * 1024;
        end
        else if Pos('MemAvailable:', line) = 1 then
        begin
          parts := line.Split([' '], TStringSplitOptions.ExcludeEmpty);
          if (Length(parts) >= 2) and TryStrToQWord(parts[1], kbVal) then
            SysAvailRAMBytes := kbVal * 1024;
        end;
      end;
    finally
      CloseFile(F);
    end;
  end;
  {$ENDIF}

  // Calculate maximum SaveZoom multiplier purely from available system RAM
  baseW := Max(800, MandelbrotImage.Width);
  baseH := Max(600, MandelbrotImage.Height);
  basePixels := baseW * baseH;

  maxBmpPixels := GetMaxSafePixels(False); // Base limit on BMP/JPG (6 bytes/px)
  SysMaxSaveZoom := Trunc(Sqrt(maxBmpPixels / basePixels));

  if SysMaxSaveZoom < 5 then
    SysMaxSaveZoom := 5
  else if SysMaxSaveZoom > 100 then
    SysMaxSaveZoom := 100;

  // Configure UpDown1 dynamically so the UI reflects what this PC can handle
  UpDown1.Min := 1;
  UpDown1.Max := SysMaxSaveZoom;
end;


function TForm1.GetMaxSafePixels(IsPNG: boolean): int64;
var
  bytesPerPixel, usableRAM: uint64;
  {$IFDEF WINDOWS}
  memStat: TMemoryStatusEx;
  {$ENDIF}
  {$IFDEF UNIX}
  F: TextFile;
  line: string;
  parts: TStringArray;
  kbVal: UInt64;
  {$ENDIF}
begin

  // Refresh live available RAM right before export
  {$IFDEF WINDOWS}
  memStat.dwLength := SizeOf(TMemoryStatusEx);
  if GlobalMemoryStatusEx(memStat) then
    SysAvailRAMBytes := memStat.ullAvailPhys;
  {$ENDIF}
  {$IFDEF UNIX}
  if FileExists('/proc/meminfo') then
  begin
    AssignFile(F, '/proc/meminfo');
    try
      Reset(F);
      while not EOF(F) do
      begin
        ReadLn(F, line);
        if Pos('MemAvailable:', line) = 1 then
        begin
          parts := line.Split([' '], TStringSplitOptions.ExcludeEmpty);
          if (Length(parts) >= 2) and TryStrToQWord(parts[1], kbVal) then
            SysAvailRAMBytes := kbVal * 1024;
          Break;
        end;
      end;
    finally
      CloseFile(F);
    end;
  end;
  {$ENDIF}
  if IsPNG then
    bytesPerPixel := 10 // RenderBitmap (3B) + SaveImage (3B) + PNG RGBA buffer (4B)
  else
    bytesPerPixel := 6; // RenderBitmap (3B) + SaveImage (3B)

  if SysIs64Bit then
    usableRAM := (SysAvailRAMBytes * 75) div 100 // Use up to 75% of free RAM on 64-bit
  else
    usableRAM := Min(uint64(1073741824), SysAvailRAMBytes div 2);
  // Cap at 1 GB on 32-bit

  Result := int64(usableRAM div bytesPerPixel);
  if Result < 16000000 then
    Result := 16000000;
end;

procedure TForm1.FadeTimerTimer(Sender: TObject);
begin
  if not FadingOut then
  begin
    // Fade-in at startup
    if AlphaBlendValue < 240 then
      AlphaBlendValue := AlphaBlendValue + 15
    else
    begin
      AlphaBlendValue := 255;
      AlphaBlend := False; // Disable layered window overhead once fully opaque
      FadeTimer.Enabled := False;
    end;
  end
  else
  begin
    // Fade-out on exit
    if AlphaBlendValue > 15 then
      AlphaBlendValue := AlphaBlendValue - 15
    else
    begin
      AlphaBlendValue := 0;
      FadeTimer.Enabled := False;
      FadeDone := True;
      Close; // Re-triggers FormCloseQuery with FadeDone = True to finish closing
    end;
  end;
end;

procedure TForm1.FormulaChange(Sender: TObject);
begin
  if not ThreadsDone then Exit;
  MiniMapLastFormula := -1; // Force Mini-Map to redraw with the new formula
  UpdateInfo();
  PushZoomHistory;
  BitBtn2Click(nil);
end;

procedure TForm1.FormCreate(Sender: TObject);
var
  LocalCPU, i, ffCount, ffIdx: integer;
  candPath: string;
  ActiveMon: TMonitor;
  WorkArea: TRect;
begin
  {$IFDEF WINDOWS}
 LocalCPU :=GetCPUCount();
  {$ENDIF}
  {$IFDEF UNIX}
    LocalCPU :=sysconf(83);
  {$ENDIF}
  if LocalCPU > 2 then
    CPU := LocalCPU - 2
  else
    CPU := LocalCPU;
  try
    if Paramcount <> 0 then
    begin
      if (StrToInt(ParamStr(1)) <= 2 * (CPU + 2)) and
        (StrToInt(ParamStr(1)) <> 0) then
        CPU := StrToInt(ParamStr(1));
    end;
  except
  end;

  ActiveMon := Screen.MonitorFromPoint(Mouse.CursorPos);
  if Assigned(ActiveMon) then
  begin
    WorkArea := ActiveMon.WorkareaRect;
    SetBounds(
      WorkArea.Left + ((WorkArea.Right - WorkArea.Left) - Width) div 2,
      WorkArea.Top + ((WorkArea.Bottom - WorkArea.Top) - Height) div 2,
      Width,
      Height
      );
  end;
  DetectSystemCapabilities;
  Caption := Format('Fractals on %d threads | %d-bit | %.1f GB RAM (Max Save Zoom: x%d)',
    [CPU, SizeOf(Pointer) * 8, SysTotalRAMBytes / 1073741824.0, SysMaxSaveZoom]);

  OpenCLEngine := TOpenCLFractalEngine.Create;
  EngineSelection.Style := csDropDownList;
  EngineSelection.Items.Clear;
  EngineSelection.Items.Add(Format('CPU (%d threads)', [CPU]));

  if OpenCLEngine.Available then
  begin
    for i := 0 to OpenCLEngine.GPUCount - 1 do
      EngineSelection.Items.Add(Format('GPU %d: %s',
        [i + 1, OpenCLEngine.GPUName[i]]));

    if OpenCLEngine.GPUCount > 1 then
      EngineSelection.Items.Add('All GPUs');

    // Default to the strongest 64-bit GPU (or strongest GPU if none support fp64)
    if OpenCLEngine.GetBestGPUIndex >= 0 then
      EngineSelection.ItemIndex := OpenCLEngine.GetBestGPUIndex + 1
    else
      EngineSelection.ItemIndex := 1;

    EngineSelection.Enabled := True;
  end
  else
  begin
    EngineSelection.ItemIndex := 0; // Fallback to CPU
    EngineSelection.Enabled := False;
  end;

  EngineSelection.OnChange := @EngineSelectionChange;
  UpdateFormTitle;


  VisibleControlPanel := True;
  Timer1.Interval := 50;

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
  FilamentColorBtn.OnClick := @FilamentColorBtnClick;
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

  if Formula.Items.Count = 0 then
  begin
    Formula.Items.Add('Mandelbrot (z^2 + c)');
    Formula.Items.Add('Burning Ship');
    Formula.Items.Add('Tricorn (Mandelbar)');
    Formula.Items.Add('Multibrot 3 (z^3 + c)');
    Formula.Items.Add('Multibrot 4 (z^4 + c)');
    Formula.Items.Add('Celtic');
    Formula.Items.Add('Buffalo');
    Formula.Items.Add('Phoenix');
    Formula.Items.Add('Newton (z^3 - 1)');
    Formula.Items.Add('Magnet Type I');
  end;
  Formula.Style := csDropDownList;
  Formula.ItemIndex := 0;
  Formula.OnChange := @FormulaChange;
  BuiltinPresetCount := PresetComboBox.Items.Count;
  PopulateSavedBookmarks;
  UpdateDefaultParameters();
  UpdateInfo();
  x1 := 1;
  x2 := 1;
  y1 := 1;
  y2 := 1;
  MandelbrotDrawed := False;
  if RadioGroup2.ItemIndex >= 0 then
    Pallette := RadioGroup2.ItemIndex + 1
  else
    Pallette := 1;
  KeyPreview := True;
  OnKeyDown := @FormKeyDown;
  ZoomHistoryIndex := -1;
  PushZoomHistory;
  RadioGroup1.ItemIndex := 0;
  MandelbrotImage.SetBounds(0, 0, ScrollBox1.ClientWidth, ScrollBox1.ClientHeight);
  JuliaImage.SetBounds(0, 0, ScrollBox1.ClientWidth, ScrollBox1.ClientHeight);
  ixmax := ScrollBox1.ClientWidth;
  iymax := ScrollBox1.ClientHeight;
  MandelbrotImage.Picture.Bitmap.SetSize(ixmax, iymax);
  JuliaImage.Picture.Bitmap.SetSize(ixmax, iymax);
  UpdateInfo();
  BitBtn2Click(BitBtn2);
  // Start completely transparent and fade in smoothly
  AlphaBlend := True;
  AlphaBlendValue := 0;
  FadingOut := False;
  FadeDone := False;

  FadeTimer := TTimer.Create(Self);
  FadeTimer.Interval := 60; // ~60 FPS smooth fade (~250 ms total duration)
  FadeTimer.OnTimer := @FadeTimerTimer;
  FadeTimer.Enabled := True;
  UpdateFilamentColorSwatch;
  Label31.Transparent := False;
  Label31.Color := $001E1E1E; // Deep charcoal background
  Label31.Font.Color := clWhite;
  Label31.Font.Style := [fsBold];
  Label31.Font.Size := 10;
  Label31.AutoSize := True;
  Label31.BringToFront;
  VideoRenderingLabel.Visible := False;
  VideoRenderingLabel.Transparent := False;
  VideoRenderingLabel.Color := $001E1E1E;
  VideoRenderingLabel.Font.Color := clYellow;
  VideoRenderingLabel.Font.Style := [fsBold];
  VideoRenderingLabel.Font.Size := 10;
  VideoRenderingLabel.AutoSize := True;

  Mcx1minLabel.OnMouseUp := @CoordLabelMouseUp;
  Mcx2minLabel.OnMouseUp := @CoordLabelMouseUp;
  Mcy1minLabel.OnMouseUp := @CoordLabelMouseUp;
  Mcy2minLabel.OnMouseUp := @CoordLabelMouseUp;
  Mcx1curLabel.OnMouseUp := @CoordLabelMouseUp;
  Mcx2curLabel.OnMouseUp := @CoordLabelMouseUp;
  Mcy1curLabel.OnMouseUp := @CoordLabelMouseUp;
  Mcy2curLabel.OnMouseUp := @CoordLabelMouseUp;
  JcxLabel.OnMouseUp := @CoordLabelMouseUp;
  JcyLabel.OnMouseUp := @CoordLabelMouseUp;
  JPanXLabel.OnMouseUp := @CoordLabelMouseUp;
  JPanYLabel.OnMouseUp := @CoordLabelMouseUp;
  MZoomLabel.OnMouseUp := @CoordLabelMouseUp;
  JZoomLabel.OnMouseUp := @CoordLabelMouseUp;
  ExportZoomSeqBtn.OnClick := @ExportZoomSeqBtnClick;

  MiniMapPaintBox.OnPaint := @MiniMapPaintBoxPaint;
  MiniMapPaintBox.OnMouseDown := @MiniMapPaintBoxMouseDown;
  MiniMapPaintBox.OnMouseMove := @MiniMapPaintBoxMouseMove;
  MiniMapPaintBox.OnMouseUp := @MiniMapPaintBoxMouseUp;
  MiniMapPaintBox.Hint := 'Left-drag: Move' + LineEnding +
    'Left-click: Jump to location' + LineEnding + 'Right-click: Preview Julia set' +
    LineEnding + 'Press M: Show / Hide mini-map';
  MiniMapPaintBox.ShowHint := True;
  UpdateMiniMap;
  MandelbrotImage.OnMouseWheel := @FractalImageMouseWheel;
  JuliaImage.OnMouseWheel := @FractalImageMouseWheel;

  HasFFmpeg := False;
  FFmpegPath := '';

  if FileExists(GetAppSettingsIniPath) then
  begin
    with TIniFile.Create(GetAppSettingsIniPath) do
    try
      ffCount := ReadInteger('FFmpegCandidates', 'Count', 0);
      if (ffCount = 0) and (Trim(ReadString('Tools', 'FFmpegPath', '')) <> '') then
      begin
        candPath := Trim(ReadString('Tools', 'FFmpegPath', ''));
        WriteInteger('FFmpegCandidates', 'Count', 1);
        WriteString('FFmpegCandidates', 'Path0', candPath);
        WriteBool('FFmpegCandidates', 'Verified0', False);
        DeleteKey('Tools', 'FFmpegPath');
        ffCount := 1;
      end;

      for ffIdx := 0 to ffCount - 1 do
      begin
        candPath := Trim(ReadString('FFmpegCandidates', 'Path' + IntToStr(ffIdx), ''));
        if VerifyFFmpegEncoder(candPath) then
        begin
          WriteBool('FFmpegCandidates', 'Verified' + IntToStr(ffIdx), True);
          if not HasFFmpeg then
          begin
            FFmpegPath := candPath;
            HasFFmpeg := True;
          end;
        end
        else
          WriteBool('FFmpegCandidates', 'Verified' + IntToStr(ffIdx), False);
      end;
    finally
      Free;
    end;
  end;

  FFmpegSearching := False;
  FFmpegAnimStep := 0;
  FFmpegAnimTimer := TTimer.Create(Self);
  FFmpegAnimTimer.Interval := 500;
  FFmpegAnimTimer.OnTimer := @FFmpegAnimTimerTimer;
  FFmpegAnimTimer.Enabled := False;

  // Only start the async search thread if none of the existing .ini entries could be used
  if not HasFFmpeg then
  begin
    FFmpegSearching := True;
    FFmpegAnimTimer.Enabled := True;
    FFmpegThread := TFFmpegFinderThread.Create;
  end;


  VideoSaveDialog := TSaveDialog.Create(Self);
  VideoSaveDialog.Title := 'Export Zoom Video';
  VideoSaveDialog.DefaultExt := 'avi';
  VideoSaveDialog.FilterIndex := 1;
  VideoSaveDialog.OnTypeChange := @VideoSaveDialogTypeChange;
  BookmarkSaveDialog.Options := BookmarkSaveDialog.Options + [ofOverwritePrompt];
  SyncVideoSaveDialogFilter;

  PaletteCycleTimer := TTimer.Create(Self);
  PaletteCycleTimer.Interval := 33; // ~30 FPS smooth color cycling
  PaletteCycleTimer.Enabled := False;
  PaletteCycleTimer.OnTimer := @PaletteCycleTimerTimer;

  PaletteCycleBtn.Caption := 'Cycle';
  PaletteCycleBtn.Hint := 'Start / Pause live palette color cycling';
  PaletteCycleBtn.ShowHint := True;
  PaletteCycleBtn.OnClick := @PaletteCycleBtnClick;

end;


type
  TSimpleAVIWriter = class
  private
    fStream: TFileStream;
    fWidth, fHeight, fFPS, fFrameCount: uint32;
    fStride, fFrameBytes: uint32;
    fRiffSizePos, fTotalFramesPos, fStreamLengthPos, fMoviListSizePos,
    fMoviStartPos: int64;
    fFrameOffsets: array of uint32;
  public
    constructor Create(const FileName: string; Width, Height: integer;
      FPS: integer = 60);
    procedure AddBitmapFrame(Bmp: TBitmap);
    procedure Finish;
    destructor Destroy; override;
    procedure RepeatFrame(SourceIndex: integer);
  end;

constructor TSimpleAVIWriter.Create(const FileName: string; Width, Height, FPS: integer);

  procedure WriteFourCC(const S: ansistring);
  begin
    fStream.WriteBuffer(S[1], 4);
  end;

  procedure WriteU32(V: uint32);
  begin
    fStream.WriteBuffer(V, 4);
  end;

  procedure WriteU16(V: uint16);
  begin
    fStream.WriteBuffer(V, 2);
  end;

var
  hdrlSizePos, strlSizePos: int64;
  usPerFrame, maxBytesPerSec: uint32;
begin
  inherited Create;
  fWidth := Width;
  fHeight := Height;
  fFPS := FPS;
  fFrameCount := 0;
  fStride := ((fWidth * 3 + 3) and not uint32(3));
  fFrameBytes := fStride * fHeight;
  usPerFrame := Round(1000000.0 / fFPS);
  maxBytesPerSec := fFrameBytes * fFPS;

  fStream := TFileStream.Create(FileName, fmCreate);

  // RIFF AVI header
  WriteFourCC('RIFF');
  fRiffSizePos := fStream.Position;
  WriteU32(0);
  WriteFourCC('AVI ');

  // LIST hdrl
  WriteFourCC('LIST');
  hdrlSizePos := fStream.Position;
  WriteU32(0);
  WriteFourCC('hdrl');

  // avih (Main AVI Header - 56 bytes)
  WriteFourCC('avih');
  WriteU32(56);
  WriteU32(usPerFrame);
  WriteU32(maxBytesPerSec);
  WriteU32(0);
  WriteU32($10); // AVIF_HASINDEX
  fTotalFramesPos := fStream.Position;
  WriteU32(0);
  WriteU32(0);
  WriteU32(1);
  WriteU32(fFrameBytes);
  WriteU32(fWidth);
  WriteU32(fHeight);
  WriteU32(0);
  WriteU32(0);
  WriteU32(0);
  WriteU32(0);

  // LIST strl
  WriteFourCC('LIST');
  strlSizePos := fStream.Position;
  WriteU32(0);
  WriteFourCC('strl');

  // strh (Stream Header - 56 bytes)
  WriteFourCC('strh');
  WriteU32(56);
  WriteFourCC('vids');
  WriteFourCC('DIB ');
  WriteU32(0);
  WriteU16(0);
  WriteU16(0);
  WriteU32(0);
  WriteU32(1);
  WriteU32(fFPS);
  WriteU32(0);
  fStreamLengthPos := fStream.Position;
  WriteU32(0);
  WriteU32(fFrameBytes);
  WriteU32($FFFFFFFF);
  WriteU32(0);
  WriteU16(0);
  WriteU16(0);
  WriteU16(fWidth);
  WriteU16(fHeight);

  // strf (BITMAPINFOHEADER - 40 bytes)
  WriteFourCC('strf');
  WriteU32(40);
  WriteU32(40);
  WriteU32(fWidth);
  WriteU32(fHeight);
  WriteU16(1);
  WriteU16(24);
  WriteU32(0); // BI_RGB
  WriteU32(fFrameBytes);
  WriteU32(0);
  WriteU32(0);
  WriteU32(0);
  WriteU32(0);

  // Patch strl and hdrl sizes
  fStream.Position := strlSizePos;
  WriteU32(uint32(fStream.Size - strlSizePos - 4));
  fStream.Position := hdrlSizePos;
  WriteU32(uint32(fStream.Size - hdrlSizePos - 4));
  fStream.Position := fStream.Size;

  // LIST movi
  WriteFourCC('LIST');
  fMoviListSizePos := fStream.Position;
  WriteU32(0);
  fMoviStartPos := fStream.Position;
  WriteFourCC('movi');
end;

procedure TSimpleAVIWriter.AddBitmapFrame(Bmp: TBitmap);
var
  y: integer;
  rowBuf: array of byte;
  chunkOffset: uint32;
  cc: ansistring;
begin
  chunkOffset := uint32(fStream.Position - fMoviStartPos);
  SetLength(fFrameOffsets, fFrameCount + 1);
  fFrameOffsets[fFrameCount] := chunkOffset;

  cc := '00db';
  fStream.WriteBuffer(cc[1], 4);
  fStream.WriteBuffer(fFrameBytes, 4);

  SetLength(rowBuf, fStride);
  FillChar(rowBuf[0], fStride, 0);

  // DIB AVI stores rows bottom-to-top
  for y := integer(fHeight) - 1 downto 0 do
  begin
    Move(Bmp.ScanLine[y]^, rowBuf[0], fWidth * 3);
    fStream.WriteBuffer(rowBuf[0], fStride);
  end;

  Inc(fFrameCount);
end;

procedure TSimpleAVIWriter.Finish;
var
  i: uint32;
  moviSize, idxSize, totalRiffSize, flags, chunkOffset: uint32;
  cc: ansistring;
begin
  if fStream = nil then Exit;
  moviSize := uint32(fStream.Position - fMoviStartPos);

  cc := 'idx1';
  fStream.WriteBuffer(cc[1], 4);
  idxSize := fFrameCount * 16;
  fStream.WriteBuffer(idxSize, 4);

  cc := '00db';
  flags := $10; // AVIIF_KEYFRAME
  for i := 0 to fFrameCount - 1 do
  begin
    chunkOffset := fFrameOffsets[i];
    fStream.WriteBuffer(cc[1], 4);
    fStream.WriteBuffer(flags, 4);
    fStream.WriteBuffer(chunkOffset, 4);
    fStream.WriteBuffer(fFrameBytes, 4);
  end;

  totalRiffSize := uint32(fStream.Size - 8);

  fStream.Position := fRiffSizePos;
  fStream.WriteBuffer(totalRiffSize, 4);

  fStream.Position := fTotalFramesPos;
  fStream.WriteBuffer(fFrameCount, 4);

  fStream.Position := fStreamLengthPos;
  fStream.WriteBuffer(fFrameCount, 4);

  fStream.Position := fMoviListSizePos;
  fStream.WriteBuffer(moviSize, 4);

  FreeAndNil(fStream);
end;

procedure TSimpleAVIWriter.RepeatFrame(SourceIndex: integer);
var
  srcPos, dstPos: int64;
  chunkOffset: uint32;
  buf: array of byte;
  totalChunkBytes: uint32;
begin
  if (SourceIndex < 0) or (SourceIndex >= integer(fFrameCount)) then Exit;

  // Each chunk in movi starts at fMoviStartPos + fFrameOffsets[SourceIndex]
  // and has an 8-byte header ('00db' + fFrameBytes) + fFrameBytes payload
  srcPos := fMoviStartPos + fFrameOffsets[SourceIndex];
  dstPos := fStream.Position;

  chunkOffset := uint32(dstPos - fMoviStartPos);
  SetLength(fFrameOffsets, fFrameCount + 1);
  fFrameOffsets[fFrameCount] := chunkOffset;

  totalChunkBytes := 8 + fFrameBytes;
  SetLength(buf, totalChunkBytes);

  fStream.Position := srcPos;
  fStream.ReadBuffer(buf[0], totalChunkBytes);

  fStream.Position := dstPos;
  fStream.WriteBuffer(buf[0], totalChunkBytes);

  Inc(fFrameCount);
end;

destructor TSimpleAVIWriter.Destroy;
begin
  Finish;
  inherited Destroy;
end;

function SanitizeFilePart(const S: string): string;
const
  INVALID_CHARS: set of ansichar =
    ['\', '/', ':', '*', '?', '"', '<', '>', '|', #10, #13];
var
  i: integer;
begin
  Result := Trim(S);
  for i := 1 to Length(Result) do
    if Result[i] in INVALID_CHARS then
      Result[i] := '_';
end;


function AbbreviateCoord4(const FullValStr: string): string;
var
  s: string;
begin
  s := Trim(FullValStr);
  if Length(s) <= 11 then
    Result := s
  else
    Result := Copy(s, 1, 4) + '...' + Copy(s, Length(s) - 3, 4);
end;

function TForm1.BuildProposedVideoFileName(DirChoice, VideoFPS: integer;
  CycleCount: integer = 0): string;
var
  formulaTag, dirTag, coordTag, zoomTag: string;
  centerX, centerY: TQDouble;
begin
  case Formula.ItemIndex of
    1: formulaTag := 'BurningShip';
    2: formulaTag := 'Tricorn';
    3: formulaTag := 'Multibrot3';
    4: formulaTag := 'Multibrot4';
    5: formulaTag := 'Celtic';
    6: formulaTag := 'Buffalo';
    7: formulaTag := 'Phoenix';
    8: formulaTag := 'Newton3';
    9: formulaTag := 'Magnet1';
    else formulaTag := 'Mandelbrot';
  end;

  if DirChoice = mrYes then
    dirTag := 'ZoomIn'
  else if DirChoice = mrNo then
    dirTag := 'ZoomOut'
  else if DirChoice = mrRetry then
    dirTag := Format('PaletteCycle_%dx', [Max(1, CycleCount)])
  else
    dirTag := 'RoundTrip';


  if RadioGroup1.ItemIndex = 0 then
  begin
    centerX := QDDivDouble(QDAdd(cxminabs, cxmaxabs), 2.0);
    centerY := QDDivDouble(QDAdd(cyminabs, cymaxabs), 2.0);
    zoomTag := FloatToStrF(MZoom, ffExponent, 3, 2);
    coordTag := Format('cx=%s_cy=%s_[%s..%s_%s..%s]',
      [AbbreviateCoord4(StripHintFooter(QDToFullString(centerX))),
      AbbreviateCoord4(StripHintFooter(QDToFullString(centerY))),
      AbbreviateCoord4(StripHintFooter(QDToFullString(cxminabs))),
      AbbreviateCoord4(StripHintFooter(QDToFullString(cxmaxabs))),
      AbbreviateCoord4(StripHintFooter(QDToFullString(cyminabs))),
      AbbreviateCoord4(StripHintFooter(QDToFullString(cymaxabs)))]);
  end
  else
  begin
    formulaTag := formulaTag + '_Julia';
    zoomTag := FloatToStrF(QDToDouble(zoom), ffExponent, 3, 2);
    coordTag := Format('c=(%s,%s)_pan=(%s,%s)',
      [AbbreviateCoord4(StripHintFooter(QDToFullString(jcx))),
      AbbreviateCoord4(StripHintFooter(QDToFullString(jcy))),
      AbbreviateCoord4(StripHintFooter(QDToFullString(moveX))),
      AbbreviateCoord4(StripHintFooter(QDToFullString(moveY)))]);
  end;

  Result := SanitizeFilePart(Format('%s_%s_%s_Zoom=%s_%dfps',
    [formulaTag, dirTag, coordTag, zoomTag, VideoFPS]));
end;

procedure TForm1.VideoSaveDialogTypeChange(Sender: TObject);
begin
  if HasFFmpeg and (VideoSaveDialog.FilterIndex = 2) then
    VideoSaveDialog.DefaultExt := 'mkv'
  else
    VideoSaveDialog.DefaultExt := 'avi';
end;

procedure TForm1.ExportZoomSeqBtnClick(Sender: TObject);
const
  FRAMES_PER_CYCLE = 256;
var
  framesStr, fpsStr, outFile, ext, tempDir, srcFile, dstFile, errLog: string;
  numFrames, numCycles, cycleIdx, videoFPS, totalOutputFrames,
  holdFrames, hIdx, k, idx, mirrorIdx, dirChoice, totalWorkSteps,
  origPhase, nextPhase: integer;
  t, startZoom, scaleFactor, pct, durationSec: double;
  deepCxmin, deepCxmax, deepCymin, deepCymax: TQDouble;
  deepCenterX, deepCenterY: TQDouble;
  deepHalfX, deepHalfY, curHalfX, curHalfY: TQDouble;
  deepZoomQD, deepMoveX, deepMoveY, curZoomQD: TQDouble;
  origMZoom: extended;
  isMandel, isMKV, isCycleMode, muxOK: boolean;
  AVI: TSimpleAVIWriter;
  Png: TPortableNetworkGraphic;
  curBmp: TBitmap;
  Proc: TProcess;
begin
  if (not ThreadsDone) or Saving then Exit;

  if Assigned(PaletteCycleTimer) and PaletteCycleTimer.Enabled then
  begin
    PaletteCycleTimer.Enabled := False;
    PaletteCycleBtn.Caption := 'Cycle';
    PaletteCycleBtn.Font.Color := clDefault;
  end;

  isMandel := (RadioGroup1.ItemIndex = 0);
  if isMandel then
    startZoom := MZoom
  else
    startZoom := QDToDouble(zoom);

  if startZoom <= 1.05 then
  begin
    dirChoice := QuestionDlg('Export Fractal Video',
      'Current view is at 1x zoom. Export a seamless Palette Cycling video?',
      mtConfirmation, [mrRetry, 'Palette Cycle (0 -> 255 Loop)',
      mrCancel, 'Cancel'], 0);
  end
  else
  begin
    dirChoice := QuestionDlg('Export Fractal Video',
      'Select the video sequence mode:', mtConfirmation,
      [mrYes, 'Zoom-In (1x -> Deep)', mrNo, 'Zoom-Out (Deep -> 1x)',
      mrAll, 'Both (1x -> Deep -> 1x)', mrRetry,
      'Palette Cycle (0 -> 255 Loop)', mrCancel, 'Cancel'], 0);
  end;
  if (dirChoice = mrCancel) or (dirChoice = mrNone) then Exit;

  isCycleMode := (dirChoice = mrRetry);
  numCycles := 1;

  if isCycleMode then
  begin
    framesStr := '3';
    if not InputQuery('Export Palette Cycle Video - Cycles',
      'Number of complete 256-frame cycles (1 to 100):', framesStr) then Exit;

    numCycles := StrToIntDef(Trim(framesStr), 0);
    if (numCycles < 1) or (numCycles > 100) then
    begin
      MessageBox(0, PChar('Please enter a cycle count between 1 and 100.'),
        PChar('Invalid Cycle Count'), MB_ICONWARNING);
      Exit;
    end;
    numFrames := FRAMES_PER_CYCLE;
  end
  else
  begin
    framesStr := '180';
    if not InputQuery('Export Zoom Video - Frame Count',
      'Number of unique frames per leg (e.g., 180, 300, 600):', framesStr) then Exit;

    numFrames := StrToIntDef(Trim(framesStr), 0);
    if (numFrames < 2) or (numFrames > 10000) then
    begin
      MessageBox(0, PChar('Please enter a frame count between 2 and 10000.'),
        PChar('Invalid Frame Count'), MB_ICONWARNING);
      Exit;
    end;
  end;

  fpsStr := '30';
  if not InputQuery('Export Video - Frame Rate (FPS)',
    'Playback frame rate in FPS (e.g., 15 = slow/long, 24 = cinema, 30 = standard, 60 = fast):',
    fpsStr) then Exit;

  videoFPS := StrToIntDef(Trim(fpsStr), 0);
  if (videoFPS < 1) or (videoFPS > 120) then
  begin
    MessageBox(0, PChar('Please enter a frame rate between 1 and 120 FPS.'),
      PChar('Invalid Frame Rate'), MB_ICONWARNING);
    Exit;
  end;

  CheckSynchronize;
  SyncVideoSaveDialogFilter;
  VideoSaveDialog.Title := Format('Export %d FPS Fractal Video', [videoFPS]);
  VideoSaveDialog.FileName := BuildProposedVideoFileName(dirChoice, videoFPS, numCycles);

  if not VideoSaveDialog.Execute then Exit;

  outFile := VideoSaveDialog.FileName;
  ext := LowerCase(ExtractFileExt(outFile));
  isMKV := HasFFmpeg and ((ext = '.mkv') or (VideoSaveDialog.FilterIndex = 2));
  if isMKV then
  begin
    if ext <> '.mkv' then outFile := ChangeFileExt(outFile, '.mkv');
  end
  else
  begin
    if ext <> '.avi' then outFile := ChangeFileExt(outFile, '.avi');
  end;

  origPhase := PaletteTrackBar.Position;
  deepCxmin := cxminabs;
  deepCxmax := cxmaxabs;
  deepCymin := cyminabs;
  deepCymax := cymaxabs;
  origMZoom := MZoom;

  deepZoomQD := zoom;
  deepMoveX := moveX;
  deepMoveY := moveY;

  if isMandel then
  begin
    deepCenterX := QDDivDouble(QDAdd(deepCxmin, deepCxmax), 2.0);
    deepCenterY := QDDivDouble(QDAdd(deepCymin, deepCymax), 2.0);
    deepHalfX := QDDivDouble(QDSub(deepCxmax, deepCxmin), 2.0);
    deepHalfY := QDDivDouble(QDSub(deepCymax, deepCymin), 2.0);
  end;

  CancelBatchExport := False;
  AVI := nil;
  Png := nil;
  tempDir := '';
  muxOK := True;
  errLog := '';

  if isCycleMode then
  begin
    holdFrames := 0;
    totalWorkSteps := FRAMES_PER_CYCLE * numCycles;
  end
  else
  begin
    holdFrames := videoFPS * 2;
    if dirChoice = mrAll then
      totalWorkSteps := (numFrames * 2 - 1) + (holdFrames * 3)
    else
      totalWorkSteps := numFrames + (holdFrames * 2);
  end;

  totalOutputFrames := 0;

  VideoRenderingLabel.Caption :=
    '  Exporting video: 0.0% (0 / ' + IntToStr(totalWorkSteps) +
    ' frames) — Esc to cancel  ';
  VideoRenderingLabel.Visible := True;
  VideoRenderingLabel.BringToFront;
  Application.ProcessMessages;

  try
    if isMKV then
    begin
      tempDir := IncludeTrailingPathDelimiter(GetTempDir) + 'FractalZoomMKV_' +
        IntToStr(GetTickCount64) + PathDelim;
      ForceDirectories(tempDir);
      Png := TPortableNetworkGraphic.Create;
    end
    else
    begin
      if isMandel then
        AVI := TSimpleAVIWriter.Create(outFile, MandelbrotImage.Width,
          MandelbrotImage.Height, videoFPS)
      else
        AVI := TSimpleAVIWriter.Create(outFile, JuliaImage.Width,
          JuliaImage.Height, videoFPS);
    end;

    if isCycleMode then
    begin
      if (IterBufWidth <= 0) or (IterBufHeight <= 0) or
        (Length(IterBuffer) <> IterBufWidth * IterBufHeight) or
        (IterBufIsMandelbrot <> isMandel) then
      begin
        ThreadsDone := False;
        BitBtn2Click(nil);
        repeat
          Application.ProcessMessages;
          Sleep(5);
        until ThreadsDone or CancelBatchExport;
      end;

      // 1. Generate the 256 frames for the first cycle once
      for idx := 0 to FRAMES_PER_CYCLE - 1 do
      begin
        if CancelBatchExport then Break;

        nextPhase := (origPhase + idx) mod 256;
        BaseColorsDirty := True;
        PaletteTrackBar.Position := nextPhase;
        RecolorActiveFractal;

        if isMandel then
          curBmp := MandelbrotImage.Picture.Bitmap
        else
          curBmp := JuliaImage.Picture.Bitmap;

        Inc(totalOutputFrames);
        if isMKV then
        begin
          Png.Assign(curBmp);
          Png.SaveToFile(tempDir + Format('frame_%4.4d.png', [totalOutputFrames]));
        end
        else
          AVI.AddBitmapFrame(curBmp);

        pct := (totalOutputFrames * 100.0) / totalWorkSteps;
        if isMKV then pct := pct * 0.90;
        VideoRenderingLabel.Caption :=
          Format('  Exporting cycle 1 / %d: %.1f%% (%d / %d frames) — Esc to cancel  ',
          [numCycles, pct, totalOutputFrames, totalWorkSteps]);
        VideoRenderingLabel.BringToFront;
        Application.ProcessMessages;
      end;

      // 2. Repeat the already-generated 256 frames for cycles 2..numCycles
      for cycleIdx := 2 to numCycles do
      begin
        if CancelBatchExport then Break;
        for idx := 0 to FRAMES_PER_CYCLE - 1 do
        begin
          if CancelBatchExport then Break;
          Inc(totalOutputFrames);
          if isMKV then
          begin
            srcFile := tempDir + Format('frame_%4.4d.png', [idx + 1]);
            dstFile := tempDir + Format('frame_%4.4d.png', [totalOutputFrames]);
            CopyFile(srcFile, dstFile);
          end
          else
            AVI.RepeatFrame(idx);

          pct := (totalOutputFrames * 100.0) / totalWorkSteps;
          if isMKV then pct := pct * 0.90;
          VideoRenderingLabel.Caption :=
            Format('  Repeating cycle %d / %d: %.1f%% (%d / %d frames) — Esc to cancel  ', [cycleIdx, numCycles, pct, totalOutputFrames, totalWorkSteps]);
          VideoRenderingLabel.BringToFront;
          Application.ProcessMessages;
        end;
      end;
    end
    else
    begin
      // Zoom video rendering (Zoom-In, Zoom-Out, Both)
      for idx := 0 to numFrames - 1 do
      begin
        if CancelBatchExport then Break;

        if dirChoice = mrNo then
          k := idx
        else
          k := (numFrames - 1) - idx;

        t := k / (numFrames - 1);
        scaleFactor := Power(startZoom, t);

        if isMandel then
        begin
          curHalfX := QDMulDouble(deepHalfX, scaleFactor);
          curHalfY := QDMulDouble(deepHalfY, scaleFactor);

          cxminabs := QDSub(deepCenterX, curHalfX);
          cxmaxabs := QDAdd(deepCenterX, curHalfX);
          cyminabs := QDSub(deepCenterY, curHalfY);
          cymaxabs := QDAdd(deepCenterY, curHalfY);
          cxmin := cxminabs;
          cxmax := cxmaxabs;
          cymin := cyminabs;
          cymax := cymaxabs;
          MZoom := origMZoom / scaleFactor;
        end
        else
        begin
          curZoomQD := QDDivDouble(deepZoomQD, scaleFactor);
          zoom := curZoomQD;
          moveX := deepMoveX;
          moveY := deepMoveY;
        end;

        UpdateInfo();
        ThreadsDone := False;
        BitBtn2Click(nil);

        repeat
          Application.ProcessMessages;
          Sleep(5);
        until ThreadsDone or CancelBatchExport;

        if CancelBatchExport then Break;

        if isMandel then
          curBmp := MandelbrotImage.Picture.Bitmap
        else
          curBmp := JuliaImage.Picture.Bitmap;

        Inc(totalOutputFrames);
        if isMKV then
        begin
          Png.Assign(curBmp);
          Png.SaveToFile(tempDir + Format('frame_%4.4d.png', [totalOutputFrames]));
        end
        else
          AVI.AddBitmapFrame(curBmp);

        pct := (totalOutputFrames * 100.0) / totalWorkSteps;
        if isMKV then pct := pct * 0.90;
        VideoRenderingLabel.Caption :=
          Format('  Exporting video: %.1f%% (%d / %d frames) — Esc to cancel  ',
          [pct, totalOutputFrames, totalWorkSteps]);
        VideoRenderingLabel.BringToFront;
        Application.ProcessMessages;
        if (idx = 0) or (idx = numFrames - 1) then
        begin
          srcFile := tempDir + Format('frame_%4.4d.png', [totalOutputFrames]);
          mirrorIdx := totalOutputFrames - 1;
          for hIdx := 1 to holdFrames do
          begin
            if CancelBatchExport then Break;
            Inc(totalOutputFrames);
            if isMKV then
            begin
              dstFile := tempDir + Format('frame_%4.4d.png', [totalOutputFrames]);
              CopyFile(srcFile, dstFile);
            end
            else
              AVI.RepeatFrame(mirrorIdx);
            pct := (totalOutputFrames * 100.0) / totalWorkSteps;
            if isMKV then pct := pct * 0.90;
            VideoRenderingLabel.Caption :=
              Format('  Exporting video: %.1f%% (%d / %d frames) — Esc to cancel  ',
              [pct, totalOutputFrames, totalWorkSteps]);
            VideoRenderingLabel.BringToFront;
            Application.ProcessMessages;
          end;
        end;
      end;
      if (dirChoice = mrAll) and (not CancelBatchExport) then
      begin
        for mirrorIdx := numFrames - 2 downto 0 do
        begin
          if CancelBatchExport then Break;
          Inc(totalOutputFrames);
          if isMKV then
          begin
            if mirrorIdx = 0 then
              srcFile := tempDir + 'frame_0001.png'
            else
              srcFile := tempDir + Format('frame_%4.4d.png', [mirrorIdx + 1 + holdFrames]);
            dstFile := tempDir + Format('frame_%4.4d.png', [totalOutputFrames]);
            CopyFile(srcFile, dstFile);
          end
          else
          begin
            if mirrorIdx = 0 then
              AVI.RepeatFrame(0)
            else
              AVI.RepeatFrame(mirrorIdx + holdFrames);
          end;
          pct := (totalOutputFrames * 100.0) / totalWorkSteps;
          if isMKV then pct := pct * 0.90;
          VideoRenderingLabel.Caption :=
            Format('  Exporting video: %.1f%% (%d / %d frames) — Esc to cancel  ',
            [pct, totalOutputFrames, totalWorkSteps]);
          VideoRenderingLabel.BringToFront;
          Application.ProcessMessages;
        end;
        if not CancelBatchExport then
        begin
          for hIdx := 1 to holdFrames do
          begin
            if CancelBatchExport then Break;
            Inc(totalOutputFrames);
            if isMKV then
            begin
              dstFile := tempDir + Format('frame_%4.4d.png', [totalOutputFrames]);
              CopyFile(tempDir + 'frame_0001.png', dstFile);
            end
            else
              AVI.RepeatFrame(0);
            pct := (totalOutputFrames * 100.0) / totalWorkSteps;
            if isMKV then pct := pct * 0.90;
            VideoRenderingLabel.Caption :=
              Format('  Exporting video: %.1f%% (%d / %d frames) — Esc to cancel  ',
              [pct, totalOutputFrames, totalWorkSteps]);
            VideoRenderingLabel.BringToFront;
            Application.ProcessMessages;
          end;
        end;
      end;
    end;
    if Assigned(AVI) then
    begin
      AVI.Finish;
      FreeAndNil(AVI);
    end;
    if isMKV and (not CancelBatchExport) then
    begin
      VideoRenderingLabel.Caption :=
        '  Exporting video: 95.0% (Encoding MKV with FFmpeg)...  ';
      VideoRenderingLabel.BringToFront;
      Application.ProcessMessages;
      if FileExists(outFile) then
        DeleteFile(outFile);
      Proc := TProcess.Create(nil);
      try
        Proc.Executable := FFmpegPath;
        Proc.Parameters.Add('-y');
        Proc.Parameters.Add('-nostdin');
        Proc.Parameters.Add('-hide_banner');
        Proc.Parameters.Add('-loglevel');
        Proc.Parameters.Add('error');
        Proc.Parameters.Add('-framerate');
        Proc.Parameters.Add(IntToStr(videoFPS));
        Proc.Parameters.Add('-i');
        Proc.Parameters.Add(tempDir + 'frame_%04d.png');
        Proc.Parameters.Add('-vf');
        Proc.Parameters.Add('scale=trunc(iw/2)*2:trunc(ih/2)*2');
        Proc.Parameters.Add('-c:v');
        Proc.Parameters.Add('libx264');
        Proc.Parameters.Add('-pix_fmt');
        Proc.Parameters.Add('yuv420p');
        Proc.Parameters.Add('-crf');
        Proc.Parameters.Add('15');
        Proc.Parameters.Add(outFile);
        Proc.Options := [poNoConsole, poWaitOnExit];
        Proc.ShowWindow := swoHIDE;
        Proc.Execute;
        muxOK := (Proc.ExitStatus = 0) and FileExists(outFile);
      except
        on E: Exception do
        begin
          muxOK := False;
          errLog := E.Message;
        end;
      end;
      Proc.Free;
      if muxOK then
      begin
        VideoRenderingLabel.Caption := '  Exporting video: 100.0% (Complete)  ';
        Application.ProcessMessages;
      end;
      for idx := 1 to totalOutputFrames do
      begin
        dstFile := tempDir + Format('frame_%4.4d.png', [idx]);
        if FileExists(dstFile) then DeleteFile(dstFile);
      end;
      RemoveDir(tempDir);
    end;
  finally
    FreeAndNil(AVI);
    FreeAndNil(Png);
    VideoRenderingLabel.Visible := False;
    if isCycleMode then
    begin
      BaseColorsDirty := True;
      PaletteTrackBar.Position := origPhase;
      RecolorActiveFractal;
    end
    else
    begin
      cxminabs := deepCxmin;
      cxmaxabs := deepCxmax;
      cyminabs := deepCymin;
      cymaxabs := deepCymax;
      cxmin := cxminabs;
      cxmax := cxmaxabs;
      cymin := cyminabs;
      cymax := cymaxabs;
      MZoom := origMZoom;
      zoom := deepZoomQD;
      moveX := deepMoveX;
      moveY := deepMoveY;
      UpdateInfo();
      BitBtn2Click(nil);
    end;
  end;
  durationSec := totalOutputFrames / videoFPS;
  if CancelBatchExport then
    MessageBox(0, PChar('Video export cancelled.'), PChar('Export Cancelled'),
      MB_ICONINFORMATION)
  else if not muxOK then
    MessageBox(0, PChar('FFmpeg failed to encode the MKV file.' +
      LineEnding + errLog),
      PChar('MKV Export Error'), MB_ICONERROR)
  else
    MessageBox(0, PChar(Format(
      'Fractal video (%d frames @ %d FPS, %.1f sec) saved to:%s%s',
      [totalOutputFrames, videoFPS, durationSec, LineEnding, outFile])),
      PChar('Video Export Complete'), MB_ICONINFORMATION);
end;

procedure TForm1.UpdateInfo();
begin
  // Mandelbrot
  Mcx1minLabel.Caption := 'cx1=' + FloatToStrF(QDToDouble(cxminabs), ffnumber, 2, 6);
  Mcx2minLabel.Caption := 'cx2=' + FloatToStrF(QDToDouble(cxmaxabs), ffnumber, 2, 6);
  Mcy1minLabel.Caption := 'cy1=' + FloatToStrF(QDToDouble(cyminabs), ffnumber, 2, 6);
  Mcy2minLabel.Caption := 'cy2=' + FloatToStrF(QDToDouble(cymaxabs), ffnumber, 2, 6);
  Mcx1minLabel.Hint := 'cx1=' + QDToFullString(cxminabs);
  Mcx2minLabel.Hint := 'cx2=' + QDToFullString(cxmaxabs);
  Mcy1minLabel.Hint := 'cy1=' + QDToFullString(cyminabs);
  Mcy2minLabel.Hint := 'cy2=' + QDToFullString(cymaxabs);

  Mcx1curLabel.Caption := 'cx1=' + FloatToStrF(QDToDouble(cxmin), ffnumber, 2, 4);
  Mcx2curLabel.Caption := 'cx2=' + FloatToStrF(QDToDouble(cxmax), ffnumber, 2, 4);
  Mcy1curLabel.Caption := 'cy1=' + FloatToStrF(QDToDouble(cymin), ffnumber, 2, 4);
  Mcy2curLabel.Caption := 'cy2=' + FloatToStrF(QDToDouble(cymax), ffnumber, 2, 4);
  Mcx1curLabel.Hint := 'cx1=' + QDToFullString(cxmin);
  Mcx2curLabel.Hint := 'cx2=' + QDToFullString(cxmax);
  Mcy1curLabel.Hint := 'cy1=' + QDToFullString(cymin);
  Mcy2curLabel.Hint := 'cy2=' + QDToFullString(cymax);

  MTopLeftCoordinatesLabel.Caption :=
    'Top Left: (' + IntToStr(x1) + ', ' + IntToStr(y1) + ')';
  MCurrentCoordinatesLabel.Caption :=
    'Current:  (' + IntToStr(x2) + ', ' + IntToStr(y2) + ')';
  MResolutionLabel.Caption := 'Resolution: ' + IntToStr(ixmax) +
    ' x ' + IntToStr(iymax) + ' pixels';
  MZoomLabel.Caption := 'Zoom=' + FloatToStrF(MZoom, ffExponent, 4, 2);
  MZoomLabel.Hint := 'Zoom=' + QDToPlainDecimal(QDFromDouble(MZoom), 6) +
    LineEnding + '(Right-click to copy all coordinates)';

  // Julia
  JcxLabel.Caption := 'cx=' + FloatToStrF(QDToDouble(jcx), ffnumber, 2, 16);
  JcyLabel.Caption := 'cy=' + FloatToStrF(QDToDouble(jcy), ffnumber, 2, 16);
  JcxLabel.Hint := 'cx=' + QDToFullString(jcx);
  JcyLabel.Hint := 'cy=' + QDToFullString(jcy);

  JX1Label.Caption := 'Top Left: (' + IntToStr(jx1) + ', ' + IntToStr(jy1) + ')';
  JX2Label.Caption := 'Current:  (' + IntToStr(jx2) + ', ' + IntToStr(jy2) + ')';
  JPanXLabel.Caption := 'Pan X=' + FloatToStrF(QDToDouble(MoveX), ffnumber, 2, 4);
  JPanYLabel.Caption := 'Pan Y=' + FloatToStrF(QDToDouble(MoveY), ffnumber, 2, 4);
  JPanXLabel.Hint := 'Pan X=' + QDToFullString(MoveX);
  JPanYLabel.Hint := 'Pan Y=' + QDToFullString(MoveY);
  JZoomLabel.Caption := 'Zoom=' + FloatToStrF(QDToDouble(zoom), ffExponent, 4, 2);
  JZoomLabel.Hint := 'Zoom=' + QDToPlainDecimal(zoom, 6) + LineEnding +
    '(Right-click to copy all coordinates)';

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
  UpdateMiniMap;

end;

procedure TForm1.UpdateInfoNonCommitted(const acx1, acx2, acy1, acy2: TQDouble);
begin
  Mcx1curLabel.Caption := 'cx1=' + FloatToStrF(QDToDouble(acx1), ffnumber, 2, 4);
  Mcx2curLabel.Caption := 'cx2=' + FloatToStrF(QDToDouble(acx2), ffnumber, 2, 4);
  Mcy1curLabel.Caption := 'cy1=' + FloatToStrF(QDToDouble(acy1), ffnumber, 2, 4);
  Mcy2curLabel.Caption := 'cy2=' + FloatToStrF(QDToDouble(acy2), ffnumber, 2, 4);
  Mcx1curLabel.Hint := 'cx1=' + QDToFullString(acx1);
  Mcx2curLabel.Hint := 'cx2=' + QDToFullString(acx2);
  Mcy1curLabel.Hint := 'cy1=' + QDToFullString(acy1);
  Mcy2curLabel.Hint := 'cy2=' + QDToFullString(acy2);
end;

procedure TForm1.UpdateDefaultParameters();
begin
  // Julia
  jcx := QDFromDouble(-0.7);
  jcy := QDFromDouble(0.27015);
  zoom := QDFromDouble(1.0);
  moveX := QDFromDouble(0.0);
  moveY := QDFromDouble(0.0);

  // Mandelbrot
  cxmin := QDFromDouble(-2.01);
  cxmax := QDFromDouble(2.01);
  cymin := QDFromDouble(-2.01);
  cymax := QDFromDouble(2.01);
  cxminabs := cxmin;
  cxmaxabs := cxmax;
  cyminabs := cymin;
  cymaxabs := cymax;
  MZoom := 1.0;
end;

procedure TForm1.PushZoomHistory;
var
  State: TZoomState;
begin
  State.IsMandelbrot := (RadioGroup1.ItemIndex = 0);
  State.FormulaType := Formula.ItemIndex;
  State.cxmin := cxminabs;
  State.cxmax := cxmaxabs;
  State.cymin := cyminabs;
  State.cymax := cymaxabs;
  State.MZoom := MZoom;

  State.jcx := jcx;
  State.jcy := jcy;
  State.zoom := zoom;
  State.moveX := moveX;
  State.moveY := moveY;
  State.JuliaSync := JuliaSync;

  if ZoomHistoryIndex < High(ZoomHistory) then
    SetLength(ZoomHistory, ZoomHistoryIndex + 1);

  SetLength(ZoomHistory, Length(ZoomHistory) + 1);
  ZoomHistoryIndex := High(ZoomHistory);
  ZoomHistory[ZoomHistoryIndex] := State;
  UpdateHistoryButtons;
end;

procedure TForm1.ApplyZoomState(const State: TZoomState);
begin
  Formula.ItemIndex := EnsureRange(State.FormulaType, 0, Formula.Items.Count - 1);
  cxmin := State.cxmin;
  cxmax := State.cxmax;
  cymin := State.cymin;
  cymax := State.cymax;
  cxminabs := State.cxmin;
  cxmaxabs := State.cxmax;
  cyminabs := State.cymin;
  cymaxabs := State.cymax;
  MZoom := State.MZoom;

  jcx := State.jcx;
  jcy := State.jcy;
  zoom := State.zoom;
  moveX := State.moveX;
  moveY := State.moveY;
  DEMHasValidData := False;
  JuliaSync := State.JuliaSync;

  if State.IsMandelbrot then
  begin
    RadioGroup1.ItemIndex := 0;
    JuliaImage.Hide;
    MandelbrotImage.Show;
    ixmax := MandelbrotImage.Width;
    iymax := MandelbrotImage.Height;
  end
  else
  begin
    RadioGroup1.ItemIndex := 1;
    MandelbrotImage.Hide;
    JuliaImage.Show;
    ixmax := JuliaImage.Width;
    iymax := JuliaImage.Height;
  end;

  UpdateInfo();
  PresetComboBox.ItemIndex := 0;
  BitBtn2Click(nil);
end;


procedure TForm1.UndoZoom;
begin
  if not ThreadsDone then Exit;
  if ZoomHistoryIndex > 0 then
  begin
    Dec(ZoomHistoryIndex);
    ApplyZoomState(ZoomHistory[ZoomHistoryIndex]);
  end;
  UpdateHistoryButtons;
end;

procedure TForm1.RedoZoom;
begin
  if not ThreadsDone then Exit;
  if ZoomHistoryIndex < High(ZoomHistory) then
  begin
    Inc(ZoomHistoryIndex);
    ApplyZoomState(ZoomHistory[ZoomHistoryIndex]);
  end;
  UpdateHistoryButtons;
end;

procedure TForm1.FormKeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
var
  step: integer;
begin
  // Do not hijack keys while the user is typing in Edit1
  if ActiveControl = Edit1 then Exit;
  if Key = VK_ESCAPE then
  begin
    CancelBatchExport := True;
    Key := 0;
    Exit;
  end;
  // Undo / Redo Zoom shortcuts
  if (Key = VK_BACK) or ((Key = Ord('Z')) and (Shift = [ssCtrl])) then
  begin
    UndoZoom;
    Key := 0;
    Exit;
  end
  else if ((Key = Ord('Y')) and (Shift = [ssCtrl])) or
    ((Key = Ord('Z')) and (Shift = [ssCtrl, ssShift])) then
  begin
    RedoZoom;
    Key := 0;
    Exit;
  end;
  // Toggle Mini-Map visibility with 'M'
  if (Key = Ord('M')) and (Shift = []) then
  begin
    if Assigned(MiniMapPaintBox) then
    begin
      MiniMapPaintBox.Visible := not MiniMapPaintBox.Visible;
      if MiniMapPaintBox.Visible then
        UpdateMiniMap;
    end;
    Key := 0;
    Exit;
  end;
  // Toggle Live Palette Cycling with 'P'
  if (Key = Ord('P')) and (Shift = []) then
  begin
    if Assigned(PaletteCycleBtn) and PaletteCycleBtn.Enabled then
      PaletteCycleBtnClick(PaletteCycleBtn);
    Key := 0;
    Exit;
  end;

  // Only adjust trackbars when rendering is finished and no Ctrl/Alt modifier is held
  if (not ThreadsDone) or (ssCtrl in Shift) or (ssAlt in Shift) then Exit;

  if ssShift in Shift then step := 1
  else
    step := 4;

  case Key of
    // Left / Right arrows: cycle PaletteTrackBar (wraps seamlessly 0..255)
    VK_LEFT:
    begin
      if PaletteTrackBar.Enabled then
      begin
        PaletteTrackBar.Position := (PaletteTrackBar.Position - step + 256) mod 256;
        Key := 0;
      end;
    end;
    VK_RIGHT:
    begin
      if PaletteTrackBar.Enabled then
      begin
        PaletteTrackBar.Position := (PaletteTrackBar.Position + step) mod 256;
        Key := 0;
      end;
    end;

    // Up / Down arrows: adjust inverted vertical DensityTrackBar (Up = higher density)
    VK_UP:
    begin
      if DensityTrackBar.Enabled then
      begin
        if ssShift in Shift then step := 1
        else
          step := 2;
        DensityTrackBar.Position :=
          Max(DensityTrackBar.Min, DensityTrackBar.Position - step);
        Key := 0;
      end;
    end;
    VK_DOWN:
    begin
      if DensityTrackBar.Enabled then
      begin
        if ssShift in Shift then step := 1
        else
          step := 2;
        DensityTrackBar.Position :=
          Min(DensityTrackBar.Max, DensityTrackBar.Position + step);
        Key := 0;
      end;
    end;
  end;
end;



procedure TForm1.MandelbrotImageMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  if saving or (not ThreadsDone) then exit;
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
        if (QDToDouble(QDSub(cxmaxabs, cxminabs)) = 0.0) or
          (QDToDouble(QDSub(cymaxabs, cyminabs)) = 0.0) then
        begin
          MessageBox(0, PChar('Max zoom reached.'), PChar('The end'), MB_ICONWARNING);
          Shape1.Hide;
          Exit;
        end
        else
        begin
          cxmin := QDInterp(cxminabs, cxmaxabs, x1, MandelbrotImage.Width);
          cxmax := QDInterp(cxminabs, cxmaxabs, x2, MandelbrotImage.Width);
          cymin := QDInterp(cyminabs, cymaxabs, y1, MandelbrotImage.Height);
          cymax := QDInterp(cyminabs, cymaxabs, y2, MandelbrotImage.Height);
          UpdateInfo();
        end;
      end;
    end;
    mbRight:
    begin
      jcx := QDInterp(cxminabs, cxmaxabs, X, MandelbrotImage.Width);
      jcy := QDInterp(cyminabs, cymaxabs, Y, MandelbrotImage.Height);
      zoom := QDFromDouble(1.0);
      MoveX := QDFromDouble(0.0);
      MoveY := QDFromDouble(0.0);
      JuliaSync := True;
      Form1.MouseDownFromMandelbrot := True;
      RadioGroup1.ItemIndex := 1;
      ixmax := JuliaImage.Width;
      iymax := JuliaImage.Height;
      UpdateInfo();
      PushZoomHistory;
      BitBtn2Click(nil);
    end;
  end;
end;

procedure TForm1.MandelbrotImageMouseMove(Sender: TObject; Shift: TShiftState;
  X, Y: integer);
var
  divergence: string;
  iterCount, maxIter: integer;
  curCx, curCy: TQDouble;
begin
  if saving or (not ThreadsDone) then exit;
  if (QDToDouble(QDSub(cxmaxabs, cxminabs)) = 0.0) or
    (QDToDouble(QDSub(cymaxabs, cyminabs)) = 0.0) then
    exit;

  maxIter := StrToIntDef(Edit1.Text, 200);
  if maxIter <= 0 then maxIter := 1;

  if (X >= 0) and (X < MandelbrotImage.Width) and (Y >= 0) and
    (Y < MandelbrotImage.Height) then
  begin
    curCx := QDInterp(cxminabs, cxmaxabs, X, MandelbrotImage.Width);
    curCy := QDInterp(cyminabs, cymaxabs, Y, MandelbrotImage.Height);
    iterCount := CalcMandelbrotIterations (curCx, curCy, maxIter, Formula.ItemIndex);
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
  if (x2 = x1) then Inc(x2);
  if (y2 = y1) then Inc(y2);
  if (x2 <= 0) then x2 := 1;
  if (y2 <= 0) then y2 := 1;

  if Shift = [ssShift, ssLeft] then
  begin
    AdjustZoomBoxAspect(x1, y1, x2, y2, MandelbrotImage.Width, MandelbrotImage.Height);
    cxmin := QDInterp(cxminabs, cxmaxabs, x1, MandelbrotImage.Width);
    cxmax := QDInterp(cxminabs, cxmaxabs, x2, MandelbrotImage.Width);
    cymin := QDInterp(cyminabs, cymaxabs, y1, MandelbrotImage.Height);
    cymax := QDInterp(cyminabs, cymaxabs, y2, MandelbrotImage.Height);
    UpdateInfo();
    Shape1.Left := Min(x1, x2);
    Shape1.Top := Min(y1, y2);
    Shape1.Width := Abs(x2 - x1);
    Shape1.Height := Abs(y2 - y1);
  end
  else
  begin
    acxmin := QDInterp(cxminabs, cxmaxabs, x1, MandelbrotImage.Width);
    acxmax := QDInterp(cxminabs, cxmaxabs, x2, MandelbrotImage.Width);
    acymin := QDInterp(cyminabs, cymaxabs, y1, MandelbrotImage.Height);
    acymax := QDInterp(cyminabs, cymaxabs, y2, MandelbrotImage.Height);
    UpdateInfo();
    UpdateInfoNonCommitted(acxmin, acxmax, acymin, acymax);
  end;
end;

procedure TForm1.MandelbrotImageMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  tmp: TQDouble;
begin
  if saving or (not ThreadsDone) then exit;
  if (Button = mbLeft) and (Shift = [ssShift]) then
  begin
    Shape1.Hide;
    if QDToDouble(cxmin) > QDToDouble(cxmax) then
    begin
      tmp := cxmin;
      cxmin := cxmax;
      cxmax := tmp;
    end;
    if QDToDouble(cymin) > QDToDouble(cymax) then
    begin
      tmp := cymin;
      cymin := cymax;
      cymax := tmp;
    end;

    cxminabs := cxmin;
    cxmaxabs := cxmax;
    cyminabs := cymin;
    cymaxabs := cymax;

    if (QDToDouble(QDSub(cxmaxabs, cxminabs)) = 0.0) or
      (QDToDouble(QDSub(cymaxabs, cyminabs)) = 0.0) then
    begin
      MessageBox(0, PChar('Max zoom reached.'), PChar('The end'), MB_ICONWARNING);
      Exit;
    end;

    if (Abs(x2 - x1) > 2) and (Abs(y2 - y1) > 2) and MandelbrotDrawed then
    begin
      if ExceedsSelectedGPUZoomLimit(QDToDouble(QDSub(cxmax, cxmin)) /
        Max(1, ixmax), QDToDouble(QDSub(cymax, cymin)) / Max(1, iymax)) then
      begin
        // Restore previous viewport so coordinates stay untouched
        cxmin := ZoomHistory[ZoomHistoryIndex].cxmin;
        cxmax := ZoomHistory[ZoomHistoryIndex].cxmax;
        cymin := ZoomHistory[ZoomHistoryIndex].cymin;
        cymax := ZoomHistory[ZoomHistoryIndex].cymax;
        cxminabs := cxmin;
        cxmaxabs := cxmax;
        cyminabs := cymin;
        cymaxabs := cymax;
        UpdateInfo();
        Exit;
      end;
      MZoom := MZoom * Min(ixmax / Abs(x2 - x1), iymax / Abs(y2 - y1));
      UpdateInfo();
      PushZoomHistory;
      BitBtn2Click(nil);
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
  Shift: TShiftState; X, Y: integer);
begin
  if saving or (not ThreadsDone) then exit;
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

procedure TForm1.JuliaImageMouseMove(Sender: TObject; Shift: TShiftState; X, Y: integer);
var
  divergence: string;
  iterCount, maxIter: integer;
  curZxQD, curZyQD: TQDouble;
  stepXQD, stepYQD: TQDouble;
  zoomVal: double;
begin
  if saving or (not ThreadsDone) then exit;
  jx2 := X;
  jy2 := Y;
  if (jx2 > ixmax) then jx2 := ixmax;
  if (jy2 > iymax) then jy2 := iymax;
  if (jx2 = jx1) then Inc(jx2);
  if (jy2 = jy1) then Inc(jy2);
  if (jx2 <= 0) then jx2 := 1;
  if (jy2 <= 0) then jy2 := 1;

  maxIter := StrToIntDef(Edit1.Text, 200);
  if maxIter <= 0 then maxIter := 1;

  if (X >= 0) and (X < JuliaImage.Width) and (Y >= 0) and
    (Y < JuliaImage.Height) and (ixmax > 0) and (iymax > 0) then
  begin
    zoomVal := QDToDouble(zoom);
    if zoomVal = 0.0 then zoomVal := 1.0;
    stepXQD := QDDivDouble(QDFromDouble(4.0), zoomVal * ixmax);
    stepYQD := QDDivDouble(QDFromDouble(4.0), zoomVal * iymax);
    curZxQD := QDAdd(moveX, QDMulDouble(stepXQD, X - ixmax * 0.5));
    curZyQD := QDAdd(moveY, QDMulDouble(stepYQD, Y - iymax * 0.5));

    iterCount := CalcJuliaIterations(curZxQD, curZyQD, jcx, jcy,
      maxIter, Formula.ItemIndex);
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
  Shift: TShiftState; X, Y: integer);
var
  scaleX, scaleY, zoomFactor: double;
  stepXQD, stepYQD: TQDouble;
begin
  if saving or (not ThreadsDone) then exit;
  case Button of
    mbleft:
    begin
      if Shift = [ssShift] then
      begin
        if ((Abs(jx2 - jx1) > 10) and (Abs(jy2 - jy1) > 10)) then
        begin
          if QDToDouble(zoom) = 0.0 then
            zoom := QDFromDouble(1.0);

          // Compute step size in full 256-bit TQDouble: (4.0 / zoom) / ixmax
          stepXQD := QDDivDouble(QDDivDouble(QDFromDouble(4.0),
            QDToDouble(zoom)), ixmax);
          stepYQD := QDDivDouble(QDDivDouble(QDFromDouble(4.0),
            QDToDouble(zoom)), iymax);

          re_left := QDAdd(MoveX, QDMulDouble(stepXQD, Min(jx1, jx2) - ixmax * 0.5));
          im_top := QDAdd(MoveY, QDMulDouble(stepYQD, Min(jy1, jy2) - iymax * 0.5));
          re_right := QDAdd(MoveX, QDMulDouble(stepXQD, Max(jx1, jx2) - ixmax * 0.5));
          im_bottom := QDAdd(MoveY, QDMulDouble(stepYQD, Max(jy1, jy2) - iymax * 0.5));
          scaleX := ixmax / Abs(jx2 - jx1);
          scaleY := iymax / Abs(jy2 - jy1);
          zoomFactor := Min(scaleX, scaleY) * 0.95;

          if ExceedsSelectedGPUZoomLimit(4.0 / (QDToDouble(zoom) *
            zoomFactor * Max(1, ixmax)), 4.0 / (QDToDouble(zoom) *
            zoomFactor * Max(1, iymax))) then
          begin
            Shape1.Hide;
            Exit;
          end;

          MoveX := QDDivDouble(QDAdd(re_left, re_right), 2.0);
          MoveY := QDDivDouble(QDAdd(im_top, im_bottom), 2.0);

          // Multiply existing 256-bit zoom by zoomFactor (preserves full 212-bit precision!)
          zoom := QDMulDouble(zoom, zoomFactor);

          UpdateInfo();
          PushZoomHistory;
          BitBtn2Click(nil);
        end;
        Shape1.Hide;
      end;
    end;
    mbRight:
    begin
      if Form1.MouseDownFromMandelbrot then
      begin
        Form1.MouseDownFromMandelbrot := False;
      end
      else
      begin
        JuliaSync := False;
        RadioGroup1.ItemIndex := 0;
        MiniMapLastFormula := -1;
        UpdateInfo();
        PushZoomHistory;
        if MandelbrotDrawed then
        begin
          JuliaImage.Hide;
          MandelbrotImage.Show;
          BitBtn2Click(nil); // Re-render Mandelbrot with current Formula.ItemIndex
        end
        else
          BitBtn2Click(nil);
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

procedure TForm1.PaletteCycleBtnClick(Sender: TObject);
begin
  if not ThreadsDone then Exit;

  PaletteCycleTimer.Enabled := not PaletteCycleTimer.Enabled;
  if PaletteCycleTimer.Enabled then
  begin
    PaletteCycleBtn.Caption := 'Pause';
    PaletteCycleBtn.Font.Color := clBlue;
  end
  else
  begin
    PaletteCycleBtn.Caption := 'Cycle';
    PaletteCycleBtn.Font.Color := clDefault;
    UpdateMiniMap; // Sync Mini-Map once when paused
  end;
end;

procedure TForm1.PaletteCycleTimerTimer(Sender: TObject);
begin
  if (not ThreadsDone) or Saving then
  begin
    PaletteCycleTimer.Enabled := False;
    PaletteCycleBtn.Caption := 'Cycle';
    PaletteCycleBtn.Font.Color := clDefault;
    Exit;
  end;

  // Advance palette phase seamlessly (0..255 wrap-around)
  PaletteTrackBar.Position := (PaletteTrackBar.Position + 1) mod 256;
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
  UpdateMiniMap;
end;



procedure TForm1.SaveDialog1TypeChange(Sender: TObject);
begin
  case SaveDialog1.FilterIndex of
    1: SaveDialog1.DefaultExt := 'bmp';
    2: SaveDialog1.DefaultExt := 'jpg';
    3: SaveDialog1.DefaultExt := 'png';
    else
      SaveDialog1.DefaultExt := 'png';
  end;
end;

procedure TForm1.SmoothColorCheckBoxChange(Sender: TObject);
begin
  BaseColorsDirty := True;
  RecolorActiveFractal;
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
  pct: double;
  engineTag: string;
begin
  if (EngineSelection.ItemIndex > 0) and Assigned(OpenCLEngine) and
    OpenCLEngine.Available then
    engineTag := '[GPU] '
  else
    engineTag := '[CPU] ';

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
          JuliaProgress[i].Hint :=
            'Thread #' + IntToStr(i + 1) + ' chunk progress: ' + IntToStr(pos) + '%';
        end;
      end;

      StopTime := now;
      pct := (doneRows * 100.0) / totalRows;
      Label31.Font.Color := clWhite;
      Label31.Caption := '  ' + engineTag + 'Rendering Julia set: ' +
        FloatToStrF(pct, ffNumber, 3, 2) + '%; Time: ' +
        FormatDateTime('h"h "n"m "s"s"', Form1.StopTime - Form1.StartTime) + '  ';
      ProgressBar1.Hint := Trim(Label31.Caption);
      Label31.BringToFront;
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
          MandelProgress[i].Hint :=
            'Thread #' + IntToStr(i + 1) + ' chunk progress: ' + IntToStr(pos) + '%';
        end;
      end;

      StopTime := now;
      pct := (doneRows * 100.0) / totalRows;
      Label31.Font.Color := clWhite;
      Label31.Caption := '  ' + engineTag + 'Rendering Mandelbrot set: ' +
        FloatToStrF(pct, ffNumber, 3, 2) + '%; Time: ' +
        FormatDateTime('h"h "n"m "s"s"', Form1.StopTime - Form1.StartTime) + '  ';
      ProgressBar2.Hint := Trim(Label31.Caption);
      Label31.BringToFront;
    end;
  end;
end;


procedure TForm1.UndoZoom(Sender: TObject);
begin
  UndoZoom;
end;



procedure TForm1.UpDown1ChangingEx(Sender: TObject; var AllowChange: boolean;
  NewValue: smallint; Direction: TUpDownDirection);
const
  clOrange: TColor = $00A5FF;
var
  i: integer;
begin
  i := StrToInt(Label32.Caption);

  case Direction of
    updUp: Inc(i);
    updDown: Dec(i);
  end;
  if (i < 1) then i := 1;
  if (i > SysMaxSaveZoom) then i := SysMaxSaveZoom;
  ASaveZoom := i;
  Label32.Caption := i.ToString;

  if i <= (SysMaxSaveZoom div 3) then
  begin
    Label32.Font.Color := clGreen;
    Label35.Font.Color := clGreen;
  end
  else if i <= ((SysMaxSaveZoom * 2) div 3) then
  begin
    Label32.Font.Color := clOrange;
    Label35.Font.Color := clOrange;
  end
  else
  begin
    Label32.Font.Color := clRed;
    Label35.Font.Color := clRed;
  end;
end;

function TForm1.ShouldHighlightFilament(x, y: integer): boolean;
var
  w, h, maxIt, idx, iL, iR, iU, iD, grad: integer;
begin
  w := IterBufWidth;
  h := IterBufHeight;
  maxIt := IterBufMaxIter;
  if (x <= 1) or (x >= w - 2) or (y <= 1) or (y >= h - 2) then
    Exit(False);

  idx := y * w + x;
  iL := IterBuffer[idx - 1];
  iR := IterBuffer[idx + 1];
  iU := IterBuffer[idx - w];
  iD := IterBuffer[idx + w];

  // 1. Exclude pixels touching the main cardioid or any interior bulb
  if (iL >= maxIt) or (iR >= maxIt) or (iU >= maxIt) or (iD >= maxIt) or
    (IterBuffer[idx - w - 1] >= maxIt) or (IterBuffer[idx - w + 1] >= maxIt) or
    (IterBuffer[idx + w - 1] >= maxIt) or (IterBuffer[idx + w + 1] >= maxIt) then
    Exit(False);

  // 2. Exclude dense, chaotic boundary agglomeration where iterations jump wildly
  grad := Abs(iR - iL) + Abs(iD - iU);
  if grad > 24 then
    Exit(False);

  Result := True;
end;

procedure TForm1.RecolorActiveFractal;
var
  LUT: TBGRPalette;
  Bmp: TBitmap;
  x, y, idx: integer;
  rowPtr: PBGR;
  useSmooth: boolean;
begin
  if RadioGroup2.ItemIndex >= 0 then
    Form1.Pallette := RadioGroup2.ItemIndex + 1;

  if not ThreadsDone then Exit;

  if (IterBufWidth <= 0) or (IterBufHeight <= 0) or
    (Length(IterBuffer) <> IterBufWidth * IterBufHeight) or
    (IterBufIsMandelbrot <> (RadioGroup1.ItemIndex = 0)) then
  begin
    if MandelbrotDrawed or (RadioGroup1.ItemIndex = 1) then
      BitBtn2Click(nil);
    Exit;
  end;

  Bmp := TBitmap.Create;
  try
    Bmp.SetSize(IterBufWidth, IterBufHeight);
    Bmp.PixelFormat := pf24bit; // MUST be set AFTER SetSize in Lazarus LCL!

    if (not BaseColorsDirty) and (Length(BaseColorBuffer) = IterBufWidth *
      IterBufHeight) then
    begin
      // Preserve 3x3 SSAA base pixels when only DEM or FilamentColor changed
      for y := 0 to IterBufHeight - 1 do
      begin
        rowPtr := PBGR(Bmp.ScanLine[y]);
        Move(BaseColorBuffer[y * IterBufWidth], rowPtr[0], IterBufWidth * SizeOf(TBGR));
      end;
    end
    else
    begin
      // Rebuild from cached 1x smooth/stepped iteration buffers when palette/density/smoothing changed
      LUT := BuildPaletteLUT(IterBufMaxIter, Form1.Pallette,
        PaletteTrackBar.Position, (DensityTrackBar.Max +
        DensityTrackBar.Min - DensityTrackBar.Position) / 10.0);
      useSmooth := SmoothColorCheckBox.Checked and
        (Length(SmoothIterBuffer) = Length(IterBuffer));

      idx := 0;
      for y := 0 to IterBufHeight - 1 do
      begin
        rowPtr := PBGR(Bmp.ScanLine[y]);
        for x := 0 to IterBufWidth - 1 do
        begin
          if useSmooth then
            rowPtr[x] := LookupSmoothLUT(LUT, SmoothIterBuffer[idx], IterBufMaxIter)
          else
            rowPtr[x] := LookupSmoothLUT(LUT, IterBuffer[idx], IterBufMaxIter);
          Inc(idx);
        end;
      end;
    end;

    ApplyDEMOverlayToBitmap(Bmp);

    if IterBufIsMandelbrot then
    begin
      MandelbrotImage.Picture.Bitmap.Assign(Bmp);
      MandelbrotImage.Invalidate;
    end
    else
    begin
      JuliaImage.Picture.Bitmap.Assign(Bmp);
      JuliaImage.Invalidate;
    end;
  finally
    Bmp.Free;
  end;
  MiniMapPaintBox.BringToFront;
  UpdateMiniMap;

end;



procedure TForm1.RadioGroup2SelectionChanged(Sender: TObject);
begin
  if RadioGroup2.ItemIndex >= 0 then
    Form1.Pallette := RadioGroup2.ItemIndex + 1;
  BaseColorsDirty := True;
  RecolorActiveFractal;
end;

procedure TForm1.RedoZoom(Sender: TObject);
begin
  RedoZoom;
end;


procedure TForm1.PaletteTrackBarChange(Sender: TObject);
begin
  BaseColorsDirty := True;
  RecolorActiveFractal;
end;

function TForm1.TryRenderOnGPU(targetW, targetH: int64): boolean;
var
  maxIter, x, y, idx, subIdx, k, subIter, gpuIdx: integer;
  stepW, stepH, baseStartRe, baseStartIm, zoomVal, halfW, halfH: double;
  refFlat: array of double;
  gpuOK, useDEM, useSSAA: boolean;
  cxQD, cyQD, stepXQD, stepYQD, subCxQD, subCyQD: TQDouble;
  zxQD, zyQD, zx2QD, zy2QD: TQDouble;
  LUT: TBGRPalette;
  rowPtr: PBGR;
  curCol: TBGR;
  sumR, sumG, sumB: integer;
  isEdge: boolean;
begin
  Result := False;
  if EngineSelection.ItemIndex <= 0 then Exit;
  if (not Assigned(OpenCLEngine)) or (not OpenCLEngine.Available) then Exit;
  if (targetW <= 0) or (targetH <= 0) then Exit;

  if (OpenCLEngine.GPUCount > 1) and (EngineSelection.ItemIndex =
    EngineSelection.Items.Count - 1) then
    gpuIdx := -1
  else
    gpuIdx := EngineSelection.ItemIndex - 1;

  maxIter := StrToIntDef(Form1.Edit1.Text, 200);
  useDEM := Form1.DEMCheckBox.Checked;

  IterBufWidth := targetW;
  IterBufHeight := targetH;
  IterBufMaxIter := maxIter;
  IterBufIsMandelbrot := (RadioGroup1.ItemIndex = 0);
  DEMHasValidData := useDEM;
  SetLength(IterBuffer, targetW * targetH);
  SetLength(SmoothIterBuffer, targetW * targetH);
  SetLength(DEMFactorBuffer, targetW * targetH);

  if PerturbData.Active and (PerturbData.MaxRefIter >= 0) then
  begin
    SetLength(refFlat, (PerturbData.MaxRefIter + 1) * 2);
    for k := 0 to PerturbData.MaxRefIter do
    begin
      refFlat[k * 2] := PerturbData.RefOrbit[k].re;
      refFlat[k * 2 + 1] := PerturbData.RefOrbit[k].im;
    end;
  end
  else
    SetLength(refFlat, 0);


  if RadioGroup1.ItemIndex = 0 then
  begin
    useSSAA := Form1.MSSAACheckBox.Checked;
    stepW := QDToDouble(QDSub(Form1.cxmax, Form1.cxmin)) / targetW;
    stepH := QDToDouble(QDSub(Form1.cymax, Form1.cymin)) / targetH;
    if ExceedsSelectedGPUZoomLimit(stepW, stepH) then
    begin
      EngineSelection.ItemIndex := 0;
      UpdateFormTitle;
      Exit(False);
    end;
    if PerturbData.Active then
    begin
      baseStartRe := QDToDouble(QDSub(Form1.cxmin, PerturbData.RefC_Re));
      baseStartIm := QDToDouble(QDSub(Form1.cymin, PerturbData.RefC_Im));
    end
    else
    begin
      baseStartRe := QDToDouble(Form1.cxmin);
      baseStartIm := QDToDouble(Form1.cymin);
    end;

    gpuOK := OpenCLEngine.RenderMandelbrotGPU(gpuIdx, Formula.ItemIndex,
      targetW, targetH, maxIter, PerturbData.Active, useDEM, baseStartRe,
      baseStartIm, stepW, stepH, refFlat, PerturbData.MaxRefIter,
      PerturbData.SkipIter, PerturbData.SkipA.re, PerturbData.SkipA.im,
      PerturbData.SkipB.re, PerturbData.SkipB.im, PerturbData.SkipC.re,
      PerturbData.SkipC.im, IterBuffer, SmoothIterBuffer, DEMFactorBuffer);
  end
  else
  begin
    useSSAA := Form1.JSSAACheckBox1.Checked;
    zoomVal := QDToDouble(Form1.zoom);
    if zoomVal = 0.0 then zoomVal := 1.0;
    halfW := targetW * 0.5;
    halfH := targetH * 0.5;
    stepW := 4.0 / (zoomVal * targetW);
    stepH := 4.0 / (zoomVal * targetH);
    if ExceedsSelectedGPUZoomLimit(stepW, stepH) then
    begin
      EngineSelection.ItemIndex := 0;
      UpdateFormTitle;
      Exit(False);
    end;
    if PerturbData.Active then
    begin
      baseStartRe := QDToDouble(QDSub(Form1.moveX, PerturbData.RefC_Re)) - halfW * stepW;
      baseStartIm := QDToDouble(QDSub(Form1.moveY, PerturbData.RefC_Im)) - halfH * stepH;
    end
    else
    begin
      baseStartRe := QDToDouble(Form1.moveX) - halfW * stepW;
      baseStartIm := QDToDouble(Form1.moveY) - halfH * stepH;
    end;

    gpuOK := OpenCLEngine.RenderJuliaGPU(gpuIdx, Formula.ItemIndex,
      targetW, targetH, maxIter, PerturbData.Active, useDEM,
      QDToDouble(Form1.jcx), QDToDouble(Form1.jcy), baseStartRe,
      baseStartIm, stepW, stepH, refFlat, PerturbData.MaxRefIter,
      PerturbData.SkipIter, PerturbData.SkipA.re, PerturbData.SkipA.im,
      PerturbData.SkipB.re, PerturbData.SkipB.im, PerturbData.SkipC.re,
      PerturbData.SkipC.im, IterBuffer, SmoothIterBuffer, DEMFactorBuffer);
  end;

  if not gpuOK then Exit;

  if PerturbData.Active then
  begin
    if RadioGroup1.ItemIndex = 0 then
    begin
      stepXQD := QDDivDouble(QDSub(Form1.cxmax, Form1.cxmin), targetW);
      stepYQD := QDDivDouble(QDSub(Form1.cymax, Form1.cymin), targetH);
      for y := 0 to targetH - 1 do
      begin
        idx := y * targetW;
        for x := 0 to targetW - 1 do
        begin
          if IterBuffer[idx] < 0 then
          begin
            cxQD := QDAdd(Form1.cxmin, QDMulDouble(stepXQD, x));
            cyQD := QDAdd(Form1.cymin, QDMulDouble(stepYQD, y));
            zxQD := QDFromDouble(0.0);
            zyQD := QDFromDouble(0.0);
            zx2QD := QDFromDouble(0.0);
            zy2QD := QDFromDouble(0.0);
            subIter := 0;
            while (subIter < maxIter) and ((zx2QD.x0 + zy2QD.x0) < 256.0) do
            begin
              zyQD := QDAdd(QDMulDouble(QDMul(zxQD, zyQD), 2.0), cyQD);
              zxQD := QDAdd(QDSub(zx2QD, zy2QD), cxQD);
              zx2QD := QDSqr(zxQD);
              zy2QD := QDSqr(zyQD);
              Inc(subIter);
            end;
            IterBuffer[idx] := subIter;
            SmoothIterBuffer[idx] :=
              ComputeSmoothIter(subIter, maxIter, zx2QD.x0 + zy2QD.x0);
            DEMFactorBuffer[idx] := 1.0;
          end;
          Inc(idx);
        end;
      end;
    end
    else
    begin
      zoomVal := QDToDouble(Form1.zoom);
      if zoomVal = 0.0 then zoomVal := 1.0;
      stepXQD := QDDivDouble(QDDivDouble(QDFromDouble(4.0), zoomVal), targetW);
      stepYQD := QDDivDouble(QDDivDouble(QDFromDouble(4.0), zoomVal), targetH);
      for y := 0 to targetH - 1 do
      begin
        idx := y * targetW;
        for x := 0 to targetW - 1 do
        begin
          if IterBuffer[idx] < 0 then
          begin
            zxQD := QDAdd(Form1.moveX, QDMulDouble(stepXQD, x - targetW * 0.5));
            zyQD := QDAdd(Form1.moveY, QDMulDouble(stepYQD, y - targetH * 0.5));
            zx2QD := QDSqr(zxQD);
            zy2QD := QDSqr(zyQD);
            subIter := 0;
            while (subIter < maxIter) and ((zx2QD.x0 + zy2QD.x0) < 256.0) do
            begin
              zyQD := QDAdd(QDMulDouble(QDMul(zxQD, zyQD), 2.0), Form1.jcy);
              zxQD := QDAdd(QDSub(zx2QD, zy2QD), Form1.jcx);
              zx2QD := QDSqr(zxQD);
              zy2QD := QDSqr(zyQD);
              Inc(subIter);
            end;
            IterBuffer[idx] := subIter;
            SmoothIterBuffer[idx] :=
              ComputeSmoothIter(subIter, maxIter, zx2QD.x0 + zy2QD.x0);
            DEMFactorBuffer[idx] := 1.0;
          end;
          Inc(idx);
        end;
      end;
    end;
  end;

  LUT := BuildPaletteLUT(maxIter, Form1.Pallette, Form1.PaletteTrackBar.Position,
    (Form1.DensityTrackBar.Max + Form1.DensityTrackBar.Min -
    Form1.DensityTrackBar.Position) / 10.0);

  idx := 0;
  for y := 0 to targetH - 1 do
  begin
    rowPtr := Form1.RowPointers[y];
    for x := 0 to targetW - 1 do
    begin
      if Form1.SmoothColorCheckBox.Checked then
        rowPtr[x] := LookupSmoothLUT(LUT, SmoothIterBuffer[idx], maxIter)
      else
        rowPtr[x] := LookupSmoothLUT(LUT, IterBuffer[idx], maxIter);
      Inc(idx);
    end;
  end;

  if useSSAA and (not PerturbData.Active) then
  begin
    for y := 1 to targetH - 2 do
    begin
      rowPtr := Form1.RowPointers[y];
      idx := y * targetW + 1;
      for x := 1 to targetW - 2 do
      begin
        subIter := IterBuffer[idx];
        isEdge := (Abs(subIter - IterBuffer[idx - 1]) >= 2) or
          (Abs(subIter - IterBuffer[idx + 1]) >= 2) or
          (Abs(subIter - IterBuffer[idx - targetW]) >= 2) or
          (Abs(subIter - IterBuffer[idx + targetW]) >= 2);
        if isEdge then
        begin
          sumR := 0;
          sumG := 0;
          sumB := 0;
          for k := 0 to 2 do
            for subIdx := 0 to 2 do
            begin
              if RadioGroup1.ItemIndex = 0 then
              begin
                subCxQD := QDAdd(Form1.cxmin,
                  QDMulDouble(QDDivDouble(QDSub(Form1.cxmax, Form1.cxmin), targetW),
                  x + (2 * subIdx + 1) / 6.0));
                subCyQD := QDAdd(Form1.cymin,
                  QDMulDouble(QDDivDouble(QDSub(Form1.cymax, Form1.cymin), targetH),
                  y + (2 * k + 1) / 6.0));
                subIter := CalcMandelbrotIterations(subCxQD, subCyQD,
                  maxIter, Formula.ItemIndex);
              end
              else
              begin
                zoomVal := QDToDouble(Form1.zoom);
                if zoomVal = 0.0 then zoomVal := 1.0;
                subCxQD := QDAdd(Form1.moveX,
                  QDMulDouble(QDDivDouble(QDDivDouble(QDFromDouble(4.0), zoomVal),
                  targetW), (x + (2 * subIdx + 1) / 6.0) - targetW * 0.5));
                subCyQD := QDAdd(Form1.moveY,
                  QDMulDouble(QDDivDouble(QDDivDouble(QDFromDouble(4.0), zoomVal),
                  targetH), (y + (2 * k + 1) / 6.0) - targetH * 0.5));
                subIter := CalcJuliaIterations(subCxQD, subCyQD,
                  Form1.jcx, Form1.jcy, maxIter, Formula.ItemIndex);
              end;
              curCol := LookupSmoothLUT(LUT, subIter, maxIter);
              Inc(sumR, curCol.R);
              Inc(sumG, curCol.G);
              Inc(sumB, curCol.B);
            end;
          rowPtr[x].R := byte(sumR div 9);
          rowPtr[x].G := byte(sumG div 9);
          rowPtr[x].B := byte(sumB div 9);
        end;
        Inc(idx);
      end;
    end;
  end;

  CompletedRows := targetH;
  Timer1Timer(nil);
  ActiveRenderThreads := 1;
  OnRenderThreadDone;
  Result := True;
end;

procedure TForm1.UpdateFormTitle;
var
  selText: string;
begin
  if (EngineSelection.ItemIndex > 0) and Assigned(OpenCLEngine) and
    OpenCLEngine.Available then
  begin
    selText := EngineSelection.Items[EngineSelection.ItemIndex];
    Caption := Format('Fractals [%s] | %.1f GB RAM (Max Save Zoom: x%d)',
      [selText, SysTotalRAMBytes / 1073741824.0, SysMaxSaveZoom]);
  end
  else if Assigned(OpenCLEngine) and (not OpenCLEngine.Available) then
    Caption := Format('Fractals [%d CPU threads | %s] | %.1f GB RAM (Max Save Zoom: x%d)',
      [CPU, OpenCLEngine.LastError, SysTotalRAMBytes / 1073741824.0, SysMaxSaveZoom])
  else
    Caption := Format(
      'Fractals [%d CPU threads] | %d-bit | %.1f GB RAM (Max Save Zoom: x%d)',
      [CPU, SizeOf(Pointer) * 8, SysTotalRAMBytes / 1073741824.0, SysMaxSaveZoom]);
end;


procedure TForm1.EngineSelectionChange(Sender: TObject);
begin
  UpdateFormTitle;
end;

function TForm1.ExceedsSelectedGPUZoomLimit(const nextStepW, nextStepH: double): boolean;
const
  FP32_MIN_STEP = 1.0e-7; // ~7 decimal digits limit of 32-bit float
var
  gpuIdx: integer;
begin
  Result := False;
  if EngineSelection.ItemIndex <= 0 then Exit; // CPU supports up to ~1e60
  if (not Assigned(OpenCLEngine)) or (not OpenCLEngine.Available) then Exit;

  if (OpenCLEngine.GPUCount > 1) and (EngineSelection.ItemIndex =
    EngineSelection.Items.Count - 1) then
    gpuIdx := -1
  else
    gpuIdx := EngineSelection.ItemIndex - 1;

  if OpenCLEngine.UsesFP32Only(gpuIdx) and
    ((Abs(nextStepW) < FP32_MIN_STEP) or (Abs(nextStepH) < FP32_MIN_STEP)) then
  begin
    MessageBox(0,
      PChar('Maximum zoom reached for the selected 32-bit GPU (' +
      EngineSelection.Items[EngineSelection.ItemIndex] + ').' +
      LineEnding + 'Switch Engine Selection to CPU (or an fp64 GPU) to zoom deeper.'),
      PChar('GPU Precision Limit Reached'), MB_ICONWARNING);
    Result := True;
  end;
end;

procedure TForm1.BitBtn2Click(Sender: TObject);
var
  i: integer;
  MP: TMInitParam;
  JP: TJInitParam;
  targetW, targetH: int64;
  pixelW: double;
begin
  CleanupThreads;

  StartTime := now;
  DisableAllControls;
  ThreadsDone := False;
  if (Sender <> nil) then
  begin
    if not JuliaSync then
      UpdateDefaultParameters()
    else
    begin
      zoom := QDFromDouble(1.0);
      moveX := QDFromDouble(0.0);
      moveY := QDFromDouble(0.0);
    end;
    UpdateInfo();
    PushZoomHistory;
  end;

  if RadioGroup2.ItemIndex >= 0 then
    Form1.Pallette := RadioGroup2.ItemIndex + 1;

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
  RenderBitmap.SetSize(targetW, targetH);
  RenderBitmap.PixelFormat := pf24bit;

  SetLength(RowPointers, targetH);
  for i := 0 to targetH - 1 do
    RowPointers[i] := PBGR(RenderBitmap.ScanLine[i]);

  if not Form1.Saving then
  begin
    IterBufWidth := targetW;
    IterBufHeight := targetH;
    IterBufMaxIter := StrToIntDef(Form1.Edit1.Text, 200);
    IterBufIsMandelbrot := (RadioGroup1.ItemIndex = 0);
    DEMHasValidData := Form1.DEMCheckBox.Checked;
    SetLength(IterBuffer, targetW * targetH);
    SetLength(SmoothIterBuffer, targetW * targetH);
    SetLength(DEMFactorBuffer, targetW * targetH);
  end;

  case RadioGroup1.ItemIndex of
    1:
    begin
      Label31.Caption := 'Rendering Julia set: 0%';
      Form1.ProgressBar1.Max := targetH;
      Form1.ProgressBar1.Position := 0;
      for i := 0 to CPU - 1 do
        JuliaProgress[i].Position := 0;

      TimerSet := tsJulia;
      JP.CPU := Form1.CPU;
      JP.FormulaType := Formula.ItemIndex;
      JP.SaveZoom := Form1.ASaveZoom;
      JP.jcx := Form1.jcx;
      JP.jcy := Form1.jcy;
      JP.zoom := Form1.zoom;
      JP.MoveX := Form1.moveX;
      JP.MoveY := Form1.moveY;
      JP.jmaxiterations := StrToIntDef(Form1.Edit1.Text, 200);
      JP.Pallette := Form1.Pallette;
      JP.PhaseOffset := Form1.PaletteTrackBar.Position;
      JP.SSAA := Form1.JSSAACheckBox1.Checked;
      JP.DEM := Form1.DEMCheckBox.Checked;
      JP.SmoothColor := Form1.SmoothColorCheckBox.Checked;
      JP.ColorDensity := (Form1.DensityTrackBar.Max + Form1.DensityTrackBar.Min -
        Form1.DensityTrackBar.Position) / 10.0;
      JP.Fixmax := targetW;
      JP.Fiymax := targetH;

      if (Formula.ItemIndex = 0) and (targetW > 0) and
        (Abs(4.0 / (QDToDouble(Form1.zoom) * targetW)) < 1e-12) then
        BuildJuliaPerturbationData(Form1.moveX, Form1.moveY, Form1.jcx,
          Form1.jcy, QDToDouble(Form1.zoom), JP.jmaxiterations, PerturbData)
      else
        PerturbData.Active := False;

      if (EngineSelection.ItemIndex > 0) and Assigned(OpenCLEngine) and
        OpenCLEngine.Available then
        Form1.ProgressBar1.Style := pbstMarquee
      else
        Form1.ProgressBar1.Style := pbstNormal;
      Form1.ProgressBar1.Repaint;

      if TryRenderOnGPU(targetW, targetH) then Exit;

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
      MP.FormulaType := Formula.ItemIndex;
      MP.Fcxmax := Form1.cxmax;
      MP.Fcxmin := Form1.cxmin;
      MP.Fcymax := Form1.cymax;
      MP.Fcymin := Form1.cymin;
      MP.MaxIterations := StrToIntDef(Form1.Edit1.Text, 200);
      MP.SaveZoom := Form1.ASaveZoom;
      MP.Pallette := Form1.Pallette;
      MP.PhaseOffset := Form1.PaletteTrackBar.Position;
      MP.SSAA := Form1.MSSAACheckBox.Checked;
      MP.DEM := Form1.DEMCheckBox.Checked;
      MP.SmoothColor := Form1.SmoothColorCheckBox.Checked;
      MP.ColorDensity := (Form1.DensityTrackBar.Max + Form1.DensityTrackBar.Min -
        Form1.DensityTrackBar.Position) / 10.0;
      MP.Fixmax := targetW;
      MP.Fiymax := targetH;

      if targetW > 0 then
        pixelW := Abs(QDToDouble(QDSub(Form1.cxmax, Form1.cxmin))) / targetW
      else
        pixelW := 1.0;

      if (Formula.ItemIndex = 0) and (pixelW < 1e-13) then
        BuildMandelbrotPerturbationData(Form1.cxmin, Form1.cxmax,
          Form1.cymin, Form1.cymax, MP.MaxIterations, PerturbData)
      else
        PerturbData.Active := False;

      if (EngineSelection.ItemIndex > 0) and Assigned(OpenCLEngine) and
        OpenCLEngine.Available then
        Form1.ProgressBar2.Style := pbstMarquee
      else
        Form1.ProgressBar2.Style := pbstNormal;
      Form1.ProgressBar2.Repaint;
      if TryRenderOnGPU(targetW, targetH) then Exit;

      for i := Low(MThreads) to High(MThreads) do
        MThreads[i] := TMyMandelbrotThread.Create(False, i, MP);
    end;
  end;
end;



procedure TForm1.BitBtn3Click(Sender: TObject);
var
  Jpg: TJPEGImage;
  Png: TPortableNetworkGraphic;
  oldixmax, oldiymax: integer;
  targetWidth, targetHeight: int64;
  maxSafePixels: int64;
  ext: string;
  srcBitmap: TBitmap;
begin
  if not ThreadsDone then Exit;

  if MandelbrotImage.Visible then
  begin
    targetWidth := int64(MandelbrotImage.Width) * ASaveZoom;
    targetHeight := int64(MandelbrotImage.Height) * ASaveZoom;
  end
  else
  begin
    targetWidth := int64(JuliaImage.Width) * ASaveZoom;
    targetHeight := int64(JuliaImage.Height) * ASaveZoom;
  end;

  DisableAllControls;
  Form1.BorderIcons := [];
  Saving := True;
  Jpg := TJPEGImage.Create;
  Png := TPortableNetworkGraphic.Create;
  try
    if MandelbrotImage.Visible then
    begin
      SaveDialog1.FileName := 'Mandelbrot Set with ' + Edit1.Text +
        ' iterations, at viewport [( ' + FloatToStrF(QDToDouble(cxminabs),
        ffnumber, 2, 2) + ' , ' + FloatToStrF(QDToDouble(cyminabs),
        ffnumber, 2, 2) + ' ) , ( ' + FloatToStrF(QDToDouble(cxmaxabs),
        ffnumber, 2, 2) + ' , ' + FloatToStrF(QDToDouble(cymaxabs),
        ffnumber, 2, 2) + ' )] ';
      Label31.Caption := 'Rendering Mandelbrot set: 0%';
    end
    else
    begin
      SaveDialog1.FileName := 'Julia Set with ' + Edit1.Text +
        ' iterations, c =  [( ' + FloatToStrF(QDToDouble(jcx), ffnumber, 2, 2) +
        ' , ' + FloatToStrF(QDToDouble(jcy), ffnumber, 2, 2) +
        ' ) , Pan ( ' + FloatToStrF(QDToDouble(MoveX), ffnumber, 2, 2) +
        ' , ' + FloatToStrF(QDToDouble(MoveY), ffnumber, 2, 2) +
        ' )], Zoom = ' + FloatToStrF(QDToDouble(zoom), ffnumber, 2, 2);
      Label31.Caption := 'Rendering Julia set: 0%';
    end;

    if ASaveZoom <> 1 then
    begin
      SaveDialog1.Title := 'Save zoomed x' + ASaveZoom.ToString +
        ' (' + IntToStr(targetWidth) + 'x' + IntToStr(targetHeight) + ') image';
      SaveDialog1.FileName := SaveDialog1.FileName + ' zoomed x' + ASaveZoom.ToString;
    end
    else
      SaveDialog1.Title := 'Save original (' + IntToStr(targetWidth) +
        'x' + IntToStr(targetHeight) + ') image';

    if SaveDialog1.Execute then
    begin
      ext := LowerCase(ExtractFileExt(SaveDialog1.FileName));
      maxSafePixels := GetMaxSafePixels((SaveDialog1.FilterIndex = 3) or (ext = '.png'));

      if (targetWidth * targetHeight) > maxSafePixels then
      begin
        MessageBox(0,
          PChar(Format(
          'Requested resolution (%d x %d = %.1f MP) exceeds the safe memory limit for your system''s available RAM (%.1f GB free -> %.1f MP max).',
          [targetWidth, targetHeight, (targetWidth * targetHeight) /
          1e6, SysAvailRAMBytes / 1073741824.0, maxSafePixels / 1e6])),
          PChar('Not Enough Free Memory'), MB_ICONWARNING);
        Exit;
      end;

      Screen.Cursor := crHourGlass;
      Application.ProcessMessages;

      if ASaveZoom <> 1 then
      begin
        oldixmax := ixmax;
        oldiymax := iymax;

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
        srcBitmap := Form2.SaveImage.Picture.Bitmap;
      end
      else
      begin
        if MandelbrotImage.Visible then
          srcBitmap := MandelbrotImage.Picture.Bitmap
        else
          srcBitmap := JuliaImage.Picture.Bitmap;
      end;
      Screen.Cursor := crHourGlass;
      Application.ProcessMessages;
      if (SaveDialog1.FilterIndex = 3) or (ext = '.png') then
      begin
        Label31.Caption := 'Encoding lossless PNG file...';
        Application.ProcessMessages;
        Png.Assign(srcBitmap);
        Png.SaveToFile(SaveDialog1.FileName);
      end
      else if (SaveDialog1.FilterIndex = 2) or (ext = '.jpg') or (ext = '.jpeg') then
      begin
        Label31.Caption := 'Encoding JPEG file...';
        Application.ProcessMessages;
        Jpg.Assign(srcBitmap);
        Jpg.CompressionQuality := 100;
        Jpg.SaveToFile(SaveDialog1.FileName);
      end
      else
      begin
        Label31.Caption := 'Writing BMP file...';
        Application.ProcessMessages;
        srcBitmap.SaveToFile(SaveDialog1.FileName);
      end;

      if ASaveZoom <> 1 then
      begin
        Form2.Width := 800;
        Form2.Height := 600;
        Form2.SaveImage.Width := 800;
        Form2.SaveImage.Height := 600;
        Form2.SaveImage.Picture.Bitmap.SetSize(800, 600);
        Form2.button.Left := Form2.Width + 1;
        Form2.button.Top := Form2.Height + 1;
      end;

      Screen.Cursor := crDefault;
      MessageBox(0, PChar('The file ' + SaveDialog1.FileName + ' was created.'),
        PChar('Image saved'), MB_ICONINFORMATION);
    end;
  finally
    Screen.Cursor := crDefault;
    Png.Free;
    Jpg.Free;
    Saving := False;
    EnableAllControls;
  end;
end;


procedure TForm1.DEMCheckBoxChange(Sender: TObject);
begin
  if not ThreadsDone then Exit;

  if DEMCheckBox.Checked then
  begin
    if DEMHasValidData and (Length(DEMFactorBuffer) = IterBufWidth * IterBufHeight) and
      (IterBufIsMandelbrot = (RadioGroup1.ItemIndex = 0)) then
      RecolorActiveFractal
    else if MandelbrotDrawed or (RadioGroup1.ItemIndex = 1) then
      BitBtn2Click(nil); // Automatically computes DEM derivatives for the current view!
  end
  else
    RecolorActiveFractal; // Instantly hides filaments without recomputing
end;

procedure TForm1.DensityTrackBarChange(Sender: TObject);
begin
  BaseColorsDirty := True;
  RecolorActiveFractal;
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


procedure TForm1.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  if FadeDone then
  begin
    CanClose := True;
    Exit;
  end;

  CanClose := False;
  if not FadingOut then
  begin
    Timer1.Enabled := False;
    if Assigned(FFmpegAnimTimer) then
      FFmpegAnimTimer.Enabled := False;
    if Assigned(PaletteCycleTimer) then
      PaletteCycleTimer.Enabled := False;

    if Assigned(FFmpegThread) then
    begin
      FFmpegThread.InitTerminate;
      FFmpegThread.WaitFor;
      FreeAndNil(FFmpegThread);
    end;
    if Assigned(FFmpegDownloadThread) then
    begin
      FFmpegDownloadThread.InitTerminate;
      FFmpegDownloadThread.WaitFor;
      FreeAndNil(FFmpegDownloadThread);
    end;

    CleanupThreads;
    FreeAndNil(OpenCLEngine);
    FreeAndNil(MiniMapBitmap);
    FreeAndNil(SavedBookmarkFiles);

    FadingOut := True;
    AlphaBlend := True;
    AlphaBlendValue := 255;
    FadeTimer.Enabled := True;
  end;
end;


procedure TForm1.BuildMiniMapBitmap;
const
  MINI_MAX_ITER = 120;
var
  w, h, x, y, iter, fType: integer;
  cx, cy, zx, zy, prevX, prevY, dummyDzx, dummyDzy, cy2, dx, q, stepX, stepY: double;
  jcxVal, jcyVal: double;
  LUT: TBGRPalette;
  rowPtr: PBGR;
  smoothVal: single;
  insideCardioid, isJulia: boolean;
begin
  if not Assigned(MiniMapPaintBox) then Exit;
  w := MiniMapPaintBox.Width;
  h := MiniMapPaintBox.Height;
  if (w <= 0) or (h <= 0) then Exit;

  FreeAndNil(MiniMapBitmap);
  MiniMapBitmap := TBitmap.Create;
  MiniMapBitmap.SetSize(w, h);
  MiniMapBitmap.PixelFormat := pf24bit;

  fType := Formula.ItemIndex;
  isJulia := (RadioGroup1.ItemIndex = 1);
  jcxVal := QDToDouble(jcx);
  jcyVal := QDToDouble(jcy);
  dummyDzx := 0.0;
  dummyDzy := 0.0;

  LUT := BuildPaletteLUT(MINI_MAX_ITER, Form1.Pallette, PaletteTrackBar.Position,
    (DensityTrackBar.Max + DensityTrackBar.Min - DensityTrackBar.Position) / 10.0);

  stepX := 4.02 / w;
  stepY := 4.02 / h;

  MiniMapBitmap.BeginUpdate;
  try
    for y := 0 to h - 1 do
    begin
      cy := -2.01 + y * stepY;
      cy2 := cy * cy;
      rowPtr := PBGR(MiniMapBitmap.ScanLine[y]);

      for x := 0 to w - 1 do
      begin
        cx := -2.01 + x * stepX;

        if isJulia then
        begin
          zx := cx;
          zy := cy;
          prevX := 0.0;
          prevY := 0.0;
          iter := 0;
          while (iter < MINI_MAX_ITER) and ((zx * zx + zy * zy) < 256.0) do
          begin
            if StepFractalFormula(fType, True, zx, zy, prevX, prevY,
              dummyDzx, dummyDzy, jcxVal, jcyVal, False) then
            begin
              Inc(iter);
              Break;
            end;
            Inc(iter);
          end;
        end
        else
        begin
          insideCardioid := False;
          if fType = 0 then
          begin
            dx := cx + 1.0;
            if (dx * dx + cy2) < 0.0625 then
              insideCardioid := True
            else
            begin
              dx := cx - 0.25;
              q := dx * dx + cy2;
              if (q * (q + dx)) < (0.25 * cy2) then
                insideCardioid := True;
            end;
          end;

          if insideCardioid then
            iter := MINI_MAX_ITER
          else
          begin
            zx := 0.0;
            zy := 0.0;
            prevX := 0.0;
            prevY := 0.0;
            iter := 0;
            while (iter < MINI_MAX_ITER) and ((zx * zx + zy * zy) < 256.0) do
            begin
              if StepFractalFormula(fType, False, zx, zy, prevX, prevY,
                dummyDzx, dummyDzy, cx, cy, False) then
              begin
                Inc(iter);
                Break;
              end;
              Inc(iter);
            end;
          end;
        end;

        if iter < MINI_MAX_ITER then
        begin
          smoothVal := ComputeSmoothIter(iter, MINI_MAX_ITER, zx * zx + zy * zy);
          rowPtr[x] := LookupSmoothLUT(LUT, smoothVal, MINI_MAX_ITER);
        end
        else
          rowPtr[x] := LookupSmoothLUT(LUT, MINI_MAX_ITER, MINI_MAX_ITER);
      end;
    end;
  finally
    MiniMapBitmap.EndUpdate;
  end;

  MiniMapLastPalette := Form1.Pallette;
  MiniMapLastPhase := PaletteTrackBar.Position;
  MiniMapLastDensity := DensityTrackBar.Position;
  MiniMapLastFormula := fType;
  MiniMapLastIsJulia := isJulia;
  MiniMapLastJcx := jcxVal;
  MiniMapLastJcy := jcyVal;
end;

procedure TForm1.UpdateMiniMap;
begin
  if (not Assigned(MiniMapPaintBox)) or (not MiniMapPaintBox.Visible) then Exit;

  if (not Assigned(MiniMapBitmap)) or (MiniMapBitmap.Width <>
    MiniMapPaintBox.Width) or (MiniMapBitmap.Height <> MiniMapPaintBox.Height) or
    (MiniMapLastPalette <> Form1.Pallette) or (MiniMapLastPhase <>
    PaletteTrackBar.Position) or (MiniMapLastDensity <> DensityTrackBar.Position) or
    (MiniMapLastFormula <> Formula.ItemIndex) or
    (MiniMapLastIsJulia <> (RadioGroup1.ItemIndex = 1)) or
    ((RadioGroup1.ItemIndex = 1) and ((MiniMapLastJcx <> QDToDouble(jcx)) or
    (MiniMapLastJcy <> QDToDouble(jcy)))) then
    BuildMiniMapBitmap;

  MiniMapPaintBox.BringToFront;
  MiniMapPaintBox.Repaint;
end;




procedure TForm1.MiniMapPaintBoxPaint(Sender: TObject);
var
  w, h, px, py, xLeft, xRight, yTop, yBottom: integer;
  targetRe, targetIm, zoomVal, halfSpan: double;
begin
  w := MiniMapPaintBox.Width;
  h := MiniMapPaintBox.Height;
  if (w <= 0) or (h <= 0) then Exit;

  if Assigned(MiniMapBitmap) then
    MiniMapPaintBox.Canvas.Draw(0, 0, MiniMapBitmap);

  // 1px border frame
  MiniMapPaintBox.Canvas.Pen.Style := psSolid;
  MiniMapPaintBox.Canvas.Pen.Width := 1;
  MiniMapPaintBox.Canvas.Pen.Color := clSilver;
  MiniMapPaintBox.Canvas.Brush.Style := bsClear;
  MiniMapPaintBox.Canvas.Rectangle(0, 0, w, h);

  if RadioGroup1.ItemIndex = 0 then
  begin
    xLeft := Round(((QDToDouble(cxminabs) + 2.01) / 4.02) * w);
    xRight := Round(((QDToDouble(cxmaxabs) + 2.01) / 4.02) * w);
    yTop := Round(((QDToDouble(cyminabs) + 2.01) / 4.02) * h);
    yBottom := Round(((QDToDouble(cymaxabs) + 2.01) / 4.02) * h);

    if ((xRight - xLeft) >= 4) and ((yBottom - yTop) >= 4) and
      ((xRight - xLeft) < w - 2) then
    begin
      MiniMapPaintBox.Canvas.Pen.Color := clYellow;
      MiniMapPaintBox.Canvas.Rectangle(xLeft, yTop, xRight, yBottom);
    end;

    targetRe := (QDToDouble(cxminabs) + QDToDouble(cxmaxabs)) * 0.5;
    targetIm := (QDToDouble(cyminabs) + QDToDouble(cymaxabs)) * 0.5;
    MiniMapPaintBox.Canvas.Pen.Color := clLime;
  end
  else
  begin
    zoomVal := QDToDouble(zoom);
    if zoomVal <= 0.0 then zoomVal := 1.0;
    halfSpan := 2.0 / zoomVal;
    targetRe := QDToDouble(moveX);
    targetIm := QDToDouble(moveY);

    xLeft := Round(((targetRe - halfSpan + 2.01) / 4.02) * w);
    xRight := Round(((targetRe + halfSpan + 2.01) / 4.02) * w);
    yTop := Round(((targetIm - halfSpan + 2.01) / 4.02) * h);
    yBottom := Round(((targetIm + halfSpan + 2.01) / 4.02) * h);

    if ((xRight - xLeft) >= 4) and ((yBottom - yTop) >= 4) and
      ((xRight - xLeft) < w - 2) then
    begin
      MiniMapPaintBox.Canvas.Pen.Color := clYellow;
      MiniMapPaintBox.Canvas.Rectangle(xLeft, yTop, xRight, yBottom);
    end;

    MiniMapPaintBox.Canvas.Pen.Color := clAqua;
  end;

  px := EnsureRange(Round(((targetRe + 2.01) / 4.02) * w), 0, w - 1);
  py := EnsureRange(Round(((targetIm + 2.01) / 4.02) * h), 0, h - 1);

  MiniMapPaintBox.Canvas.MoveTo(Max(0, px - 8), py);
  MiniMapPaintBox.Canvas.LineTo(Min(w - 1, px + 8), py);
  MiniMapPaintBox.Canvas.MoveTo(px, Max(0, py - 8));
  MiniMapPaintBox.Canvas.LineTo(px, Min(h - 1, py + 8));
end;

procedure TForm1.MiniMapPaintBoxMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  if Button = mbLeft then
  begin
    MiniMapDragging := True;
    MiniMapMoved := False;
    MiniMapDragStartX := X;
    MiniMapDragStartY := Y;
    MiniMapPaintBox.BringToFront;
  end;
end;

procedure TForm1.MiniMapPaintBoxMouseMove(Sender: TObject; Shift: TShiftState;
  X, Y: integer);
var
  newLeft, newTop, maxLeft, maxTop: integer;
begin
  if MiniMapDragging and (ssLeft in Shift) then
  begin
    if (Abs(X - MiniMapDragStartX) > 3) or (Abs(Y - MiniMapDragStartY) > 3) then
      MiniMapMoved := True;

    if MiniMapMoved then
    begin
      newLeft := MiniMapPaintBox.Left + (X - MiniMapDragStartX);
      newTop := MiniMapPaintBox.Top + (Y - MiniMapDragStartY);

      maxLeft := Max(0, ScrollBox1.ClientWidth - MiniMapPaintBox.Width);
      maxTop := Max(0, ScrollBox1.ClientHeight - MiniMapPaintBox.Height);

      MiniMapPaintBox.Left := EnsureRange(newLeft, 0, maxLeft);
      MiniMapPaintBox.Top := EnsureRange(newTop, 0, maxTop);
    end;
  end;
end;

procedure TForm1.MiniMapPaintBoxMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  w, h: integer;
  clickRe, clickIm, halfSpanX, halfSpanY: double;
  centerXQD, centerYQD, halfXQD, halfYQD: TQDouble;
  wasDragged: boolean;
begin
  wasDragged := MiniMapMoved;
  MiniMapDragging := False;
  MiniMapMoved := False;

  if wasDragged then Exit; // Dragged to reposition, not clicked to jump
  if saving or (not ThreadsDone) then Exit;

  w := MiniMapPaintBox.Width;
  h := MiniMapPaintBox.Height;
  if (w <= 0) or (h <= 0) then Exit;

  clickRe := -2.01 + (EnsureRange(X, 0, w - 1) / w) * 4.02;
  clickIm := -2.01 + (EnsureRange(Y, 0, h - 1) / h) * 4.02;

  if Button = mbLeft then
  begin
    if RadioGroup1.ItemIndex = 0 then
    begin
      halfSpanX := Abs(QDToDouble(QDSub(cxmaxabs, cxminabs))) * 0.5;
      halfSpanY := Abs(QDToDouble(QDSub(cymaxabs, cyminabs))) * 0.5;
      if halfSpanX <= 0.0 then halfSpanX := 2.01;
      if halfSpanY <= 0.0 then halfSpanY := 2.01;

      centerXQD := QDFromDouble(clickRe);
      centerYQD := QDFromDouble(clickIm);
      halfXQD := QDFromDouble(halfSpanX);
      halfYQD := QDFromDouble(halfSpanY);

      cxminabs := QDSub(centerXQD, halfXQD);
      cxmaxabs := QDAdd(centerXQD, halfXQD);
      cyminabs := QDSub(centerYQD, halfYQD);
      cymaxabs := QDAdd(centerYQD, halfYQD);
      cxmin := cxminabs;
      cxmax := cxmaxabs;
      cymin := cyminabs;
      cymax := cymaxabs;
    end
    else
    begin
      moveX := QDFromDouble(clickRe);
      moveY := QDFromDouble(clickIm);
    end;

    UpdateInfo();
    PushZoomHistory;
    BitBtn2Click(nil);
  end
  else if Button = mbRight then
  begin
    jcx := QDFromDouble(clickRe);
    jcy := QDFromDouble(clickIm);
    zoom := QDFromDouble(1.0);
    moveX := QDFromDouble(0.0);
    moveY := QDFromDouble(0.0);
    JuliaSync := True;
    RadioGroup1.ItemIndex := 1;
    MandelbrotImage.Hide;
    JuliaImage.Show;
    ixmax := JuliaImage.Width;
    iymax := JuliaImage.Height;
    UpdateInfo();
    PushZoomHistory;
    BitBtn2Click(nil);
  end;
end;


end.
