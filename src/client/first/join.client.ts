// ReplicatedFirst runs before the normal client and the roblox-ts runtime arrive.
// Leave Roblox's loading screen in place and cover any gap before the first playable frame.
const player = game.GetService("Players").LocalPlayer;
const RunService = game.GetService("RunService");
const Workspace = game.GetService("Workspace");
const playerGui = player.WaitForChild("PlayerGui", 10);

if (playerGui) {
  const cover = new Instance("ScreenGui");
  cover.Name = "FieldLoading";
  cover.ResetOnSpawn = false;
  cover.ScreenInsets = Enum.ScreenInsets.None;
  cover.ClipToDeviceSafeArea = false;

  const background = new Instance("Frame");
  background.Size = UDim2.fromScale(1, 1);
  background.BorderSizePixel = 0;
  background.BackgroundColor3 = Color3.fromRGB(68, 115, 49);
  background.Parent = cover;
  cover.Parent = playerGui;

  const deadline = os.clock() + 10;
  while (os.clock() < deadline) {
    RunService.PreRender.Wait();
    const camera = Workspace.CurrentCamera;
    const humanoid = player.Character?.FindFirstChildOfClass("Humanoid");
    if (camera?.CameraType === Enum.CameraType.Scriptable && humanoid?.RootPart && humanoid.FloorMaterial !== Enum.Material.Air) {
      // Let the camera render one complete frame with the character on the field.
      RunService.PreRender.Wait();
      break;
    }
  }
  cover.Destroy();
}
