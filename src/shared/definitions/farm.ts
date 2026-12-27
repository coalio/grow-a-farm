import { itemIds } from "./items";
import { toolIds } from "./tools";

// Public identities and presentation data. Yield and growth rules stay on the server.
export const crops = {
  wheat: { item: itemIds.wheat, tool: toolIds.hoe },
} as const;
export type CropId = keyof typeof crops;
export type FieldId = string;

export interface FieldDefinition {
  readonly id: FieldId;
  readonly crop: CropId;
  readonly x: number;
  readonly z: number;
  readonly columns: number;
  readonly rows: number;
  readonly spacing: number;
  readonly gateWidth: number;
  readonly pathLength: number;
  readonly storage: { readonly x: number; readonly z: number; readonly size: number };
}
