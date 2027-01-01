unit uOpenCLFractal;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, dynlibs;

type
  Tcl_platform_id = Pointer;
  Tcl_device_id = Pointer;
  Tcl_context = Pointer;
  Tcl_command_queue = Pointer;
  Tcl_program = Pointer;
  Tcl_kernel = Pointer;
  Tcl_mem = Pointer;
  Tcl_int = int32;
  Tcl_uint = uint32;
  Tsize_t = PtrUInt;
  Psize_t = ^Tsize_t;

const
  CL_SUCCESS = 0;
  CL_DEVICE_TYPE_GPU = (1 shl 2);
  CL_DEVICE_MAX_COMPUTE_UNITS = $1002;
  CL_DEVICE_NAME = $102B;
  CL_DEVICE_DOUBLE_FP_CONFIG = $1032;
  CL_MEM_READ_ONLY = (1 shl 2);
  CL_MEM_WRITE_ONLY = (1 shl 1);
  CL_MEM_COPY_HOST_PTR = (1 shl 5);
  CL_TRUE = 1;

type
  TGPUDeviceState = record
    Device: Tcl_device_id;
    Context: Tcl_context;
    Queue: Tcl_command_queue;
    ProgramObj: Tcl_program;
    KernelMandel: Tcl_kernel;
    KernelJulia: Tcl_kernel;
    Name: string;
    ComputeUnits: uint32;
    SupportsFP64: boolean;
  end;

  TOpenCLFractalEngine = class
  private
    fLibHandle: TLibHandle;
    fAvailable: boolean;
    fGPUs: array of TGPUDeviceState;
    fLastError: string;

    clGetPlatformIDs: function(num_entries: Tcl_uint; platforms: PPointer;
      num_platforms: PUInt32): Tcl_int; cdecl;
    clGetDeviceIDs: function(platform: Tcl_platform_id; device_type: uint64;
      num_entries: Tcl_uint; devices: PPointer; num_devices: PUInt32): Tcl_int; cdecl;
    clGetDeviceInfo: function(device: Tcl_device_id; param_name: Tcl_uint;
      param_value_size: Tsize_t; param_value: Pointer;
      param_value_size_ret: Psize_t): Tcl_int; cdecl;
    clCreateContext: function(properties: Pointer; num_devices: Tcl_uint;
      devices: PPointer; pfn_notify, user_data: Pointer;
      errcode_ret: PInt32): Tcl_context; cdecl;
    clCreateCommandQueue: function(context: Tcl_context; device: Tcl_device_id;
      properties: uint64; errcode_ret: PInt32): Tcl_command_queue; cdecl;
    clCreateProgramWithSource: function(context: Tcl_context;
      Count: Tcl_uint; strings: PPChar; lengths: Psize_t;
      errcode_ret: PInt32): Tcl_program; cdecl;
    clBuildProgram: function(program_: Tcl_program; num_devices: Tcl_uint;
      device_list: PPointer; options: pchar;
      pfn_notify, user_data: Pointer): Tcl_int; cdecl;
    clCreateKernel: function(program_: Tcl_program; kernel_name: pchar;
      errcode_ret: PInt32): Tcl_kernel; cdecl;
    clCreateBuffer: function(context: Tcl_context; flags: uint64;
      size: Tsize_t; host_ptr: Pointer; errcode_ret: PInt32): Tcl_mem; cdecl;
    clSetKernelArg: function(kernel: Tcl_kernel; arg_index: Tcl_uint;
      arg_size: Tsize_t; arg_value: Pointer): Tcl_int; cdecl;
    clEnqueueNDRangeKernel: function(command_queue: Tcl_command_queue;
      kernel: Tcl_kernel; work_dim: Tcl_uint;
      global_work_offset, global_work_size, local_work_size: Psize_t;
      num_events: Tcl_uint; event_wait_list, event: Pointer): Tcl_int; cdecl;
    clEnqueueReadBuffer: function(command_queue: Tcl_command_queue;
      buffer: Tcl_mem; blocking_read: Tcl_uint; offset, size: Tsize_t;
      ptr: Pointer; num_events: Tcl_uint;
      event_wait_list, event: Pointer): Tcl_int; cdecl;
    clFinish: function(command_queue: Tcl_command_queue): Tcl_int; cdecl;
    clReleaseMemObject: function(memobj: Tcl_mem): Tcl_int; cdecl;
    clReleaseKernel: function(kernel: Tcl_kernel): Tcl_int; cdecl;
    clReleaseProgram: function(program_: Tcl_program): Tcl_program; cdecl;
    clReleaseCommandQueue: function(command_queue: Tcl_command_queue): Tcl_int; cdecl;
    clReleaseContext: function(context: Tcl_context): Tcl_int; cdecl;

    function GetGPUCount: integer;
    function GetGPUName(Index: integer): string;
  public
    constructor Create;
    destructor Destroy; override;
    property Available: boolean read fAvailable;
    property GPUCount: integer read GetGPUCount;
    property GPUName[Index: integer]: string read GetGPUName;
    property LastError: string read fLastError;
    function UsesFP32Only(GPUIndex: integer): boolean;
    function GetBestGPUIndex: integer;

    function RenderMandelbrotGPU(GPUIndex, FormulaType: integer;
      Width, Height, MaxIter: integer; UsePerturb, UseDEM: boolean;
      startRe, startIm, stepRe, stepIm: double; const RefOrbit: array of double;
      MaxRefIter, SkipIter: integer;
      SkipARe, SkipAIm, SkipBRe, SkipBIm, SkipCRe, SkipCIm: double;
      var OutIter: array of int32; var OutSmooth, OutDEM: array of single): boolean;

    function RenderJuliaGPU(GPUIndex, FormulaType: integer;
      Width, Height, MaxIter: integer; UsePerturb, UseDEM: boolean;
      jcx, jcy, startRe, startIm, stepRe, stepIm: double;
      const RefOrbit: array of double; MaxRefIter, SkipIter: integer;
      SkipARe, SkipAIm, SkipBRe, SkipBIm, SkipCRe, SkipCIm: double;
      var OutIter: array of int32; var OutSmooth, OutDEM: array of single): boolean;
  end;

implementation

const
  OPENCL_SHARED_HELPERS =
    'inline float compute_smooth(int iter, int maxIter, float mag2) {' + LineEnding +
    '  if (iter >= maxIter) return (float)maxIter;' + LineEnding +
    '  if (mag2 <= 1.0f) return (float)iter;' + LineEnding +
    '  float logZn = 0.5f * log(mag2) * 1.44269504f;' + LineEnding +
    '  float nu = (logZn <= 0.0f) ? (float)iter : ((float)iter + 1.0f - log(logZn) * 1.44269504f);' + LineEnding +
    '  if (nu < 0.0f) nu = 0.0f;' + LineEnding +
    '  if (nu > maxIter - 0.001f) nu = maxIter - 0.001f;' + LineEnding +
    '  return nu;' + LineEnding +
    '}' + LineEnding +
    'inline float compute_dem(float magZ2, float magDZ2, float pixelSize) {' + LineEnding +
    '  if (magDZ2 <= 0.0f || pixelSize <= 0.0f) return 1.0f;' + LineEnding +
    '  float magZ = sqrt(magZ2);' + LineEnding +
    '  float magDZ = sqrt(magDZ2);' + LineEnding +
    '  float distPixels = (2.0f * magZ * log(magZ)) / (magDZ * pixelSize);' + LineEnding +
    '  if (distPixels >= 0.65f) return 1.0f;' + LineEnding +
    '  if (distPixels <= 0.0f) return 0.0f;' + LineEnding +
    '  float t = distPixels / 0.65f;' + LineEnding +
    '  return t * t;' + LineEnding +
    '}' + LineEnding +
    'inline int step_fractal_fp32(int formulaType, int isJulia,' + LineEnding +
    '  float* zx, float* zy, float* prevX, float* prevY,' + LineEnding +
    '  float* dzx, float* dzy, float cx, float cy, int useDEM) {' + LineEnding +
    '  float x = *zx, y = *zy, nx, ny, tmpD, r2, r4, denR, denI, denM2, numR, numI, qR, qI;' + LineEnding +
    '  float dAdd = isJulia ? 0.0f : 1.0f;' + LineEnding +
    '  if (formulaType == 1) {' + LineEnding +
    '    float ax = fabs(x), ay = fabs(y);' + LineEnding +
    '    if (useDEM) { tmpD = 2.0f * (ax * (*dzx) - ay * (*dzy)) + dAdd; *dzy = 2.0f * (ax * (*dzy) + ay * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zy = 2.0f * ax * ay + cy; *zx = ax * ax - ay * ay + cx;' + LineEnding +
    '  } else if (formulaType == 2) {' + LineEnding +
    '    float ax = x, ay = -y;' + LineEnding +
    '    if (useDEM) { tmpD = 2.0f * (ax * (*dzx) - ay * (*dzy)) + dAdd; *dzy = 2.0f * (ax * (*dzy) + ay * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zy = 2.0f * ax * ay + cy; *zx = ax * ax - ay * ay + cx;' + LineEnding +
    '  } else if (formulaType == 3) {' + LineEnding +
    '    if (useDEM) { qR = 3.0f * (x*x - y*y); qI = 6.0f * x * y; tmpD = (qR * (*dzx) - qI * (*dzy)) + dAdd; *dzy = (qR * (*dzy) + qI * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zx = x * (x*x - 3.0f*y*y) + cx; *zy = y * (3.0f*x*x - y*y) + cy;' + LineEnding +
    '  } else if (formulaType == 4) {' + LineEnding +
    '    if (useDEM) { qR = 4.0f * x * (x*x - 3.0f*y*y); qI = 4.0f * y * (3.0f*x*x - y*y); tmpD = (qR * (*dzx) - qI * (*dzy)) + dAdd; *dzy = (qR * (*dzy) + qI * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zx = x*x*x*x - 6.0f*x*x*y*y + y*y*y*y + cx; *zy = 4.0f * x * y * (x*x - y*y) + cy;' + LineEnding +
    '  } else if (formulaType == 5) {' + LineEnding +
    '    if (useDEM) { tmpD = 2.0f * (x * (*dzx) - y * (*dzy)) + dAdd; *dzy = 2.0f * (x * (*dzy) + y * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zx = fabs(x*x - y*y) + cx; *zy = 2.0f * x * y + cy;' + LineEnding +
    '  } else if (formulaType == 6) {' + LineEnding +
    '    if (useDEM) { tmpD = 2.0f * (fabs(x) * (*dzx) - fabs(y) * (*dzy)) + dAdd; *dzy = 2.0f * (fabs(x) * (*dzy) + fabs(y) * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zx = fabs(x*x - y*y) + cx; *zy = 2.0f * fabs(x * y) + cy;' + LineEnding +
    '  } else if (formulaType == 7) {' + LineEnding +
    '    if (useDEM) { tmpD = 2.0f * (x * (*dzx) - y * (*dzy)) + dAdd; *dzy = 2.0f * (x * (*dzy) + y * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    nx = x*x - y*y + cx + cy * (*prevX); ny = 2.0f * x * y + cy * (*prevY);' + LineEnding +
    '    *prevX = x; *prevY = y; *zx = nx; *zy = ny;' + LineEnding +
    '  } else if (formulaType == 8) {' + LineEnding +
    '    if (!isJulia && x == 0.0f && y == 0.0f) { x = cx; y = cy; }' + LineEnding +
    '    r2 = x*x - y*y; r4 = 2.0f * x * y; denR = 3.0f * r2; denI = 3.0f * r4; denM2 = denR*denR + denI*denI;' + LineEnding +
    '    if (denM2 < 1e-18f) return 1;' + LineEnding +
    '    numR = 2.0f * (x*r2 - y*r4) + 1.0f; numI = 2.0f * (x*r4 + y*r2);' + LineEnding +
    '    nx = (numR*denR + numI*denI) / denM2 + (isJulia ? cx : 0.15f * cx);' + LineEnding +
    '    ny = (numI*denR - numR*denI) / denM2 + (isJulia ? cy : 0.15f * cy);' + LineEnding +
    '    if ((nx - x)*(nx - x) + (ny - y)*(ny - y) < 1e-9f) { *zx = nx; *zy = ny; return 1; }' + LineEnding +
    '    *zx = nx; *zy = ny;' + LineEnding +
    '  } else if (formulaType == 9) {' + LineEnding +
    '    numR = x*x - y*y + cx - 1.0f; numI = 2.0f * x * y + cy;' + LineEnding +
    '    denR = 2.0f * x + cx - 2.0f; denI = 2.0f * y + cy; denM2 = denR*denR + denI*denI;' + LineEnding +
    '    if (denM2 < 1e-18f) { *zx = 100.0f; *zy = 0.0f; return 0; }' + LineEnding +
    '    qR = (numR*denR + numI*denI) / denM2; qI = (numI*denR - numR*denI) / denM2;' + LineEnding +
    '    nx = qR*qR - qI*qI; ny = 2.0f * qR * qI;' + LineEnding +
    '    if ((nx - 1.0f)*(nx - 1.0f) + ny*ny < 1e-9f) { *zx = nx; *zy = ny; return 1; }' + LineEnding +
    '    *zx = nx; *zy = ny;' + LineEnding +
    '  } else {' + LineEnding +
    '    if (useDEM) { tmpD = 2.0f * (x * (*dzx) - y * (*dzy)) + dAdd; *dzy = 2.0f * (x * (*dzy) + y * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zy = 2.0f * x * y + cy; *zx = x * x - y * y + cx;' + LineEnding +
    '  }' + LineEnding +
    '  return 0;' + LineEnding +
    '}' + LineEnding;
  OPENCL_KERNEL_FP64_SRC =
    '#pragma OPENCL EXTENSION cl_khr_fp64 : enable' + LineEnding +
    OPENCL_SHARED_HELPERS +
    'inline int step_fractal_fp64(int formulaType, int isJulia,' + LineEnding +
    '  double* zx, double* zy, double* prevX, double* prevY,' + LineEnding +
    '  double* dzx, double* dzy, double cx, double cy, int useDEM) {' + LineEnding +
    '  double x = *zx, y = *zy, nx, ny, tmpD, r2, r4, denR, denI, denM2, numR, numI, qR, qI;' + LineEnding +
    '  double dAdd = isJulia ? 0.0 : 1.0;' + LineEnding +
    '  if (formulaType == 1) {' + LineEnding +
    '    double ax = fabs(x), ay = fabs(y);' + LineEnding +
    '    if (useDEM) { tmpD = 2.0 * (ax * (*dzx) - ay * (*dzy)) + dAdd; *dzy = 2.0 * (ax * (*dzy) + ay * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zy = 2.0 * ax * ay + cy; *zx = ax * ax - ay * ay + cx;' + LineEnding +
    '  } else if (formulaType == 2) {' + LineEnding +
    '    double ax = x, ay = -y;' + LineEnding +
    '    if (useDEM) { tmpD = 2.0 * (ax * (*dzx) - ay * (*dzy)) + dAdd; *dzy = 2.0 * (ax * (*dzy) + ay * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zy = 2.0 * ax * ay + cy; *zx = ax * ax - ay * ay + cx;' + LineEnding +
    '  } else if (formulaType == 3) {' + LineEnding +
    '    if (useDEM) { qR = 3.0 * (x*x - y*y); qI = 6.0 * x * y; tmpD = (qR * (*dzx) - qI * (*dzy)) + dAdd; *dzy = (qR * (*dzy) + qI * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zx = x * (x*x - 3.0*y*y) + cx; *zy = y * (3.0*x*x - y*y) + cy;' + LineEnding +
    '  } else if (formulaType == 4) {' + LineEnding +
    '    if (useDEM) { qR = 4.0 * x * (x*x - 3.0*y*y); qI = 4.0 * y * (3.0*x*x - y*y); tmpD = (qR * (*dzx) - qI * (*dzy)) + dAdd; *dzy = (qR * (*dzy) + qI * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zx = x*x*x*x - 6.0*x*x*y*y + y*y*y*y + cx; *zy = 4.0 * x * y * (x*x - y*y) + cy;' + LineEnding +
    '  } else if (formulaType == 5) {' + LineEnding +
    '    if (useDEM) { tmpD = 2.0 * (x * (*dzx) - y * (*dzy)) + dAdd; *dzy = 2.0 * (x * (*dzy) + y * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zx = fabs(x*x - y*y) + cx; *zy = 2.0 * x * y + cy;' + LineEnding +
    '  } else if (formulaType == 6) {' + LineEnding +
    '    if (useDEM) { tmpD = 2.0 * (fabs(x) * (*dzx) - fabs(y) * (*dzy)) + dAdd; *dzy = 2.0 * (fabs(x) * (*dzy) + fabs(y) * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zx = fabs(x*x - y*y) + cx; *zy = 2.0 * fabs(x * y) + cy;' + LineEnding +
    '  } else if (formulaType == 7) {' + LineEnding +
    '    if (useDEM) { tmpD = 2.0 * (x * (*dzx) - y * (*dzy)) + dAdd; *dzy = 2.0 * (x * (*dzy) + y * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    nx = x*x - y*y + cx + cy * (*prevX); ny = 2.0 * x * y + cy * (*prevY);' + LineEnding +
    '    *prevX = x; *prevY = y; *zx = nx; *zy = ny;' + LineEnding +
    '  } else if (formulaType == 8) {' + LineEnding +
    '    if (!isJulia && x == 0.0 && y == 0.0) { x = cx; y = cy; }' + LineEnding +
    '    r2 = x*x - y*y; r4 = 2.0 * x * y; denR = 3.0 * r2; denI = 3.0 * r4; denM2 = denR*denR + denI*denI;' + LineEnding +
    '    if (denM2 < 1e-24) return 1;' + LineEnding +
    '    numR = 2.0 * (x*r2 - y*r4) + 1.0; numI = 2.0 * (x*r4 + y*r2);' + LineEnding +
    '    nx = (numR*denR + numI*denI) / denM2 + (isJulia ? cx : 0.15 * cx);' + LineEnding +
    '    ny = (numI*denR - numR*denI) / denM2 + (isJulia ? cy : 0.15 * cy);' + LineEnding +
    '    if ((nx - x)*(nx - x) + (ny - y)*(ny - y) < 1e-12) { *zx = nx; *zy = ny; return 1; }' + LineEnding +
    '    *zx = nx; *zy = ny;' + LineEnding +
    '  } else if (formulaType == 9) {' + LineEnding +
    '    numR = x*x - y*y + cx - 1.0; numI = 2.0 * x * y + cy;' + LineEnding +
    '    denR = 2.0 * x + cx - 2.0; denI = 2.0 * y + cy; denM2 = denR*denR + denI*denI;' + LineEnding +
    '    if (denM2 < 1e-24) { *zx = 100.0; *zy = 0.0; return 0; }' + LineEnding +
    '    qR = (numR*denR + numI*denI) / denM2; qI = (numI*denR - numR*denI) / denM2;' + LineEnding +
    '    nx = qR*qR - qI*qI; ny = 2.0 * qR * qI;' + LineEnding +
    '    if ((nx - 1.0)*(nx - 1.0) + ny*ny < 1e-12) { *zx = nx; *zy = ny; return 1; }' + LineEnding +
    '    *zx = nx; *zy = ny;' + LineEnding +
    '  } else {' + LineEnding +
    '    if (useDEM) { tmpD = 2.0 * (x * (*dzx) - y * (*dzy)) + dAdd; *dzy = 2.0 * (x * (*dzy) + y * (*dzx)); *dzx = tmpD; }' + LineEnding +
    '    *zy = 2.0 * x * y + cy; *zx = x * x - y * y + cx;' + LineEnding +
    '  }' + LineEnding +
    '  return 0;' + LineEnding +
    '}' + LineEnding +
    '__kernel void mandelbrot_gpu(' + LineEnding +
    '  const int width, const int height, const int maxIter,' + LineEnding +
    '  const int usePerturb, const int useDEM, const int formulaType,' + LineEnding +
    '  const double startRe, const double startIm,' + LineEnding +
    '  const double stepRe, const double stepIm,' + LineEnding +
    '  const double invScale, const double dScale,' + LineEnding +
    '  __global const double2* refOrbit, const int maxRefIter, const int skipIter,' + LineEnding +
    '  const double skipARe, const double skipAIm,' + LineEnding +
    '  const double skipBRe, const double skipBIm,' + LineEnding +
    '  const double skipCRe, const double skipCIm,' + LineEnding +
    '  __global int* outIter, __global float* outSmooth, __global float* outDEM)' + LineEnding +
    '{' + LineEnding +
    '  int x = get_global_id(0);' + LineEnding +
    '  int y = get_global_id(1);' + LineEnding +
    '  if (x >= width || y >= height) return;' + LineEnding +
    '  int idx = y * width + x;' + LineEnding +
    '  double cRe = startRe + (double)x * stepRe;' + LineEnding +
    '  double cIm = startIm + (double)y * stepIm;' + LineEnding +
    '  outDEM[idx] = 1.0f;' + LineEnding +
    '  if (!usePerturb || formulaType != 0) {' + LineEnding +
    '    if (formulaType == 0) {' + LineEnding +
    '      double cy2 = cIm * cIm;' + LineEnding +
    '      double dx = cRe + 1.0;' + LineEnding +
    '      if (dx * dx + cy2 < 0.0625) { outIter[idx] = maxIter; outSmooth[idx] = (float)maxIter; return; }' + LineEnding +
    '      dx = cRe - 0.25;' + LineEnding +
    '      double q = dx * dx + cy2;' + LineEnding +
    '      if (q * (q + dx) < 0.25 * cy2) { outIter[idx] = maxIter; outSmooth[idx] = (float)maxIter; return; }' + LineEnding +
    '    }' + LineEnding +
    '    double zx = 0.0, zy = 0.0, prevX = 0.0, prevY = 0.0, dzx = 0.0, dzy = 0.0;' + LineEnding +
    '    int iter = 0;' + LineEnding +
    '    while (iter < maxIter && (zx * zx + zy * zy) < 256.0) {' + LineEnding +
    '      int done = step_fractal_fp64(formulaType, 0, &zx, &zy, &prevX, &prevY, &dzx, &dzy, cRe, cIm, useDEM);' + LineEnding +
    '      iter++;' + LineEnding +
    '      if (done) break;' + LineEnding +
    '    }' + LineEnding +
    '    outIter[idx] = iter;' + LineEnding +
    '    outSmooth[idx] = compute_smooth(iter, maxIter, (float)(zx * zx + zy * zy));' + LineEnding +
    '    if (useDEM && iter < maxIter) outDEM[idx] = compute_dem((float)(zx * zx + zy * zy), (float)(dzx * dzx + dzy * dzy), (float)fabs(stepRe));' + LineEnding +
    '    return;' + LineEnding +
    '  }' + LineEnding +
    '  double dcRe = cRe * invScale;' + LineEnding +
    '  double dcIm = cIm * invScale;' + LineEnding +
    '  double dzRe = 0.0, dzIm = 0.0, derRe = 0.0, derIm = 0.0;' + LineEnding +
    '  int iter = 0;' + LineEnding +
    '  if (skipIter > 0) {' + LineEnding +
    '    double rRe = cRe, rIm = cIm;' + LineEnding +
    '    double d2Re = rRe * rRe - rIm * rIm;' + LineEnding +
    '    double d2Im = 2.0 * rRe * rIm;' + LineEnding +
    '    double d3Re = d2Re * rRe - d2Im * rIm;' + LineEnding +
    '    double d3Im = d2Re * rIm + d2Im * rRe;' + LineEnding +
    '    double sRe = (skipARe * rRe - skipAIm * rIm) + (skipBRe * d2Re - skipBIm * d2Im) + (skipCRe * d3Re - skipCIm * d3Im);' + LineEnding +
    '    double sIm = (skipARe * rIm + skipAIm * rRe) + (skipBRe * d2Im + skipBIm * d2Re) + (skipCRe * d3Im + skipCIm * d3Re);' + LineEnding +
    '    dzRe = sRe * invScale;' + LineEnding +
    '    dzIm = sIm * invScale;' + LineEnding +
    '    if (useDEM) {' + LineEnding +
    '      derRe = skipARe + 2.0 * (skipBRe * rRe - skipBIm * rIm) + 3.0 * (skipCRe * d2Re - skipCIm * d2Im);' + LineEnding +
    '      derIm = skipAIm + 2.0 * (skipBRe * rIm + skipBIm * rRe) + 3.0 * (skipCRe * d2Im + skipCIm * d2Re);' + LineEnding +
    '    }' + LineEnding +
    '    iter = skipIter;' + LineEnding +
    '  }' + LineEnding +
    '  while (iter < maxIter) {' + LineEnding +
    '    if (iter > maxRefIter) { outIter[idx] = -1; outSmooth[idx] = (float)maxIter; return; }' + LineEnding +
    '    double2 zRef = refOrbit[iter];' + LineEnding +
    '    double zRefX = zRef.x;' + LineEnding +
    '    double zRefY = zRef.y;' + LineEnding +
    '    double fullRe = zRefX + dzRe * dScale;' + LineEnding +
    '    double fullIm = zRefY + dzIm * dScale;' + LineEnding +
    '    double mag2 = fullRe * fullRe + fullIm * fullIm;' + LineEnding +
    '    if (mag2 >= 256.0) {' + LineEnding +
    '      outIter[idx] = iter;' + LineEnding +
    '      outSmooth[idx] = compute_smooth(iter, maxIter, (float)mag2);' + LineEnding +
    '      if (useDEM) outDEM[idx] = compute_dem((float)mag2, (float)(derRe * derRe + derIm * derIm), (float)fabs(stepRe));' + LineEnding +
    '      return;' + LineEnding +
    '    }' + LineEnding +
    '    double refMag2 = zRefX * zRefX + zRefY * zRefY;' + LineEnding +
    '    if (refMag2 > 1e-12 && mag2 < refMag2 * 1e-12) { outIter[idx] = -1; outSmooth[idx] = (float)maxIter; return; }' + LineEnding +
    '    if (useDEM) {' + LineEnding +
    '      double nextDerRe = 2.0 * (fullRe * derRe - fullIm * derIm) + 1.0;' + LineEnding +
    '      derIm = 2.0 * (fullRe * derIm + fullIm * derRe);' + LineEnding +
    '      derRe = nextDerRe;' + LineEnding +
    '    }' + LineEnding +
    '    double nextRe = 2.0 * (zRefX * dzRe - zRefY * dzIm) + dScale * (dzRe * dzRe - dzIm * dzIm) + dcRe;' + LineEnding +
    '    double nextIm = 2.0 * (zRefX * dzIm + zRefY * dzRe) + dScale * (2.0 * dzRe * dzIm) + dcIm;' + LineEnding +
    '    dzRe = nextRe; dzIm = nextIm;' + LineEnding +
    '    iter++;' + LineEnding +
    '  }' + LineEnding +
    '  outIter[idx] = maxIter;' + LineEnding +
    '  outSmooth[idx] = (float)maxIter;' + LineEnding +
    '}' + LineEnding +
        '__kernel void julia_gpu(' + LineEnding +
    '  const int width, const int height, const int maxIter,' + LineEnding +
    '  const int usePerturb, const int useDEM, const int formulaType,' + LineEnding +
    '  const double jcx, const double jcy,' + LineEnding +
    '  const double startRe, const double startIm,' + LineEnding +
    '  const double stepRe, const double stepIm,' + LineEnding +
    '  const double invScale, const double dScale,' + LineEnding +
    '  __global const double2* refOrbit, const int maxRefIter, const int skipIter,' + LineEnding +
    '  const double skipARe, const double skipAIm,' + LineEnding +
    '  const double skipBRe, const double skipBIm,' + LineEnding +
    '  const double skipCRe, const double skipCIm,' + LineEnding +
    '  __global int* outIter, __global float* outSmooth, __global float* outDEM)' + LineEnding +
    '{' + LineEnding +
    '  int x = get_global_id(0);' + LineEnding +
    '  int y = get_global_id(1);' + LineEnding +
    '  if (x >= width || y >= height) return;' + LineEnding +
    '  int idx = y * width + x;' + LineEnding +
    '  double z0Re = startRe + (double)x * stepRe;' + LineEnding +
    '  double z0Im = startIm + (double)y * stepIm;' + LineEnding +
    '  outDEM[idx] = 1.0f;' + LineEnding +
    '  if (!usePerturb || formulaType != 0) {' + LineEnding +
    '    double zx = z0Re, zy = z0Im, prevX = 0.0, prevY = 0.0, dzx = 1.0, dzy = 0.0;' + LineEnding +
    '    int iter = 0;' + LineEnding +
    '    while (iter < maxIter && (zx * zx + zy * zy) < 256.0) {' + LineEnding +
    '      int done = step_fractal_fp64(formulaType, 1, &zx, &zy, &prevX, &prevY, &dzx, &dzy, jcx, jcy, useDEM);' + LineEnding +
    '      iter++;' + LineEnding +
    '      if (done) break;' + LineEnding +
    '    }' + LineEnding +
    '    outIter[idx] = iter;' + LineEnding +
    '    outSmooth[idx] = compute_smooth(iter, maxIter, (float)(zx * zx + zy * zy));' + LineEnding +
    '    if (useDEM && iter < maxIter) outDEM[idx] = compute_dem((float)(zx * zx + zy * zy), (float)(dzx * dzx + dzy * dzy), (float)fabs(stepRe));' + LineEnding +
    '    return;' + LineEnding +
    '  }' + LineEnding +
    '  double dzRe = z0Re * invScale, dzIm = z0Im * invScale;' + LineEnding +
    '  double derRe = 1.0, derIm = 0.0;' + LineEnding +
    '  int iter = 0;' + LineEnding +
    '  if (skipIter > 0) {' + LineEnding +
    '    double rRe = z0Re, rIm = z0Im;' + LineEnding +
    '    double d2Re = rRe * rRe - rIm * rIm;' + LineEnding +
    '    double d2Im = 2.0 * rRe * rIm;' + LineEnding +
    '    double d3Re = d2Re * rRe - d2Im * rIm;' + LineEnding +
    '    double d3Im = d2Re * rIm + d2Im * rRe;' + LineEnding +
    '    double sRe = (skipARe * rRe - skipAIm * rIm) + (skipBRe * d2Re - skipBIm * d2Im) + (skipCRe * d3Re - skipCIm * d3Im);' + LineEnding +
    '    double sIm = (skipARe * rIm + skipAIm * rRe) + (skipBRe * d2Im + skipBIm * d2Re) + (skipCRe * d3Im + skipCIm * d3Re);' + LineEnding +
    '    dzRe = sRe * invScale;' + LineEnding +
    '    dzIm = sIm * invScale;' + LineEnding +
    '    if (useDEM) {' + LineEnding +
    '      derRe = skipARe + 2.0 * (skipBRe * rRe - skipBIm * rIm) + 3.0 * (skipCRe * d2Re - skipCIm * d2Im);' + LineEnding +
    '      derIm = skipAIm + 2.0 * (skipBRe * rIm + skipBIm * rRe) + 3.0 * (skipCRe * d2Im + skipCIm * d2Re);' + LineEnding +
    '    }' + LineEnding +
    '    iter = skipIter;' + LineEnding +
    '  }' + LineEnding +
    '  while (iter < maxIter) {' + LineEnding +
    '    if (iter > maxRefIter) {' + LineEnding +
    '      while (iter < maxIter && (dzRe * dzRe + dzIm * dzIm) < 256.0) {' + LineEnding +
    '        if (useDEM) {' + LineEnding +
    '          double tmpD = 2.0 * (dzRe * derRe - dzIm * derIm);' + LineEnding +
    '          derIm = 2.0 * (dzRe * derIm + dzIm * derRe);' + LineEnding +
    '          derRe = tmpD;' + LineEnding +
    '        }' + LineEnding +
    '        double tmp = dzRe * dzRe - dzIm * dzIm + jcx;' + LineEnding +
    '        dzIm = 2.0 * dzRe * dzIm + jcy;' + LineEnding +
    '        dzRe = tmp;' + LineEnding +
    '        iter++;' + LineEnding +
    '      }' + LineEnding +
    '      outIter[idx] = iter;' + LineEnding +
    '      outSmooth[idx] = compute_smooth(iter, maxIter, (float)(dzRe * dzRe + dzIm * dzIm));' + LineEnding +
    '      if (useDEM && iter < maxIter) outDEM[idx] = compute_dem((float)(dzRe * dzRe + dzIm * dzIm), (float)(derRe * derRe + derIm * derIm), (float)fabs(stepRe));' + LineEnding +
    '      return;' + LineEnding +
    '    }' + LineEnding +
    '    double2 zRef = refOrbit[iter];' + LineEnding +
    '    double zRefX = zRef.x;' + LineEnding +
    '    double zRefY = zRef.y;' + LineEnding +
    '    double fullRe = zRefX + dzRe * dScale;' + LineEnding +
    '    double fullIm = zRefY + dzIm * dScale;' + LineEnding +
    '    double mag2 = fullRe * fullRe + fullIm * fullIm;' + LineEnding +
    '    if (mag2 >= 256.0) {' + LineEnding +
    '      outIter[idx] = iter;' + LineEnding +
    '      outSmooth[idx] = compute_smooth(iter, maxIter, (float)mag2);' + LineEnding +
    '      if (useDEM) outDEM[idx] = compute_dem((float)mag2, (float)(derRe * derRe + derIm * derIm), (float)fabs(stepRe));' + LineEnding +
    '      return;' + LineEnding +
    '    }' + LineEnding +
    '    double refMag2 = zRefX * zRefX + zRefY * zRefY;' + LineEnding +
    '    if (refMag2 > 1e-12 && mag2 < refMag2 * 1e-12) { outIter[idx] = -1; outSmooth[idx] = (float)maxIter; return; }' + LineEnding +
    '    if (useDEM) {' + LineEnding +
    '      double nextDerRe = 2.0 * (fullRe * derRe - fullIm * derIm);' + LineEnding +
    '      derIm = 2.0 * (fullRe * derIm + fullIm * derRe);' + LineEnding +
    '      derRe = nextDerRe;' + LineEnding +
    '    }' + LineEnding +
    '    double nextRe = 2.0 * (zRefX * dzRe - zRefY * dzIm) + dScale * (dzRe * dzRe - dzIm * dzIm);' + LineEnding +
    '    double nextIm = 2.0 * (zRefX * dzIm + zRefY * dzRe) + dScale * (2.0 * dzRe * dzIm);' + LineEnding +
    '    dzRe = nextRe; dzIm = nextIm;' + LineEnding +
    '    iter++;' + LineEnding +
    '    if (iter > maxRefIter) {' + LineEnding +
    '      if (useDEM) {' + LineEnding +
    '        double tmpD = 2.0 * (fullRe * derRe - fullIm * derIm);' + LineEnding +
    '        derIm = 2.0 * (fullRe * derIm + fullIm * derRe);' + LineEnding +
    '        derRe = tmpD;' + LineEnding +
    '      }' + LineEnding +
    '      dzRe = fullRe; dzIm = fullIm;' + LineEnding +
    '      double tmp = dzRe * dzRe - dzIm * dzIm + jcx;' + LineEnding +
    '      dzIm = 2.0 * dzRe * dzIm + jcy;' + LineEnding +
    '      dzRe = tmp;' + LineEnding +
    '    }' + LineEnding +
    '  }' + LineEnding +
    '  outIter[idx] = maxIter;' + LineEnding +
    '  outSmooth[idx] = (float)maxIter;' + LineEnding +
    '}';
    OPENCL_KERNEL_FP32_SRC =
    OPENCL_SHARED_HELPERS +
    '__kernel void mandelbrot_gpu(' + LineEnding +
    '  const int width, const int height, const int maxIter,' + LineEnding +
    '  const int usePerturb, const int useDEM, const int formulaType,' + LineEnding +
    '  const float startRe, const float startIm,' + LineEnding +
    '  const float stepRe, const float stepIm,' + LineEnding +
    '  const float invScale, const float fScale,' + LineEnding +
    '  __global const float2* refOrbit, const int maxRefIter, const int skipIter,' + LineEnding +
    '  const float skipARe, const float skipAIm,' + LineEnding +
    '  const float skipBRe, const float skipBIm,' + LineEnding +
    '  const float skipCRe, const float skipCIm,' + LineEnding +
    '  __global int* outIter, __global float* outSmooth, __global float* outDEM)' + LineEnding +
    '{' + LineEnding +
    '  int x = get_global_id(0);' + LineEnding +
    '  int y = get_global_id(1);' + LineEnding +
    '  if (x >= width || y >= height) return;' + LineEnding +
    '  int idx = y * width + x;' + LineEnding +
    '  float cRe = startRe + (float)x * stepRe;' + LineEnding +
    '  float cIm = startIm + (float)y * stepIm;' + LineEnding +
    '  outDEM[idx] = 1.0f;' + LineEnding +
    '  if (formulaType == 0) {' + LineEnding +
    '    float cy2 = cIm * cIm;' + LineEnding +
    '    float dx = cRe + 1.0f;' + LineEnding +
    '    if (dx * dx + cy2 < 0.0625f) { outIter[idx] = maxIter; outSmooth[idx] = (float)maxIter; return; }' + LineEnding +
    '    dx = cRe - 0.25f;' + LineEnding +
    '    float q = dx * dx + cy2;' + LineEnding +
    '    if (q * (q + dx) < 0.25f * cy2) { outIter[idx] = maxIter; outSmooth[idx] = (float)maxIter; return; }' + LineEnding +
    '  }' + LineEnding +
    '  float zx = 0.0f, zy = 0.0f, prevX = 0.0f, prevY = 0.0f, dzx = 0.0f, dzy = 0.0f;' + LineEnding +
    '  int iter = 0;' + LineEnding +
    '  while (iter < maxIter && (zx * zx + zy * zy) < 256.0f) {' + LineEnding +
    '    int done = step_fractal_fp32(formulaType, 0, &zx, &zy, &prevX, &prevY, &dzx, &dzy, cRe, cIm, useDEM);' + LineEnding +
    '    iter++;' + LineEnding +
    '    if (done) break;' + LineEnding +
    '  }' + LineEnding +
    '  outIter[idx] = iter;' + LineEnding +
    '  outSmooth[idx] = compute_smooth(iter, maxIter, zx * zx + zy * zy);' + LineEnding +
    '  if (useDEM && iter < maxIter) outDEM[idx] = compute_dem(zx * zx + zy * zy, dzx * dzx + dzy * dzy, fabs(stepRe));' + LineEnding +
    '}' + LineEnding +
    '__kernel void julia_gpu(' + LineEnding +
    '  const int width, const int height, const int maxIter,' + LineEnding +
    '  const int usePerturb, const int useDEM, const int formulaType,' + LineEnding +
    '  const float jcx, const float jcy,' + LineEnding +
    '  const float startRe, const float startIm,' + LineEnding +
    '  const float stepRe, const float stepIm,' + LineEnding +
    '  const float invScale, const float fScale,' + LineEnding +
    '  __global const float2* refOrbit, const int maxRefIter, const int skipIter,' + LineEnding +
    '  const float skipARe, const float skipAIm,' + LineEnding +
    '  const float skipBRe, const float skipBIm,' + LineEnding +
    '  const float skipCRe, const float skipCIm,' + LineEnding +
    '  __global int* outIter, __global float* outSmooth, __global float* outDEM)' + LineEnding +
    '{' + LineEnding +
    '  int x = get_global_id(0);' + LineEnding +
    '  int y = get_global_id(1);' + LineEnding +
    '  if (x >= width || y >= height) return;' + LineEnding +
    '  int idx = y * width + x;' + LineEnding +
    '  float zx = startRe + (float)x * stepRe;' + LineEnding +
    '  float zy = startIm + (float)y * stepIm;' + LineEnding +
    '  outDEM[idx] = 1.0f;' + LineEnding +
    '  float prevX = 0.0f, prevY = 0.0f, dzx = 1.0f, dzy = 0.0f;' + LineEnding +
    '  int iter = 0;' + LineEnding +
    '  while (iter < maxIter && (zx * zx + zy * zy) < 256.0f) {' + LineEnding +
    '    int done = step_fractal_fp32(formulaType, 1, &zx, &zy, &prevX, &prevY, &dzx, &dzy, jcx, jcy, useDEM);' + LineEnding +
    '    iter++;' + LineEnding +
    '    if (done) break;' + LineEnding +
    '  }' + LineEnding +
    '  outIter[idx] = iter;' + LineEnding +
    '  outSmooth[idx] = compute_smooth(iter, maxIter, zx * zx + zy * zy);' + LineEnding +
    '  if (useDEM && iter < maxIter) outDEM[idx] = compute_dem(zx * zx + zy * zy, dzx * dzx + dzy * dzy, fabs(stepRe));' + LineEnding +
    '}';

function ClampToSingle(val: double): single; inline;
begin
  if val > 1e30 then Result := 1e30
  else if val < -1e30 then Result := -1e30
  else
    Result := single(val);
end;

function TOpenCLFractalEngine.GetGPUCount: integer;
begin
  Result := Length(fGPUs);
end;

function TOpenCLFractalEngine.GetGPUName(Index: integer): string;
begin
  if (Index >= 0) and (Index < Length(fGPUs)) then
    Result := fGPUs[Index].Name
  else
    Result := '';
end;

function TOpenCLFractalEngine.UsesFP32Only(GPUIndex: integer): boolean;
var
  g: integer;
begin
  Result := False;
  if not fAvailable then Exit;
  if (GPUIndex >= 0) and (GPUIndex < Length(fGPUs)) then
    Result := not fGPUs[GPUIndex].SupportsFP64
  else
  begin
    for g := 0 to High(fGPUs) do
      if not fGPUs[g].SupportsFP64 then
        Exit(True);
  end;
end;

function TOpenCLFractalEngine.GetBestGPUIndex: integer;
var
  g: integer;
  bestFP64Idx, bestFP32Idx: integer;
  bestFP64CU, bestFP32CU: uint32;
begin
  Result := -1;
  if not fAvailable then Exit;

  bestFP64Idx := -1;
  bestFP64CU := 0;
  bestFP32Idx := -1;
  bestFP32CU := 0;

  for g := 0 to High(fGPUs) do
  begin
    if fGPUs[g].SupportsFP64 then
    begin
      if (bestFP64Idx < 0) or (fGPUs[g].ComputeUnits > bestFP64CU) then
      begin
        bestFP64Idx := g;
        bestFP64CU := fGPUs[g].ComputeUnits;
      end;
    end
    else
    begin
      if (bestFP32Idx < 0) or (fGPUs[g].ComputeUnits > bestFP32CU) then
      begin
        bestFP32Idx := g;
        bestFP32CU := fGPUs[g].ComputeUnits;
      end;
    end;
  end;

  if bestFP64Idx >= 0 then
    Result := bestFP64Idx
  else
    Result := bestFP32Idx;
end;

constructor TOpenCLFractalEngine.Create;
var
  libName: string;
  platforms: array[0..7] of Tcl_platform_id;
  devices: array[0..7] of Tcl_device_id;
  numPlatforms, numDevices, pIdx, dIdx: uint32;
  fp64Cfg: uint64;
  cuCount: uint32;
  nameBuf: array[0..255] of ansichar;
  err: Tcl_int;
  srcPtr: pchar;
  srcLen: Tsize_t;
  state: TGPUDeviceState;
begin
  inherited Create;
  fAvailable := False;
  SetLength(fGPUs, 0);
  fLastError := 'OpenCL library not found';
  numPlatforms := 0;
  numDevices := 0;
  {$IFDEF WINDOWS}
  libName := 'OpenCL.dll';
  {$ELSE}
  libName := 'libOpenCL.so.1';
  {$ENDIF}
  fLibHandle := LoadLibrary(libName);
  if fLibHandle = NilHandle then Exit;
  Pointer(clGetPlatformIDs) :=
    GetProcedureAddress(fLibHandle, 'clGetPlatformIDs');
  Pointer(clGetDeviceIDs) :=
    GetProcedureAddress(fLibHandle, 'clGetDeviceIDs');
  Pointer(clGetDeviceInfo) :=
    GetProcedureAddress(fLibHandle, 'clGetDeviceInfo');
  Pointer(clCreateContext) :=
    GetProcedureAddress(fLibHandle, 'clCreateContext');
  Pointer(clCreateCommandQueue) :=
    GetProcedureAddress(fLibHandle, 'clCreateCommandQueue');
  Pointer(clCreateProgramWithSource) :=
    GetProcedureAddress(fLibHandle, 'clCreateProgramWithSource');
  Pointer(clBuildProgram) :=
    GetProcedureAddress(fLibHandle, 'clBuildProgram');
  Pointer(clCreateKernel) :=
    GetProcedureAddress(fLibHandle, 'clCreateKernel');
  Pointer(clCreateBuffer) :=
    GetProcedureAddress(fLibHandle, 'clCreateBuffer');
  Pointer(clSetKernelArg) :=
    GetProcedureAddress(fLibHandle, 'clSetKernelArg');
  Pointer(clEnqueueNDRangeKernel) :=
    GetProcedureAddress(fLibHandle, 'clEnqueueNDRangeKernel');
  Pointer(clEnqueueReadBuffer) :=
    GetProcedureAddress(fLibHandle, 'clEnqueueReadBuffer');
  Pointer(clFinish) := GetProcedureAddress(fLibHandle, 'clFinish');
  Pointer(clReleaseMemObject) :=
    GetProcedureAddress(fLibHandle, 'clReleaseMemObject');
  Pointer(clReleaseKernel) :=
    GetProcedureAddress(fLibHandle, 'clReleaseKernel');
  Pointer(clReleaseProgram) :=
    GetProcedureAddress(fLibHandle, 'clReleaseProgram');
  Pointer(clReleaseCommandQueue) :=
    GetProcedureAddress(fLibHandle, 'clReleaseCommandQueue');
  Pointer(clReleaseContext) :=
    GetProcedureAddress(fLibHandle, 'clReleaseContext');
  if not Assigned(clGetPlatformIDs) then Exit;
  if (clGetPlatformIDs(8, @platforms[0], @numPlatforms) <> CL_SUCCESS) or
    (numPlatforms = 0) then
  begin
    fLastError := 'No OpenCL platforms';
    Exit;
  end;
  for pIdx := 0 to numPlatforms - 1 do
  begin
    if (clGetDeviceIDs(platforms[pIdx], CL_DEVICE_TYPE_GPU, 8, @devices[0],
      @numDevices) = CL_SUCCESS) and (numDevices > 0) then
    begin
      for dIdx := 0 to numDevices - 1 do
      begin
        FillChar(state, SizeOf(state), 0);
        state.Device := devices[dIdx];
        fp64Cfg := 0;
        if Assigned(clGetDeviceInfo) then
          clGetDeviceInfo(state.Device, CL_DEVICE_DOUBLE_FP_CONFIG,
            SizeOf(fp64Cfg), @fp64Cfg, nil);
        state.SupportsFP64 := (fp64Cfg <> 0);
        FillChar(nameBuf, SizeOf(nameBuf), 0);
        if Assigned(clGetDeviceInfo) and
          (clGetDeviceInfo(state.Device, CL_DEVICE_NAME, SizeOf(nameBuf) - 1,
          @nameBuf[0], nil) = CL_SUCCESS) then
          state.Name := Trim(string(pansichar(@nameBuf[0])))
        else
          state.Name := 'OpenCL GPU';
        cuCount := 1;
        if Assigned(clGetDeviceInfo) then
          clGetDeviceInfo(state.Device, CL_DEVICE_MAX_COMPUTE_UNITS,
            SizeOf(cuCount), @cuCount, nil);
        if cuCount < 1 then cuCount := 1;
        state.ComputeUnits := cuCount;
        state.Context := clCreateContext(nil, 1, @state.Device, nil, nil, @err);
        if err <> CL_SUCCESS then Continue;
        state.Queue := clCreateCommandQueue(state.Context, state.Device, 0, @err);
        if err <> CL_SUCCESS then
        begin
          clReleaseContext(state.Context);
          Continue;
        end;
        if state.SupportsFP64 then
        begin
          srcPtr := PChar(OPENCL_KERNEL_FP64_SRC);
          srcLen := Length(OPENCL_KERNEL_FP64_SRC);
        end
        else
        begin
          srcPtr := PChar(OPENCL_KERNEL_FP32_SRC);
          srcLen := Length(OPENCL_KERNEL_FP32_SRC);
        end;
        state.ProgramObj := clCreateProgramWithSource(state.Context,
          1, @srcPtr, @srcLen, @err);
        if err <> CL_SUCCESS then
        begin
          clReleaseCommandQueue(state.Queue);
          clReleaseContext(state.Context);
          Continue;
        end;
        if clBuildProgram(state.ProgramObj, 1, @state.Device, nil, nil, nil) <>
          CL_SUCCESS then
        begin
          clReleaseProgram(state.ProgramObj);
          clReleaseCommandQueue(state.Queue);
          clReleaseContext(state.Context);
          Continue;
        end;
        state.KernelMandel := clCreateKernel(state.ProgramObj, 'mandelbrot_gpu', @err);
        state.KernelJulia := clCreateKernel(state.ProgramObj, 'julia_gpu', @err);
        if (state.KernelMandel <> nil) and (state.KernelJulia <> nil) then
        begin
          SetLength(fGPUs, Length(fGPUs) + 1);
          fGPUs[High(fGPUs)] := state;
        end
        else
        begin
          if state.KernelJulia <> nil then clReleaseKernel(state.KernelJulia);
          if state.KernelMandel <> nil then clReleaseKernel(state.KernelMandel);
          clReleaseProgram(state.ProgramObj);
          clReleaseCommandQueue(state.Queue);
          clReleaseContext(state.Context);
        end;
      end;
    end;
  end;
  fAvailable := Length(fGPUs) > 0;
  if fAvailable then
    fLastError := ''
  else
    fLastError := 'No OpenCL GPU found';
end;

destructor TOpenCLFractalEngine.Destroy;
var
  i: integer;
begin
  for i := 0 to High(fGPUs) do
  begin
    if Assigned(fGPUs[i].KernelJulia) then clReleaseKernel(fGPUs[i].KernelJulia);
    if Assigned(fGPUs[i].KernelMandel) then clReleaseKernel(fGPUs[i].KernelMandel);
    if Assigned(fGPUs[i].ProgramObj) then clReleaseProgram(fGPUs[i].ProgramObj);
    if Assigned(fGPUs[i].Queue) then clReleaseCommandQueue(fGPUs[i].Queue);
    if Assigned(fGPUs[i].Context) then clReleaseContext(fGPUs[i].Context);
  end;
  SetLength(fGPUs, 0);
  if fLibHandle <> NilHandle then FreeLibrary(fLibHandle);
  inherited Destroy;
end;

function TOpenCLFractalEngine.RenderMandelbrotGPU(GPUIndex, FormulaType: integer;
  Width, Height, MaxIter: integer; UsePerturb, UseDEM: boolean;
  startRe, startIm, stepRe, stepIm: double; const RefOrbit: array of double;
  MaxRefIter, SkipIter: integer;
  SkipARe, SkipAIm, SkipBRe, SkipBIm, SkipCRe, SkipCIm: double;
  var OutIter: array of int32; var OutSmooth, OutDEM: array of single): boolean;
type
  TSliceJob = record
    Active: boolean;
    GPU: TGPUDeviceState;
    StartRow, RowCount: integer;
    bufRef, bufIter, bufSmooth, bufDEM: Tcl_mem;
  end;
var
  jobs: array of TSliceJob;
  firstG, lastG, g, numActive, totalCU, curRow, sliceH, slicePixels: integer;
  err: Tcl_int;
  globalWork: array[0..1] of Tsize_t;
  totalPixels: SizeInt;
  pFlag, dFlag, fType: int32;
  scaleD, invScaleD, sliceStartImD: double;
  fScale, fInvScale, fStartRe, fSliceStartIm, fStepRe, fStepIm: single;
  fSkipARe, fSkipAIm, fSkipBRe, fSkipBIm, fSkipCRe, fSkipCIm: single;
  dummyRefD: array[0..1] of double;
  dummyRefF: array[0..1] of single;
begin
  Result := False;
  if (not fAvailable) or (Width <= 0) or (Height <= 0) then Exit;
  totalPixels := SizeInt(Width) * Height;
  if (Length(OutIter) < totalPixels) or (Length(OutSmooth) < totalPixels) or
    (Length(OutDEM) < totalPixels) then Exit;
  if (GPUIndex >= 0) and (GPUIndex < Length(fGPUs)) then
  begin
    firstG := GPUIndex;
    lastG := GPUIndex;
  end
  else
  begin
    firstG := 0;
    lastG := High(fGPUs);
  end;
  numActive := lastG - firstG + 1;
  SetLength(jobs, numActive);
  totalCU := 0;
  for g := firstG to lastG do
    Inc(totalCU, fGPUs[g].ComputeUnits);
  if totalCU < 1 then totalCU := numActive;
  fType := FormulaType;
  if UsePerturb and (fType = 0) then
  begin
    pFlag := 1;
    scaleD := Abs(stepRe) * Width;
    if scaleD <= 0.0 then scaleD := 1e-60;
    invScaleD := 1.0 / scaleD;
    fScale := ClampToSingle(scaleD);
    fInvScale := ClampToSingle(invScaleD);
    fStartRe := ClampToSingle(startRe * invScaleD);
    fStepRe := ClampToSingle(stepRe * invScaleD);
    fStepIm := ClampToSingle(stepIm * invScaleD);
  end
  else
  begin
    pFlag := 0;
    scaleD := 1.0;
    invScaleD := 1.0;
    fScale := 1.0;
    fInvScale := 1.0;
    fStartRe := single(startRe);
    fStepRe := single(stepRe);
    fStepIm := single(stepIm);
  end;
  if UseDEM then dFlag := 1
  else
    dFlag := 0;
  fSkipARe := ClampToSingle(SkipARe);
  fSkipAIm := ClampToSingle(SkipAIm);
  fSkipBRe := ClampToSingle(SkipBRe);
  fSkipBIm := ClampToSingle(SkipBIm);
  fSkipCRe := ClampToSingle(SkipCRe);
  fSkipCIm := ClampToSingle(SkipCIm);
  dummyRefD[0] := 0.0;
  dummyRefD[1] := 0.0;
  dummyRefF[0] := 0.0;
  dummyRefF[1] := 0.0;
  curRow := 0;
  for g := 0 to numActive - 1 do
  begin
    jobs[g].Active := False;
    jobs[g].GPU := fGPUs[firstG + g];
    if g = numActive - 1 then
      sliceH := Height - curRow
    else
      sliceH := Round((Height * jobs[g].GPU.ComputeUnits) / totalCU);
    if sliceH <= 0 then Continue;
    jobs[g].StartRow := curRow;
    jobs[g].RowCount := sliceH;
    Inc(curRow, sliceH);
    slicePixels := Width * sliceH;
    sliceStartImD := startIm + jobs[g].StartRow * stepIm;
    if pFlag = 1 then
      fSliceStartIm := ClampToSingle(sliceStartImD * invScaleD)
    else
      fSliceStartIm := single(sliceStartImD);
    if jobs[g].GPU.SupportsFP64 then
    begin
      if (pFlag = 1) and (Length(RefOrbit) >= 2) then
        jobs[g].bufRef := clCreateBuffer(jobs[g].GPU.Context,
          CL_MEM_READ_ONLY or CL_MEM_COPY_HOST_PTR, Length(RefOrbit) * SizeOf(double),
          @RefOrbit[0], @err)
      else
        jobs[g].bufRef := clCreateBuffer(jobs[g].GPU.Context,
          CL_MEM_READ_ONLY or CL_MEM_COPY_HOST_PTR, 2 * SizeOf(double), @dummyRefD[0], @err);
    end
    else
      jobs[g].bufRef := clCreateBuffer(jobs[g].GPU.Context,
        CL_MEM_READ_ONLY or CL_MEM_COPY_HOST_PTR, 2 * SizeOf(single), @dummyRefF[0], @err);
    if err <> CL_SUCCESS then Exit;
    jobs[g].bufIter := clCreateBuffer(jobs[g].GPU.Context, CL_MEM_WRITE_ONLY,
      slicePixels * SizeOf(int32), nil, @err);
    jobs[g].bufSmooth := clCreateBuffer(jobs[g].GPU.Context, CL_MEM_WRITE_ONLY,
      slicePixels * SizeOf(single), nil, @err);
    jobs[g].bufDEM := clCreateBuffer(jobs[g].GPU.Context, CL_MEM_WRITE_ONLY,
      slicePixels * SizeOf(single), nil, @err);
    jobs[g].Active := True;
    clSetKernelArg(jobs[g].GPU.KernelMandel, 0, SizeOf(int32), @Width);
    clSetKernelArg(jobs[g].GPU.KernelMandel, 1, SizeOf(int32), @sliceH);
    clSetKernelArg(jobs[g].GPU.KernelMandel, 2, SizeOf(int32), @MaxIter);
    clSetKernelArg(jobs[g].GPU.KernelMandel, 3, SizeOf(int32), @pFlag);
    clSetKernelArg(jobs[g].GPU.KernelMandel, 4, SizeOf(int32), @dFlag);
    clSetKernelArg(jobs[g].GPU.KernelMandel, 5, SizeOf(int32), @fType);
    if jobs[g].GPU.SupportsFP64 then
    begin
      clSetKernelArg(jobs[g].GPU.KernelMandel, 6, SizeOf(double), @startRe);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 7, SizeOf(double), @sliceStartImD);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 8, SizeOf(double), @stepRe);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 9, SizeOf(double), @stepIm);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 10, SizeOf(double), @invScaleD);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 11, SizeOf(double), @scaleD);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 12, SizeOf(Tcl_mem), @jobs[g].bufRef);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 13, SizeOf(int32), @MaxRefIter);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 14, SizeOf(int32), @SkipIter);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 15, SizeOf(double), @SkipARe);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 16, SizeOf(double), @SkipAIm);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 17, SizeOf(double), @SkipBRe);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 18, SizeOf(double), @SkipBIm);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 19, SizeOf(double), @SkipCRe);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 20, SizeOf(double), @SkipCIm);
    end
    else
    begin
      clSetKernelArg(jobs[g].GPU.KernelMandel, 6, SizeOf(single), @fStartRe);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 7, SizeOf(single), @fSliceStartIm);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 8, SizeOf(single), @fStepRe);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 9, SizeOf(single), @fStepIm);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 10, SizeOf(single), @fInvScale);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 11, SizeOf(single), @fScale);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 12, SizeOf(Tcl_mem), @jobs[g].bufRef);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 13, SizeOf(int32), @MaxRefIter);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 14, SizeOf(int32), @SkipIter);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 15, SizeOf(single), @fSkipARe);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 16, SizeOf(single), @fSkipAIm);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 17, SizeOf(single), @fSkipBRe);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 18, SizeOf(single), @fSkipBIm);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 19, SizeOf(single), @fSkipCRe);
      clSetKernelArg(jobs[g].GPU.KernelMandel, 20, SizeOf(single), @fSkipCIm);
    end;
    clSetKernelArg(jobs[g].GPU.KernelMandel, 21, SizeOf(Tcl_mem), @jobs[g].bufIter);
    clSetKernelArg(jobs[g].GPU.KernelMandel, 22, SizeOf(Tcl_mem), @jobs[g].bufSmooth);
    clSetKernelArg(jobs[g].GPU.KernelMandel, 23, SizeOf(Tcl_mem), @jobs[g].bufDEM);
    globalWork[0] := Width;
    globalWork[1] := sliceH;
    clEnqueueNDRangeKernel(jobs[g].GPU.Queue, jobs[g].GPU.KernelMandel,
      2, nil, @globalWork[0], nil, 0, nil, nil);
  end;
  try
    for g := 0 to numActive - 1 do
    begin
      if not jobs[g].Active then Continue;
      if Assigned(clFinish) then clFinish(jobs[g].GPU.Queue);
      slicePixels := Width * jobs[g].RowCount;
      clEnqueueReadBuffer(jobs[g].GPU.Queue, jobs[g].bufIter, CL_TRUE,
        0, slicePixels * SizeOf(int32), @OutIter[jobs[g].StartRow * Width], 0, nil, nil);
      clEnqueueReadBuffer(jobs[g].GPU.Queue, jobs[g].bufSmooth, CL_TRUE,
        0, slicePixels * SizeOf(single), @OutSmooth[jobs[g].StartRow * Width], 0, nil, nil);
      clEnqueueReadBuffer(jobs[g].GPU.Queue, jobs[g].bufDEM, CL_TRUE,
        0, slicePixels * SizeOf(single), @OutDEM[jobs[g].StartRow * Width], 0, nil, nil);
    end;
    Result := True;
  finally
    for g := 0 to numActive - 1 do
      if jobs[g].Active then
      begin
        clReleaseMemObject(jobs[g].bufDEM);
        clReleaseMemObject(jobs[g].bufSmooth);
        clReleaseMemObject(jobs[g].bufIter);
        clReleaseMemObject(jobs[g].bufRef);
      end;
  end;
end;

function TOpenCLFractalEngine.RenderJuliaGPU(GPUIndex, FormulaType: integer;
  Width, Height, MaxIter: integer; UsePerturb, UseDEM: boolean;
  jcx, jcy, startRe, startIm, stepRe, stepIm: double;
  const RefOrbit: array of double; MaxRefIter, SkipIter: integer;
  SkipARe, SkipAIm, SkipBRe, SkipBIm, SkipCRe, SkipCIm: double;
  var OutIter: array of int32; var OutSmooth, OutDEM: array of single): boolean;
type
  TSliceJob = record
    Active: boolean;
    GPU: TGPUDeviceState;
    StartRow, RowCount: integer;
    bufRef, bufIter, bufSmooth, bufDEM: Tcl_mem;
  end;
var
  jobs: array of TSliceJob;
  firstG, lastG, g, numActive, totalCU, curRow, sliceH, slicePixels: integer;
  err: Tcl_int;
  globalWork: array[0..1] of Tsize_t;
  totalPixels: SizeInt;
  pFlag, dFlag, fType: int32;
  scaleD, invScaleD, sliceStartImD: double;
  fJcx, fJcy, fScale, fInvScale, fStartRe, fSliceStartIm, fStepRe, fStepIm: single;
  fSkipARe, fSkipAIm, fSkipBRe, fSkipBIm, fSkipCRe, fSkipCIm: single;
  dummyRefD: array[0..1] of double;
  dummyRefF: array[0..1] of single;
begin
  Result := False;
  if (not fAvailable) or (Width <= 0) or (Height <= 0) then Exit;
  totalPixels := SizeInt(Width) * Height;
  if (Length(OutIter) < totalPixels) or (Length(OutSmooth) < totalPixels) or
    (Length(OutDEM) < totalPixels) then Exit;
  if (GPUIndex >= 0) and (GPUIndex < Length(fGPUs)) then
  begin
    firstG := GPUIndex;
    lastG := GPUIndex;
  end
  else
  begin
    firstG := 0;
    lastG := High(fGPUs);
  end;
  numActive := lastG - firstG + 1;
  SetLength(jobs, numActive);
  totalCU := 0;
  for g := firstG to lastG do
    Inc(totalCU, fGPUs[g].ComputeUnits);
  if totalCU < 1 then totalCU := numActive;
  fType := FormulaType;
  if UsePerturb and (fType = 0) then
  begin
    pFlag := 1;
    scaleD := Abs(stepRe) * Width;
    if scaleD <= 0.0 then scaleD := 1e-60;
    invScaleD := 1.0 / scaleD;
    fScale := ClampToSingle(scaleD);
    fInvScale := ClampToSingle(invScaleD);
    fStartRe := ClampToSingle(startRe * invScaleD);
    fStepRe := ClampToSingle(stepRe * invScaleD);
    fStepIm := ClampToSingle(stepIm * invScaleD);
  end
  else
  begin
    pFlag := 0;
    scaleD := 1.0;
    invScaleD := 1.0;
    fScale := 1.0;
    fInvScale := 1.0;
    fStartRe := single(startRe);
    fStepRe := single(stepRe);
    fStepIm := single(stepIm);
  end;
  if UseDEM then dFlag := 1
  else
    dFlag := 0;
  fJcx := single(jcx);
  fJcy := single(jcy);
  fSkipARe := ClampToSingle(SkipARe);
  fSkipAIm := ClampToSingle(SkipAIm);
  fSkipBRe := ClampToSingle(SkipBRe);
  fSkipBIm := ClampToSingle(SkipBIm);
  fSkipCRe := ClampToSingle(SkipCRe);
  fSkipCIm := ClampToSingle(SkipCIm);
  dummyRefD[0] := 0.0;
  dummyRefD[1] := 0.0;
  dummyRefF[0] := 0.0;
  dummyRefF[1] := 0.0;
  curRow := 0;
  for g := 0 to numActive - 1 do
  begin
    jobs[g].Active := False;
    jobs[g].GPU := fGPUs[firstG + g];
    if g = numActive - 1 then
      sliceH := Height - curRow
    else
      sliceH := Round((Height * jobs[g].GPU.ComputeUnits) / totalCU);
    if sliceH <= 0 then Continue;
    jobs[g].StartRow := curRow;
    jobs[g].RowCount := sliceH;
    Inc(curRow, sliceH);
    slicePixels := Width * sliceH;
    sliceStartImD := startIm + jobs[g].StartRow * stepIm;
    if pFlag = 1 then
      fSliceStartIm := ClampToSingle(sliceStartImD * invScaleD)
    else
      fSliceStartIm := single(sliceStartImD);
    if jobs[g].GPU.SupportsFP64 then
    begin
      if (pFlag = 1) and (Length(RefOrbit) >= 2) then
        jobs[g].bufRef := clCreateBuffer(jobs[g].GPU.Context,
          CL_MEM_READ_ONLY or CL_MEM_COPY_HOST_PTR, Length(RefOrbit) * SizeOf(double),
          @RefOrbit[0], @err)
      else
        jobs[g].bufRef := clCreateBuffer(jobs[g].GPU.Context,
          CL_MEM_READ_ONLY or CL_MEM_COPY_HOST_PTR, 2 * SizeOf(double), @dummyRefD[0], @err);
    end
    else
      jobs[g].bufRef := clCreateBuffer(jobs[g].GPU.Context,
        CL_MEM_READ_ONLY or CL_MEM_COPY_HOST_PTR, 2 * SizeOf(single), @dummyRefF[0], @err);
    if err <> CL_SUCCESS then Exit;
    jobs[g].bufIter := clCreateBuffer(jobs[g].GPU.Context, CL_MEM_WRITE_ONLY,
      slicePixels * SizeOf(int32), nil, @err);
    jobs[g].bufSmooth := clCreateBuffer(jobs[g].GPU.Context, CL_MEM_WRITE_ONLY,
      slicePixels * SizeOf(single), nil, @err);
    jobs[g].bufDEM := clCreateBuffer(jobs[g].GPU.Context, CL_MEM_WRITE_ONLY,
      slicePixels * SizeOf(single), nil, @err);
    jobs[g].Active := True;
    clSetKernelArg(jobs[g].GPU.KernelJulia, 0, SizeOf(int32), @Width);
    clSetKernelArg(jobs[g].GPU.KernelJulia, 1, SizeOf(int32), @sliceH);
    clSetKernelArg(jobs[g].GPU.KernelJulia, 2, SizeOf(int32), @MaxIter);
    clSetKernelArg(jobs[g].GPU.KernelJulia, 3, SizeOf(int32), @pFlag);
    clSetKernelArg(jobs[g].GPU.KernelJulia, 4, SizeOf(int32), @dFlag);
    clSetKernelArg(jobs[g].GPU.KernelJulia, 5, SizeOf(int32), @fType);
    if jobs[g].GPU.SupportsFP64 then
    begin
      clSetKernelArg(jobs[g].GPU.KernelJulia, 6, SizeOf(double), @jcx);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 7, SizeOf(double), @jcy);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 8, SizeOf(double), @startRe);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 9, SizeOf(double), @sliceStartImD);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 10, SizeOf(double), @stepRe);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 11, SizeOf(double), @stepIm);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 12, SizeOf(double), @invScaleD);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 13, SizeOf(double), @scaleD);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 14, SizeOf(Tcl_mem), @jobs[g].bufRef);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 15, SizeOf(int32), @MaxRefIter);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 16, SizeOf(int32), @SkipIter);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 17, SizeOf(double), @SkipARe);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 18, SizeOf(double), @SkipAIm);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 19, SizeOf(double), @SkipBRe);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 20, SizeOf(double), @SkipBIm);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 21, SizeOf(double), @SkipCRe);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 22, SizeOf(double), @SkipCIm);
    end
    else
    begin
      clSetKernelArg(jobs[g].GPU.KernelJulia, 6, SizeOf(single), @fJcx);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 7, SizeOf(single), @fJcy);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 8, SizeOf(single), @fStartRe);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 9, SizeOf(single), @fSliceStartIm);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 10, SizeOf(single), @fStepRe);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 11, SizeOf(single), @fStepIm);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 12, SizeOf(single), @fInvScale);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 13, SizeOf(single), @fScale);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 14, SizeOf(Tcl_mem), @jobs[g].bufRef);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 15, SizeOf(int32), @MaxRefIter);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 16, SizeOf(int32), @SkipIter);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 17, SizeOf(single), @fSkipARe);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 18, SizeOf(single), @fSkipAIm);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 19, SizeOf(single), @fSkipBRe);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 20, SizeOf(single), @fSkipBIm);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 21, SizeOf(single), @fSkipCRe);
      clSetKernelArg(jobs[g].GPU.KernelJulia, 22, SizeOf(single), @fSkipCIm);
    end;
    clSetKernelArg(jobs[g].GPU.KernelJulia, 23, SizeOf(Tcl_mem), @jobs[g].bufIter);
    clSetKernelArg(jobs[g].GPU.KernelJulia, 24, SizeOf(Tcl_mem), @jobs[g].bufSmooth);
    clSetKernelArg(jobs[g].GPU.KernelJulia, 25, SizeOf(Tcl_mem), @jobs[g].bufDEM);
    globalWork[0] := Width;
    globalWork[1] := sliceH;
    clEnqueueNDRangeKernel(jobs[g].GPU.Queue, jobs[g].GPU.KernelJulia,
      2, nil, @globalWork[0], nil, 0, nil, nil);
  end;
  try
    for g := 0 to numActive - 1 do
    begin
      if not jobs[g].Active then Continue;
      if Assigned(clFinish) then clFinish(jobs[g].GPU.Queue);
      slicePixels := Width * jobs[g].RowCount;
      clEnqueueReadBuffer(jobs[g].GPU.Queue, jobs[g].bufIter, CL_TRUE,
        0, slicePixels * SizeOf(int32), @OutIter[jobs[g].StartRow * Width], 0, nil, nil);
      clEnqueueReadBuffer(jobs[g].GPU.Queue, jobs[g].bufSmooth, CL_TRUE,
        0, slicePixels * SizeOf(single), @OutSmooth[jobs[g].StartRow * Width], 0, nil, nil);
      clEnqueueReadBuffer(jobs[g].GPU.Queue, jobs[g].bufDEM, CL_TRUE,
        0, slicePixels * SizeOf(single), @OutDEM[jobs[g].StartRow * Width], 0, nil, nil);
    end;
    Result := True;
  finally
    for g := 0 to numActive - 1 do
      if jobs[g].Active then
      begin
        clReleaseMemObject(jobs[g].bufDEM);
        clReleaseMemObject(jobs[g].bufSmooth);
        clReleaseMemObject(jobs[g].bufIter);
        clReleaseMemObject(jobs[g].bufRef);
      end;
  end;
end;

end.
