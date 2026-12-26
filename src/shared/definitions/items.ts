export const itemIds = { wheat: "wheat" } as const;
export type ItemId = (typeof itemIds)[keyof typeof itemIds];
