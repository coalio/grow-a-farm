import parser from "@typescript-eslint/parser";

export default [
  {
    files: ["src/**/*.{ts,tsx}"],
    languageOptions: { parser },
    rules: {
      "no-restricted-imports": ["error", {
        paths: [{ name: "@flamework/core", importNames: ["Dependency"], message: "Use constructor injection." }],
      }],
    },
  },
  {
    files: ["src/server/domain/**/*.{ts,tsx}", "src/client/state/**/*.{ts,tsx}", "src/shared/{contracts,definitions,math}/**/*.{ts,tsx}"],
    rules: {
      "no-restricted-globals": ["error", "game", "workspace", "script", "Instance", "task", "os", "tick", "time"],
    },
  },
  {
    files: ["src/client/{presentation,ui}/**/*.{ts,tsx}"],
    rules: {
      "no-restricted-syntax": ["error", {
        selector: "MemberExpression[property.name=/^(CurrentCamera|WorldToViewportPoint|GetAttribute|GetAttributes|GetAttributeChangedSignal|AttributeChanged|SetAttribute|FireServer|InvokeServer|OnClientEvent)$/]",
        message: "Pass visual inputs from a controller or component. Keep camera and replication work outside views.",
      }],
    },
  },
];
