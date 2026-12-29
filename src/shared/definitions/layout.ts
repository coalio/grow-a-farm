import { FieldDefinition } from "./farm";

// World coordinates follow the X/Z axes. Each gate faces east.
export const fields: readonly FieldDefinition[] = [
  {
    id: "Crops",
    crop: "wheat",
    x: -36, z: 0,
    columns: 12, rows: 12, spacing: 3,
    gateWidth: 8, pathLength: 21.5,
    storage: { x: -13.5, z: 9, size: 7 },
  },
];
