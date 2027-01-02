const player = game.GetService("Players").LocalPlayer;
const Workspace = game.GetService("Workspace");
const gui = player.WaitForChild("PlayerGui", 10);

if (gui) {
  const screen = new Instance("ScreenGui");
  screen.Name = "FountainArrivalStatus";
  screen.ResetOnSpawn = false;
  const label = new Instance("TextLabel");
  label.AnchorPoint = new Vector2(.5, 0);
  label.Position = UDim2.fromScale(.5, .08);
  label.Size = new UDim2(.86, 0, 0, 52);
  label.BackgroundColor3 = Color3.fromRGB(26, 38, 29);
  label.TextColor3 = Color3.fromRGB(255, 255, 255);
  label.Font = Enum.Font.GothamMedium;
  label.TextSize = 16;
  label.TextWrapped = true;
  label.Parent = screen;
  screen.Parent = gui;

  const initialWait = 8;
  const recoveryLimit = 30;
  const ray = new RaycastParams();
  ray.RespectCanCollide = true;
  const rayOrigin = new Vector3(0, 2, 0);
  const rayDirection = new Vector3(0, -2.1, 0);
  const offsets = [
    Vector3.zero, new Vector3(-1.5, 0, -1.5), new Vector3(-1.5, 0, 1.5),
    new Vector3(1.5, 0, -1.5), new Vector3(1.5, 0, 1.5),
  ];
  let observed: Model | undefined;
  let epoch = 0;
  let highestToken = 0;
  let token: number | undefined;
  let timer: thread | undefined;
  let watchingToken: RBXScriptConnection | undefined;

  function stopObserving() {
    if (timer) task.cancel(timer);
    timer = undefined;
    watchingToken?.Disconnect();
    watchingToken = undefined;
    ray.FilterDescendantsInstances = [];
  }

  function show(text?: string) {
    label.Visible = text !== undefined;
    label.Text = text ?? "";
  }

  function ready(character: Model): boolean {
    const received = character.GetAttribute("FountainToken");
    if (!typeIs(received, "number") || !(received > 0 && received % 1 === 0)) return false;
    if (token === undefined) {
      if (received <= highestToken) return false;
      highestToken = received;
      token = received;
    }
    if (received !== token) return false;

    const ground = character.GetAttribute("FountainGround");
    const terrain = Workspace.FindFirstChild("SixFarmGraybox")?.FindFirstChild("Terrain");
    const root = character.FindFirstChild("HumanoidRootPart");
    if (!typeIs(ground, "Vector3") || !terrain || !root?.IsA("BasePart")) return false;

    for (const offset of offsets) {
      const hit = Workspace.Raycast(ground.add(offset).add(rayOrigin), rayDirection, ray);
      const part = hit?.Instance;
      if (!hit || !part?.IsA("BasePart") || !part.Anchored || !part.CanCollide || !part.IsDescendantOf(terrain)
        || math.abs(hit.Position.Y - ground.Y) > .05) return false;
    }
    return true;
  }

  function renderWithoutCharacter() {
    const status = player.GetAttribute("FountainStatus");
    if (status === "Unavailable") show("No safe fountain arrival is available. Rejoin to try again.");
    else if (status === "Respawning") show("Returning to the fountain…");
    else show("Preparing fountain arrival…");
  }

  function observe(character?: Model) {
    epoch++;
    const generation = epoch;
    stopObserving();
    observed = character;
    token = undefined;
    if (!character) {
      renderWithoutCharacter();
      return;
    }

    ray.FilterDescendantsInstances = [character];
    const started = os.clock();
    function probe() {
      if (generation !== epoch || !character || player.Character !== character) return;
      if (timer) task.cancel(timer);
      timer = undefined;
      if (ready(character)) {
        show();
        stopObserving();
        return;
      }

      const elapsed = os.clock() - started;
      if (elapsed >= recoveryLimit) {
        show("Fountain ground did not load. Reset or rejoin to try again.");
        stopObserving();
        return;
      }
      show(elapsed >= initialWait ? "Fountain ground is still loading…" : "Loading fountain ground…");
      // Roblox has no per-region stream-ready signal. Limit engine probes to the arrival window.
      timer = task.delay(elapsed >= initialWait ? 1 : .5, () => {
        if (generation === epoch) {
          timer = undefined;
          probe();
        }
      });
    }
    watchingToken = character.GetAttributeChangedSignal("FountainToken").Connect(probe);
    probe();
  }

  const added = player.CharacterAdded.Connect((character) => {
    if (player.Character === character && observed !== character) observe(character);
  });
  const removing = player.CharacterRemoving.Connect((character) => {
    if (observed === character) observe();
  });
  const status = player.GetAttributeChangedSignal("FountainStatus").Connect(() => {
    if (!observed) renderWithoutCharacter();
  });
  observe(player.Character);
  script.Destroying.Connect(() => {
    epoch++;
    stopObserving();
    added.Disconnect();
    removing.Disconnect();
    status.Disconnect();
    screen.Destroy();
  });
}
