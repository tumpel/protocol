import "@typespec/http";
import "./models.tsp";
import "./operations.tsp";
import "./prebuild.tsp";
import "./subscriptions.tsp";
import "./triggers.tsp";

using TypeSpec.Http;

namespace Tumpel;

@doc("The kind of a tenant event, named for the state change it records.")
enum TenantEventType {
  @doc("A host claimed a turn and its harness runs it.")
  TurnStarted: "TurnStarted",

  @doc("A turn ended Completed.")
  TurnCompleted: "TurnCompleted",

  @doc("A turn ended Failed.")
  TurnFailed: "TurnFailed",

  @doc("A session entered Idle: no turn of it is in flight.")
  SessionIdle: "SessionIdle",

  @doc("A session entered Suspended: its box stopped and its disk stayed on the host.")
  SessionSuspended: "SessionSuspended",

  @doc("A session entered Stopped: its box is gone and its snapshots remain.")
  SessionStopped: "SessionStopped",

  @doc("A session entered Failed.")
  SessionFailed: "SessionFailed",

  @doc("A session entered Archived, by a person's archive or by its Stopped timer.")
  SessionArchived: "SessionArchived",

  @doc("The control plane announced the step a session takes next on its own, and when.")
  SessionStepScheduled: "SessionStepScheduled",

  @doc("A host's channel opened.")
  HostOnline: "HostOnline",

  @doc("A host's last open channel closed.")
  HostOffline: "HostOffline",

  @doc("A prebuild entered Done: its layer is stored.")
  PrebuildDone: "PrebuildDone",

  @doc("A prebuild entered Failed.")
  PrebuildFailed: "PrebuildFailed",

  @doc("A push to the default branch of a repository with primeOnPush started no prebuild: its config blocks a build, or no host could take the setup turn.")
  PrebuildStartRefused: "PrebuildStartRefused",

  @doc("A subscription entered Paused.")
  SubscriptionPaused: "SubscriptionPaused",

  @doc("A subscription entered Ended.")
  SubscriptionEnded: "SubscriptionEnded",

  @doc("A trigger matched a delivery and started no session, or for a targeted trigger sent no turn.")
  TriggerStartRefused: "TriggerStartRefused",

  @doc("A Recall event could not wake its target session.")
  RecallWakeRefused: "RecallWakeRefused",

  @doc("A session start or turn send was refused.")
  StartRefused: "StartRefused",

  @doc("A host freed room or came online for a subscription with a pending room refusal of a send.")
  CapacityAvailable: "CapacityAvailable",

  @doc("The tenant used 80% of one of its limits in the current window.")
  UsageNearLimit: "UsageNearLimit",

  @doc("The tenant reached one of its limits; requests it counts are refused until the window ends.")
  UsageLimitReached: "UsageLimitReached",

  @doc("A change merged into a session's repository; the session's forge adapter emitted it.")
  ChangeMerged: "ChangeMerged",
}

@doc("""
  What every tenant event carries. `eventId` orders the tenant's events: each is greater than every
  event before it, so a reader resumes after the last id it saw.
  """)
model TenantEventEnvelope {
  eventId: Sequence;
  tenantId: EntityId;
  createdAt: int64;
}

model TurnStartedEvent {
  event: "TurnStarted";
  ...TenantEventEnvelope;
  turnId: EntityId;
  sessionId: EntityId;
}

model TurnCompletedEvent {
  event: "TurnCompleted";
  ...TenantEventEnvelope;
  turnId: EntityId;
  sessionId: EntityId;
}

model TurnFailedEvent {
  event: "TurnFailed";
  ...TenantEventEnvelope;
  turnId: EntityId;
  sessionId: EntityId;
  reason: TurnFailureReason;

  @doc("What failed and what fixes it, as the turn's failure reads.")
  detail: Detail;
}

model SessionIdleEvent {
  event: "SessionIdle";
  ...TenantEventEnvelope;
  sessionId: EntityId;

  @doc("The turn whose end left the session Idle.")
  turnId: EntityId;
}

model SessionSuspendedEvent {
  event: "SessionSuspended";
  ...TenantEventEnvelope;
  sessionId: EntityId;
}

model SessionStoppedEvent {
  event: "SessionStopped";
  ...TenantEventEnvelope;
  sessionId: EntityId;
}

model SessionFailedEvent {
  event: "SessionFailed";
  ...TenantEventEnvelope;
  sessionId: EntityId;
}

@doc("""
  A session entered Archived, by a person's archive or by its Stopped timer. Either keeps the
  session's subscriptions. A person's archive retires the triggers that target the session, and a
  timed archive keeps them. A turn a kept subscription or trigger sends wakes the session on a fresh
  box with its transcript.
  """)
model SessionArchivedEvent {
  event: "SessionArchived";
  ...TenantEventEnvelope;
  sessionId: EntityId;
}

@doc("""
  The step a session takes next on its own, and the earliest time the control plane claims it. The
  control plane emits it when a session with no turn in flight enters Idle, Suspended or Stopped.
  The claim comes at or after dueAt, and may come late; a send that commits before the claim
  cancels the step, also after dueAt, so the time until dueAt is the least grace a foreman has. A placement eviction gives no
  grace: its Suspend notice carries the current time. A lost disk moves the session to Stopped and
  announces Archive with the full Stopped timer. A later notice or a TurnStarted of the same session
  supersedes it. It reaches every subscription that lists SessionStepScheduled and whose crew holds
  the session, also when the session has an active subscription of its own, and never the session's
  own subscription.
  """)
model SessionStepScheduledEvent {
  event: "SessionStepScheduled";
  ...TenantEventEnvelope;
  sessionId: EntityId;
  step: SessionLifecycleStep;
  dueAt: offsetDateTime;
}

model HostOnlineEvent {
  event: "HostOnline";
  ...TenantEventEnvelope;
  hostId: EntityId;
}

model HostOfflineEvent {
  event: "HostOffline";
  ...TenantEventEnvelope;
  hostId: EntityId;
}

model PrebuildDoneEvent {
  event: "PrebuildDone";
  ...TenantEventEnvelope;
  prebuildId: EntityId;
  repository: RepositoryUrl;
}

model PrebuildFailedEvent {
  event: "PrebuildFailed";
  ...TenantEventEnvelope;
  prebuildId: EntityId;
  repository: RepositoryUrl;
  phase: PrebuildFailurePhase;
}

@doc("Why a prebuild start was refused.")
model PrebuildStartRefusal is PickProperties<Problem, "code" | "detail">;

model PrebuildStartRefusedEvent {
  event: "PrebuildStartRefused";
  ...TenantEventEnvelope;
  repository: RepositoryUrl;
  startedBy: PrebuildPush;
  refusal: PrebuildStartRefusal;
}

model SubscriptionPausedEvent {
  event: "SubscriptionPaused";
  ...TenantEventEnvelope;
  subscriptionId: EntityId;

  @doc("The session the subscription sends its turns to.")
  sessionId: EntityId;

  reason: SubscriptionPauseReason;
}

model SubscriptionEndedEvent {
  event: "SubscriptionEnded";
  ...TenantEventEnvelope;
  subscriptionId: EntityId;

  @doc("The session the subscription sent its turns to.")
  sessionId: EntityId;

  reason: SubscriptionEndReason;
}

model TriggerStartRefusedEvent {
  event: "TriggerStartRefused";
  ...TenantEventEnvelope;
  triggerId: EntityId;
  deliveryId: TriggerDeliveryId;
  refusal: TriggerStartRefusal;
}

@doc("Why a turn send for a Recall event was refused.")
model RecallWakeRefusal is PickProperties<Problem, "code" | "detail">;

model RecallWakeRefusedEvent {
  event: "RecallWakeRefused";
  ...TenantEventEnvelope;
  sessionId: EntityId;

  @doc("The sequence of the Recall event.")
  seq: Sequence;

  @doc("The type of the Recall event.")
  type: ShortText;

  refusal: RecallWakeRefusal;
}

@doc("The operation that was refused.")
enum StartRefusedOperation {
  Start: "Start",
  Send: "Send",
}

@doc("A refusal code that produces a StartRefused event.")
enum StartRefusalCode {
  ModelUnsupported: "ModelUnsupported",
  HarnessNotInCatalog: "HarnessNotInCatalog",
  ImageNotReleased: "ImageNotReleased",
  PoolExhausted: "PoolExhausted",
  NoHostAvailable: "NoHostAvailable",
  HostDegraded: "HostDegraded",
  HostOffline: "HostOffline",
  NoCredential: "NoCredential",
  CredentialExpired: "CredentialExpired",
}

@doc("A room refusal code of a turn send that a CapacityAvailable event answers.")
enum CapacityRefusalCode {
  PoolExhausted: "PoolExhausted",
  NoHostAvailable: "NoHostAvailable",
  HostDegraded: "HostDegraded",
  HostOffline: "HostOffline",
}

@doc("Why a session start or turn send was refused.")
model StartRefusal {
  code: StartRefusalCode;
  detail: Detail;
}

@doc("""
  A refused session start or turn send. It reaches the
  calling session's subscription, identified by the turn token's session, or a subscription whose
  crew tags the refused session would carry.
  Exhausted provider credit stays a turn failure with the CreditExhausted pause reason.
  """)
model StartRefusedEvent {
  event: "StartRefused";
  ...TenantEventEnvelope;
  operation: StartRefusedOperation;
  refusal: StartRefusal;
  personaId: EntityId;
  `model`: ModelName;
  caller: RequestCaller;

  @doc("The crew tags the session carries for a send or would carry after inheritance for a start.")
  @maxItems(16)
  crewTags: SessionTag[];
}

@doc("Room on a host may have changed; placement decides whether a send fits. One signal answers every room refusal of a send recorded since the previous signal.")
model CapacityAvailableEvent {
  event: "CapacityAvailable";
  ...TenantEventEnvelope;
  hostId: EntityId;

  @doc("PoolExhausted signals freed room; NoHostAvailable signals a host coming online.")
  code: CapacityRefusalCode;
}

model UsageNearLimitEvent {
  event: "UsageNearLimit";
  ...TenantEventEnvelope;
  tier: TenantTier;
  ...TenantUsageCounter;
}

model UsageLimitReachedEvent {
  event: "UsageLimitReached";
  ...TenantEventEnvelope;
  tier: TenantTier;
  ...TenantUsageCounter;
}

@doc("A change merged into a session's repository. Any forge adapter emits this; the event names no forge.")
model ChangeMergedEvent {
  event: "ChangeMerged";
  ...TenantEventEnvelope;
  repository: RepositoryUrl;

  @doc("The merged commit range as base..head, both 40-character SHAs.")
  @pattern("^[0-9a-f]{40}\\.\\.[0-9a-f]{40}$")
  commitRange: ShortText;

  @doc("The session whose work merged.")
  sessionId: EntityId;
}

@doc("""
  A record that something happened in a tenant. The control plane appends it in the same
  transaction as the state change it reports. It holds ids and the fact that changed; read the
  resource for the rest.
  """)
@discriminated(#{ envelope: "none", discriminatorPropertyName: "event" })
union TenantEvent {
  TurnStarted: TurnStartedEvent,
  TurnCompleted: TurnCompletedEvent,
  TurnFailed: TurnFailedEvent,
  SessionIdle: SessionIdleEvent,
  SessionSuspended: SessionSuspendedEvent,
  SessionStopped: SessionStoppedEvent,
  SessionFailed: SessionFailedEvent,
  SessionArchived: SessionArchivedEvent,
  SessionStepScheduled: SessionStepScheduledEvent,
  HostOnline: HostOnlineEvent,
  HostOffline: HostOfflineEvent,
  PrebuildDone: PrebuildDoneEvent,
  PrebuildFailed: PrebuildFailedEvent,
  PrebuildStartRefused: PrebuildStartRefusedEvent,
  SubscriptionPaused: SubscriptionPausedEvent,
  SubscriptionEnded: SubscriptionEndedEvent,
  TriggerStartRefused: TriggerStartRefusedEvent,
  RecallWakeRefused: RecallWakeRefusedEvent,
  StartRefused: StartRefusedEvent,
  CapacityAvailable: CapacityAvailableEvent,
  UsageNearLimit: UsageNearLimitEvent,
  UsageLimitReached: UsageLimitReachedEvent,
  ChangeMerged: ChangeMergedEvent,
}

@doc("Sent after any replay to report the cursor where the WebSocket follow starts.")
model EventsReady {
  event: "EventsReady";
  lastEventId: Sequence;
}

@doc("Sent with the current cursor when afterEventId is older than the log keeps. Read the current state again.")
model EventsReset {
  event: "EventsReset";
  lastEventId: Sequence;
}

@doc("One session and transcript form to follow. Set compact to true for compact pages or false for raw pages.")
model TranscriptFollowPair {
  sessionId: EntityId;
  compact: boolean;
}

@doc("The session and transcript form pairs a WebSocket can follow, up to 100.")
@maxItems(100)
model TranscriptFollowSet is TranscriptFollowPair[];

@doc("Replaces the follow set on an opted-in WebSocket. Send an empty set to stop following transcripts.")
model TranscriptFollow {
  type: "TranscriptFollow";
  sessions: TranscriptFollowSet;
}

@doc("Acknowledges a follow change by echoing exactly the session and transcript form pairs installed on the socket.")
model TranscriptFollowing {
  event: "TranscriptFollowing";
  sessions: TranscriptFollowSet;
}

@doc("Carries the transcript page for a whole stored batch. The page cursor includes lines dropped by the compact projection.")
model TranscriptAppended {
  event: "TranscriptAppended";
  sessionId: EntityId;
  turnId: EntityId;

  @doc("The line cursor immediately before the batch. Read from your saved cursor if it is behind this value.")
  after: Sequence;
  page: TranscriptPage;
}

@doc("Reports a stored batch with a line the compact projection cannot read as JSON. Read the transcript from your saved cursor to receive the read error.")
model TranscriptStored {
  event: "TranscriptStored";
  sessionId: EntityId;
  turnId: EntityId;

  @doc("The last line cursor in the stored batch.")
  cursor: Sequence;
}

@doc("A frame sent to an opted-in WebSocket follower.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "event" })
union EventFrame {
  TurnStarted: TurnStartedEvent,
  TurnCompleted: TurnCompletedEvent,
  TurnFailed: TurnFailedEvent,
  SessionIdle: SessionIdleEvent,
  SessionSuspended: SessionSuspendedEvent,
  SessionStopped: SessionStoppedEvent,
  SessionFailed: SessionFailedEvent,
  SessionArchived: SessionArchivedEvent,
  SessionStepScheduled: SessionStepScheduledEvent,
  HostOnline: HostOnlineEvent,
  HostOffline: HostOfflineEvent,
  PrebuildDone: PrebuildDoneEvent,
  PrebuildFailed: PrebuildFailedEvent,
  PrebuildStartRefused: PrebuildStartRefusedEvent,
  SubscriptionPaused: SubscriptionPausedEvent,
  SubscriptionEnded: SubscriptionEndedEvent,
  TriggerStartRefused: TriggerStartRefusedEvent,
  RecallWakeRefused: RecallWakeRefusedEvent,
  StartRefused: StartRefusedEvent,
  CapacityAvailable: CapacityAvailableEvent,
  UsageNearLimit: UsageNearLimitEvent,
  UsageLimitReached: UsageLimitReachedEvent,
  ChangeMerged: ChangeMergedEvent,
  EventsReady: EventsReady,
  EventsReset: EventsReset,
  TranscriptAppended: TranscriptAppended,
  TranscriptStored: TranscriptStored,
  TranscriptFollowing: TranscriptFollowing,
}

@doc("""
  A page of the tenant's events, oldest first, at most 100. `lastEventId` is the id the read
  reached; pass it as `afterEventId` to read on.
  """)
model EventPage {
  @maxItems(100)
  events: TenantEvent[];

  lastEventId: Sequence;
}

@doc("The event cursor is older than the oldest event the log keeps.")
model EventCursorExpiredProblem {
  ...OmitProperties<Problem, "code">;
  code: ProblemCode.EventCursorExpired;
  oldestEventId: Sequence;
}

union EventProblem {
  CursorExpired: EventCursorExpiredProblem,
  Other: Problem,
}

@error
model EventProblemResponse {
  @statusCode statusCode: 400 | 401 | 403 | 404 | 409 | 410 | 413 | 422 | 429 | 500 | 503;
  @body body: EventProblem;
}

model EventQuery {
  @doc("""
    The id after which this page starts. Leave it out to start at the current end of the log. An
    id older than the log keeps, 7 days, is refused EventCursorExpired unless `transcripts` is set
    on a WebSocket follow.
    """)
  @query
  afterEventId?: Sequence;

  @doc("Keep events of this type; repeat it for several types. Leave it out to keep every type.")
  @query(#{ explode: true })
  @maxItems(1000) event?: TenantEventType[];

  @doc("Keep events of this session.")
  @query
  sessionId?: EntityId;

  @doc("Keep events of this trigger.")
  @query
  triggerId?: EntityId;

  @doc("""
    Opt in to `EventFrame`, including `EventsReady` after replay, `EventsReset` instead of
    `EventCursorExpired`, and the ability to send `TranscriptFollow` to receive transcript frames.
    Honoured only on WebSocket follows.
    """)
  @query
  transcripts?: boolean;
}

namespace V1 {
  @route("/events")
  interface Events {
    @doc("""
      Reads the tenant's events after afterEventId and answers at once.
      With Accept: text/event-stream it answers a stream instead: one message per event, whose id
      is its eventId, resumed after the Last-Event-ID a reconnect sends.
      """)
    @get
    list(...EventQuery): EventPage | EventProblemResponse;
  }
}
