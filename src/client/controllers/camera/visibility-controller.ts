import { Controller, OnStart } from "@flamework/core";
import { Patch } from "shared/math/grid";
import { FieldRenderer } from "../../presentation/crops/field-renderer";
import { FallingPlants } from "../../presentation/effects/falling-plants";

const patchSize = 3;
interface Region {
  readonly view: FieldRenderer;
  readonly patch: Patch;
}

function inView(camera: Camera, center: Vector3, margin: number) {
  const [p] = camera.WorldToViewportPoint(center);
  if (p.Z <= 0) return false;
  const [edge] = camera.WorldToViewportPoint(center.add(camera.CFrame.RightVector.mul(margin)));
  const dx = math.abs(edge.X - p.X);
  const dy = 0.78 * dx;
  return p.X > -dx && p.Y > -dy && p.X < camera.ViewportSize.X + dx && p.Y < camera.ViewportSize.Y + dy;
}

@Controller()
export class VisibilityController implements OnStart {
  readonly falls = new FallingPlants();
  private readonly fields = new Map<FieldRenderer, Region[]>();
  private readonly pending = new Array<Region>();
  private readonly retired = new Array<Region>();
  private dirty = true;

  register(view: FieldRenderer) {
    const regions = view.grid.patches(patchSize).map((patch) => ({ view, patch }));
    this.fields.set(view, regions);
    this.dirty = true;
    return () => {
      this.fields.delete(view);
      // Drop references to detached views before another scheduled tick.
      this.pending.clear();
      this.retired.clear();
      this.dirty = true;
    };
  }

  private refresh(camera: Camera) {
    this.pending.clear();
    this.retired.clear();
    for (const [view, regions] of this.fields) {
      const size = patchSize * view.grid.field.spacing;
      for (const region of regions) {
        const mounted = view.visible(region.patch);
        // A larger exit margin avoids churn along the viewport boundary.
        const visible = inView(camera, region.patch.center, size + (mounted ? 6 : 3));
        if (visible && !mounted) this.pending.push(region);
        if (!visible && mounted) this.retired.push(region);
      }
    }
    this.dirty = false;
  }

  onStart() {
    let checkAt = 0;
    let lastCamera: Camera | undefined;
    let lastView: CFrame | undefined;
    let lastSize = Vector2.zero;
    let lastFov = 0;
    const step = game.GetService("RunService").Heartbeat.Connect(() => {
      const now = os.clock();
      const camera = game.Workspace.CurrentCamera;
      if (camera && now >= checkAt && (this.dirty || camera !== lastCamera || camera.CFrame !== lastView ||
        camera.ViewportSize !== lastSize || camera.FieldOfView !== lastFov)) {
        checkAt = now + 0.2;
        lastCamera = camera;
        lastView = camera.CFrame;
        lastSize = camera.ViewportSize;
        lastFov = camera.FieldOfView;
        this.refresh(camera);
      }
      for (let i = 0; i < 3; i++) {
        const old = this.retired.pop();
        const fresh = this.pending.pop();
        if (!old && !fresh) break;
        if (old) old.view.hide(old.patch);
        if (fresh) fresh.view.show(fresh.patch);
      }
      this.falls.step(now);
    });
    script.Destroying.Once(() => step.Disconnect());
  }
}
