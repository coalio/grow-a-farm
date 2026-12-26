import { startFarmSession } from "./infrastructure/farm-session";
import { buildFarm } from "./world/farm";

const farm = buildFarm();
const stop = startFarmSession(farm.soil);
script.Destroying.Once(() => {
  stop();
  farm.root.Destroy();
});
