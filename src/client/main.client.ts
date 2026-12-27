import { Flamework } from "@flamework/core";
import { GAME_NAME } from "shared/config";
import { startIsometricCamera } from "./controllers/camera/isometric-camera";
import { startContactShadow } from "./presentation/effects/shadow";
import { overSoil } from "./state/fields";

script.Destroying.Once(startIsometricCamera());
script.Destroying.Once(startContactShadow(overSoil));
Flamework.addPaths("src/client/controllers");
Flamework.addPaths("src/client/components");
Flamework.ignite();
print(`[${GAME_NAME}] Client initialized`);
