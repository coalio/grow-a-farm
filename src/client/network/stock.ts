import { assignmentKey } from "shared/contracts/field";
import { Stock, readStock, stockKey } from "shared/contracts/harvest";
import { ItemId } from "shared/definitions/items";
import { watchAttribute } from "./attributes";

export function watchAssignment(gui: PlayerGui, receive: (fieldId?: string) => void) {
  return watchAttribute(gui, assignmentKey, (value) => receive(typeIs(value, "string") ? value : undefined));
}

export function watchStock(gui: PlayerGui, item: ItemId, cellCount: number, receive: (stock: Stock) => void) {
  return watchAttribute(gui, stockKey(item), (value) => {
    const stock = readStock(value, cellCount);
    if (stock) receive(stock);
  });
}
