import { tilt } from "shared/geometry/geometry";

function fallen(base: CFrame) {
  return base.mul(tilt(180)).add(new Vector3(0, 0.37, 0));
}

// One visual budget for all visible fields, keyed by the actual plant.
export class FallingPlants {
  private readonly active = new Map<Model, { start: number; base: CFrame }>();

  set(plant: Model, base: CFrame, cut: boolean, animate: boolean) {
    this.cancel(plant);
    if (cut && animate && this.active.size() < 24) {
      this.active.set(plant, { start: os.clock(), base });
    } else {
      plant.PivotTo(cut ? fallen(base) : base);
    }
  }

  cancel(plant: Model) {
    this.active.delete(plant);
  }

  step(now: number) {
    for (const [plant, { start, base }] of this.active) {
      const t = (now - start) / 0.19;
      if (t >= 1) this.set(plant, base, true, false);
      else plant.PivotTo(base.mul(tilt(110 * t * t)));
    }
  }
}
