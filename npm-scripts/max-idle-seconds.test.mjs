import assert from "node:assert/strict";
import { test } from "node:test";
import { ConfigPersonaSchema, ControlFrameSchema, PersonaSchema } from "../build/schemas/schemas.ts";

test("a persona takes a maxIdleSeconds of 0 or more, or none", () => {
  const persona = {
    personaId: "persona-1",
    tenantId: "tenant-1",
    name: "foreman",
    harness: "ClaudeCode",
    secretSetId: "secret-set-1",
    secretSetIds: ["secret-set-1"],
    connectorIds: [],
    toolIds: [],
    boxRetention: "Warm",
    tumpelMcp: true,
    files: [],
    createdAt: 1,
    updatedAt: 2,
  };
  assert.deepEqual(PersonaSchema.parse(persona), persona);
  assert.deepEqual(PersonaSchema.parse({ ...persona, maxIdleSeconds: 1800 }), { ...persona, maxIdleSeconds: 1800 });
  assert.deepEqual(PersonaSchema.parse({ ...persona, maxIdleSeconds: 0 }), { ...persona, maxIdleSeconds: 0 });
  assert.equal(PersonaSchema.safeParse({ ...persona, maxIdleSeconds: -1 }).success, false);
});

test("a config persona takes a maxIdleSeconds of 1 or more, or none", () => {
  const persona = { name: "foreman", harness: "ClaudeCode", connectorNames: [], files: [], secretSetNames: ["team"] };
  assert.deepEqual(ConfigPersonaSchema.parse(persona), persona);
  assert.deepEqual(ConfigPersonaSchema.parse({ ...persona, maxIdleSeconds: 1800 }), {
    ...persona,
    maxIdleSeconds: 1800,
  });
  assert.equal(ConfigPersonaSchema.safeParse({ ...persona, maxIdleSeconds: 0 }).success, false);
});

test("a turn offer takes a maxIdleSeconds of 1 or more, or none", () => {
  const offer = {
    type: "TurnOffer",
    turnId: "turn-1",
    sessionId: "session-1",
    boxId: "box-1",
    repository: "https://github.com/tumpel/protocol",
    harness: "ClaudeCode",
    harnessVersion: "2.1.0",
    model: "claude-opus-5-5",
    prompt: "Run the checks",
    credential: {
      credentialHandoverId: "handover-1",
      expiresAt: "2026-12-13T12:00:00Z",
      variables: [],
      connectors: [],
    },
    lastLineSeq: 0,
    snapshots: [],
    personaFiles: [],
    tools: [],
    image: {
      kind: "Full",
      imageDigest: "a".repeat(64),
      kernelDigest: "b".repeat(64),
      manifestDigest: "c".repeat(64),
      imageUrl: "https://images.example.test/image",
      kernelUrl: "https://images.example.test/kernel",
      manifestUrl: "https://images.example.test/manifest",
      downloadExpiresAt: "2026-12-13T12:00:00Z",
      fetchSeconds: 60,
    },
    gitAuthorName: "Tumpel",
    gitAuthorEmail: "agent@example.test",
    boxRetention: "Warm",
    turnSeconds: 14400,
    idleSeconds: 900,
  };
  const frame = (message) => ({ type: "Frame", seq: 1, ack: 0, message });
  assert.deepEqual(ControlFrameSchema.parse(frame(offer)), frame(offer));
  const capped = { ...offer, maxIdleSeconds: 600 };
  assert.deepEqual(ControlFrameSchema.parse(frame(capped)), frame(capped));
  assert.equal(ControlFrameSchema.safeParse(frame({ ...offer, maxIdleSeconds: 0 })).success, false);
});
