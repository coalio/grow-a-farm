import { startContactShadow } from "./presentation/shadow";
import { startHarvest } from "./controllers/harvest";
import { GAME_NAME } from "shared/config";
import { startIsometricCamera } from "./controllers/isometric-camera";

const stopCamera = startIsometricCamera();
script.Destroying.Once(stopCamera);
script.Destroying.Once(startContactShadow());
script.Destroying.Once(startHarvest());

print(`[${GAME_NAME}] Client initialized`);
