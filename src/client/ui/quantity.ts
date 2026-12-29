const white = Color3.fromHex("fffaf0");
const cocoa = Color3.fromHex("462417");

export function quantity(part: BasePart, name: string, offset: Vector3) {
  const badge = new Instance("BillboardGui");
  badge.Name = name;
  badge.StudsOffsetWorldSpace = offset;
  badge.Size = UDim2.fromOffset(180, 44);
  badge.LightInfluence = 0;
  badge.MaxDistance = 160;
  const count = new Instance("TextLabel");
  count.BackgroundTransparency = 1;
  count.Size = UDim2.fromScale(1, 1);
  count.Font = Enum.Font.GothamBold;
  count.TextColor3 = white;
  count.TextSize = 22;
  count.Text = "…";
  const stroke = new Instance("UIStroke");
  stroke.Color = cocoa;
  stroke.Thickness = 2.6;
  stroke.Parent = count;
  count.Parent = badge;
  badge.Parent = part;

  return count;
}
