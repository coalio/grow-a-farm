import { cutKey, encodeStock, stockKey } from "shared/contracts/harvest";
import { wheatField } from "shared/definitions/farm";
import { WheatBed } from "../domain/harvest";
import { Farmer } from "../services/harvesting";

const Players = game.GetService("Players");
const RunService = game.GetService("RunService");

export function startFarmSession(soil: Part) {
  const bed = new WheatBed();
  const sessions = new Map<Player, { farmer: Farmer; character?: Model; gui?: PlayerGui }>();
  function join(player: Player) {
    sessions.set(player, { farmer: new Farmer() });
  }
  const added = Players.PlayerAdded.Connect(join);
  const leaving = Players.PlayerRemoving.Connect((player) => sessions.delete(player));
  for (const player of Players.GetPlayers()) join(player);

  let nextCheck = 0;
  const update = RunService.Heartbeat.Connect(() => {
    const now = os.clock();
    if (now < nextCheck) return;
    nextCheck = now + 0.1;
    bed.regrow(now, (index) => soil.SetAttribute(cutKey(index), undefined));
    for (const [player, session] of sessions) {
      const gui = player.FindFirstChildOfClass("PlayerGui");
      if (!gui) continue;
      if (gui !== session.gui) {
        const initial = session.farmer.snapshot();
        gui.SetAttribute(stockKey(initial.id), encodeStock(initial));
        session.gui = gui;
      }
      const character = player.Character;
      if (session.character !== character) {
        session.character = character;
        session.farmer.respawn();
      }
      const humanoid = character?.FindFirstChildOfClass("Humanoid");
      const root = humanoid?.RootPart;
      if (!root || !humanoid || humanoid.Health <= 0 || !root.IsDescendantOf(game.Workspace)) continue;
      const change = session.farmer.sample(bed, root.Position, now);
      if (!change) continue;
      for (const index of change.cells) soil.SetAttribute(cutKey(index), true);
      gui.SetAttribute(stockKey(change.id), encodeStock(change));
    }
  });

  return () => {
    added.Disconnect();
    leaving.Disconnect();
    update.Disconnect();
    for (const [player] of sessions) player.FindFirstChildOfClass("PlayerGui")?.SetAttribute(stockKey(wheatField.item), undefined);
    sessions.clear();
  };
}
