import { BaseComponent, Component } from "@flamework/components";
import { OnStart } from "@flamework/core";
import { soilTag } from "shared/contracts/field";
import { VisibilityController } from "../controllers/camera/visibility-controller";
import { readCut, watchCuts, watchFieldId } from "../network/field";
import { cropVisuals } from "../presentation/crops/catalog";
import { FieldRenderer } from "../presentation/crops/field-renderer";
import { fieldGrid } from "../state/fields";

@Component({ tag: soilTag })
export class FieldComponent extends BaseComponent<{}, BasePart> implements OnStart {
  private stop?: () => void;

  constructor(private readonly visibility: VisibilityController) {
    super();
  }

  onStart() {
    const soil = this.instance;
    const gui = game.GetService("GuiService");
    this.stop = watchFieldId(soil, (id) => {
      const grid = fieldGrid(id);
      if (!grid) return;
      const template = cropVisuals[grid.field.crop].plant();
      const view = new FieldRenderer(grid, template, this.visibility.falls, (index) => readCut(soil, index));
      const stopCuts = watchCuts(soil, grid.count, (index, cut) => view.update(index, cut, !gui.ReducedMotionEnabled));
      const unregister = this.visibility.register(view);
      return () => {
        stopCuts();
        unregister();
        view.destroy();
      };
    });
  }

  override destroy() {
    this.stop?.();
    this.stop = undefined;
    super.destroy();
  }
}
