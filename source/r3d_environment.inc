// R3D Environment Module.

// ========================================
// CONSTANTS
// ========================================

// Note: In Pascal, the R3D_ENV_*_BASE macros are replaced by the
// R3D_ENVIRONMENT_BASE helper function (see Environment Helpers Module).

// ========================================
// ENUMS TYPES
// ========================================

type
  {*
   * @brief Bloom effect modes.
   *
   * Different blending methods for the bloom glow effect.
   *}
  TR3D_Bloom = (
    R3D_BLOOM_DISABLED = 0,  ///< No bloom effect applied
    R3D_BLOOM_MIX,           ///< Linear interpolation blend between scene and bloom
    R3D_BLOOM_ADDITIVE,      ///< Additive blending, intensifying bright regions
    R3D_BLOOM_SCREEN         ///< Screen blending for softer highlight enhancement
  );

  {*
   * @brief Fog effect modes.
   *
   * Distance-based fog density distribution methods.
   *}
  TR3D_Fog = (
    R3D_FOG_DISABLED = 0,    ///< No fog effect
    R3D_FOG_LINEAR,          ///< Linear density increase between start and end distances
    R3D_FOG_EXP2,            ///< Exponential squared density (exp2), more realistic
    R3D_FOG_EXP              ///< Simple exponential density increase
  );

  {*
   * @brief Depth of field modes.
   *}
  TR3D_DoF = (
    R3D_DOF_DISABLED = 0,    ///< No depth of field effect
    R3D_DOF_ENABLED          ///< Depth of field enabled with focus point and blur
  );

  {*
   * @brief Tone mapping algorithms.
   *
   * HDR to LDR color compression methods.
   *}
  TR3D_Tonemap = (
    R3D_TONEMAP_LINEAR = 0,  ///< Direct linear mapping (no compression)
    R3D_TONEMAP_REINHARD,    ///< Reinhard operator, balanced HDR compression
    R3D_TONEMAP_FILMIC,      ///< Film-like response curve
    R3D_TONEMAP_ACES,        ///< Academy Color Encoding System (cinematic standard)
    R3D_TONEMAP_AGX,         ///< Modern algorithm preserving highlights and shadows
    R3D_TONEMAP_COUNT        ///< Internal: number of tonemap modes
  );

// ========================================
// STRUCT TYPES
// ========================================

type
  {*
   * @brief Background and skybox configuration.
   *
   * @note A transparent or semi-transparent background color is supported,
   * but effects that blur/spread geometry (like bloom or DoF) will bleed
   * or fade at silhouettes instead of blending with real content behind.
   *}
  PR3D_EnvBackground = ^TR3D_EnvBackground;
  TR3D_EnvBackground = record
    color: TColor;            ///< Background color when there is no skybox
    energy: Single;           ///< Energy multiplier applied to background (skybox or color)
    skyBlur: Single;          ///< Sky blur factor [0,1], based on mipmaps, very fast
    sky: TR3D_Cubemap;        ///< Skybox asset (used if ID is non-zero)
    rotation: TQuaternion;    ///< Skybox rotation (pitch, yaw, roll as quaternion)
  end;

  {*
   * @brief Ambient lighting configuration.
   *}
  PR3D_EnvAmbient = ^TR3D_EnvAmbient;
  TR3D_EnvAmbient = record
    color: TColor;            ///< Ambient light color when there is no ambient map
    energy: Single;           ///< Energy multiplier for ambient light (map or color)
    map: TR3D_AmbientMap;     ///< IBL environment map, can be generated from skybox
  end;

  {*
   * @brief Screen Space Ambient Occlusion (SSAO) settings.
   *
   * Darkens areas where surfaces are close together, such as corners and crevices.
   *}
  PR3D_EnvSSAO = ^TR3D_EnvSSAO;
  TR3D_EnvSSAO = record
    sampleCount: Integer;     ///< Number of samples to compute SSAO (default: 16)
    intensity: Single;        ///< Base occlusion strength multiplier (default: 1.0)
    power: Single;            ///< Exponential falloff for sharper darkening (default: 1.0)
    radius: Single;           ///< Sampling radius in world space (default: 1.0)
    bias: Single;             ///< Depth bias to prevent self-occlusion artifacts, in world-space units (default: 0.03)
    enabled: Boolean;         ///< Enable/disable SSAO effect (default: false)
  end;

  {*
   * @brief Screen Space Indirect Lighting (SSIL) settings.
   *
   * Extends the SSAO algorithm with a global illumination component: occluding
   * surfaces not only darken the fragment (ambient occlusion) but also transfer
   * their color to it (indirect light bounce). A larger radius than SSAO is
   * generally preferable to capture meaningful indirect lighting contributions.
   *}
  PR3D_EnvSSIL = ^TR3D_EnvSSIL;
  TR3D_EnvSSIL = record
    sampleCount: Integer;     ///< Number of samples to compute SSIL (default: 16)
    giIntensity: Single;      ///< Indirect light strength multiplier (default: 1.0)
    aoIntensity: Single;      ///< Ambient occlusion strength multiplier (default: 1.0)
    aoPower: Single;          ///< Exponential falloff for sharper occlusion darkening (default: 1.0)
    radius: Single;           ///< Sampling radius in world space (default: 4.0)
    bias: Single;             ///< Depth bias to prevent self-occlusion artifacts, in world-space units (default: 0.03)
    enabled: Boolean;         ///< Enable/disable SSIL effect (default: false)
  end;

  {*
   * @brief Screen Space Global Illumination (SSGI) settings.
   *
   * Computes indirect lighting from the scene's visible surfaces in real time.
   *}
  PR3D_EnvSSGI = ^TR3D_EnvSSGI;
  TR3D_EnvSSGI = record
    sliceCount: Integer;          ///< Number of directions sampled per pixel. Higher = fewer noise streaks, higher cost. (default: 4)
    edgeFade: Single;             ///< Fades out GI near screen edges to hide emissive objects partially off-screen. (default: 0.1)
    distanceFalloff: Single;      ///< How quickly indirect light fades with distance. Higher = shorter reach, darker result. (default: 1.0)
    normalRejection: Single;      ///< Prevents surfaces from receiving light through their own backside. 0 = off, 1 = physically correct. May look inconsistent with non-directional emissives. (default: 0.0)
    intensity: Single;            ///< Brightness of the indirect lighting. Dimly lit scenes may require significantly higher values to show probable contribution. (default: 1.0)
    denoiseSteps: Integer;        ///< Number of denoiser passes. Higher = smoother result, slightly higher cost. (default: 4)
    enabled: Boolean;             ///< Enable or disable SSGI entirely. (default: false)
  end;

  {*
   * @brief Screen Space Reflections (SSR) settings.
   *
   * Real-time reflections calculated in screen space.
   *}
  PR3D_EnvSSR = ^TR3D_EnvSSR;
  TR3D_EnvSSR = record
    maxIterations: Integer;      ///< Maximum ray marching iterations (default: 64)
    thickness: Single;           ///< Depth tolerance for valid hits (default: 0.5)
    edgeFade: Single;            ///< Screen edge fade start [0,1] (default: 0.25)
    enabled: Boolean;            ///< Enable/disable SSR (default: false)
  end;

  {*
   * @brief Atmospheric fog effect settings.
   *}
  PR3D_EnvFog = ^TR3D_EnvFog;
  TR3D_EnvFog = record
    mode: TR3D_Fog;           ///< Fog distribution mode (default: R3D_FOG_DISABLED)
    color: TColor;            ///< Fog tint color (default: white)
    start: Single;            ///< Linear mode: distance where fog begins (default: 1.0)
    end_: Single;             ///< Linear mode: distance of full fog density (default: 50.0)
    density: Single;          ///< Exponential modes: fog thickness factor (default: 0.05)
    skyAffect: Single;        ///< Fog influence on skybox [0-1] (default: 0.5)
  end;

  {*
   * @brief Volumetric fog effect settings.
   *}
  PR3D_EnvVolumetricFog = ^TR3D_EnvVolumetricFog;
  TR3D_EnvVolumetricFog = record
    scatteringDensity: Single;    ///< Light scattering thickness; higher = more visible light rays (default: 0.01)
    absorptionDensity: Single;    ///< Light absorption thickness; higher = darker scene (default: 0.03)
    scatteringColor: TColorB;     ///< Tint color of scattered light rays (default: WHITE)
    anisotropy: Single;           ///< Scattering direction: 0 = uniform, >0 = forward (haze), <0 = backward (default: 0.5)
    emissionColor: TColorB;       ///< Color emitted by the fog regardless of lighting (default: WHITE)
    emissionEnergy: Single;       ///< Emission brightness; 0 disables emission (default: 0.0)
    skyAffect: Single;            ///< Fog influence on the skybox [0-1] (default: 0.5)
    length: Single;               ///< Maximum fog render distance in world units (default: 50.0)
    stepSize: Single;             ///< Ray-march step size; smaller = higher quality, lower performance (default: 1.0)
    enabled: Boolean;             ///< Enables or disables the volumetric fog (default: false)
  end;

  {*
   * @brief Depth of Field (DoF) camera focus settings.
   *
   * Blurs objects outside the focal plane.
   *}
  PR3D_EnvDoF = ^TR3D_EnvDoF;
  TR3D_EnvDoF = record
    mode: TR3D_DoF;           ///< Enable/disable state (default: R3D_DOF_DISABLED)
    focusPoint: Single;       ///< Focus distance in meters from camera (default: 10.0)
    focusScale: Single;       ///< Depth of field depth: lower = shallower (default: 1.0)
    nearScale: Single;        ///< Near blur intensity: 0.0 = disabled, 1.0 = symmetric to far (default: 1.0)
    maxBlurSize: Single;      ///< Maximum blur radius, similar to aperture (default: 20.0)
  end;

  {*
   * @brief Bloom post-processing settings.
   *
   * Glow effect around bright areas in the scene.
   *}
  PR3D_EnvBloom = ^TR3D_EnvBloom;
  TR3D_EnvBloom = record
    mode: TR3D_Bloom;         ///< Bloom blending mode (default: R3D_BLOOM_DISABLED)
    levels: Single;           ///< Mipmap spread factor [0-1]: higher = wider glow (default: 0.5)
    intensity: Single;        ///< Bloom strength multiplier (default: 0.05)
    threshold: Single;        ///< Minimum brightness to trigger bloom (default: 0.0)
    softThreshold: Single;    ///< Softness of brightness cutoff transition (default: 0.5)
    filterRadius: Single;     ///< Blur filter radius during upscaling (default: 1.0)
  end;

  {*
   * @brief Auto exposure post-processing settings.
   *
   * Automatically adjusts scene exposure from average luminance,
   * simulating eye adaptation. Adaptation should physically be
   * faster toward bright scenes than toward dark scenes,
   * as dark adaptation is slower.
   *
   * @note The adaptation history is kept per viewport, render a viewport
   * using auto exposure at most once per frame.
   *}
  PR3D_EnvAutoExposure = ^TR3D_EnvAutoExposure;
  TR3D_EnvAutoExposure = record
    minEV: Single;                ///< Minimum measured luminance in EV stops, relative to middle gray (default: -1.0)
    maxEV: Single;                ///< Maximum measured luminance in EV stops, relative to middle gray (default:  1.0)
    exposureCompensation: Single; ///< Artistic exposure bias in EV stops: +1 = one stop brighter (default: 0.0)
    adaptationToBright: Single;   ///< Time constant in seconds when scene luminance increases; lower = faster (default: 0.5)
    adaptationToDark: Single;     ///< Time constant in seconds when scene luminance decreases; lower = faster (default: 1.0)
    enabled: Boolean;             ///< Enable auto exposure (default: false)
  end;

  {*
   * @brief Tone mapping and exposure settings.
   *
   * Converts HDR colors to displayable LDR range.
   *}
  PR3D_EnvTonemap = ^TR3D_EnvTonemap;
  TR3D_EnvTonemap = record
    mode: TR3D_Tonemap;       ///< Tone mapping algorithm (default: R3D_TONEMAP_LINEAR)
    exposure: Single;         ///< Scene brightness multiplier (default: 1.0)
    white: Single;            ///< Reference white point (not used for AGX) (default: 1.0)
  end;

  {*
   * @brief Color grading adjustments.
   *
   * Final color correction applied after all other effects.
   *}
  PR3D_EnvColorGrading = ^TR3D_EnvColorGrading;
  TR3D_EnvColorGrading = record
    brightness: Single;       ///< Overall brightness multiplier (default: 1.0)
    contrast: Single;         ///< Contrast between dark and bright areas (default: 1.0)
    saturation: Single;       ///< Color intensity (default: 1.0)
  end;

  {*
   * @brief Complete environment configuration structure.
   *
   * Contains all rendering environment parameters: background, lighting, and post-processing effects.
   * Initialize with R3D_ENVIRONMENT_BASE for default values.
   *}

  PR3D_Environment = ^TR3D_Environment;
  TR3D_Environment = record
    background: TR3D_EnvBackground;      ///< Background and skybox settings
    ambient: TR3D_EnvAmbient;            ///< Ambient lighting configuration
    ssao: TR3D_EnvSSAO;                  ///< Screen space ambient occlusion
    ssil: TR3D_EnvSSIL;                  ///< Screen space indirect lighting
    ssgi: TR3D_EnvSSGI;                  ///< Screen space global illumination
    ssr: TR3D_EnvSSR;                    ///< Screen space reflections
    fog: TR3D_EnvFog;                    ///< Atmospheric fog
    volumetricFog: TR3D_EnvVolumetricFog;///< Volumetric fog
    dof: TR3D_EnvDoF;                    ///< Depth of field focus effect
    bloom: TR3D_EnvBloom;                ///< Bloom glow effect
    autoExposure: TR3D_EnvAutoExposure;  ///< Auto exposure effect
    tonemap: TR3D_EnvTonemap;            ///< HDR tone mapping
    colorGrading: TR3D_EnvColorGrading;  ///< Color grading adjustments
  end;


// ========================================
// PUBLIC API
// ========================================

{*
 * @brief Returns the environment of a viewport, for direct read/write access.
 *
 * Changes apply to the next renders of this viewport.
 *
 * @param viewport Viewport to access, nil for the default one.
 * @return Pointer to the active R3D_Environment structure
 *}
function R3D_GetEnvironment(viewport: PR3D_Viewport): PR3D_Environment; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetEnvironment';

{*
 * @brief Replaces the whole environment of a viewport.
 *
 * @param viewport Viewport to configure, nil for the default one.
 * @param env Environment to copy, ignored if nil.
 *}
procedure R3D_SetEnvironment(viewport: PR3D_Viewport; env: PR3D_Environment); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetEnvironment';

{* @brief Returns the background and skybox settings of a viewport (nil for the default one). *}
function R3D_GetBackground(viewport: PR3D_Viewport): TR3D_EnvBackground; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetBackground';

{* @brief Sets the background and skybox settings of a viewport (nil for the default one). *}
procedure R3D_SetBackground(viewport: PR3D_Viewport; background: TR3D_EnvBackground); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetBackground';

{* @brief Returns the ambient lighting settings of a viewport (nil for the default one). *}
function R3D_GetAmbient(viewport: PR3D_Viewport): TR3D_EnvAmbient; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetAmbient';

{* @brief Sets the ambient lighting settings of a viewport (nil for the default one). *}
procedure R3D_SetAmbient(viewport: PR3D_Viewport; ambient: TR3D_EnvAmbient); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetAmbient';

{* @brief Returns the screen space ambient occlusion settings of a viewport (nil for the default one). *}
function R3D_GetSSAO(viewport: PR3D_Viewport): TR3D_EnvSSAO; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetSSAO';

{* @brief Sets the screen space ambient occlusion settings of a viewport (nil for the default one). *}
procedure R3D_SetSSAO(viewport: PR3D_Viewport; ssao: TR3D_EnvSSAO); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetSSAO';

{* @brief Returns the screen space indirect lighting settings of a viewport (nil for the default one). *}
function R3D_GetSSIL(viewport: PR3D_Viewport): TR3D_EnvSSIL; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetSSIL';

{* @brief Sets the screen space indirect lighting settings of a viewport (nil for the default one). *}
procedure R3D_SetSSIL(viewport: PR3D_Viewport; ssil: TR3D_EnvSSIL); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetSSIL';

{* @brief Returns the screen space global illumination settings of a viewport (nil for the default one). *}
function R3D_GetSSGI(viewport: PR3D_Viewport): TR3D_EnvSSGI; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetSSGI';

{* @brief Sets the screen space global illumination settings of a viewport (nil for the default one). *}
procedure R3D_SetSSGI(viewport: PR3D_Viewport; ssgi: TR3D_EnvSSGI); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetSSGI';

{* @brief Returns the screen space reflections settings of a viewport (nil for the default one). *}
function R3D_GetSSR(viewport: PR3D_Viewport): TR3D_EnvSSR; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetSSR';

{* @brief Sets the screen space reflections settings of a viewport (nil for the default one). *}
procedure R3D_SetSSR(viewport: PR3D_Viewport; ssr: TR3D_EnvSSR); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetSSR';

{* @brief Returns the fog settings of a viewport (nil for the default one). *}
function R3D_GetFog(viewport: PR3D_Viewport): TR3D_EnvFog; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetFog';

{* @brief Sets the fog settings of a viewport (nil for the default one). *}
procedure R3D_SetFog(viewport: PR3D_Viewport; fog: TR3D_EnvFog); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetFog';

{* @brief Returns the volumetric fog settings of a viewport (nil for the default one). *}
function R3D_GetVolumetricFog(viewport: PR3D_Viewport): TR3D_EnvVolumetricFog; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetVolumetricFog';

{* @brief Sets the volumetric fog settings of a viewport (nil for the default one). *}
procedure R3D_SetVolumetricFog(viewport: PR3D_Viewport; volumetricFog: TR3D_EnvVolumetricFog); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetVolumetricFog';

{* @brief Returns the depth of field settings of a viewport (nil for the default one). *}
function R3D_GetDoF(viewport: PR3D_Viewport): TR3D_EnvDoF; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetDoF';

{* @brief Sets the depth of field settings of a viewport (nil for the default one). *}
procedure R3D_SetDoF(viewport: PR3D_Viewport; dof: TR3D_EnvDoF); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetDoF';

{* @brief Returns the bloom settings of a viewport (nil for the default one). *}
function R3D_GetBloom(viewport: PR3D_Viewport): TR3D_EnvBloom; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetBloom';

{* @brief Sets the bloom settings of a viewport (nil for the default one). *}
procedure R3D_SetBloom(viewport: PR3D_Viewport; bloom: TR3D_EnvBloom); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetBloom';

{* @brief Returns the auto exposure settings of a viewport (nil for the default one). *}
function R3D_GetAutoExposure(viewport: PR3D_Viewport): TR3D_EnvAutoExposure; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetAutoExposure';

{* @brief Sets the auto exposure settings of a viewport (nil for the default one). *}
procedure R3D_SetAutoExposure(viewport: PR3D_Viewport; autoExposure: TR3D_EnvAutoExposure); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetAutoExposure';

{* @brief Returns the tone mapping settings of a viewport (nil for the default one). *}
function R3D_GetTonemap(viewport: PR3D_Viewport): TR3D_EnvTonemap; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetTonemap';

{* @brief Sets the tone mapping settings of a viewport (nil for the default one). *}
procedure R3D_SetTonemap(viewport: PR3D_Viewport; tonemap: TR3D_EnvTonemap); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetTonemap';

{* @brief Returns the color grading settings of a viewport (nil for the default one). *}
function R3D_GetColorGrading(viewport: PR3D_Viewport): TR3D_EnvColorGrading; cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_GetColorGrading';

{* @brief Sets the color grading settings of a viewport (nil for the default one). *}
procedure R3D_SetColorGrading(viewport: PR3D_Viewport; colorGrading: TR3D_EnvColorGrading); cdecl;
  external {$IFNDEF RAY_STATIC}r3dName{$ENDIF} name 'R3D_SetColorGrading';

// ========================================
// PASCAL-ONLY HELPERS
// ========================================

{*
 * @brief Default environment configuration.
 *
 * Initializes a TR3D_Environment structure with the default values for all
 * rendering parameters (equivalent to the C R3D_ENVIRONMENT_BASE macro).
 *}
function R3D_ENVIRONMENT_BASE: TR3D_Environment;
         //R3D_ENV_AMBIENT_BASE
         //R3D_ENV_SSAO_BASE
         //R3D_ENV_SSIL_BASE
        // R3D_ENV_SSGI_BASE
        // R3D_ENV_SSR_BASE
        // R3D_ENV_FOG_BASE
        // R3D_ENV_VOLUMETRIC_FOG_BASE
        // R3D_ENV_DOF_BASE
        // R3D_ENV_BLOOM_BASE
        // R3D_ENV_AUTO_EXPOSURE_BASE
        // R3D_ENV_TONEMAP_BASE
        // R3D_ENV_COLOR_GRADING_BASE

         //R3D_ENVIRONMENT_BASE

function R3D_ENV_BACKGROUND_BASE: TR3D_EnvBackground;
function R3D_ENV_BLOOM_BASE: TR3D_EnvBloom;

{*
 * @brief Sets a single environment field by dotted path.
 *
 * Paths are case-insensitive (e.g. 'bloom.intensity', 'ssao.enabled').
 * Works on the default viewport environment (R3D_GetEnvironment(nil)).
 * Overloaded per value type; raises an exception if the path is unknown
 * or the value type does not match the field.
 *}
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: Single); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: Integer); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: Boolean); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TColor); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_Cubemap); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_AmbientMap); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TQuaternion); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_Bloom); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_Fog); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_DoF); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_Tonemap); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_EnvBackground); overload;
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_EnvAmbient); overload;
