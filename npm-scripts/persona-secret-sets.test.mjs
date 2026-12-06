import assert from "node:assert/strict";
import { test } from "node:test";
import { ConfigPersonaSchema } from "../build/schemas/schemas.ts";

test("a config persona accepts exactly one of the singleton and list forms", () => {
  const persona = { name: "builder", harness: "Codex", connectorNames: [], files: [] };
  const singleton = { ...persona, secretSetName: "personal" };
  const withList = { ...persona, secretSetNames: ["personal", "shared"] };
  assert.deepEqual(ConfigPersonaSchema.parse(singleton), singleton);
  assert.deepEqual(ConfigPersonaSchema.parse(withList), withList);
  assert.equal(ConfigPersonaSchema.safeParse({ ...singleton, secretSetNames: withList.secretSetNames }).success, false);
  assert.equal(ConfigPersonaSchema.safeParse({ ...persona, secretSetNames: [] }).success, false);
});
