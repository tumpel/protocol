import "../limits.tsp";
import "../shared.tsp";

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
  TriggerDue: TriggerDue,
  WakeSubscription: WakeSubscription,
  CallWebhook: CallWebhook,
  SendPush: SendPush,
}

model TriggerDue {
  type: "TriggerDue";
  triggerId: EntityId;
}

@doc("Gives this subscription's session a turn with the events it hasn't read. Does nothing when it has read them all.")
model WakeSubscription {
  type: "WakeSubscription";
  subscriptionId: EntityId;
}

@doc("Sends this event to this endpoint.")
model CallWebhook {
  type: "CallWebhook";
  webhookEndpointId: EntityId;
  eventId: Sequence;
}

@doc("Sends this event to this device.")
model SendPush {
  type: "SendPush";
  pushSubscriptionId: EntityId;
  eventId: Sequence;
}
