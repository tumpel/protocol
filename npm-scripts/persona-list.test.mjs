import assert from "node:assert/strict";
import { test } from "node:test";
import { PersonaMetadataListSchema } from "../build/schemas/schemas.ts";

const persona = {
  personaId: "persona-test",
  tenantId: "tenant-test",
  name: "reviewer",
  harness: "ClaudeCode",
  secretSetId: "secret-set-test",
  secretSetIds: ["secret-set-test"],
  connectorIds: [],
  toolIds: ["tool-b", "tool-a"],
  boxRetention: "Auto",
  tumpelMcp: true,
  files: [
    {
      path: ".claude/CLAUDE.md",
      mediaType: "text/markdown",
      digest: "a".repeat(64),
      sizeBytes: 6,
      createdAt: 1000,
      updatedAt: 2000,
    },
  ],
  createdAt: 1000,
  updatedAt: 2000,
};

test("metadata lists omit file content, download URLs and unknown fields", () => {
  const previous = {
    ...persona,
    futureField: "unknown",
    files: [
      { ...persona.files[0], source: "Inline", content: "hello\n", futureField: "unknown" },
      {
        ...persona.files[0],
        path: ".claude/settings.json",
        mediaType: "application/json",
        source: "Stored",
        downloadUrl: "https://files.example.test/persona",
        downloadExpiresAt: "2026-11-22T12:00:00Z",
      },
    ],
  };
  assert.deepEqual(PersonaMetadataListSchema.parse({ items: [previous], nextCursor: "next-page" }), {
    items: [
      {
        ...persona,
        files: [
          persona.files[0],
          { ...persona.files[0], path: ".claude/settings.json", mediaType: "application/json" },
        ],
      },
    ],
    nextCursor: "next-page",
  });
  assert.deepEqual(
    PersonaMetadataListSchema.parse({
      items: [{ ...persona, files: [{ ...persona.files[0], source: "FutureSource" }] }],
      nextCursor: null,
    }),
    { items: [persona], nextCursor: null },
  );
});

test("metadata pages accept 100 entries and refuse one more", () => {
  assert.equal(
    PersonaMetadataListSchema.parse({ items: Array(100).fill(persona), nextCursor: null }).items.length,
    100,
  );
  const result = PersonaMetadataListSchema.safeParse({ items: Array(101).fill(persona), nextCursor: null });
  assert.equal(result.success, false);
  assert.equal(result.error.issues[0].code, "too_big");
  assert.equal(result.error.issues[0].maximum, 100);
});
