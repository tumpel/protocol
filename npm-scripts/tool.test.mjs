import assert from "node:assert/strict";
import { test } from "node:test";
import { ToolCreateSchema, ToolVersionCreateSchema } from "../build/schemas/schemas.ts";

test("both upload requests enforce the zip byte cap", () => {
  const create = { name: "build-tool", summary: "Builds the project", labels: [], tags: [], variableNames: [] };
  const upload = { digest: "a".repeat(64), sizeBytes: 262144 };
  assert.equal(ToolCreateSchema.safeParse({ ...create, ...upload }).success, true);
  assert.equal(ToolVersionCreateSchema.safeParse(upload).success, true);
  const oversized = { ...upload, sizeBytes: 262145 };
  assert.equal(ToolCreateSchema.safeParse({ ...create, ...oversized }).success, false);
  assert.equal(ToolVersionCreateSchema.safeParse(oversized).success, false);
});
