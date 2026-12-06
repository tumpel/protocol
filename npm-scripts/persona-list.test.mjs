import assert from "node:assert/strict";
import { test } from "node:test";
import { PersonaMetadataListSchema, PersonaUpdateSchema } from "../build/schemas/schemas.ts";

const persona = {
  personaId: "persona-test",
  tenantId: "tenant-test",
  name: "reviewer",
  harness: "ClaudeCode",
  secretSetId: "secret-set-test",
  connectorIds: [],
  toolIds: ["tool-b", "tool-a"],
  boxRetention: "Auto",
  tumpelMcp: true,
  files: [
    {
      path: ".claude/CLAUDE.md",
      digest: "a".repeat(64),
      sizeBytes: 6,
      createdAt: 1000,
      updatedAt: 2000,
    },
  ],
  createdAt: 1000,
  updatedAt: 2000,
};

test("a persona update distinguishes omitted tools from clearing them", () => {
  const update = { name: "reviewer", secretSetId: "secret-set-test", connectorIds: [], files: [] };
  assert.deepEqual(PersonaUpdateSchema.parse(update), update);
  assert.deepEqual(PersonaUpdateSchema.parse({ ...update, toolIds: [] }), { ...update, toolIds: [] });
  assert.equal(PersonaUpdateSchema.safeParse({ ...update, toolIds: ["a", "b", "c", "d"] }).success, true);
  assert.equal(PersonaUpdateSchema.safeParse({ ...update, toolIds: ["a", "b", "c", "d", "e"] }).success, false);
});

test("metadata lists omit file content, download URLs and unknown fields", () => {
  const previous = {
    ...persona,
    futureField: "unknown",
    files: [
      { ...persona.files[0], source: "Inline", content: "aGVsbG8K", futureField: "unknown" },
      {
        ...persona.files[0],
        path: ".claude/settings.json",
        source: "Stored",
        downloadUrl: "https://files.example.test/persona",
        downloadExpiresAt: "2026-11-22T12:00:00Z",
      },
    ],
  };
  assert.deepEqual(PersonaMetadataListSchema.parse([previous]), [
    { ...persona, files: [persona.files[0], { ...persona.files[0], path: ".claude/settings.json" }] },
  ]);
  assert.deepEqual(
    PersonaMetadataListSchema.parse([{ ...persona, files: [{ ...persona.files[0], source: "FutureSource" }] }]),
    [persona],
  );
});

test("metadata lists accept 10,000 entries and refuse one more", () => {
  assert.equal(PersonaMetadataListSchema.parse(Array(10_000).fill(persona)).length, 10_000);
  const result = PersonaMetadataListSchema.safeParse(Array(10_001).fill(persona));
  assert.equal(result.success, false);
  assert.equal(result.error.issues[0].code, "too_big");
  assert.equal(result.error.issues[0].maximum, 10_000);
});
