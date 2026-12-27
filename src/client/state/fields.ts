import { FieldId } from "shared/definitions/farm";
import { fields } from "shared/definitions/layout";
import { Grid } from "shared/math/grid";

const grids = new Map<FieldId, Grid>();
for (const field of fields) grids.set(field.id, new Grid(field));

export function fieldGrid(id: FieldId) {
  return grids.get(id);
}

export function overSoil(position: Vector3) {
  for (const [, grid] of grids) {
    if (grid.contains(position.X, position.Z)) return true;
  }
  return false;
}
