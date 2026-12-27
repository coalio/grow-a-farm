import { FarmTool, Purpose } from "../tools/farm-tool";

// Character physics is client-owned. Track plausible travel from spawn, including
// a small replication burst. A teleport cannot grant immediate harvesting rights.
export class Farmer {
  private nextSwing = 0;
  private x = 0;
  private z = 0;
  private credit = 8;
  private lastSample = 0;

  constructor(readonly tool: FarmTool) {}

  trySwing(purpose: Purpose, now: number) {
    if (now < this.nextSwing || this.tool.purpose !== purpose) return false;
    this.nextSwing = now + this.tool.interval;
    return true;
  }

  respawn() {
    this.x = this.z = 0;
    this.credit = 8;
    this.lastSample = 0;
  }

  acceptPosition(position: Vector3, now: number) {
    const { X: x, Y: y, Z: z } = position;
    if (!(math.abs(x) <= 128 && math.abs(z) <= 128 && math.abs(y) < 48)) return false;
    const elapsed = math.clamp(now - this.lastSample, 0, 0.5);
    this.lastSample = now;
    const travel = math.sqrt((x - this.x) ** 2 + (z - this.z) ** 2);
    const budget = math.min(8, this.credit + elapsed * 20);
    if (travel > budget) {
      this.x += ((x - this.x) * budget) / travel;
      this.z += ((z - this.z) * budget) / travel;
      this.credit = 0;
      return false;
    }
    this.credit = budget - travel;
    this.x = x;
    this.z = z;
    return y >= 0.5 && y <= 5;
  }
}
