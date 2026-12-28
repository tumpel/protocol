import "../limits.tsp";
import "../models.tsp";

using Tumpel;

namespace TumpelInternal;

@doc("One message on the queue. The same workId is the same work, so a second one changes nothing.")
model WorkMessage {
  @minLength(1)
  workId: ShortText;

  tenantId: EntityId;
  work: Work;
}

@doc("One kind of work a message on the queue carries. Each kind has its own model with a type literal.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union Work {
  EventHappened: EventHappened,
  TriggerDue: TriggerDue,
}

model EventHappened {
  type: "EventHappened";
  eventId: Sequence;
}

model TriggerDue {
  type: "TriggerDue";
  triggerId: EntityId;
}
