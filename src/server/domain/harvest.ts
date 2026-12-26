import { wheatField, plantPosition } from "shared/definitions/farm";
import { ToolId, toolIds } from "shared/definitions/tools";

type Purpose = "cut";

export class FarmTool {
  constructor(
    readonly id: ToolId,
    readonly purpose: Purpose,
    readonly radius: number,
    readonly interval: number,
  ) {}
}

export const tools: Readonly<Record<ToolId, FarmTool>> = {
  [toolIds.hoe]: new FarmTool(toolIds.hoe, "cut", 5.5, 0.37),
};

// Shared plot. A cell can only be claimed once until its deadline expires.
export class WheatBed {
  readonly requiredPurpose: Purpose = "cut";
  private readonly cut = new Map<number, number>();

  regrow(now: number, onReady: (index: number) => void) {
    for (const [index, deadline] of this.cut) {
      if (now < deadline) continue;
      this.cut.delete(index);
      onReady(index);
    }
  }

  reap(x: number, z: number, radius: number, now: number) {
    const field = wheatField;
    const col = (x - field.x) / field.spacing + (field.columns - 1) / 2;
    const row = (z - field.z) / field.spacing + (field.rows - 1) / 2;
    const reach = radius / field.spacing;
    const cells = new Array<number>();
    for (let r = math.max(0, math.ceil(row - reach)); r <= math.min(field.rows - 1, row + reach); r++) {
      for (let c = math.max(0, math.ceil(col - reach)); c <= math.min(field.columns - 1, col + reach); c++) {
        const index = r * field.columns + c;
        if (this.cut.has(index)) continue;
        const plant = plantPosition(index);
        if ((plant.X - x) ** 2 + (plant.Z - z) ** 2 > radius ** 2) continue;
        this.cut.set(index, now + 20);
        cells.push(index);
      }
    }
    return cells;
  }
}
