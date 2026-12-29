import { CropId, FieldDefinition, FieldId } from "shared/definitions/farm";
import { Grid } from "shared/math/grid";
import { Purpose } from "../tools/farm-tool";

interface CropRule {
  readonly purpose: Purpose;
  readonly regrowSeconds: number;
}

const rules: Readonly<Record<CropId, CropRule>> = {
  wheat: { purpose: "cut", regrowSeconds: 20 },
};

// Only cut cells have deadlines. Relative cell numbers are local to this field.
export class CropField {
  readonly grid: Grid;
  readonly rule: CropRule;
  private readonly cut = new Map<number, number>();

  constructor(readonly definition: FieldDefinition) {
    this.grid = new Grid(definition);
    this.rule = rules[definition.crop];
  }

  atDelivery(x: number, z: number) {
    const pad = this.definition.storage;
    return math.abs(x - pad.x) <= pad.size / 2 && math.abs(z - pad.z) <= pad.size / 2;
  }

  regrow(now: number, onReady: (id: FieldId, index: number) => void) {
    for (const [index, deadline] of this.cut) {
      if (now < deadline) continue;
      this.cut.delete(index);
      onReady(this.definition.id, index);
    }
  }

  reap(x: number, z: number, radius: number, now: number) {
    const field = this.grid.field;
    const col = (x - field.x) / field.spacing + (field.columns - 1) / 2;
    const row = (z - field.z) / field.spacing + (field.rows - 1) / 2;
    const reach = radius / field.spacing;
    const cells = new Array<number>();
    for (let r = math.max(0, math.ceil(row - reach)); r <= math.min(field.rows - 1, row + reach); r++) {
      for (let c = math.max(0, math.ceil(col - reach)); c <= math.min(field.columns - 1, col + reach); c++) {
        const index = r * field.columns + c;
        if (this.cut.has(index)) continue;
        const plant = this.grid.position(index);
        if ((plant.X - x) ** 2 + (plant.Z - z) ** 2 > radius ** 2) continue;
        this.cut.set(index, now + this.rule.regrowSeconds);
        cells.push(index);
      }
    }
    return cells;
  }
}
