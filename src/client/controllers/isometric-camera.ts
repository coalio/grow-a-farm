const Players = game.GetService("Players");
const RunService = game.GetService("RunService");
const Workspace = game.GetService("Workspace");

const RENDER_STEP = "FarmIsometricCamera";
const FOCUS_HEIGHT = 3;
const CAMERA_DISTANCE = 96;
const VIEW_DIAGONAL = 64;

// Equal components give a 45° heading and a 35.26° downward angle.
const offset = CFrame.lookAt(Vector3.one.Unit.mul(CAMERA_DISTANCE), Vector3.zero);

function configureProjection(camera: Camera) {
  camera.FieldOfViewMode = Enum.FieldOfViewMode.Vertical;
  // Orthographic projection is a Studio beta. Unsupported clients can
  // reject these properties or leave the camera in perspective.
  pcall(() => {
    camera.OrthographicMode = Enum.OrthographicMode.Diagonal;
    camera.OrthographicSize = VIEW_DIAGONAL;
    camera.ProjectionType = Enum.ProjectionType.Orthographic;
  });
}

export function startIsometricCamera() {
  const player = Players.LocalPlayer;
  let activeCamera: Camera | undefined;
  let viewport = Vector2.zero;
  let focus = new Vector3(0, FOCUS_HEIGHT, 0);

  RunService.BindToRenderStep(RENDER_STEP, Enum.RenderPriority.Camera.Value + 1, () => {
    const camera = Workspace.CurrentCamera;
    if (!camera) return;
    if (camera !== activeCamera) {
      configureProjection(camera);
      activeCamera = camera;
      viewport = Vector2.zero;
    }
    // Match the perspective fallback to the same 64-stud diagonal at the
    // focus point. Only recompute the vertical angle when the viewport changes.
    const size = camera.ViewportSize;
    if (size !== viewport && size.Y > 0) {
      viewport = size;
      const height = VIEW_DIAGONAL * (size.Y / size.Magnitude);
      camera.FieldOfView = math.deg(2 * math.atan(height / (2 * CAMERA_DISTANCE)));
    }
    if (camera.CameraType !== Enum.CameraType.Scriptable) {
      camera.CameraType = Enum.CameraType.Scriptable;
    }

    // Keep the flat field steady through jumps and hold the last view during respawn.
    const position = player.Character?.PrimaryPart?.Position;
    if (position) focus = new Vector3(position.X, FOCUS_HEIGHT, position.Z);
    camera.CFrame = offset.add(focus);
    camera.Focus = new CFrame(focus);
  });

  return () => RunService.UnbindFromRenderStep(RENDER_STEP);
}
