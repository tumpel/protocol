import assert from "node:assert/strict";
import { test } from "node:test";
import {
  ListLatestPrebuildsInputSchema,
  ListPrebuildsInputSchema,
  PrebuildLatestListQuerySchema,
  PrebuildListQuerySchema,
} from "../build/schemas/schemas.ts";

test("prebuild list queries accept a state filter alongside paging", () => {
  const page = { after: "next-page", limit: 10 };
  for (const [schema, input] of [
    [PrebuildListQuerySchema, page],
    [PrebuildLatestListQuerySchema, page],
    [ListPrebuildsInputSchema, { ...page, tenantId: "tenant-1", repository: null }],
    [ListLatestPrebuildsInputSchema, { ...page, tenantId: "tenant-1" }],
  ]) {
    assert.deepEqual(schema.parse(input), input);
    const filtered = { ...input, state: "Failed" };
    assert.deepEqual(schema.parse(filtered), filtered);
    assert.equal(schema.safeParse({ ...input, state: "failed" }).success, false);
  }
});
