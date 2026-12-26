import { itemIds } from "./items";
import { toolIds } from "./tools";

// Spawn looks down -X at the midpoint of the field's east side.
const gateX = -18;
const side = 12;
const spacing = 3;
export const wheatField = {
  item: itemIds.wheat,
  tool: toolIds.hoe,
  x: gateX - (side * spacing) / 2,
  z: 0,
  columns: side,
  rows: side,
  spacing,
  gateWidth: 8,
  tag: "WheatBed",
  storage: { x: gateX + 4.5, z: 9, size: 7, tag: "WheatDelivery" },
} as const;

export function plantPosition(index: number) {
  const { columns, rows, spacing, x, z } = wheatField;
  return new Vector3(
    x + ((index % columns) - (columns - 1) / 2) * spacing,
    0,
    z + (math.floor(index / columns) - (rows - 1) / 2) * spacing,
  );
}
