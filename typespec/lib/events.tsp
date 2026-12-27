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

  @doc("A session came to rest: it has no turn left and nothing in Tumpel starts it again.")
  SessionAtRest: "SessionAtRest",

  @doc("The conditions a session set on another one got their verdicts on a finished turn.")
  TurnJudged: "TurnJudged",

  @doc("A session entered Suspended: its box stopped and its disk stayed on the host.")
  SessionSuspended: "SessionSuspended",

  @doc("A session entered Stopped: its box is gone and its snapshots remain.")
  SessionStopped: "SessionStopped",

  @doc("A session entered Failed.")
  SessionFailed: "SessionFailed",

  @doc("A session entered Archived.")
  SessionArchived: "SessionArchived",

  @doc("A host's channel opened.")
  HostOnline: "HostOnline",

  @doc("A host's last open channel closed.")
  HostOffline: "HostOffline",

  @doc("A prebuild entered Done: its layer is stored.")
  PrebuildDone: "PrebuildDone",

  @doc("A prebuild entered Failed.")
  PrebuildFailed: "PrebuildFailed",

  @doc("A key read of a prebuild configuration started no build: GitHub could not be read, or no host could take the setup turn.")
  PrebuildStartRefused: "PrebuildStartRefused",

  @doc("A subscription entered Paused.")
  SubscriptionPaused: "SubscriptionPaused",

  @doc("A subscription entered Ended.")
  SubscriptionEnded: "SubscriptionEnded",

  @doc("A session paused its own subscription with a message and waits for an answer.")
  QuestionAsked: "QuestionAsked",

  @doc("A trigger matched a delivery and started no session, or for a targeted trigger sent no turn.")
  TriggerStartRefused: "TriggerStartRefused",

  @doc("A Recall event could not wake its target session.")
  RecallWakeRefused: "RecallWakeRefused",

  @doc("A session start or turn send was refused.")
  StartRefused: "StartRefused",

  @doc("A host freed room or came online for a subscription with a pending room refusal of a send.")
  CapacityAvailable: "CapacityAvailable",

  @doc("A soft limit was passed; nothing was refused.")
  SoftLimitPassed: "SoftLimitPassed",

  @doc("The wake-up triggers of a session or of the whole tenant passed a soft value; nothing was refused.")
  WakeTriggersNearLimit: "WakeTriggersNearLimit",

  @doc("The tenant passed the soft value of one of its usage budgets in the current window; nothing was refused.")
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

  @doc("How many of the turn's steers were not confirmed as delivered when the turn ended. They read TurnEnded in listSteers. Left out when there are none.")
  @minValue(1)
  missedSteers?: int32;
}

model TurnFailedEvent {
  event: "TurnFailed";
  ...TenantEventEnvelope;
  turnId: EntityId;
  sessionId: EntityId;
  reason: TurnFailureReason;

  @doc("What failed and what fixes it, as the turn's failure reads.")
  detail: Detail;

  @doc("How many of the turn's steers were not confirmed as delivered when the turn ended. They read TurnEnded in listSteers. Left out when there are none.")
  @minValue(1)
  missedSteers?: int32;
}

model SessionIdleEvent {
  event: "SessionIdle";
  ...TenantEventEnvelope;
  sessionId: EntityId;

  @doc("The turn whose end left the session Idle.")
  turnId: EntityId;
}

@doc("""
  A session has no turn left and nothing in Tumpel starts it again: no turn runs or waits, no resend
  or wake after a rate limit is planned, and no trigger or schedule that wakes it is armed. A
  session with an Active subscription is not at rest while a session of its crew goes on. A turn
  that ends Failed records TurnFailed and no SessionAtRest. When a finished turn is judged,
  SessionAtRest is recorded together with its TurnJudged.
  """)
model SessionAtRestEvent {
  event: "SessionAtRest";
  ...TenantEventEnvelope;
  sessionId: EntityId;

  @doc("The session's last turn.")
  turnId: EntityId;
}

@doc("""
  The verdicts on one finished turn, one for each condition that one session set on another. A
  turn is judged once, after it ends Completed; a turn that ends Failed is never judged.
  """)
model TurnJudgedEvent {
  event: "TurnJudged";
  ...TenantEventEnvelope;

  @doc("The session whose turn was judged.")
  sessionId: EntityId;

  turnId: EntityId;

  @doc("The session that set the conditions.")
  foremanSessionId: EntityId;

  @doc("Whether the session was at rest when the verdicts were stored, as SessionAtRest describes it.")
  atRest: boolean;

  @maxItems(10) verdicts: ConditionVerdict[];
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

model SessionArchivedEvent {
  event: "SessionArchived";
  ...TenantEventEnvelope;
  sessionId: EntityId;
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
  prebuildConfigurationId: EntityId;
  startedBy: PrebuildStartedBy;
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

@doc("A session paused its own subscription with a message and waits for an answer. It is recorded next to SubscriptionPaused; a pause by a person records no question.")
model QuestionAskedEvent {
  event: "QuestionAsked";
  ...TenantEventEnvelope;
  subscriptionId: EntityId;

  @doc("The session that asks, which the subscription sends its turns to.")
  sessionId: EntityId;

  @doc("The message the session paused with.")
  question: SubscriptionPauseMessage;
}

model TriggerStartRefusedEvent {
  event: "TriggerStartRefused";
  ...TenantEventEnvelope;
  triggerId: EntityId;

  @doc("The session the trigger tried to wake. Left out when the trigger starts a new session.")
  sessionId?: EntityId;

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

  @doc("The model of the refused start or send. Absent when none was named, so the model in the persona's harness settings applies, then the harness's own default.")
  `model`?: ModelName;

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

@doc("A soft limit was passed. Nothing was refused. For the scope Tenant the next signal for the same limit comes only after a full clock minute at or below the soft value, and for the scope Client only after the client's soft bucket was full again.")
model SoftLimitPassedEvent {
  event: "SoftLimitPassed";
  ...TenantEventEnvelope;

  @doc("The session in `most`, when that client is a session. The event belongs to this session in a filtered read, in the event channel and in crew delivery.")
  sessionId?: EntityId;

  ...SoftLimitPass;
}

@doc("New wake-up triggers took a session or the whole tenant past a soft value. Nothing was refused. The next signal for the same limit comes only after the count was at half the soft value or lower.")
model WakeTriggersNearLimitEvent {
  event: "WakeTriggersNearLimit";
  ...TenantEventEnvelope;

  @doc("The session the new triggers wake. The event belongs to this session in a filtered read, in the event channel and in crew delivery.")
  sessionId: EntityId;

  scope: TriggerLimitScope;

  @doc("How many wake-up triggers the scope holds, the new ones included.")
  used: WakeTriggerCount;

  @doc("The soft value that was passed.")
  soft: WakeTriggerCount;

  @doc("The most the scope may hold.")
  hard: WakeTriggerCount;

  @doc("The sessions of the scope that hold most, the most first.")
  @minItems(1)
  @maxItems(10)
  holders: WakeTriggerHolder[];
}

@doc("The whole tenant passed the soft value of a usage budget. Nothing was refused. It names no client, because the tenant and Tumpel's own work share the budget.")
model UsageNearLimitEvent {
  event: "UsageNearLimit";
  ...TenantEventEnvelope;
  tier: TenantTier;
  ...TenantUsageCounter;

  @doc("The soft value that was passed. Absent from a deployment whose budgets have no soft value.")
  soft?: int64;
}

@doc("The signals a tenant gets before a hard limit refuses.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "event" })
union LimitSignal {
  SoftLimitPassed: SoftLimitPassedEvent,
  WakeTriggersNearLimit: WakeTriggersNearLimitEvent,
  UsageNearLimit: UsageNearLimitEvent,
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
  SessionAtRest: SessionAtRestEvent,
  TurnJudged: TurnJudgedEvent,
  SessionSuspended: SessionSuspendedEvent,
  SessionStopped: SessionStoppedEvent,
  SessionFailed: SessionFailedEvent,
  SessionArchived: SessionArchivedEvent,
  HostOnline: HostOnlineEvent,
  HostOffline: HostOfflineEvent,
  PrebuildDone: PrebuildDoneEvent,
  PrebuildFailed: PrebuildFailedEvent,
  PrebuildStartRefused: PrebuildStartRefusedEvent,
  SubscriptionPaused: SubscriptionPausedEvent,
  SubscriptionEnded: SubscriptionEndedEvent,
  QuestionAsked: QuestionAskedEvent,
  TriggerStartRefused: TriggerStartRefusedEvent,
  RecallWakeRefused: RecallWakeRefusedEvent,
  StartRefused: StartRefusedEvent,
  CapacityAvailable: CapacityAvailableEvent,
  SoftLimitPassed: SoftLimitPassedEvent,
  WakeTriggersNearLimit: WakeTriggersNearLimitEvent,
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

@doc("Sent only by an older control plane, in place of TranscriptAppended, for a stored batch with a line that is not JSON. Read the transcript from your saved cursor. A newer control plane sends the batch with that line as a short report.")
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
  SessionAtRest: SessionAtRestEvent,
  TurnJudged: TurnJudgedEvent,
  SessionSuspended: SessionSuspendedEvent,
  SessionStopped: SessionStoppedEvent,
  SessionFailed: SessionFailedEvent,
  SessionArchived: SessionArchivedEvent,
  HostOnline: HostOnlineEvent,
  HostOffline: HostOfflineEvent,
  PrebuildDone: PrebuildDoneEvent,
  PrebuildFailed: PrebuildFailedEvent,
  PrebuildStartRefused: PrebuildStartRefusedEvent,
  SubscriptionPaused: SubscriptionPausedEvent,
  SubscriptionEnded: SubscriptionEndedEvent,
  QuestionAsked: QuestionAskedEvent,
  TriggerStartRefused: TriggerStartRefusedEvent,
  RecallWakeRefused: RecallWakeRefusedEvent,
  StartRefused: StartRefusedEvent,
  CapacityAvailable: CapacityAvailableEvent,
  SoftLimitPassed: SoftLimitPassedEvent,
  WakeTriggersNearLimit: WakeTriggersNearLimitEvent,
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
