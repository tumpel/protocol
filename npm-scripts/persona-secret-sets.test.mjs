import assert from "node:assert/strict";
import { test } from "node:test";
import {
  ConfigPersonaSchema,
  SendTurnResultSchema,
  StartSessionFromIssueResultSchema,
  StartSessionResultSchema,
} from "../build/schemas/schemas.ts";

test("a config persona accepts exactly one of the singleton and list forms", () => {
  const persona = { name: "builder", harness: "Codex", connectorNames: [], files: [] };
  const singleton = { ...persona, secretSetName: "personal" };
  const withList = { ...persona, secretSetNames: ["personal", "shared"] };
  assert.deepEqual(ConfigPersonaSchema.parse(singleton), singleton);
  assert.deepEqual(ConfigPersonaSchema.parse(withList), withList);
  assert.equal(ConfigPersonaSchema.safeParse({ ...singleton, secretSetNames: withList.secretSetNames }).success, false);
  assert.equal(ConfigPersonaSchema.safeParse({ ...persona, secretSetNames: [] }).success, false);
});

test("start and send preserve the reason and detail of a secret set union refusal", () => {
  for (const [reason, detail] of [
    ["SecretSetOverlap", "Both personal and shared contain BUILD_TOKEN."],
    ["UnionMembersOverLimit", "The personal and shared sets have 901 members, above the limit of 900."],
  ]) {
    const refusal = { kind: "SecretSetUnionRefused", reason, detail };
    assert.deepEqual(StartSessionResultSchema.parse({ started: refusal }).started, refusal);
    assert.deepEqual(StartSessionFromIssueResultSchema.parse({ started: refusal }).started, refusal);
    assert.deepEqual(SendTurnResultSchema.parse({ sent: refusal }).sent, refusal);
  }
});
