import assert from "node:assert/strict";
import { test } from "node:test";
import {
  ReadPersonaSecretKeysResultSchema,
  ReadSecretSetKeysResultSchema,
  TenantRequestSchema,
} from "../build/schemas/schemas.ts";

test("the tenant request parser keeps the key read inputs separate and bounds set ids", () => {
  const byPersona = {
    tenantApiVersion: 56,
    operation: "readPersonaSecretKeys",
    input: { tenantId: "tenant-1", personaId: "persona-1" },
  };
  const bySet = {
    tenantApiVersion: 56,
    operation: "readSecretSetKeys",
    input: { tenantId: "tenant-1", secretSetIds: ["set-1", "set-2"] },
  };
  assert.deepEqual(TenantRequestSchema.parse(byPersona), byPersona);
  assert.deepEqual(TenantRequestSchema.parse(bySet), bySet);
  assert.equal(TenantRequestSchema.safeParse({ ...byPersona, input: bySet.input }).success, false);
  assert.equal(TenantRequestSchema.safeParse({ ...bySet, input: byPersona.input }).success, false);
  for (const secretSetIds of [[], Array.from({ length: 101 }, (_, index) => `set-${index}`)]) {
    assert.equal(TenantRequestSchema.safeParse({ ...bySet, input: { ...bySet.input, secretSetIds } }).success, false);
  }
});

test("the key read results preserve member metadata and strip extra value fields", () => {
  const member = { kind: "Variable", name: "BUILD_TOKEN", updatedAt: 1 };
  const read = { kind: "Resolved", members: [member], names: ["personal", "shared"] };
  const persona = {
    personaId: "persona-1",
    tenantId: "tenant-1",
    name: "builder",
    harness: "Codex",
    secretSetId: "set-1",
    secretSetIds: ["set-1", "set-2"],
    connectorIds: [],
    toolIds: [],
    boxRetention: "Off",
    tumpelMcp: false,
    files: [],
    createdAt: 1,
    updatedAt: 1,
  };
  const byPersona = { read: { ...read, persona } };
  const withValue = { ...read, members: [{ ...member, value: "private" }] };
  assert.deepEqual(ReadSecretSetKeysResultSchema.parse({ read }), { read });
  assert.deepEqual(ReadPersonaSecretKeysResultSchema.parse(byPersona), byPersona);
  assert.deepEqual(ReadSecretSetKeysResultSchema.parse({ read: withValue }), { read });
  assert.deepEqual(ReadPersonaSecretKeysResultSchema.parse({ read: { ...withValue, persona } }), byPersona);
});

test("each key read accepts its own missing result and both shared refusals", () => {
  const missingPersona = { read: { kind: "PersonaNotFound" } };
  const missingSet = { read: { kind: "NotFound", secretSetId: "set-1" } };
  assert.deepEqual(ReadPersonaSecretKeysResultSchema.parse(missingPersona), missingPersona);
  assert.deepEqual(ReadSecretSetKeysResultSchema.parse(missingSet), missingSet);
  assert.equal(ReadPersonaSecretKeysResultSchema.safeParse(missingSet).success, false);
  assert.equal(ReadSecretSetKeysResultSchema.safeParse(missingPersona).success, false);

  for (const read of [
    { kind: "Unreadable", secretSetId: "set-1", name: "personal", member: "BUILD_TOKEN", detail: "Invalid member." },
    { kind: "SecretSetUnionRefused", reason: "SecretSetOverlap", detail: "Both sets contain BUILD_TOKEN." },
  ]) {
    assert.deepEqual(ReadPersonaSecretKeysResultSchema.parse({ read }), { read });
    assert.deepEqual(ReadSecretSetKeysResultSchema.parse({ read }), { read });
  }
});
