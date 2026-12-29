import { OnStart, Service } from "@flamework/core";
import { FarmProjection } from "../network/farm-projection";
import { FarmService } from "../services/farming/farm-service";
import { buildFarm } from "../world/farm";

interface PlayerBinding {
  readonly session: ReturnType<FarmService["join"]>;
  character?: Model;
  gui?: PlayerGui;
}

@Service()
export class FarmRuntime implements OnStart {
  constructor(private readonly farm: FarmService) {}

  onStart() {
    const players = game.GetService("Players");
    const world = buildFarm(this.farm.layout);
    const projection = new FarmProjection(world.soils);
    const bindings = new Map<Player, PlayerBinding>();
    const join = (player: Player) => {
      if (!bindings.has(player)) bindings.set(player, { session: this.farm.join(player.UserId) });
    };
    const leave = (player: Player) => {
      const binding = bindings.get(player);
      if (binding?.gui) projection.clear(binding.gui, binding.session.snapshot().id);
      this.farm.leave(player.UserId);
      bindings.delete(player);
    };
    const added = players.PlayerAdded.Connect(join);
    const leaving = players.PlayerRemoving.Connect(leave);
    for (const player of players.GetPlayers()) join(player);

    const ready = (id: string, index: number) => projection.ready(id, index);
    let nextCheck = 0;
    const update = game.GetService("RunService").Heartbeat.Connect(() => {
      const now = os.clock();
      if (now < nextCheck) return;
      nextCheck = now + 0.1;
      this.farm.regrow(now, ready);
      for (const [player, binding] of bindings) {
        const { session } = binding;
        const gui = player.FindFirstChildOfClass("PlayerGui");
        if (gui !== binding.gui) {
          binding.gui = gui;
          if (gui) projection.publish(gui, session.fieldId, session.snapshot());
        }
        const character = player.Character;
        if (binding.character !== character) {
          binding.character = character;
          session.respawn();
        }
        const humanoid = character?.FindFirstChildOfClass("Humanoid");
        const root = humanoid?.RootPart;
        if (!root || !humanoid || humanoid.Health <= 0 || !root.IsDescendantOf(game.Workspace)) continue;
        const change = session.sample(root.Position, now);
        if (change) projection.publish(gui, session.fieldId, change);
      }
    });

    const stop = () => {
      added.Disconnect();
      leaving.Disconnect();
      update.Disconnect();
      for (const [player] of bindings) leave(player);
      world.root.Destroy();
    };
    script.Destroying.Once(stop);
    game.BindToClose(stop);
  }
}
