export const soilTag = "CropSoil";
export const padTag = "CropDelivery";
export const fieldKey = "FieldId";
export const assignmentKey = "AssignedFieldId";

export function cutKey(index: number) {
  return `Cut${index}`;
}

export function cutIndex(key: string, count: number) {
  const index = tonumber(key.sub(4));
  if (index !== undefined && index >= 0 && index < count && index % 1 === 0 && key === cutKey(index)) return index;
}
