// Check resolved paths (including baseUrl imports and type-only dependencies).
const forbid = (name, from, to) => ({
  name, severity: "error", from: { path: "^src/" + from }, to: { path: "^src/" + to },
});
const internal = (name, owner, modules) => ({
  name, severity: "error", from: { pathNot: "^src/" + owner }, to: { path: "^src/" + owner + modules },
});

module.exports = {
  options: {
    tsConfig: { fileName: "tsconfig.json" },
    tsPreCompilationDeps: true,
    enhancedResolveOptions: { mainFields: ["types", "main"] },
    doNotFollow: { path: "node_modules" },
  },
  forbidden: [
    { name: "no-cycles", severity: "error", from: {}, to: { circular: true } },
    { name: "resolve-imports", severity: "error", from: {}, to: { couldNotResolve: true } },
    { name: "no-test-code", severity: "error", from: {}, to: { path: "^(tests/|node_modules/@rbxts/lunit/)" } },
    { name: "standalone-join", severity: "error", from: { path: "^src/client/first/" }, to: { pathNot: "^src/client/first/" } },
    { name: "portable-logic", severity: "error",
      from: { path: "^src/(server/domain|client/state|shared/(definitions|contracts|math))/" },
      to: { path: "^node_modules/" } },
    forbid("shared-is-public", "shared/", "(client|server)/"),
    forbid("server-only", "client/", "server/"),
    forbid("client-only", "server/", "client/"),
    forbid("domain-inward", "server/domain/", "(server/(?!domain/)|shared/(contracts|geometry)/)"),
    forbid("application-inward", "server/services/", "(server/(?!services/|domain/)|shared/(contracts|geometry)/)"),
    forbid("transport-has-no-policy", "server/network/", "server/(domain|infrastructure|world)/"),
    forbid("adapters-use-services", "server/infrastructure/", "server/domain/"),
    forbid("world-is-physical", "server/world/", "(server/(?!world/)|shared/contracts/(?!field\\.))"),
    forbid("gateways-use-data", "(server|client)/network/", "shared/(geometry|math)/"),
    forbid("client-gateway", "client/network/", "client/(?!network/)"),
    forbid("state-is-portable", "client/state/", "(client/(?!state/)|shared/geometry/)"),
    forbid("views-use-props", "client/(ui|presentation)/", "(client/(?!ui/|presentation/)|shared/contracts/)"),
    forbid("ui-is-reusable", "client/ui/", "(client/presentation|shared/(math|geometry))/"),
    forbid("controllers-use-gateways", "client/controllers/", "shared/(contracts|geometry)/"),
    forbid("controllers-never-import-components", "client/controllers/", "client/components/"),
    forbid("definitions-and-math-are-portable", "shared/(definitions|math|contracts)/", "shared/geometry/"),
    forbid("contracts-use-definitions", "shared/(definitions|math|geometry)/", "shared/contracts/"),
    forbid("no-map-in-rules-or-views", "(server/domain|client/(ui|network|presentation)|shared/(math|contracts))/", "shared/definitions/layout\\."),
    internal("farm-service-api", "server/services/farming/", "(field-registry|harvest-session)\\."),
    internal("crop-catalog-api", "client/presentation/crops/", "(?!catalog\\.|field-renderer\\.)"),
    internal("tool-models", "client/presentation/effects/", "tools\\."),
  ],
};
