import { CropId } from "shared/definitions/farm";
import { wheatBundle, wheatIcon, wheatPlant } from "./wheat";

interface CropVisuals {
  readonly plant: () => Model;
  readonly bundle: () => Model;
  readonly icon: (parent: Instance) => void;
}

export const cropVisuals: Readonly<Record<CropId, CropVisuals>> = {
  wheat: { plant: wheatPlant, bundle: wheatBundle, icon: wheatIcon },
};
