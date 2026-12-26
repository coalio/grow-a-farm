import { plantPosition, wheatField } from "shared/definitions/farm";
import { Geometry, group } from "shared/world/geometry";

function fence(g: Geometry, x: number, z: number, length: number, yaw = 0) {
  const line = g.child("Rails", x, 0, z, yaw);
  const spans = math.ceil(length / 6);
  for (let i = 0; i <= spans; i++) {
    const at = (i / spans - 0.5) * length;
    line.wood("944c2c", at, 1.34, 0, 0.62, 2.68, 0.62);
    line.wood("da9455", at, 2.72, 0, 0.68, 0.23, 0.68);
  }
  for (const y of [0.68, 1.82]) line.wood("c37c43", 0, y, 0, length, 0.44, 0.3, CFrame.identity, true);
}

export function buildFarm() {
  const root = new Instance("Folder");
  root.Name = "Farm";
  const g = new Geometry(group(root, "Crops"));
  const { x, z, columns, rows, spacing, gateWidth, storage } = wheatField;
  const w = columns * spacing, d = rows * spacing;
  const soil = g.box("Soil", "73402c", x, 0, z, w, 0.25, d, CFrame.identity, Enum.Material.Ground);
  soil.AddTag(wheatField.tag);
  for (let i = 0; i < rows; i++) {
    g.box("Ridge", "965638", x, 0.13, plantPosition(i * columns).Z, w, 0.16, spacing * 0.78,
      CFrame.identity, Enum.Material.Ground);
  }

  fence(g, x - w / 2 - 0.3, z, d, 90);
  const entrance = x + w / 2;
  const railLength = (d - gateWidth) / 2;
  for (const side of [-1, 1]) {
    fence(g, x, z + side * (d / 2 + 0.3), w);
    fence(g, entrance + 0.3, z + side * (gateWidth + railLength) / 2, railLength, 90);
  }

  // Run straight from the soil through the gate to a square end around spawn.
  const pathWidth = gateWidth - 1;
  const endX = pathWidth / 2;
  g.box("Path", "d9a365", (entrance + endX) / 2, 0, z, endX - entrance, 0.1, pathWidth,
    CFrame.identity, Enum.Material.Sand);
  const pad = g.box("Delivery", "855333", storage.x, 0.085, storage.z, storage.size, 0.09, storage.size);
  pad.AddTag(storage.tag);
  root.Parent = game.Workspace;
  return { root, soil };
}
