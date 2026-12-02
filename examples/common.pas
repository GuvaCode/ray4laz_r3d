unit common;

{$mode objfpc}{$H+}
{$WARN 4110 off : Range check error while evaluating constants ($1 must be between $2 and $3)}
interface

uses
  raylib, raymath, raygui, r3d;

const
  RESOURCES_PATH  = './';
  UI_WIDTH        = 290;
  UI_ROW          = 20;
  UI_MARGIN       = 10;
  UI_LABEL_WIDTH  = 110;

  UI_CAPTURE_NONE  = 0;
  UI_CAPTURE_PANEL = 1;
  UI_CAPTURE_SCENE = 2;

type
  POrbitCamera = ^TOrbitCamera;
  TOrbitCamera = record
    target: TVector3;
    distance: Single;      // Distance to the target
    yaw: Single;           // Degrees around the vertical axis
    pitch: Single;         // Degrees above the horizon
    autoSpeed: Single;     // Degrees per second when idle
    maxDistance: Single;   // Zoom limit, 0 for the default
  end;

// ========================================
// UI PANEL
// ========================================

procedure UI_Begin(const title: PChar);
procedure UI_End;
procedure UI_Section(const title: PChar);
procedure UI_Text(const text: PChar);
function  UI_Toggle(const label_: PChar; value: PBoolean): Boolean;
function  UI_Slider(const label_: PChar; value: PSingle; min, max: Single): Boolean;
function  UI_SliderInt(const label_: PChar; value: PInteger; min, max: Integer): Boolean;
function  UI_Combo(const label_: PChar; active: PInteger; const items: PChar): Boolean;
procedure UI_Hint(const text: PChar);

function  UI_IsMouseOver: Boolean;
function  UI_UpdateCapture: Integer;
function  UI_SceneHasMouse: Boolean;

// ========================================
// CAMERAS
// ========================================

function  OrbitCamera_Update(orbit: POrbitCamera): TCamera3D;
procedure FlyCamera_Update(camera: PCamera3D; speed: Single);

implementation

uses
  SysUtils;

// ========================================
// INTERNAL STATE
// ========================================

type
  TUIState = record
    bounds: TRectangle;
    y: Single;
    height: Single;
    capture: Integer;
    styled: Boolean;
  end;

var
  ui_: TUIState;

// ========================================
// UI INTERNALS
// ========================================

function UI_IsMouseOver: Boolean;
begin
  Result := CheckCollisionPointRec(GetMousePosition(), ui_.bounds);
end;

function UI_UpdateCapture: Integer;
var
  down: Boolean;
begin
  down := IsMouseButtonDown(MOUSE_BUTTON_LEFT)
       or IsMouseButtonDown(MOUSE_BUTTON_RIGHT)
       or IsMouseButtonDown(MOUSE_BUTTON_MIDDLE);

  if not down then
    ui_.capture := UI_CAPTURE_NONE
  else if ui_.capture = UI_CAPTURE_NONE then
  begin
    if UI_IsMouseOver then
      ui_.capture := UI_CAPTURE_PANEL
    else
      ui_.capture := UI_CAPTURE_SCENE;
  end;

  Result := ui_.capture;
end;

function UI_SceneHasMouse: Boolean;
var
  capture: Integer;
begin
  capture := UI_UpdateCapture;
  Result := (capture = UI_CAPTURE_SCENE)
         or ((capture = UI_CAPTURE_NONE) and not UI_IsMouseOver);
end;

procedure UI_SetupStyle;
begin
  GuiSetStyle(DEFAULT, BORDER_COLOR_NORMAL, $5a5f6aff);
  GuiSetStyle(DEFAULT, BASE_COLOR_NORMAL, $2a2d34ff);
  GuiSetStyle(DEFAULT, TEXT_COLOR_NORMAL, $d0d4dcff);
  GuiSetStyle(DEFAULT, BORDER_COLOR_FOCUSED, $8ab4f8ff);
  GuiSetStyle(DEFAULT, BASE_COLOR_FOCUSED, $343844ff);
  GuiSetStyle(DEFAULT, TEXT_COLOR_FOCUSED, $ffffffff);
  GuiSetStyle(DEFAULT, BORDER_COLOR_PRESSED, $8ab4f8ff);
  GuiSetStyle(DEFAULT, BASE_COLOR_PRESSED, $4a6fa5ff);
  GuiSetStyle(DEFAULT, TEXT_COLOR_PRESSED, $ffffffff);
  GuiSetStyle(DEFAULT, BORDER_COLOR_DISABLED, $3a3d44ff);
  GuiSetStyle(DEFAULT, BASE_COLOR_DISABLED, $24262bff);
  GuiSetStyle(DEFAULT, TEXT_COLOR_DISABLED, $6a6e78ff);
  GuiSetStyle(DEFAULT, LINE_COLOR, $8ab4f8ff);
  GuiSetStyle(DEFAULT, BACKGROUND_COLOR, $1e2026ff);
  ui_.styled := True;
end;

function UI_NextRow(height: Single): TRectangle;
begin
  Result.x := ui_.bounds.x + UI_MARGIN;
  Result.y := ui_.y;
  Result.width := ui_.bounds.width - 2 * UI_MARGIN;
  Result.height := height;
  ui_.y := ui_.y + height + 4;
end;

// ========================================
// UI PUBLIC API
// ========================================

procedure UI_Begin(const title: PChar);
var
  bg: TColor;
begin
  if not ui_.styled then
    UI_SetupStyle;

  ui_.bounds := RectangleCreate(10, 10, UI_WIDTH, ui_.height);
  if ui_.height > 0 then
  begin
    bg := ColorCreate(20, 22, 28, 255);
    DrawRectangleRounded(ui_.bounds, 0.03, 8, Fade(bg, 0.85));
  end;

  ui_.y := ui_.bounds.y + UI_MARGIN;
  if title <> nil then
    GuiLabel(UI_NextRow(UI_ROW), title);

  if UI_UpdateCapture = UI_CAPTURE_SCENE then
    GuiLock();
end;

procedure UI_End;
begin
  GuiLabel(UI_NextRow(UI_ROW),
    PChar(Format('%d FPS - %.2f ms', [GetFPS, 1000.0 * GetFrameTime])));
  ui_.height := ui_.y - ui_.bounds.y + UI_MARGIN - 4;
  GuiUnlock();
end;

procedure UI_Section(const title: PChar);
begin
  ui_.y := ui_.y + 4;
  GuiLine(UI_NextRow(UI_ROW), title);
end;

procedure UI_Text(const text: PChar);
begin
  GuiLabel(UI_NextRow(UI_ROW), text);
end;

function UI_Toggle(const label_: PChar; value: PBoolean): Boolean;
var
  before: Boolean;
  row: TRectangle;
begin
  before := value^;
  row := UI_NextRow(UI_ROW);
  GuiCheckBox(RectangleCreate(row.x, row.y + 3, 14, 14), label_, value);
  Result := value^ <> before;
end;

procedure UI_SliderRow(const label_, text: PChar;
  value: PSingle; min, max: Single);
var
  row, bar: TRectangle;
begin
  row := UI_NextRow(UI_ROW);
  GuiLabel(RectangleCreate(row.x, row.y, UI_LABEL_WIDTH, row.height), label_);

  bar.x := row.x + UI_LABEL_WIDTH;
  bar.y := row.y + 3;
  bar.width := row.width - UI_LABEL_WIDTH - 45;
  bar.height := row.height - 6;
  GuiSlider(bar, nil, text, value, min, max);
end;

function UI_Slider(const label_: PChar; value: PSingle;
  min, max: Single): Boolean;
var
  before: Single;
begin
  before := value^;
  UI_SliderRow(label_, PChar(Format('%.2f', [value^])), value, min, max);
  Result := value^ <> before;
end;

function UI_SliderInt(const label_: PChar; value: PInteger;
  min, max: Integer): Boolean;
var
  before, v: Integer;
  f: Single;
begin
  before := value^;
  f := value^;
  UI_SliderRow(label_, PChar(Format('%d', [value^])), @f, min, max);
  v := Round(f);
  value^ := v;
  Result := value^ <> before;
end;

function UI_Combo(const label_: PChar; active: PInteger;
  const items: PChar): Boolean;
var
  before: Integer;
  row: TRectangle;
begin
  before := active^;
  row := UI_NextRow(UI_ROW);
  GuiLabel(RectangleCreate(row.x, row.y, UI_LABEL_WIDTH, row.height), label_);

  GuiComboBox(
    RectangleCreate(row.x + UI_LABEL_WIDTH, row.y,
      row.width - UI_LABEL_WIDTH, row.height),
    items, active);

  Result := active^ <> before;
end;

procedure UI_Hint(const text: PChar);
var
  w, x, y: Integer;
begin
  w := MeasureText(text, 20);
  x := (GetScreenWidth - w) div 2;
  y := GetScreenHeight - 34;

  DrawRectangle(x - 10, y - 5, w + 20, 30, Fade(BLACK, 0.5));
  DrawText(text, x, y, 20, RAYWHITE);
end;

// ========================================
// ORBIT CAMERA
// ========================================

function OrbitCamera_Update(orbit: POrbitCamera): TCamera3D;
var
  sceneMouse, dragging: Boolean;
  delta: TVector2;
  maxDistance, yaw, pitch: Single;
  offset, pos: TVector3;
begin
  sceneMouse := UI_SceneHasMouse;
  dragging := IsMouseButtonDown(MOUSE_BUTTON_LEFT) and sceneMouse;

  if dragging then
  begin
    delta := GetMouseDelta;
    orbit^.yaw := orbit^.yaw - delta.x * 0.3;
    orbit^.pitch := Clamp(orbit^.pitch + delta.y * 0.3, -10.0, 85.0);
  end
  else
    orbit^.yaw := orbit^.yaw + orbit^.autoSpeed * GetFrameTime;

  if sceneMouse then
  begin
    if orbit^.maxDistance > 0.0 then
      maxDistance := orbit^.maxDistance
    else
      maxDistance := 500.0;
    orbit^.distance := Clamp(
      orbit^.distance * (1.0 - 0.1 * GetMouseWheelMove),
      0.5, maxDistance);
  end;

  yaw := orbit^.yaw * DEG2RAD;
  pitch := orbit^.pitch * DEG2RAD;

  offset.x := orbit^.distance * Cos(pitch) * Sin(yaw);
  offset.y := orbit^.distance * Sin(pitch);
  offset.z := orbit^.distance * Cos(pitch) * Cos(yaw);

  pos := Vector3Add(orbit^.target, offset);

  Result.position := pos;
  Result.target := orbit^.target;
  Result.up := Vector3Create(0, 1, 0);
  Result.fovy := 60.0;
  Result.projection := CAMERA_PERSPECTIVE;
end;

// ========================================
// FLY CAMERA
// ========================================

procedure FlyCamera_Update(camera: PCamera3D; speed: Single);
var
  step: Single;
  look: TVector2;
  movement: TVector3;
begin
  if IsMouseButtonPressed(MOUSE_BUTTON_RIGHT) and UI_SceneHasMouse then
    DisableCursor;
  if IsMouseButtonReleased(MOUSE_BUTTON_RIGHT) then
    EnableCursor;

  if not IsCursorHidden then
    Exit;

  if IsKeyDown(KEY_LEFT_SHIFT) then
    step := speed * GetFrameTime * 3.0
  else
    step := speed * GetFrameTime;

  look := Vector2Scale(GetMouseDelta, 0.1);

  movement.x := (Ord(IsKeyDown(KEY_W)) - Ord(IsKeyDown(KEY_S))) * step;
  movement.y := (Ord(IsKeyDown(KEY_D)) - Ord(IsKeyDown(KEY_A))) * step;
  movement.z := (Ord(IsKeyDown(KEY_E)) - Ord(IsKeyDown(KEY_Q))) * step;

  UpdateCameraPro(camera, movement, Vector3Create(look.x, look.y, 0), 0);
end;

initialization
  // Гарантируем, что состояние UI обнулено при загрузке модуля
  FillChar(ui_, SizeOf(ui_), 0);

end.
