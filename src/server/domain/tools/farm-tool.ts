import { ToolId, toolIds } from "shared/definitions/tools";

export type Purpose = "cut";

export class FarmTool {
  constructor(
    readonly id: ToolId,
    readonly purpose: Purpose,
    readonly radius: number,
    readonly interval: number,
  ) {}
}

export const tools: Readonly<Record<ToolId, FarmTool>> = {
  [toolIds.hoe]: new FarmTool(toolIds.hoe, "cut", 5.5, 0.37),
};
