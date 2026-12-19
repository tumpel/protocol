import assert from "node:assert/strict";
import { test } from "node:test";
import {
  ListSessionSummariesResultSchema,
  ListSessionsInputSchema,
  ListSessionsResultSchema,
  SessionListQuerySchema,
  SessionPageSchema,
} from "../build/schemas/schemas.ts";

test("session list accepts whole page sizes from 1 through 50", () => {
  assert.deepEqual(SessionListQuerySchema.parse({ limit: 1 }), { limit: 1 });
  assert.deepEqual(SessionListQuerySchema.parse({ limit: 50 }), { limit: 50 });
  assert.equal(SessionListQuerySchema.safeParse({ limit: 0 }).success, false);
  assert.equal(SessionListQuerySchema.safeParse({ limit: 2.5 }).success, false);
  assert.equal(SessionListQuerySchema.safeParse({ limit: 51 }).success, false);
});

test("session list accepts only UUID host filters", () => {
  const hostId = "07db0f71-049a-4985-af8b-117cb62f3510";
  assert.deepEqual(SessionListQuerySchema.parse({ hostId, limit: 50 }), { hostId, limit: 50 });
  assert.equal(
    SessionListQuerySchema.safeParse({ hostId: "07db0f71-049a-4985-af8b-117cb62f3b510", limit: 50 }).success,
    false,
  );
});

test("session list refuses a query without a page size", () => {
  assert.equal(SessionListQuerySchema.safeParse({}).success, false);
  assert.equal(SessionListQuerySchema.safeParse({ after: "1760000000000:session-1" }).success, false);
});

test("session list page returns a cursor the next query accepts", () => {
  const nextCursor = "1760000000000:session-1";
  const page = SessionPageSchema.parse({ items: [], nextCursor });
  assert.deepEqual(SessionListQuerySchema.parse({ limit: 1, after: page.nextCursor }), { limit: 1, after: nextCursor });
  assert.equal(SessionPageSchema.safeParse({ items: [], nextCursor: "session-1" }).success, false);
});

test("name-ordered session lists accept the previous page cursor as after", () => {
  const sessionId = "s".repeat(64);
  const longestName = `${"a".repeat(61)} ow`;
  for (const [order, key] of [
    ["NameAscending", longestName],
    ["NameDescending", "~"],
  ]) {
    const nextCursor = `${key}:${sessionId}`;
    const page = SessionPageSchema.parse({ items: [], nextCursor });
    const filter = { order, limit: 1, after: nextCursor };
    assert.deepEqual(SessionListQuerySchema.parse({ ...filter, after: page.nextCursor }), filter);

    const result = ListSessionsResultSchema.parse({ sessions: [], nextCursor });
    const tenantId = "tenant-1";
    assert.deepEqual(ListSessionsInputSchema.parse({ tenantId, filter: { ...filter, after: result.nextCursor } }), {
      tenantId,
      filter,
    });
  }
});

test("tenant session list accepts a page cursor and whole page sizes from 1 through 50", () => {
  const tenantId = "tenant-1";
  const { nextCursor: after } = ListSessionsResultSchema.parse({ sessions: [], nextCursor: "1760000000000:session-1" });
  for (const limit of [1, 50]) {
    const input = { tenantId, filter: { limit, after } };
    assert.deepEqual(ListSessionsInputSchema.parse(input), input);
  }
  for (const limit of [0, 2.5, 51]) {
    assert.equal(ListSessionsInputSchema.safeParse({ tenantId, filter: { limit, after } }).success, false);
  }
  assert.equal(ListSessionsInputSchema.safeParse({ tenantId, filter: {} }).success, false);
  assert.equal(ListSessionsInputSchema.safeParse({ tenantId, filter: { after } }).success, false);
  assert.equal(
    ListSessionsInputSchema.safeParse({ tenantId, filter: { limit: 50, after: "session-1" } }).success,
    false,
    "a bare session ID is not a `<key>:<sessionId>` page cursor",
  );
});

test("tenant session list accepts a null result for an unreadable cursor", () => {
  const page = { sessions: null, nextCursor: null };
  assert.deepEqual(ListSessionsResultSchema.parse(page), page);
});

test("tenant session summaries preserve the cursor for the next public page", () => {
  const nextCursor = "1760000000000:session-1";
  const result = ListSessionSummariesResultSchema.parse({ sessions: [], nextCursor });
  const page = SessionPageSchema.parse({ items: result.sessions, nextCursor: result.nextCursor });
  assert.deepEqual(SessionListQuerySchema.parse({ limit: 50, after: page.nextCursor }), {
    limit: 50,
    after: nextCursor,
  });
});
