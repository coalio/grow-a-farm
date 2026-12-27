export const tilt = (degrees: number) => CFrame.Angles(0, 0, math.rad(degrees));

export function group(parent: Instance, name: string) {
  const model = new Instance("Model");
  model.Name = name;
  model.Parent = parent;
  return model;
}

// Dimensions and positions are local to the prop. Only structural parts
// opt into collisions or casting shadows.
export class Geometry {
  constructor(readonly model: Model, readonly frame = CFrame.identity) {}

  child(name: string, x: number, y: number, z: number, yaw = 0) {
    return new Geometry(group(this.model, name), this.frame.mul(new CFrame(x, y, z)).mul(CFrame.Angles(0, math.rad(yaw), 0)));
  }

  box(name: string, color: string, x: number, y: number, z: number, w: number, h: number, d: number,
    rotation = CFrame.identity, material: Enum.Material = Enum.Material.SmoothPlastic, shadow = false, solid = false) {
    const part = new Instance("Part");
    part.Name = name;
    part.Size = new Vector3(w, h, d);
    part.CFrame = this.frame.mul(new CFrame(x, y, z)).mul(rotation);
    part.Color = Color3.fromHex(color);
    part.Material = material;
    part.Anchored = true;
    part.CanTouch = false;
    part.CanCollide = solid;
    part.CanQuery = solid;
    part.CastShadow = shadow;
    part.Parent = this.model;
    return part;
  }

  wood(color: string, x: number, y: number, z: number, w: number, h: number, d: number,
    rotation = CFrame.identity, solid = false) {
    return this.box("Timber", color, x, y, z, w, h, d, rotation, Enum.Material.Wood, h > 0.4, solid);
  }
}
