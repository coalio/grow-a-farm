// The review build packages the compiled game camera under this persistent LocalScript.
const module = script.FindFirstChild("isometric-camera");
assert(module?.IsA("ModuleScript"), "Missing packaged isometric camera");
const { startIsometricCamera } = require(module) as typeof import("client/controllers/camera/isometric-camera");

script.Destroying.Once(startIsometricCamera());
