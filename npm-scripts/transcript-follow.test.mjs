import assert from "node:assert/strict";
import { test } from "node:test";
import { TranscriptFollowSchema } from "../build/schemas/schemas.ts";

test("a transcript follow accepts an empty set and caps the set at 100 pairs", () => {
  const sessions = Array.from({ length: 101 }, (_, index) => ({
    sessionId: `session-${Math.floor(index / 2)}`,
    compact: index % 2 === 0,
  }));
  assert.equal(TranscriptFollowSchema.safeParse({ type: "TranscriptFollow", sessions: [] }).success, true);
  assert.equal(
    TranscriptFollowSchema.safeParse({ type: "TranscriptFollow", sessions: sessions.slice(0, 100) }).success,
    true,
  );
  assert.equal(TranscriptFollowSchema.safeParse({ type: "TranscriptFollow", sessions }).success, false);
});
