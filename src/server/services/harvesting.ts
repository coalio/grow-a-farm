import { wheatField } from "shared/definitions/farm";
import { ItemStock } from "../domain/item-stock";
import { FarmTool, tools, WheatBed } from "../domain/harvest";

// Character physics is client-owned. Track plausible travel from spawn, including
// a small replication burst. A teleport cannot grant immediate harvesting rights.
export class Farmer {
  private readonly stock = new ItemStock(wheatField.item);
  private nextSwing = 0;
  private x = 0;
  private z = 0;
  private credit = 8;
  private lastSample = 0;

  constructor(private readonly tool: FarmTool = tools[wheatField.tool]) {}

  snapshot() {
    return { ...this.stock.snapshot(), action: "snapshot" as const, cells: [] };
  }

  respawn() {
    this.x = this.z = 0;
    this.credit = 8;
    this.lastSample = 0;
  }

  sample(bed: WheatBed, position: Vector3, now: number) {
    const { X: x, Y: y, Z: z } = position;
    if (!(math.abs(x) <= 128 && math.abs(z) <= 128 && math.abs(y) < 48)) return;
    const elapsed = math.clamp(now - this.lastSample, 0, 0.5);
    this.lastSample = now;
    const travel = math.sqrt((x - this.x) ** 2 + (z - this.z) ** 2);
    const budget = math.min(8, this.credit + elapsed * 20);
    if (travel > budget) {
      this.x += ((x - this.x) * budget) / travel;
      this.z += ((z - this.z) * budget) / travel;
      this.credit = 0;
      return;
    }
    this.credit = budget - travel;
    this.x = x;
    this.z = z;
    if (y < 0.5 || y > 5) return;

    const { storage, columns, rows, spacing } = wheatField;
    if (math.abs(x - storage.x) <= storage.size / 2 && math.abs(z - storage.z) <= storage.size / 2) {
      const state = this.stock.deposit();
      if (state) return { ...state, action: "deposit" as const, cells: [] };
      return;
    }
    if (
      now < this.nextSwing || this.tool.purpose !== bed.requiredPurpose ||
      math.abs(x - wheatField.x) > (columns * spacing) / 2 ||
      math.abs(z - wheatField.z) > (rows * spacing) / 2
    ) return;

    this.nextSwing = now + this.tool.interval;
    const cells = bed.reap(x, z, this.tool.radius, now);
    const state = this.stock.collect(cells.size());
    if (state) return { ...state, action: "harvest" as const, cells };
  }
}
