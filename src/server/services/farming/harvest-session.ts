import { crops } from "shared/definitions/farm";
import { CropField } from "../../domain/farming/crop-field";
import { Farmer } from "../../domain/farming/farmer";
import { ItemStock } from "../../domain/inventory/item-stock";
import { tools } from "../../domain/tools/farm-tool";

// The assignment is fixed for the session. Neither movement samples nor the
// projection adapter can select a different field or supply a reward.
export class HarvestSession {
  readonly fieldId;
  private readonly stock;
  private readonly farmer;

  constructor(private readonly field: CropField, tool = tools[crops[field.definition.crop].tool]) {
    this.fieldId = field.definition.id;
    this.stock = new ItemStock(crops[field.definition.crop].item);
    this.farmer = new Farmer(tool);
  }

  snapshot() {
    return { ...this.stock.snapshot(), action: "snapshot" as const, cells: [] };
  }

  respawn() {
    this.farmer.respawn();
  }

  sample(position: Vector3, now: number) {
    if (!this.farmer.acceptPosition(position, now)) return;
    const { X: x, Z: z } = position;
    if (this.field.atDelivery(x, z)) {
      const state = this.stock.deposit();
      if (state) return { ...state, action: "deposit" as const, cells: [] };
      return;
    }
    if (!this.field.grid.contains(x, z) || !this.farmer.trySwing(this.field.rule.purpose, now)) return;
    const cells = this.field.reap(x, z, this.farmer.tool.radius, now);
    const state = this.stock.collect(cells.size());
    if (state) return { ...state, action: "harvest" as const, cells };
  }
}
