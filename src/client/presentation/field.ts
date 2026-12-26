import { cutKey } from "shared/contracts/harvest";
import { plantPosition, wheatField } from "shared/definitions/farm";
import { group, tilt } from "shared/world/geometry";
import { wheatPlant } from "./wheat";

const RunService = game.GetService("RunService");
const GuiService = game.GetService("GuiService");
const patchSize = 3;
const { columns, rows, spacing } = wheatField;

interface Patch {
  center: Vector3;
  cells: number[];
  model?: Model;
}

function patches() {
  const result = new Array<Patch>();
  for (let r = 0; r < rows; r += patchSize) {
    for (let c = 0; c < columns; c += patchSize) {
      const cells = new Array<number>();
      for (let y = r; y < math.min(r + patchSize, rows); y++) {
        for (let x = c; x < math.min(c + patchSize, columns); x++) cells.push(y * columns + x);
      }
      const center = plantPosition(cells[0]).Lerp(plantPosition(cells[cells.size() - 1]), 0.5);
      result.push({ cells, center });
    }
  }
  return result;
}

// The shared bed can stream in as one part. Only materialize plants
// around the camera, with a movement margin and hysteresis on the way out.
function inView(camera: Camera, patch: Patch) {
  const [p] = camera.WorldToViewportPoint(patch.center);
  if (p.Z <= 0) return false;
  const margin = patchSize * spacing + (patch.model ? 6 : 3);
  const [edge] = camera.WorldToViewportPoint(patch.center.add(camera.CFrame.RightVector.mul(margin)));
  const dx = math.abs(edge.X - p.X);
  const dy = 0.78 * dx;
  return p.X > -dx && p.Y > -dy && p.X < camera.ViewportSize.X + dx && p.Y < camera.ViewportSize.Y + dy;
}

function pose(index: number) {
  return new CFrame(plantPosition(index).add(new Vector3(0, 0.18, 0)));
}

export function mountField(soil: BasePart) {
  const template = wheatPlant();
  const field = group(game.Workspace, "RipeWheat");
  const regions = patches();
  const plants = new Map<number, Model>();
  const falling = new Map<number, number>();
  function refresh(index: number, animate: boolean) {
    const plant = plants.get(index);
    if (!plant) return;
    falling.delete(index);
    const cut = soil.GetAttribute(cutKey(index)) === true;
    if (cut && animate && !GuiService.ReducedMotionEnabled && falling.size() < 24) {
      falling.set(index, os.clock());
    } else {
      plant.PivotTo(cut ? pose(index).mul(tilt(180)).add(new Vector3(0, 0.37, 0)) : pose(index));
    }
  }
  const changed = soil.AttributeChanged.Connect((key) => {
    const index = tonumber(key.sub(4));
    if (index !== undefined && key === cutKey(index)) refresh(index, true);
  });

  let checkAt = 0;
  let lastView: CFrame | undefined;
  let lastSize = Vector2.zero;
  let lastFov = 0;
  const pending = new Array<Patch>();
  const retired = new Array<Patch>();
  const step = RunService.Heartbeat.Connect(() => {
    const now = os.clock();
    const camera = game.Workspace.CurrentCamera;
    if (camera && now >= checkAt && (camera.CFrame !== lastView ||
      camera.ViewportSize !== lastSize || camera.FieldOfView !== lastFov)) {
      checkAt = now + 0.2;
      lastView = camera.CFrame;
      lastSize = camera.ViewportSize;
      lastFov = camera.FieldOfView;
      pending.clear();
      retired.clear();
      for (const patch of regions) {
        const visible = inView(camera, patch);
        if (visible && !patch.model) pending.push(patch);
        if (!visible && patch.model) retired.push(patch);
      }
    }
    // Limit both sides of a large view change, including respawn.
    for (let i = 0; i < 3; i++) {
      const old = retired.pop();
      if (!old) break;
      for (const index of old.cells) {
        plants.delete(index);
        falling.delete(index);
      }
      old.model?.Destroy();
      old.model = undefined;
    }
    for (let i = 0; i < 3; i++) {
      const patch = pending.pop();
      if (!patch) break;
      const model = group(field, "Patch");
      patch.model = model;
      for (const index of patch.cells) {
        const plant = template.Clone();
        plants.set(index, plant);
        refresh(index, false);
        plant.Parent = model;
      }
    }
    for (const [index, start] of falling) {
      const t = (now - start) / 0.19;
      if (t >= 1) refresh(index, false);
      else plants.get(index)?.PivotTo(pose(index).mul(tilt(110 * t * t)));
    }
  });
  return () => {
    step.Disconnect();
    changed.Disconnect();
    field.Destroy();
    template.Destroy();
  };
}
