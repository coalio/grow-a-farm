import { Controller, OnStart } from "@flamework/core";
import { crops, FieldId } from "shared/definitions/farm";
import { watchAssignment, watchStock } from "../../network/stock";
import { cropVisuals } from "../../presentation/crops/catalog";
import { harvestSounds } from "../../presentation/effects/sounds";
import { swing } from "../../presentation/effects/swing";
import { HarvestStacks } from "../../presentation/inventory/stacks";
import { fieldGrid } from "../../state/fields";
import { StockMirror } from "../../state/stock-mirror";

export interface DeliveryView {
  readonly base: CFrame;
  readonly show: (amount?: number) => void;
  readonly hide: () => void;
}

@Controller()
export class InventoryController implements OnStart {
  private readonly pads = new Map<FieldId, DeliveryView>();
  private active?: { id: FieldId; stacks: HarvestStacks; mirror: StockMirror };

  registerPad(id: FieldId, pad: DeliveryView) {
    this.pads.set(id, pad);
    if (this.active?.id === id) {
      this.active.stacks.storage(pad.base);
      pad.show(this.active.mirror.stored());
    }
    return () => {
      if (this.pads.get(id) !== pad) return;
      this.pads.delete(id);
      if (this.active?.id === id) this.active.stacks.storage();
    };
  }

  private connect(gui: PlayerGui, id: FieldId) {
    const grid = fieldGrid(id);
    if (!grid) return;
    const crop = crops[grid.field.crop];
    const player = game.GetService("Players").LocalPlayer;
    const stacks = new HarvestStacks(crop.item, cropVisuals[grid.field.crop].bundle(), (index) => grid.position(index));
    const mirror = new StockMirror();
    this.active = { id, stacks, mirror };
    const pad = this.pads.get(id);
    stacks.storage(pad?.base);
    pad?.show();
    const audio = harvestSounds();
    let stopSwing: (() => void) | undefined;
    const attach = (character?: Model) => {
      stopSwing?.();
      stopSwing = undefined;
      stacks.attach(character);
    };
    const added = player.CharacterAdded.Connect(attach);
    const removing = player.CharacterRemoving.Connect(() => attach());
    attach(player.Character);

    const stopStock = watchStock(gui, crop.item, grid.count, (stock) => {
      const change = mirror.accept(stock);
      if (!change) return;
      this.pads.get(id)?.show(stock.stored);
      const play = change.contiguous && stock.action !== "snapshot";
      const animate = play && !game.GetService("GuiService").ReducedMotionEnabled;
      const deposit = stock.action === "deposit";
      stacks.update({ carried: stock.carried, stored: stock.stored, deposit, origins: stock.cells, animate });
      if (!play) return;
      if (deposit) {
        audio.drop();
      } else {
        audio.cut();
        stopSwing?.();
        if (animate && player.Character) stopSwing = swing(player.Character, crop.tool);
      }
    });
    return () => {
      stopStock();
      added.Disconnect();
      removing.Disconnect();
      stopSwing?.();
      stacks.destroy();
      audio.destroy();
      this.pads.get(id)?.hide();
      this.active = undefined;
    };
  }

  onStart() {
    const player = game.GetService("Players").LocalPlayer;
    let currentGui: PlayerGui | undefined;
    let stopAssignment: (() => void) | undefined;
    let stopInventory: (() => void) | undefined;
    function reset() {
      currentGui = undefined;
      stopAssignment?.();
      stopAssignment = undefined;
      stopInventory?.();
      stopInventory = undefined;
    }
    const attach = (gui: PlayerGui) => {
      if (currentGui === gui) return;
      reset();
      currentGui = gui;
      stopAssignment = watchAssignment(gui, (id) => {
        stopInventory?.();
        stopInventory = id !== undefined ? this.connect(gui, id) : undefined;
      });
    };
    const added = player.ChildAdded.Connect((child) => {
      if (child.IsA("PlayerGui")) attach(child);
    });
    const removed = player.ChildRemoved.Connect((child) => {
      if (child === currentGui) reset();
    });
    const gui = player.FindFirstChildOfClass("PlayerGui");
    if (gui) attach(gui);
    script.Destroying.Once(() => {
      added.Disconnect();
      removed.Disconnect();
      reset();
    });
  }
}
