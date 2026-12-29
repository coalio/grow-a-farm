const white = Color3.fromHex("fffaf0");

export function rounded(parent: Instance, x: number, y: number, w: number, h: number, angle: number, color = white) {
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
