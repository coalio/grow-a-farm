import { cutIndex, cutKey, fieldKey } from "shared/contracts/field";
import { watchAttribute } from "./attributes";

export function watchFieldId(part: BasePart, mount: (id: string) => (() => void) | undefined) {
  let release: (() => void) | undefined;
  const stop = watchAttribute(part, fieldKey, (id) => {
    release?.();
    release = typeIs(id, "string") ? mount(id) : undefined;
  });
  return () => {
    stop();
    release?.();
    release = undefined;
  };
}

export function readCut(soil: BasePart, index: number) {
  return soil.GetAttribute(cutKey(index)) === true;
}

export function watchCuts(soil: BasePart, count: number, update: (index: number, cut: boolean) => void) {
  const connection = soil.AttributeChanged.Connect((key) => {
    const index = cutIndex(key, count);
    if (index !== undefined) update(index, readCut(soil, index));
  });
  return () => connection.Disconnect();
}
