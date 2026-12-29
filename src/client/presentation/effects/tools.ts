import { ToolId, toolIds } from "shared/definitions/tools";
import { Geometry, tilt } from "shared/geometry/geometry";

function hoe(g: Geometry) {
  g.wood("a4592e", 0, 1, 0, 0.19, 4.2, 0.19);
  g.box("Grip", "543632", 0, -0.3, 0, 0.23, 1.1, 0.23);
  g.box("Ferrule", "ebac47", 0, 2.84, 0, 0.27, 0.4, 0.27);
  g.box("Hoe", "465569", 0.38, 3.1, 0, 1.12, 0.25, 0.95, tilt(-12));
  g.box("Blade", "bfdbde", 0.99, 2.96, 0, 0.28, 0.16, 1.06, tilt(-12));
}

const builders: Readonly<Record<ToolId, (g: Geometry) => void>> = {
  [toolIds.hoe]: hoe,
};

// The swing expects the grip at the local origin and the working end along +Y.
export function makeTool(g: Geometry, id: ToolId) {
  g.model.Name = id;
  builders[id](g);
}
