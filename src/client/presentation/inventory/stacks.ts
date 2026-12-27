import { ItemId } from "shared/definitions/items";
import { group } from "shared/geometry/geometry";
import { quantity } from "../../ui/quantity";

const RunService = game.GetService("RunService");
const TweenService = game.GetService("TweenService");
const visibleLimit = 18;
const pitch = 0.55;
const backOffset = new CFrame(0, -0.75, 1.85);

function layer(index: number) {
  return new CFrame(0, (math.clamp(index, 0, visibleLimit - 1) + 0.5) * pitch, 0);
}

class Stack {
  private readonly layers = new Array<Model>();
  private readonly model: Model;
  private badge?: TextLabel;

  constructor(name: string, private readonly template: Model) {
    this.model = group(game.Workspace, name);
    this.model.WorldPivot = CFrame.identity;
  }

  place(base: CFrame | undefined, amount: number, count?: number) {
    const visible = base ? math.min(visibleLimit, amount) : 0;
    if (visible < visibleLimit) this.badge = undefined;
    while (this.layers.size() > visible) this.layers.pop()?.Destroy();
    if (!base || visible === 0) return;
    if (this.model.GetPivot() !== base) this.model.PivotTo(base);
    while (this.layers.size() < visible) {
      const item = this.template.Clone();
      item.PivotTo(base.mul(layer(this.layers.size())));
      item.Parent = this.model;
      this.layers.push(item);
      if (count !== undefined && this.layers.size() === visibleLimit) {
        const top = item.FindFirstChildWhichIsA("BasePart");
        if (top) this.badge = quantity(top, "Carried", new Vector3(0, 1.33, 0));
      }
    }
    if (this.badge && count !== undefined && this.badge.Text !== tostring(count)) this.badge.Text = tostring(count);
  }

  destroy() {
    this.model.Destroy();
  }
}

interface StackUpdate {
  readonly carried: number;
  readonly stored: number;
  readonly deposit: boolean;
  readonly origins: readonly number[];
  readonly animate: boolean;
}

interface Flight {
  model: Model;
  start: CFrame;
  level: number;
  delay: number;
}

// A single short batch follows the current character, including turns while
// gathering. Canonical totals are independent of the finite visible layers.
export class HarvestStacks {
  private readonly back: Stack;
  private readonly store: Stack;
  private readonly flights = new Array<Flight>();
  private frame?: RBXScriptConnection;
  private character?: Model;
  private pad?: CFrame;
  private carried = 0;
  private stored = 0;
  private started = 0;
  private destination: "back" | "storage" = "back";

  constructor(
    id: ItemId,
    private readonly template: Model,
    private readonly origin: (index: number) => Vector3,
  ) {
    this.back = new Stack(`${id}Carried`, template);
    this.store = new Stack(`${id}Stored`, template);
  }

  attach(character?: Model) {
    this.finish();
    this.character = character;
    this.render();
  }

  storage(base?: CFrame) {
    this.finish();
    this.pad = base;
    this.render();
  }

  update({ carried, stored, deposit, origins, animate }: StackUpdate) {
    this.finish();
    const back = this.backFrame();
    this.destination = deposit ? "storage" : "back";
    if (animate && back && (!deposit || this.pad)) {
      const count = math.min(visibleLimit, deposit ? this.carried : origins.size());
      this.started = os.clock();
      for (let i = 0; i < count; i++) {
        const start = deposit
          ? back.mul(layer(count - i - 1))
          : new CFrame(this.origin(origins[i]).add(new Vector3(0, 0.58, 0)));
        const model = this.template.Clone();
        model.PivotTo(start);
        model.Parent = game.Workspace;
        this.flights.push({
          model, start, level: (deposit ? this.stored : this.carried) + i,
          delay: deposit ? i * 0.022 : 0.1 + i * 0.009,
        });
      }
    }
    this.carried = carried;
    this.stored = stored;
    this.render();
  }

  private backFrame() {
    const root = this.character?.FindFirstChild("HumanoidRootPart");
    if (!root?.IsA("BasePart")) return;
    return root.CFrame.mul(backOffset);
  }

  private render() {
    const back = this.backFrame();
    const toStorage = this.destination === "storage";
    const target = toStorage ? this.pad : back;
    if (!target) this.finish();
    const elapsed = os.clock() - this.started;
    if (target) {
      for (let i = this.flights.size() - 1; i >= 0; i--) {
        const flight = this.flights[i];
        const t = math.clamp((elapsed - flight.delay) / 0.25, 0, 1);
        if (t >= 1) {
          flight.model.Destroy();
          this.flights.remove(i);
          continue;
        }
        const alpha = TweenService.GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut);
        const frame = flight.start.Lerp(target.mul(layer(flight.level)), alpha);
        flight.model.PivotTo(frame.add(new Vector3(0, 2.4 * math.sin(math.pi * t), 0)));
      }
    }
    const incoming = this.flights.size();
    this.back.place(back, this.carried - (toStorage ? 0 : incoming), this.carried);
    this.store.place(this.pad, this.stored - (toStorage ? incoming : 0));
    if ((this.character && this.carried > 0) || incoming > 0) {
      if (!this.frame) this.frame = RunService.PreRender.Connect(() => this.render());
    } else {
      this.frame?.Disconnect();
      this.frame = undefined;
    }
  }

  private finish() {
    for (const flight of this.flights) flight.model.Destroy();
    this.flights.clear();
  }

  destroy() {
    this.frame?.Disconnect();
    this.finish();
    this.back.destroy();
    this.store.destroy();
    this.template.Destroy();
  }
}
