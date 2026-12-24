import { mkdirSync } from "node:fs";

for (const directory of ["Packages", "ServerPackages", "dist"]) {
  mkdirSync(directory, { recursive: true });
}
