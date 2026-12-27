import { ItemId } from "shared/definitions/items";

// One engine-replicated property per item on the owner's PlayerGui. Every
// change replaces both counts atomically. Cell IDs are optional visual hints.
export function stockKey(id: ItemId) {
  return `FarmStockV1_${id}`;
}

export interface Stock {
  readonly action: "snapshot" | "harvest" | "deposit";
  readonly revision: number;
  readonly carried: number;
  readonly stored: number;
  readonly cells: readonly number[];
}

export function encodeStock(stock: Stock) {
  const header = [stock.revision, stock.carried, stock.stored, stock.action].join(",");
  if (stock.cells.isEmpty()) return header;
  const encoded = header + "," + stock.cells.join(",");
  return encoded.size() <= 256 ? encoded : header;
}

export function readStock(value: unknown, cellCount: number): Stock | undefined {
  if (!typeIs(value, "string") || value.size() > 256) return;
  const values = new Array<number>();
  const words = value.split(",");
  if (words.size() < 4) return;
  const action = words.remove(3);
  if (action !== "snapshot" && action !== "harvest" && action !== "deposit") return;
  for (const word of words) {
    const n = tonumber(word);
    if (n === undefined || !(n >= 0 && n < math.huge && n % 1 === 0)) return;
    if (values.size() >= 3 && n >= cellCount) return;
    values.push(n);
  }
  if (action !== "harvest" && values.size() !== 3) return;
  const [revision, carried, stored] = values;
  if (revision === 0 && action !== "snapshot") return;
  return { action, revision, carried, stored, cells: values.filter((_, i) => i >= 3) };
}
