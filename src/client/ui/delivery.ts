import { quantity } from "./quantity";
import { rounded } from "./rounded";

export function deliveryMarker(pad: BasePart, icon: (parent: Instance) => void) {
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
  icon(surface);
  surface.Parent = pad;

  const count = quantity(pad, "Stored", new Vector3(4.44, 0.25, 4.44));
  count.Visible = false;
  return {
    show: (amount?: number) => {
      count.Visible = true;
      count.Text = amount === undefined ? "…" : tostring(amount);
    },
    hide: () => {
      count.Visible = false;
      count.Text = "…";
    },
    destroy: () => {
      count.Parent?.Destroy();
      surface.Destroy();
    },
  };
}
