import "../limits.tsp";
import "../shared.tsp";

using Tumpel;

namespace TumpelInternal;

@doc("One message on the queue. The same workId is the same work, so a second one changes nothing, except for the sample points of RecordMetrics.")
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
  SessionStepDue: SessionStepDue,
  ResendDue: ResendDue,
  LimitWakeDue: LimitWakeDue,
  SubscriptionDue: SubscriptionDue,
  HostDrainDue: HostDrainDue,
  KeyReadDue: KeyReadDue,
  JudgeTurn: JudgeTurn,
  RecordMetrics: RecordMetrics,
}

@doc("Work whose moment has come. Each kind has its own model with a type literal.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union DueWork {
  TriggerDue: TriggerDue,
  SessionStepDue: SessionStepDue,
  ResendDue: ResendDue,
  LimitWakeDue: LimitWakeDue,
  SubscriptionDue: SubscriptionDue,
  HostDrainDue: HostDrainDue,
  KeyReadDue: KeyReadDue,
}

@doc("A trigger's schedule fires.")
model TriggerDue {
  type: "TriggerDue";
  triggerId: EntityId;
}

@doc("A session at rest takes its next step: suspend, stop or archive.")
model SessionStepDue {
  type: "SessionStepDue";
  sessionId: EntityId;
}

@doc("The provider's limit has reset, so the session's refused turn is sent again.")
model ResendDue {
  type: "ResendDue";
  sessionId: EntityId;
}

@doc("The session's own write limit has reset, so the session is woken.")
model LimitWakeDue {
  type: "LimitWakeDue";
  sessionId: EntityId;
}

@doc("The subscription ends, because its expiry has come.")
model SubscriptionDue {
  type: "SubscriptionDue";
  subscriptionId: EntityId;
}

@doc("The host has to be empty by now, so it is revoked.")
model HostDrainDue {
  type: "HostDrainDue";
  hostId: EntityId;
}

@doc("The prebuild reads its cache key.")
model KeyReadDue {
  type: "KeyReadDue";
  prebuildConfigurationId: EntityId;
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

@doc("Judges this turn on the conditions its session carries.")
model JudgeTurn {
  type: "JudgeTurn";
  turnId: EntityId;
}

@doc("Writes metric points of one host report to the tenant's metrics store. A report with more points than one message holds becomes several of these. Turn points that the queue delivers again count once. Sample points count again, which changes the sample count and the weighted average of their bucket.")
model RecordMetrics {
  type: "RecordMetrics";

  @doc("The host that signed the report. It becomes the `hostId` dimension of every point.")
  hostId: EntityId;

  @doc("A MetricBatch, passed on unread.")
  metrics: unknown;
}
