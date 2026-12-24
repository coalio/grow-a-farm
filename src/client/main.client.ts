import { GAME_NAME } from "shared/config";
import { startIsometricCamera } from "./controllers/isometric-camera";

const stopCamera = startIsometricCamera();
script.Destroying.Once(stopCamera);

print(`[${GAME_NAME}] Client initialized`);
