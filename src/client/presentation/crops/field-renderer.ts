import { group } from "shared/geometry/geometry";
import { Grid, Patch } from "shared/math/grid";
import { FallingPlants } from "../effects/falling-plants";

export class FieldRenderer {
  private readonly root: Model;
  private readonly plants = new Map<number, Model>();
  private readonly models = new Map<Patch, Model>();

  constructor(
    readonly grid: Grid,
    private readonly template: Model,
    private readonly falls: FallingPlants,
    private readonly isCut: (index: number) => boolean,
  ) {
    this.root = group(game.Workspace, `Plants_${grid.field.id}`);
  }

  update(index: number, cut: boolean, animate: boolean) {
    const plant = this.plants.get(index);
    if (!plant) return;
    const base = new CFrame(this.grid.position(index).add(new Vector3(0, 0.18, 0)));
    this.falls.set(plant, base, cut, animate);
  }

  visible(patch: Patch) {
    return this.models.has(patch);
  }

  show(patch: Patch) {
    const model = group(this.root, "Patch");
    this.models.set(patch, model);
    for (const index of patch.cells) {
      const plant = this.template.Clone();
      this.plants.set(index, plant);
      this.update(index, this.isCut(index), false);
      plant.Parent = model;
    }
  }

  hide(patch: Patch) {
    for (const index of patch.cells) {
      const plant = this.plants.get(index);
      if (plant) this.falls.cancel(plant);
      this.plants.delete(index);
    }
    this.models.get(patch)?.Destroy();
    this.models.delete(patch);
  }

  destroy() {
    for (const [, plant] of this.plants) this.falls.cancel(plant);
    this.models.clear();
    this.plants.clear();
    this.root.Destroy();
    this.template.Destroy();
  }
}
