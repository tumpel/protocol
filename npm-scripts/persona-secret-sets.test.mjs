import assert from "node:assert/strict";
import { test } from "node:test";
import { ConfigPersonaSchema, PersonaPatchSchema, PersonaUpdateSchema } from "../build/schemas/schemas.ts";

test("a persona update keeps the legacy singleton field and accepts a write leaving the list alone", () => {
  const update = { name: "builder", connectorIds: [], files: [] };
  assert.deepEqual(PersonaUpdateSchema.parse(update), update);
  const legacy = { ...update, secretSetId: "personal" };
  assert.deepEqual(PersonaUpdateSchema.parse(legacy), legacy);
});

test("a persona patch accepts one to 100 secret set IDs", () => {
  for (const count of [0, 1, 100, 101]) {
    const secretSetIds = Array.from({ length: count }, (_, index) => `set-${index}`);
    assert.equal(PersonaPatchSchema.safeParse({ secretSetIds }).success, count >= 1 && count <= 100);
  }
});

test("a config persona accepts exactly one of the singleton and list forms", () => {
  const persona = { name: "builder", harness: "Codex", connectorNames: [], files: [] };
  const singleton = { ...persona, secretSetName: "personal" };
  const withList = { ...persona, secretSetNames: ["personal", "shared"] };
  assert.deepEqual(ConfigPersonaSchema.parse(singleton), singleton);
  assert.deepEqual(ConfigPersonaSchema.parse(withList), withList);
  assert.equal(ConfigPersonaSchema.safeParse({ ...singleton, secretSetNames: withList.secretSetNames }).success, false);
  assert.equal(ConfigPersonaSchema.safeParse({ ...persona, secretSetNames: [] }).success, false);
});
