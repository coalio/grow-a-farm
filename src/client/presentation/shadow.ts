import { wheatField } from "shared/definitions/farm";

// One local contact shadow, independent of native shadow quality. The farm
// has two flat floor heights: planting ridges and the surrounding ground.
export function startContactShadow() {
  const player = game.GetService("Players").LocalPlayer;
  const sun = game.GetService("Lighting").GetSunDirection();
  const direction = new Vector3(-sun.X, 0, -sun.Z).Unit;
  const rotation = CFrame.lookAt(Vector3.zero, direction);
  const shadow = new Instance("Part");
  shadow.Name = "FootShadow";
  shadow.Anchored = true;
  shadow.CastShadow = shadow.CanCollide = shadow.CanTouch = shadow.CanQuery = false;
  shadow.Size = new Vector3(1.68, 0.04, 2.9);
  shadow.Color = Color3.fromHex("1c150c");
  const mesh = new Instance("SpecialMesh");
  mesh.MeshType = Enum.MeshType.Sphere;
  mesh.Parent = shadow;

  const { x, z, columns, rows, spacing } = wheatField;
  let lastPosition: Vector3 | undefined;
  const step = game.GetService("RunService").PreRender.Connect(() => {
    const position = player.Character?.PrimaryPart?.Position;
    if (position === lastPosition) return;
    lastPosition = position;
    if (!position) {
      shadow.Parent = undefined;
      return;
    }
    const overSoil = math.abs(position.X - x) <= columns * spacing / 2 && math.abs(position.Z - z) <= rows * spacing / 2;
    const floor = overSoil ? 0.24 : 0.16; // Clear the delivery pad (top at 0.13).
    const height = math.max(0, position.Y - 3);
    const offset = direction.mul(0.85 + height * 0.27);
    shadow.Transparency = math.min(1, 0.69 + height * 0.035);
    shadow.CFrame = rotation.add(new Vector3(position.X, floor, position.Z).add(offset));
    if (!shadow.Parent) shadow.Parent = game.Workspace;
  });
  return () => {
    step.Disconnect();
    shadow.Destroy();
  };
}
