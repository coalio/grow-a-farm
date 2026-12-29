import { Geometry, tilt } from "shared/geometry/geometry";
import { rounded } from "../../ui/rounded";

// One reusable rooted tuft. The pivot is at ground level so cut stalks fold
// away from the blade without sliding across the soil.
export function wheatPlant() {
  const model = new Instance("Model");
  model.Name = "Wheat";
  for (const [x, angle, height] of [[-0.54, 7, 2.21], [0.55, -7, 2.58]]) {
    const head = new Geometry(model, new CFrame(x, 0, 0).mul(tilt(angle)));
    head.box("Straw", "e79a21", 0, height / 2, 0, 0.21, height, 0.21);
    for (const s of [-1, 1]) {
      head.box("Grain", s < 0 ? "ffb522" : "ffce39", s * 0.24, height - 0.58, 0, 0.33, 0.94, 0.38, tilt(s * -40));
      head.box("Grain", s < 0 ? "ffcd38" : "ffde57", s * 0.23, height - 0.1, 0, 0.31, 0.87, 0.4, tilt(s * -39));
    }
    head.box("Tip", "ffe26a", 0, height + 0.28, 0, 0.56, 0.62, 0.44, tilt(42));
  }
  model.WorldPivot = CFrame.identity;
  return model;
}

export function wheatBundle() {
  const model = new Instance("Model");
  model.Name = "Sheaf";
  const g = new Geometry(model);
  g.box("Bundle", "f6ab23", 0, 0, 0, 2.5, 0.49, 1.17);
  g.box("Kernels", "ffdb55", 0.89, 0.02, 0, 0.85, 0.51, 1.24);
  g.box("Twine", "a34f22", -0.16, 0, 0, 0.32, 0.54, 1.24);
  model.WorldPivot = CFrame.identity;
  return model;
}

const gold = Color3.fromHex("ffcb36");

export function wheatIcon(parent: Instance) {
  rounded(parent, 128, 142, 9, 119, 0, gold);
  for (let i = 0; i < 3; i++) {
    for (const s of [-1, 1]) {
      rounded(parent, 128 + s * 21, 99 + i * 32, 23, 49, s * 43, gold);
    }
  }
  rounded(parent, 128, 65, 24, 46, 0, gold);
}
