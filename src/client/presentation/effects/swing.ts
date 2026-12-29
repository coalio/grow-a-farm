import { ToolId } from "shared/definitions/tools";
import { Geometry } from "shared/geometry/geometry";
import { makeTool } from "./tools";

const RunService = game.GetService("RunService");

function shoulder(character: Model) {
  const joint = character.FindFirstChild("RightShoulder", true) ?? character.FindFirstChild("Right Shoulder", true);
  if (joint?.IsA("AnimationConstraint") || joint?.IsA("Motor6D")) return joint;
}

// Layer one horizontal sweep over the locomotion pose. The tool is a local,
// anchored visual with its pivot on the grip, never a hit detector.
export function swing(character: Model, id: ToolId) {
  const hand = character.FindFirstChild("RightHand") ?? character.FindFirstChild("Right Arm");
  const root = character.FindFirstChild("HumanoidRootPart");
  if (!hand?.IsA("BasePart") || !root?.IsA("BasePart")) return;
  const joint = shoulder(character);
  const animator = character.FindFirstChildOfClass("Humanoid")?.FindFirstChildOfClass("Animator");
  const tool = new Instance("Model");
  makeTool(new Geometry(tool), id);
  tool.WorldPivot = CFrame.identity;

  const start = os.clock();
  let yaw = -1.2;
  let last: CFrame | undefined;
  let original: CFrame | undefined;
  function release() {
    if (joint?.Parent && original && joint.Transform === last) joint.Transform = original;
    original = undefined;
  }
  // Reset our offset before the Animator evaluates a new frame.
  const before = RunService.PreAnimation.Connect(release);
  const pose = RunService.PreSimulation.Connect(() => {
    const t = math.clamp((os.clock() - start) / 0.36, 0, 1);
    const weight = math.sin(math.pi * t) ** 0.55;
    yaw = -1.2 + 2.5 * math.sin(t * math.pi * 0.5) ** 2;
    if (!joint?.Parent || animator?.EvaluationThrottled) return;
    original = joint.Transform;
    const lift = joint.Name === "Right Shoulder"
      ? CFrame.Angles(0, yaw, 1.08)
      : CFrame.Angles(0, yaw, 0).mul(CFrame.Angles(1.08, 0, 0));
    last = original.Lerp(lift, weight);
    joint.Transform = last;
  });
  const draw = RunService.PreRender.Connect(() => {
    if (!hand.Parent || !root.Parent || os.clock() - start >= 0.36) {
      stop();
      return;
    }
    // Rotate the +Y shaft into the horizontal plane, slightly blade-down.
    const grip = hand.CFrame.PointToWorldSpace(new Vector3(0, -hand.Size.Y * 0.25, 0));
    const rotation = root.CFrame.Rotation.mul(CFrame.Angles(0, yaw, 0)).mul(CFrame.Angles(-1.79, 0, 0));
    tool.PivotTo(new CFrame(grip).mul(rotation));
    if (!tool.Parent) tool.Parent = game.Workspace;
  });
  function stop() {
    before.Disconnect();
    pose.Disconnect();
    draw.Disconnect();
    release();
    tool.Destroy();
  }
  return stop;
}
