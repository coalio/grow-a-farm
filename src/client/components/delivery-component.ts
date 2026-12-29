import { BaseComponent, Component } from "@flamework/components";
import { OnStart } from "@flamework/core";
import { padTag } from "shared/contracts/field";
import { InventoryController } from "../controllers/farming/inventory-controller";
import { watchFieldId } from "../network/field";
import { cropVisuals } from "../presentation/crops/catalog";
import { fieldGrid } from "../state/fields";
import { deliveryMarker } from "../ui/delivery";

@Component({ tag: padTag })
export class DeliveryComponent extends BaseComponent<{}, BasePart> implements OnStart {
  private stop?: () => void;

  constructor(private readonly inventory: InventoryController) {
    super();
  }

  onStart() {
    const pad = this.instance;
    this.stop = watchFieldId(pad, (id) => {
      const grid = fieldGrid(id);
      if (!grid) return;
      // Keep the pile clear of the gate even when all layers are visible.
      const base = pad.CFrame.mul(new CFrame(-1.58, pad.Size.Y / 2, 2.05));
      const marker = deliveryMarker(pad, cropVisuals[grid.field.crop].icon);
      const unregister = this.inventory.registerPad(id, { base, show: marker.show, hide: marker.hide });
      return () => {
        unregister();
        marker.destroy();
      };
    });
  }

  override destroy() {
    this.stop?.();
    this.stop = undefined;
    super.destroy();
  }
}
