import { Stock, readStock, stockKey } from "shared/contracts/harvest";
import { ItemId } from "shared/definitions/items";

export function watchStock(gui: PlayerGui, item: ItemId, changed: (stock: Stock, animate: boolean) => void) {
  let revision: number | undefined;
  const key = stockKey(item);
  function refresh(initial: boolean) {
    const stock = readStock(gui.GetAttribute(key));
    if (!stock || (revision !== undefined && stock.revision <= revision)) return;
    // Engine replication can coalesce updates. Replace the projection and
    // skip intermediate motion whenever the previous state is missing.
    const animate = !initial && stock.action !== "snapshot" && revision !== undefined && stock.revision === revision + 1;
    revision = stock.revision;
    changed(stock, animate);
  }
  const connection = gui.GetAttributeChangedSignal(key).Connect(() => refresh(false));
  refresh(true);
  return () => connection.Disconnect();
}

export function watchPart(tag: string, mount: (part: BasePart) => () => void) {
  const collection = game.GetService("CollectionService");
  let active: BasePart | undefined;
  let unmount: (() => void) | undefined;
  function add(part: Instance) {
    if (!part.IsA("BasePart") || part === active) return;
    unmount?.();
    active = part;
    unmount = mount(part);
  }
  const added = collection.GetInstanceAddedSignal(tag).Connect(add);
  const removed = collection.GetInstanceRemovedSignal(tag).Connect((part) => {
    if (active !== part) return;
    unmount?.();
    unmount = undefined;
    active = undefined;
  });
  for (const part of collection.GetTagged(tag)) add(part);
  return () => {
    added.Disconnect();
    removed.Disconnect();
    unmount?.();
  };
}
