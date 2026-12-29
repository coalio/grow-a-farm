import { assignmentKey, cutKey } from "shared/contracts/field";
import { encodeStock, Stock, stockKey } from "shared/contracts/harvest";
import { FieldId } from "shared/definitions/farm";
import { ItemId } from "shared/definitions/items";

type ItemProjection = Stock & { readonly id: ItemId };

export class FarmProjection {
  constructor(private readonly soils: ReadonlyMap<FieldId, BasePart>) {}

  ready(id: FieldId, index: number) {
    this.soils.get(id)?.SetAttribute(cutKey(index), undefined);
  }

  publish(gui: PlayerGui | undefined, id: FieldId, stock: ItemProjection) {
    const soil = this.soils.get(id);
    for (const cell of stock.cells) soil?.SetAttribute(cutKey(cell), true);
    if (!gui) return;
    if (stock.action === "snapshot") gui.SetAttribute(assignmentKey, id);
    gui.SetAttribute(stockKey(stock.id), encodeStock(stock));
  }

  clear(gui: PlayerGui, item: ItemId) {
    gui.SetAttribute(assignmentKey, undefined);
    gui.SetAttribute(stockKey(item), undefined);
  }
}
