const Players = game.GetService("Players");
const Workspace = game.GetService("Workspace");

// The review controller owns spawning. ReviewStart remains an authored marker for the old scene.
Players.CharacterAutoLoads = false;
const scene = Workspace.FindFirstChild("SixFarmGraybox");
const plaza = scene?.FindFirstChild("Plaza");
const slots = plaza?.FindFirstChild("Slots");
const groundGroup = scene?.FindFirstChild("Terrain");
const fountain = plaza?.FindFirstChild("FountainFootprint");
const water = plaza?.FindFirstChild("Water");

const count = 6;
const avatarWidth = 5;
const avatarHeight = 8;
const ray = new RaycastParams();
ray.RespectCanCollide = true;
const overlap = new OverlapParams();
overlap.RespectCanCollide = true;
overlap.MaxParts = 1;
const up = new Vector3(0, 1, 0);

interface Session {
  slot?: number;
  character?: Model;
  died?: RBXScriptConnection;
  due?: thread;
  connections: RBXScriptConnection[];
}

const owners = new Map<number, Player>();
const sessions = new Map<Player, Session>();
let token = 0;

function findRoot(character: Model) {
  const root = character.FindFirstChild("HumanoidRootPart");
  return root?.IsA("BasePart") ? root : undefined;
}

function slotFrame(index: number, player: Player, old?: Model): CFrame | undefined {
  const marker = slots?.FindFirstChild("Slot-" + index);
  const point = marker?.GetAttribute("GroundAnchor");
  if (!scene || Workspace.FindFirstChild("SixFarmGraybox") !== scene || plaza?.Parent !== scene || slots?.Parent !== plaza
    || !marker?.IsA("BasePart") || !typeIs(point, "Vector3") || !fountain?.IsA("BasePart")
    || !water?.IsA("BasePart") || water.Parent !== plaza || fountain.Parent !== plaza
    || !groundGroup || groundGroup.Parent !== scene || !marker.Anchored) return;

  const facing = marker.CFrame.LookVector;
  const delta = point.sub(fountain.CFrame.Position);
  const outward = new Vector3(delta.X, 0, delta.Z);
  const waterDelta = point.sub(water.CFrame.Position);
  const waterGap = new Vector3(waterDelta.X, 0, waterDelta.Z).Magnitude;
  if (!(math.abs(point.Y) < .01 && marker.CFrame.Position.sub(point).Magnitude < .04 && outward.Magnitude > 0
    && math.abs(facing.Y) < .01 && facing.Dot(outward.Unit) > .99
    && waterGap > math.max(water.Size.Y, water.Size.Z) / 2 + avatarWidth)) return;

  // Other arrivals may have walked away from their own reservation.
  for (const [, owner] of owners) {
    const other = owner !== player && owner.Character;
    const root = other && findRoot(other);
    if (root && root.Position.sub(point.add(up.mul(3))).Magnitude < avatarWidth + 1) return;
  }

  const frame = CFrame.lookAt(point, point.add(new Vector3(facing.X, 0, facing.Z)), up);
  const exclude = old ? [old] : [];
  ray.FilterDescendantsInstances = exclude;
  overlap.FilterDescendantsInstances = exclude;
  const half = avatarWidth / 2;
  for (const offset of [
    Vector3.zero, new Vector3(-half, 0, -half), new Vector3(-half, 0, half),
    new Vector3(half, 0, -half), new Vector3(half, 0, half),
  ]) {
    const from = frame.PointToWorldSpace(offset).add(up.mul(2));
    const support = Workspace.Raycast(from, up.mul(-2.1), ray);
    const floor = support?.Instance;
    if (!support || !floor?.IsA("BasePart") || !floor.Anchored || !floor.CanCollide
      || !floor.IsDescendantOf(groundGroup) || support.Normal.Y < .99 || math.abs(support.Position.Y - point.Y) > .05
      || (floor.Name.sub(1, 5) !== "Ring-" && floor.Name.sub(1, 6) !== "Plaza-")) return;
  }

  // Start above the walk surface so overlapping ground cells do not count as obstructions.
  const blockers = Workspace.GetPartBoundsInBox(frame.add(up.mul(avatarHeight / 2 + .08)),
    new Vector3(avatarWidth, avatarHeight, avatarWidth), overlap);
  return blockers.isEmpty() ? frame : undefined;
}

function dropCharacter(player: Player, session: Session) {
  session.died?.Disconnect();
  session.died = undefined;
  const old = session.character;
  session.character = undefined;
  if (old && player.Character === old) player.Character = undefined;
  old?.Destroy();
}

let template: Model | undefined;
let preparing = true;

function spawnAtSlot(player: Player, session: Session) {
  if (sessions.get(player) !== session || player.Parent !== Players) return;
  const old = session.character;
  if (player.Character && player.Character !== old) return;
  if (!template) {
    player.SetAttribute("FountainStatus", preparing ? "Waiting" : "Unavailable");
    return;
  }

  // Keep the former reservation through respawn unless it can be safely exchanged.
  let selected = session.slot;
  let frame = selected !== undefined ? slotFrame(selected, player, old) : undefined;
  if (!frame) {
    for (let index = 0; index < count; index++) {
      if (owners.has(index)) continue;
      frame = slotFrame(index, player, old);
      if (frame) {
        selected = index;
        break;
      }
    }
  }
  if (!frame || selected === undefined) {
    dropCharacter(player, session);
    player.SetAttribute("FountainStatus", "Unavailable");
    return;
  }

  const character = template.Clone();
  const root = findRoot(character);
  const humanoid = character.FindFirstChildOfClass("Humanoid");
  if (!root || !humanoid) {
    character.Destroy();
    dropCharacter(player, session);
    player.SetAttribute("FountainStatus", "Unavailable");
    return;
  }

  // From the final safety query through publication there is no yield.
  if (session.slot !== undefined) owners.delete(session.slot);
  owners.set(selected, player);
  session.slot = selected;
  dropCharacter(player, session);

  character.Name = player.Name;
  const height = humanoid.HipHeight + root.Size.Y / 2 + .08;
  const pivotOffset = root.CFrame.ToObjectSpace(character.GetPivot());
  character.PivotTo(frame.add(up.mul(height)).mul(pivotOffset));
  // Publish the cloned rig with the exact root the player camera samples.
  character.PrimaryPart = root;
  character.SetAttribute("FountainSlot", selected);
  character.SetAttribute("FountainGround", frame.Position);
  character.SetAttribute("FountainToken", ++token);
  session.character = character;
  session.died = humanoid.Died.Connect(() => scheduleRespawn(player, session, character));
  character.Parent = Workspace;
  player.Character = character;
  player.SetAttribute("FountainStatus", "Placed");
}

function scheduleRespawn(player: Player, session: Session, character: Model) {
  if (sessions.get(player) !== session || session.character !== character || session.due) return;
  if (player.Character && player.Character !== character) return;
  player.SetAttribute("FountainStatus", "Respawning");
  session.due = task.delay(math.clamp(Players.RespawnTime, .5, 10), () => {
    session.due = undefined;
    if (session.character === character) spawnAtSlot(player, session);
  });
}

function track(player: Player) {
  if (player.Parent !== Players || sessions.has(player)) return;
  const session: Session = { connections: [] };
  sessions.set(player, session);
  session.connections.push(player.CharacterRemoving.Connect((character) => scheduleRespawn(player, session, character)));
  session.connections.push(player.CharacterAdded.Connect((character) => {
    if (sessions.get(player) !== session || player.Character !== character || character === session.character) return;
    // An external replacement invalidates pending callbacks for our previous rig.
    if (session.due) task.cancel(session.due);
    session.due = undefined;
    dropCharacter(player, session);
    player.SetAttribute("FountainStatus", "Unavailable");
  }));
  spawnAtSlot(player, session);
}

Players.PlayerAdded.Connect(track);
Players.PlayerRemoving.Connect((player) => {
  const session = sessions.get(player);
  if (!session) return;
  sessions.delete(player);
  for (const connection of session.connections) connection.Disconnect();
  if (session.due) task.cancel(session.due);
  dropCharacter(player, session);
  if (session.slot !== undefined) owners.delete(session.slot);
});
for (const player of Players.GetPlayers()) track(player);

function finishPreparing(rig?: Model) {
  preparing = false;
  template = rig;
  for (const player of Players.GetPlayers()) {
    const session = sessions.get(player);
    if (session) spawnAtSlot(player, session);
  }
}

const deadline = task.delay(8, () => finishPreparing());
task.spawn(() => {
  const description = new Instance("HumanoidDescription");
  const [ok, rig] = pcall(() => Players.CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15));
  description.Destroy();
  if (!preparing) {
    if (ok) rig.Destroy();
    return;
  }
  task.cancel(deadline);
  if (ok) {
    const root = findRoot(rig);
    const humanoid = rig.FindFirstChildOfClass("Humanoid");
    const [bounds, size] = rig.GetBoundingBox();
    if (root && humanoid) {
      const lift = humanoid.HipHeight + root.Size.Y / 2 + .08;
      const offset = root.CFrame.PointToObjectSpace(bounds.Position);
      if (math.abs(offset.X) + size.X / 2 <= avatarWidth / 2
        && math.abs(offset.Z) + size.Z / 2 <= avatarWidth / 2
        && lift + offset.Y + size.Y / 2 <= avatarHeight + .08
        && lift + offset.Y - size.Y / 2 >= -.05) {
        finishPreparing(rig);
        return;
      }
    }
    rig.Destroy();
  }
  finishPreparing();
});
