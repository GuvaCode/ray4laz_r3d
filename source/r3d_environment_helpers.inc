// R3D Environment Helpers Module

// ========================================
// HELPER FUNCTIONS
// ========================================

function R3D_CAMERA_BASE: TR3D_Camera;
begin
 Result.position   := Vector3Create(0, 0, 0);
 Result.rotation   := QuaternionCreate(0, 0, 0, 1);
 Result.fovy       := 60.0;
 Result.nearPlane  := 0.05;
 Result.farPlane   := 4000.0;
 Result.cullMask   := R3D_LAYER_ALL;
 Result.projection := R3D_PROJECTION_PERSPECTIVE;
end;

function R3D_VIEWPORT_SETTINGS_BASE: TR3D_ViewportSettings;
begin
 Result.renderScale        := 1.0;
 Result.renderWidth        := 0;
 Result.renderHeight       := 0;
 Result.aspectMode         := R3D_ASPECT_EXPAND;
 Result.upscaleMode        := R3D_UPSCALE_NEAREST;
 Result.downscaleMode      := R3D_DOWNSCALE_NEAREST;
 Result.antiAliasingMode   := R3D_ANTI_ALIASING_MODE_NONE;
 Result.antiAliasingPreset := R3D_ANTI_ALIASING_PRESET_MEDIUM;
 Result.outputMode         := R3D_OUTPUT_SCENE;
end;

{*
 * @brief Default environment configuration.
 *
 * Initializes a TR3D_Environment structure with default values for all
 * rendering parameters (equivalent to the C R3D_ENVIRONMENT_BASE macro).
 * Use this as a starting point for custom configurations.
 *}
function R3D_ENVIRONMENT_BASE: TR3D_Environment;
begin
  // background
  Result.background.color := GRAY;
  Result.background.energy := 1.0;
  Result.background.skyBlur := 0.0;
  Result.background.sky := Default(TR3D_Cubemap);
  Result.background.rotation.x := 0.0;
  Result.background.rotation.y := 0.0;
  Result.background.rotation.z := 0.0;
  Result.background.rotation.w := 1.0;

  // ambient
  Result.ambient.color := BLACK;
  Result.ambient.energy := 1.0;
  Result.ambient.map := Default(TR3D_AmbientMap);

  // ssao
  Result.ssao.sampleCount := 16;
  Result.ssao.intensity := 1.0;
  Result.ssao.power := 1.0;
  Result.ssao.radius := 1.0;
  Result.ssao.bias := 0.03;
  Result.ssao.enabled := False;

  // ssil
  Result.ssil.sampleCount := 16;
  Result.ssil.giIntensity := 1.0;
  Result.ssil.aoIntensity := 1.0;
  Result.ssil.aoPower := 1.0;
  Result.ssil.radius := 4.0;
  Result.ssil.bias := 0.03;
  Result.ssil.enabled := False;

  // ssgi
  Result.ssgi.sliceCount := 4;
  Result.ssgi.edgeFade := 0.1;
  Result.ssgi.distanceFalloff := 1.0;
  Result.ssgi.normalRejection := 0.0;
  Result.ssgi.intensity := 1.0;
  Result.ssgi.denoiseSteps := 4;
  Result.ssgi.enabled := False;

  // ssr
  Result.ssr.maxIterations := 64;
  Result.ssr.thickness := 0.5;
  Result.ssr.edgeFade := 0.25;
  Result.ssr.enabled := False;

  // fog
  Result.fog.mode := R3D_FOG_DISABLED;
  Result.fog.color := WHITE;
  Result.fog.start := 1.0;
  Result.fog.end_ := 50.0;
  Result.fog.density := 0.05;
  Result.fog.skyAffect := 0.5;

  // volumetricFog
  Result.volumetricFog.scatteringDensity := 0.01;
  Result.volumetricFog.absorptionDensity := 0.03;
  Result.volumetricFog.scatteringColor := WHITE;
  Result.volumetricFog.anisotropy := 0.5;
  Result.volumetricFog.emissionColor := WHITE;
  Result.volumetricFog.emissionEnergy := 0.0;
  Result.volumetricFog.skyAffect := 0.5;
  Result.volumetricFog.length := 50.0;
  Result.volumetricFog.stepSize := 1.0;
  Result.volumetricFog.enabled := False;

  // dof
  Result.dof.mode := R3D_DOF_DISABLED;
  Result.dof.focusPoint := 10.0;
  Result.dof.focusScale := 1.0;
  Result.dof.nearScale := 1.0;
  Result.dof.maxBlurSize := 20.0;

  // bloom
  Result.bloom.mode := R3D_BLOOM_DISABLED;
  Result.bloom.levels := 0.5;
  Result.bloom.intensity := 0.05;
  Result.bloom.threshold := 0.0;
  Result.bloom.softThreshold := 0.5;
  Result.bloom.filterRadius := 1.0;

  // autoExposure
  Result.autoExposure.minEV := -1.0;
  Result.autoExposure.maxEV := 1.0;
  Result.autoExposure.exposureCompensation := 0.0;
  Result.autoExposure.adaptationToBright := 0.5;
  Result.autoExposure.adaptationToDark := 1.0;
  Result.autoExposure.enabled := False;

  // tonemap
  Result.tonemap.mode := R3D_TONEMAP_LINEAR;
  Result.tonemap.exposure := 1.0;
  Result.tonemap.white := 1.0;

  // colorGrading
  Result.colorGrading.brightness := 1.0;
  Result.colorGrading.contrast := 1.0;
  Result.colorGrading.saturation := 1.0;
end;

function R3D_ENV_BACKGROUND_BASE: TR3D_EnvBackground;
begin
 Result.color    := GRAY;
 Result.energy   := 1.0;
 Result.skyBlur  := 0.0;
 Result.sky      := Default(TR3D_Cubemap);
 Result.rotation := QuaternionCreate(0.0, 0.0, 0.0, 1.0);
end;

function R3D_ENV_BLOOM_BASE: TR3D_EnvBloom;
begin
 Result.mode          := R3D_BLOOM_DISABLED;
 Result.levels        := 0.5;
 Result.intensity     := 0.05;
 Result.threshold     := 0.0;
 Result.softThreshold := 0.5;
 Result.filterRadius  := 1.0;
end;

// ========================================
// HELPER FUNCTIONS IMPLEMENTATION
// ========================================

// Implementation for Single (floating point numbers)
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: Single);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Background
    'background.energy': Env^.background.energy := Value;
    'background.skyblur': Env^.background.skyBlur := Value;

    // Ambient
    'ambient.energy': Env^.ambient.energy := Value;

    // SSAO
    'ssao.intensity': Env^.ssao.intensity := Value;
    'ssao.power': Env^.ssao.power := Value;
    'ssao.radius': Env^.ssao.radius := Value;
    'ssao.bias': Env^.ssao.bias := Value;

    // SSIL
    'ssil.giintensity': Env^.ssil.giIntensity := Value;
    'ssil.aointensity': Env^.ssil.aoIntensity := Value;
    'ssil.aopower': Env^.ssil.aoPower := Value;
    'ssil.radius': Env^.ssil.radius := Value;
    'ssil.bias': Env^.ssil.bias := Value;

    // SSGI
    'ssgi.edgefade': Env^.ssgi.edgeFade := Value;
    'ssgi.distancefalloff': Env^.ssgi.distanceFalloff := Value;
    'ssgi.normalrejection': Env^.ssgi.normalRejection := Value;
    'ssgi.intensity': Env^.ssgi.intensity := Value;

    // SSR
    'ssr.thickness': Env^.ssr.thickness := Value;
    'ssr.edgefade': Env^.ssr.edgeFade := Value;

    // Fog
    'fog.start': Env^.fog.start := Value;
    'fog.end': Env^.fog.end_ := Value;
    'fog.density': Env^.fog.density := Value;
    'fog.skyaffect': Env^.fog.skyAffect := Value;

    // VolumetricFog
    'volumetricfog.scatteringdensity': Env^.volumetricFog.scatteringDensity := Value;
    'volumetricfog.absorptiondensity': Env^.volumetricFog.absorptionDensity := Value;
    'volumetricfog.anisotropy': Env^.volumetricFog.anisotropy := Value;
    'volumetricfog.emissionenergy': Env^.volumetricFog.emissionEnergy := Value;
    'volumetricfog.skyaffect': Env^.volumetricFog.skyAffect := Value;
    'volumetricfog.length': Env^.volumetricFog.length := Value;
    'volumetricfog.stepsize': Env^.volumetricFog.stepSize := Value;

    // Depth of Field
    'dof.focuspoint': Env^.dof.focusPoint := Value;
    'dof.focusscale': Env^.dof.focusScale := Value;
    'dof.nearscale': Env^.dof.nearScale := Value;
    'dof.maxblursize': Env^.dof.maxBlurSize := Value;

    // Bloom
    'bloom.levels': Env^.bloom.levels := Value;
    'bloom.intensity': Env^.bloom.intensity := Value;
    'bloom.threshold': Env^.bloom.threshold := Value;
    'bloom.softthreshold': Env^.bloom.softThreshold := Value;
    'bloom.filterradius': Env^.bloom.filterRadius := Value;

    // AutoExposure
    'autoexposure.minev': Env^.autoExposure.minEV := Value;
    'autoexposure.maxev': Env^.autoExposure.maxEV := Value;
    'autoexposure.exposurecompensation': Env^.autoExposure.exposureCompensation := Value;
    'autoexposure.adaptationtobright': Env^.autoExposure.adaptationToBright := Value;
    'autoexposure.adaptationtodark': Env^.autoExposure.adaptationToDark := Value;

    // Tonemap
    'tonemap.exposure': Env^.tonemap.exposure := Value;
    'tonemap.white': Env^.tonemap.white := Value;

    // Color Grading
    'colorgrading.brightness': Env^.colorGrading.brightness := Value;
    'colorgrading.contrast': Env^.colorGrading.contrast := Value;
    'colorgrading.saturation': Env^.colorGrading.saturation := Value;

  else
    raise Exception.CreateFmt('Unknown Single field or wrong type: %s', [Path]);
  end;
end;

// Implementation for Integer
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: Integer);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // SSAO
    'ssao.samplecount': Env^.ssao.sampleCount := Value;

    // SSIL
    'ssil.samplecount': Env^.ssil.sampleCount := Value;

    // SSR
    'ssr.maxiterations': Env^.ssr.maxIterations := Value;

    // SSGI
    'ssgi.slicecount': Env^.ssgi.sliceCount := Value;
    'ssgi.denoisesteps': Env^.ssgi.denoiseSteps := Value;

  else
    raise Exception.CreateFmt('Unknown Integer field or wrong type: %s', [Path]);
  end;
end;

// Implementation for Boolean
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: Boolean);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // SSAO
    'ssao.enabled': Env^.ssao.enabled := Value;

    // SSIL
    'ssil.enabled': Env^.ssil.enabled := Value;

    // SSR
    'ssr.enabled': Env^.ssr.enabled := Value;

    // SSGI
    'ssgi.enabled': Env^.ssgi.enabled := Value;

    // AutoExposure
    'autoexposure.enabled': Env^.autoExposure.enabled := Value;

    // VolumetricFog
    'volumetricfog.enabled': Env^.volumetricFog.enabled := Value;

  else
    raise Exception.CreateFmt('Unknown Boolean field or wrong type: %s', [Path]);
  end;
end;

// Implementation for TColor
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TColor);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Background
    'background.color': Env^.background.color := Value;

    // Ambient
    'ambient.color': Env^.ambient.color := Value;

    // Fog
    'fog.color': Env^.fog.color := Value;

    // VolumetricFog
    'volumetricfog.scatteringcolor': Env^.volumetricFog.scatteringColor := Value;
    'volumetricfog.emissioncolor': Env^.volumetricFog.emissionColor := Value;
  else
    raise Exception.CreateFmt('Unknown TColor field or wrong type: %s', [Path]);
  end;
end;

// Implementation for TR3D_Cubemap
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_Cubemap);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Background
    'background.sky': Env^.background.sky := Value;

  else
    raise Exception.CreateFmt('Unknown TR3D_Cubemap field or wrong type: %s', [Path]);
  end;
end;

// Implementation for TR3D_AmbientMap
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_AmbientMap);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Ambient
    'ambient.map': Env^.ambient.map := Value;

  else
    raise Exception.CreateFmt('Unknown TR3D_AmbientMap field or wrong type: %s', [Path]);
  end;
end;

// Implementation for TQuaternion
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TQuaternion);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Background
    'background.rotation': Env^.background.rotation := Value;

  else
    raise Exception.CreateFmt('Unknown TQuaternion field or wrong type: %s', [Path]);
  end;
end;

// Implementation for TR3D_Bloom (enum)
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_Bloom);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Bloom
    'bloom.mode': Env^.bloom.mode := Value;

  else
    raise Exception.CreateFmt('Unknown TR3D_Bloom field or wrong type: %s', [Path]);
  end;
end;

// Implementation for TR3D_Fog (enum)
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_Fog);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Fog
    'fog.mode': Env^.fog.mode := Value;

  else
    raise Exception.CreateFmt('Unknown TR3D_Fog field or wrong type: %s', [Path]);
  end;
end;

// Implementation for TR3D_DoF (enum)
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_DoF);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Depth of Field
    'dof.mode': Env^.dof.mode := Value;

  else
    raise Exception.CreateFmt('Unknown TR3D_DoF field or wrong type: %s', [Path]);
  end;
end;

// Implementation for TR3D_Tonemap (enum)
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_Tonemap);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Tonemap
    'tonemap.mode': Env^.tonemap.mode := Value;

  else
    raise Exception.CreateFmt('Unknown TR3D_Tonemap field or wrong type: %s', [Path]);
  end;
end;

// Implementation for TR3D_EnvBackground
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_EnvBackground);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Background
    'background': Env^.background := Value;

  else
    raise Exception.CreateFmt('Unknown TR3D_EnvBackground field or wrong type: %s', [Path]);
  end;
end;

// Implementation for TR3D_EnvAmbient
procedure R3D_ENVIRONMENT_SET(const Path: string; Value: TR3D_EnvAmbient);
var
  Env: PR3D_Environment;
begin
  Env := R3D_GetEnvironment(nil);
  if not Assigned(Env) then Exit;

  case LowerCase(Path) of
    // Ambient
    'ambient': Env^.ambient := Value;

  else
    raise Exception.CreateFmt('Unknown TR3D_EnvAmbient field or wrong type: %s', [Path]);
  end;
end;
