#!/usr/bin/env node
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..", "..");
const build = join(root, "build");
const { version } = JSON.parse(readFileSync(join(root, "package.json"), "utf8"));
if (version === undefined) throw new Error("package.json names no version; add one");

const packages = {
  schemas: {
    name: "@tumpel/schemas",
    files: ["schemas.js", "schemas.d.ts"],
    exports: { ".": { types: "./schemas.d.ts", default: "./schemas.js" } },
    dependencies: { zod: "^4.6.7" },
  },
  openapi: {
    name: "@tumpel/openapi",
    files: ["openapi.json", "paths.js", "paths.d.ts"],
    exports: {
      "./openapi.json": "./openapi.json",
      "./paths": { types: "./paths.d.ts", default: "./paths.js" },
    },
  },
  api: {
    name: "@tumpel/api",
    files: ["constants.js", "constants.d.ts", "credentials.js", "credentials.d.ts"],
    exports: {
      "./constants": { types: "./constants.d.ts", default: "./constants.js" },
      "./credentials": { types: "./credentials.d.ts", default: "./credentials.js" },
    },
    peerDependencies: { "@tumpel/schemas": version, zod: "^4.6.7" },
  },
};

for (const [dir, { name, ...rest }] of Object.entries(packages)) {
  const manifest = {
    name,
    version,
    license: "Apache-2.0",
    repository: { type: "git", url: "git+https://github.com/tumpel/protocol.git" },
    type: "module",
    ...rest,
  };
  mkdirSync(join(build, dir), { recursive: true });
  writeFileSync(join(build, dir, "package.json"), `${JSON.stringify(manifest, null, 2)}\n`);
}
