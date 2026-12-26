import { quantity } from "./quantity";

const white = Color3.fromHex("fffaf0");
const gold = Color3.fromHex("ffcb36");

function rounded(parent: Instance, x: number, y: number, w: number, h: number, angle: number, color = white) {
  const frame = new Instance("Frame");
  frame.BorderSizePixel = 0;
  frame.BackgroundColor3 = color;
  frame.AnchorPoint = new Vector2(0.5, 0.5);
  frame.Size = UDim2.fromOffset(w, h);
  frame.Position = UDim2.fromOffset(x, y);
  frame.Rotation = angle;
  const corner = new Instance("UICorner");
  corner.CornerRadius = new UDim(0.5, 0);
  corner.Parent = frame;
  frame.Parent = parent;
}

function wheatIcon(parent: Instance) {
  rounded(parent, 128, 142, 9, 119, 0, gold);
  for (let i = 0; i < 3; i++) {
    for (const s of [-1, 1]) {
      rounded(parent, 128 + s * 21, 99 + i * 32, 23, 49, s * 43, gold);
    }
  }
  rounded(parent, 128, 65, 24, 46, 0, gold);
}

export function deliveryMarker(pad: BasePart) {
  const surface = new Instance("SurfaceGui");
  surface.Name = "DeliveryMarker";
  surface.Face = Enum.NormalId.Top;
  surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize;
  surface.CanvasSize = new Vector2(256, 256);
  surface.LightInfluence = 0;
  surface.Active = false;
  surface.MaxDistance = 160;
  for (const edge of [8, 248]) {
    for (let i = 0; i < 5; i++) {
      const at = 48 + i * 40;
      rounded(surface, edge, at, 9, 29, 0);
      rounded(surface, at, edge, 29, 9, 0);
    }
  }
  for (const x of [-1, 1]) {
    for (const y of [-1, 1]) {
      for (const a of [15, 45, 75]) {
        const dx = 98 + 22 * math.cos(math.rad(a));
        const dy = 98 + 22 * math.sin(math.rad(a));
        rounded(surface, 128 + x * dx, 128 + y * dy, 9, 19, x * y * a);
      }
    }
  }
  wheatIcon(surface);
  surface.Parent = pad;

  const count = quantity(pad, "WheatStored", new Vector3(4.44, 0.25, 4.44));
  return {
    show: (amount: number) => { count.Text = tostring(amount); },
    destroy: () => {
      count.Parent?.Destroy();
      surface.Destroy();
    },
  };
}
