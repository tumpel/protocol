import "../limits.tsp";
import "../shared.tsp";

using Tumpel;

namespace TumpelInternal;

@doc("Transcript lines that were just stored: the first has firstLineSeq, and each next one the next number. A follower whose cursor is before firstLineSeq - 1 missed a batch, and reads a page from its own cursor.")
model LineBatch {
  sessionId: EntityId;
  turnId: EntityId;
  harness: Harness;
  @minValue(1) firstLineSeq: Sequence;
  @minItems(1) @maxItems(200) lines: LongText[];

  @doc("The moment the stored lines carry as their createdAt.")
  storedAt: utcDateTime;
}

@doc("Methods of the tenant's event channel. The caller picks the tenant by the object it calls.")
interface EventLines {
  @doc("Sends the batch to every socket that follows this session. Stores nothing.")
  lines(batch: LineBatch): void;
}
