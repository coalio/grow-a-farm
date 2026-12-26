import { plantPosition, wheatField } from "shared/definitions/farm";
import { watchPart, watchStock } from "../network/harvest";
import { mountField } from "../presentation/field";
import { harvestSounds } from "../presentation/sounds";
import { HarvestStacks } from "../presentation/stacks";
import { swing } from "../presentation/swing";
import { wheatBundle } from "../presentation/wheat";
import { deliveryMarker } from "../ui/delivery";

export function startHarvest() {
  const player = game.GetService("Players").LocalPlayer;
  const gui = player.WaitForChild("PlayerGui", 10);
  if (!gui?.IsA("PlayerGui")) {
    warn("Farm display unavailable. PlayerGui did not arrive.");
    return () => {};
  }
  const stacks = new HarvestStacks(wheatField.item, wheatBundle(), plantPosition);
  const audio = harvestSounds();
  let stopSwing: (() => void) | undefined;
  let marker: ReturnType<typeof deliveryMarker> | undefined;
  let stored: number | undefined;

  function attach(character?: Model) {
    stopSwing?.();
    stopSwing = undefined;
    stacks.attach(character);
  }
  const added = player.CharacterAdded.Connect(attach);
  const removing = player.CharacterRemoving.Connect(() => attach());
  attach(player.Character);

  const stopField = watchPart(wheatField.tag, mountField);
  const stopPad = watchPart(wheatField.storage.tag, (pad) => {
    marker = deliveryMarker(pad);
    if (stored !== undefined) marker.show(stored);
    // Keep even a full pile clear of the gate in the isometric view.
    stacks.storage(pad.CFrame.mul(new CFrame(-1.58, pad.Size.Y / 2, 2.05)));
    return () => {
      stacks.storage();
      marker?.destroy();
      marker = undefined;
    };
  });
  const stopStock = watchStock(gui, wheatField.item, (stock, changed) => {
    stored = stock.stored;
    marker?.show(stored);
    const animate = changed && !game.GetService("GuiService").ReducedMotionEnabled;
    stacks.update(stock, animate);
    if (!changed || stock.action === "snapshot") return;
    if (stock.action === "deposit") {
      audio.drop();
    } else {
      audio.cut();
      stopSwing?.();
      if (animate && player.Character) stopSwing = swing(player.Character, wheatField.tool);
    }
  });

  return () => {
    added.Disconnect();
    removing.Disconnect();
    stopStock();
    stopSwing?.();
    stopPad();
    stopField();
    stacks.destroy();
    audio.destroy();
  };
}
