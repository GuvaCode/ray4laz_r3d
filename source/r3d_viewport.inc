//r3d_viewport;



type
  TR3D_AntiAliasingMode = (
    R3D_ANTI_ALIASING_MODE_NONE = 0,
    R3D_ANTI_ALIASING_MODE_FXAA,
    R3D_ANTI_ALIASING_MODE_SMAA
  );

  TR3D_AntiAliasingPreset = (
    R3D_ANTI_ALIASING_PRESET_LOW = 0,
    R3D_ANTI_ALIASING_PRESET_MEDIUM,
    R3D_ANTI_ALIASING_PRESET_HIGH,
    R3D_ANTI_ALIASING_PRESET_ULTRA,
    R3D_ANTI_ALIASING_PRESET_COUNT
  );

  TR3D_AspectMode = (
    R3D_ASPECT_EXPAND = 0,
    R3D_ASPECT_KEEP
  );

  TR3D_UpscaleMode = (
    R3D_UPSCALE_NEAREST = 0,
    R3D_UPSCALE_LINEAR,
    R3D_UPSCALE_BICUBIC,
    R3D_UPSCALE_LANCZOS
  );

  TR3D_DownscaleMode = (
    R3D_DOWNSCALE_NEAREST = 0,
    R3D_DOWNSCALE_LINEAR,
    R3D_DOWNSCALE_RGSS,
    R3D_DOWNSCALE_PDSS
  );

  TR3D_OutputMode = (
    R3D_OUTPUT_SCENE = 0,
    R3D_OUTPUT_ALBEDO,
    R3D_OUTPUT_NORMAL,
    R3D_OUTPUT_ORM,
    R3D_OUTPUT_RADIANCE,
    R3D_OUTPUT_SPECULAR,
    R3D_OUTPUT_SSAO,
    R3D_OUTPUT_SSIL,
    R3D_OUTPUT_SSGI,
    R3D_OUTPUT_SSR,
    R3D_OUTPUT_BLOOM,
    R3D_OUTPUT_DOF
  );

type
  {* @brief Opaque viewport handle. *}
  TR3D_Viewport = record end;
  PR3D_Viewport = ^TR3D_Viewport;

  {* @brief Presentation settings of a viewport. *}
  TR3D_ViewportSettings = record
    renderScale: Single;
    renderWidth: Integer;
    renderHeight: Integer;
    aspectMode: TR3D_AspectMode;
    upscaleMode: TR3D_UpscaleMode;
    downscaleMode: TR3D_DownscaleMode;
    antiAliasingMode: TR3D_AntiAliasingMode;
    antiAliasingPreset: TR3D_AntiAliasingPreset;
    outputMode: TR3D_OutputMode;
  end;
  PR3D_ViewportSettings = ^TR3D_ViewportSettings;

  function R3D_VIEWPORT_SETTINGS_BASE: TR3D_ViewportSettings;




// ========================================
// PUBLIC API
// ========================================

function R3D_LoadViewport(capacityWidth: Integer; capacityHeight: Integer): PR3D_Viewport; cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_LoadViewport';
procedure R3D_UnloadViewport(viewport: PR3D_Viewport); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_UnloadViewport';
procedure R3D_GetViewportCapacity(viewport: PR3D_Viewport; width: PInteger; height: PInteger); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetViewportCapacity';
function R3D_GetViewportSettings(viewport: PR3D_Viewport): PR3D_ViewportSettings; cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetViewportSettings';
procedure R3D_SetViewportSettings(viewport: PR3D_Viewport; settings: PR3D_ViewportSettings); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetViewportSettings';
function R3D_GetRenderScale(viewport: PR3D_Viewport): Single; cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetRenderScale';
procedure R3D_SetRenderScale(viewport: PR3D_Viewport; scale: Single); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetRenderScale';
procedure R3D_GetRenderSize(viewport: PR3D_Viewport; width: PInteger; height: PInteger); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetRenderSize';
procedure R3D_SetRenderSize(viewport: PR3D_Viewport; width: Integer; height: Integer); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetRenderSize';
function R3D_GetAntiAliasingMode(viewport: PR3D_Viewport): TR3D_AntiAliasingMode; cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetAntiAliasingMode';
procedure R3D_SetAntiAliasingMode(viewport: PR3D_Viewport; mode: TR3D_AntiAliasingMode); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetAntiAliasingMode';
function R3D_GetAntiAliasingPreset(viewport: PR3D_Viewport): TR3D_AntiAliasingPreset; cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetAntiAliasingPreset';
procedure R3D_SetAntiAliasingPreset(viewport: PR3D_Viewport; preset: TR3D_AntiAliasingPreset); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetAntiAliasingPreset';
function R3D_GetAspectMode(viewport: PR3D_Viewport): TR3D_AspectMode; cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetAspectMode';
procedure R3D_SetAspectMode(viewport: PR3D_Viewport; mode: TR3D_AspectMode); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetAspectMode';
function R3D_GetUpscaleMode(viewport: PR3D_Viewport): TR3D_UpscaleMode; cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetUpscaleMode';
procedure R3D_SetUpscaleMode(viewport: PR3D_Viewport; mode: TR3D_UpscaleMode); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetUpscaleMode';
function R3D_GetDownscaleMode(viewport: PR3D_Viewport): TR3D_DownscaleMode; cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetDownscaleMode';
procedure R3D_SetDownscaleMode(viewport: PR3D_Viewport; mode: TR3D_DownscaleMode); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetDownscaleMode';
function R3D_GetOutputMode(viewport: PR3D_Viewport): TR3D_OutputMode; cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetOutputMode';
procedure R3D_SetOutputMode(viewport: PR3D_Viewport; mode: TR3D_OutputMode); cdecl; external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetOutputMode';


