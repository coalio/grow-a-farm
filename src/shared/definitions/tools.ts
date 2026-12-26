export const toolIds = { hoe: "hoe" } as const;
export type ToolId = (typeof toolIds)[keyof typeof toolIds];
