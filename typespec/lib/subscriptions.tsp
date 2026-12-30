import "@typespec/http";
import "./conditions.tsp";
import "./models.tsp";
import "./operations.tsp";
import "./events.tsp";

using TypeSpec.Http;

namespace Tumpel;

@doc("The note that says why the subscription was paused, which reaches the person with SubscriptionPaused. A session leaves it when it waits for a decision, and the control plane when it pauses the subscription itself.")
@minLength(1)
@maxLength(500)
scalar SubscriptionPauseMessage extends string;

@doc("An event type a subscription reacts to: a crew session event, a refused start or send, room becoming available, or a warning about the wake-up triggers of a crew session.")
enum SubscriptionEventType {
  TurnStarted: "TurnStarted",
  TurnCompleted: "TurnCompleted",
  TurnFailed: "TurnFailed",
  SessionIdle: "SessionIdle",
  SessionStopped: "SessionStopped",
  SessionFailed: "SessionFailed",
  SessionArchived: "SessionArchived",
  SubscriptionPaused: "SubscriptionPaused",
  SubscriptionEnded: "SubscriptionEnded",
  QuestionAsked: "QuestionAsked",
  StartRefused: "StartRefused",
  CapacityAvailable: "CapacityAvailable",

  @doc("No longer happens. A stored list can still name it.")
  SoftLimitPassed: "SoftLimitPassed",

  WakeTriggersNearLimit: "WakeTriggersNearLimit",
}

enum SubscriptionState {
  @doc("Each matching event of the crew reaches the session in a delivery turn.")
  Active: "Active",

  @doc("No delivery turn starts; matching events wait after the cursor until a resume.")
  Paused: "Paused",

  @doc("The subscription is over and sends no further turn.")
  Ended: "Ended",
}

@doc("Someone paused the subscription with Subscriptions_pause, leaving a message. The control plane also uses this reason for its own pauses, with a message that gives the cause.")
model SubscriptionPausedByRequest {
  kind: "ByRequest";
  message: SubscriptionPauseMessage;
}

@doc("3 delivery turns in a row failed; the last one is turnId, whose failure Turns_getFailure reads.")
model SubscriptionPausedDeliveryFailed {
  kind: "DeliveryFailed";
  turnId: EntityId;
}

@doc("10 turns or sessions of the crew in a row failed.")
model SubscriptionPausedCrewFailing {
  kind: "CrewFailing";
}

@doc("A crew or delivery turn failed CreditExhausted; the turn is turnId, whose failure Turns_getFailure reads. Add credits to the provider account before resuming.")
model SubscriptionPausedCreditExhausted {
  kind: "CreditExhausted";
  turnId: EntityId;
}

@doc("Ten refused starts or sends by this subscription's crew in a row, with no successful start or send by its session in between.")
model SubscriptionPausedStartsRefused {
  kind: "StartsRefused";
}

@doc("Why a subscription is Paused.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union SubscriptionPauseReason {
  ByRequest: SubscriptionPausedByRequest,
  DeliveryFailed: SubscriptionPausedDeliveryFailed,
  CrewFailing: SubscriptionPausedCrewFailing,
  CreditExhausted: SubscriptionPausedCreditExhausted,
  StartsRefused: SubscriptionPausedStartsRefused,
}

@doc("Why a subscription is Ended.")
enum SubscriptionEndReason {
  @doc("Its session was archived.")
  SessionArchived: "SessionArchived",

  @doc("Its session entered Failed.")
  SessionFailed: "SessionFailed",

  @doc("Its expiresAt passed.")
  Expired: "Expired",

  @doc("Its session called Subscriptions_complete: the goal holds.")
  GoalMet: "GoalMet",
}

enum WorkTaskState {
  Open: "Open",
  Blocked: "Blocked",
  Done: "Done",
}

model WorkTask {
  title: Summary;
  state: WorkTaskState;

  @doc("The pull request or issue of the task.")
  url?: TrackerItemUrl;

  @doc("What blocks it, or what came out.")
  @maxLength(300)
  note?: string;
}

@doc("What a foreman says about its work.")
model WorkReport {
  @doc("The title of the work item.")
  title: Summary;

  @maxItems(50) tasks: WorkTask[];
}

@doc("The last report of a subscription's session, with when it came.")
model SubscriptionReport {
  ...WorkReport;
  reportedAt: offsetDateTime;
}

@doc("The title and the task counts of a subscription's last report.")
model SubscriptionProgress {
  ...PickProperties<SubscriptionReport, "title" | "reportedAt">;

  @doc("How many tasks the report holds, in any state.")
  @minValue(0)
  total: int32;

  @doc("How many of them are Done.")
  @minValue(0)
  done: int32;

  @doc("How many of them are Blocked.")
  @minValue(0)
  blocked: int32;
}

@doc("The fields every subscription carries, whatever its state. Every field but the counts and the report is fixed at create.")
model SubscriptionBase {
  @key @visibility(Lifecycle.Read) subscriptionId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;

  @doc("The session that receives the delivery turns. Its harness must take a goal.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  sessionId: EntityId;

  @doc("The plan, sent at the top of every delivery turn. Creation and delivery share a 100,000-character message limit. The plan, goal and delivery instructions must leave room for one event or its reference.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  prompt: Prompt;

  @doc("The condition that ends the work, sent as the goal of every delivery turn. The session calls Subscriptions_complete once it holds.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  goal: Goal;

  @doc("The event types that start a delivery turn, in addition to the ones that arrive whatever this list says.")
  @minItems(1)
  @visibility(Lifecycle.Read, Lifecycle.Create)
  @maxItems(100) events: SubscriptionEventType[];

  @doc("The tags a session must all carry to be part of the crew.")
  @maxItems(16)
  @visibility(Lifecycle.Read, Lifecycle.Create)
  crewTags: SessionTag[];

  @doc("The crew whose foreman runs this subscription. Subscriptions_list with crewId lists a crew's work.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  crewId?: EntityId;

  @doc("The tracker item, issue or pull request this work delivers.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  spineItem?: TrackerItemUrl;

  @doc("When the subscription ends Expired.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  expiresAt: offsetDateTime;

  @doc("The last event a completed delivery turn held. A create sets it to the end of the log.")
  @visibility(Lifecycle.Read)
  cursorEventId: Sequence;

  @doc("Crew turns and sessions that failed since a crew turn last completed; at 10 the subscription pauses CrewFailing.")
  @minValue(0)
  @visibility(Lifecycle.Read)
  crewFailuresInARow: int32;

  @doc("Delivery turns that failed since one last completed; at 3 the subscription pauses DeliveryFailed.")
  @minValue(0)
  @visibility(Lifecycle.Read)
  deliveryFailuresInARow: int32;

  @doc("What the session last said about its work with Subscriptions_report. Absent until it reports.")
  @visibility(Lifecycle.Read)
  report?: SubscriptionReport;

  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

model ActiveSubscription {
  ...SubscriptionBase;
  state: SubscriptionState.Active;
}

model PausedSubscription {
  ...SubscriptionBase;
  state: SubscriptionState.Paused;
  reason: SubscriptionPauseReason;
  pausedAt: offsetDateTime;
}

model EndedSubscription {
  ...SubscriptionBase;
  state: SubscriptionState.Ended;
  reason: SubscriptionEndReason;
  endedAt: offsetDateTime;
}

@doc("""
  A plan and a goal tied to one session, which receives a delivery turn whenever a session of its
  crew records one of the listed events. The crew is every other session that carries every crew
  tag at the moment of the event and holds no Active subscription itself. Each delivery turn holds
  the plan and the events after the cursor, one JSON line each, and works toward the goal.
  TurnFailed, SessionFailed, SessionAtRest and TriggerStartRefused of a crew session reach every
  Active subscription, also when its list leaves them out. These four also reach it from a session
  that holds an Active subscription itself, when a turn of this subscription's session started that
  session. TriggerStartRefused also reaches the subscription of the session whose turn armed the trigger.
  TurnJudged reaches only an Active subscription of the session that set the conditions, whatever
  its list says, when the judged session carries its crew tags. It starts a delivery turn when a
  verdict is Yes or Unsure, or when the judged session is at rest.
  StartRefused also reaches the calling session's subscription or one whose crew tags the refused
  session would carry. CapacityAvailable reaches a subscription with a pending room refusal of a send.
  WakeTriggersNearLimit counts as an event of the session in its `sessionId`.
  """)
@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union Subscription {
  Active: ActiveSubscription,
  Paused: PausedSubscription,
  Ended: EndedSubscription,
}

@doc("Without events, the subscription gets the tenant's default list as it is at that moment.")
model SubscriptionCreate {
  ...OmitProperties<Create<SubscriptionBase>, "events">;
  ...OptionalProperties<PickProperties<Create<SubscriptionBase>, "events">>;
}

@doc("The tenant's settings for new subscriptions.")
model SubscriptionSettings {
  @doc("The event types a subscription gets when its create leaves out events. Until an Owner sets them, they are SubscriptionEnded, QuestionAsked, TurnFailed, SessionFailed, StartRefused, CapacityAvailable and WakeTriggersNearLimit.")
  @minItems(1)
  @maxItems(100) events: SubscriptionEventType[];
}

@doc("""
  The conditions one session set on another session that it started. Every finished turn of that
  session gets a verdict on each condition, recorded as TurnJudged, while the session that set them
  has an Active or Paused subscription whose crew tags the judged session carries. The conditions
  stay when that subscription is replaced, and go when either session is archived or deleted.
  """)
model SmartSubscription {
  @doc("The session that set the conditions and that a verdict wakes.")
  foremanSessionId: EntityId;

  @doc("The session whose finished turns are judged.")
  sessionId: EntityId;

  @maxItems(10) conditions: SmartCondition[];
  createdAt: int64;
  updatedAt: int64;
}

@doc("Every condition the calling session keeps on the session. An empty list removes them all.")
model SmartSubscriptionSet {
  @maxItems(10) conditions: SmartCondition[];
}

@doc("Pauses a subscription with a note for the person who resumes it.")
model SubscriptionPause {
  message: SubscriptionPauseMessage;
}

model SubscriptionPath {
  @path subscriptionId: EntityId;
}

model SubscriptionListQuery is ListQuery<TimestampListOrder> {
  @query sessionId?: EntityId;
  @query state?: SubscriptionState;

  @doc("Keep only the subscriptions of this crew.")
  @query crewId?: EntityId;
}

@doc("The fields every subscription summary carries, without its prompt and the tasks of its report.")
model SubscriptionSummaryBase {
  ...OmitProperties<SubscriptionBase, "prompt" | "goal" | "report">;
  ...OptionalProperties<PickProperties<SubscriptionBase, "goal">>;

  @doc("How far the work is, by the session's last report. Absent until it reports.")
  @visibility(Lifecycle.Read)
  progress?: SubscriptionProgress;
}

model ActiveSubscriptionSummary {
  ...SubscriptionSummaryBase;
  state: SubscriptionState.Active;
}

model PausedSubscriptionSummary {
  ...SubscriptionSummaryBase;
  state: SubscriptionState.Paused;
  reason: SubscriptionPauseReason;
  pausedAt: offsetDateTime;
}

model EndedSubscriptionSummary {
  ...SubscriptionSummaryBase;
  state: SubscriptionState.Ended;
  reason: SubscriptionEndReason;
  endedAt: offsetDateTime;
}

@doc("A subscription summary as a list returns it, with its goal and without its prompt and the tasks of its report. Read one subscription to get those. An older control plane leaves the goal out; read the subscription to get it then.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union SubscriptionSummary {
  Active: ActiveSubscriptionSummary,
  Paused: PausedSubscriptionSummary,
  Ended: EndedSubscriptionSummary,
}

model SubscriptionPage is ListPage<SubscriptionSummary>;

namespace V1 {
  @route("/subscriptions")
  interface Subscriptions {
    @doc("""
      Creates an Active subscription whose cursor starts at the end of the event log. Only a person
      creates one: a call with a turn token is refused Forbidden. Refused InvalidRequest when the
      session's harness takes no goal, when the plan and the goal leave no room for one event, or
      when crewTags is not empty and the session's persona has tumpelMcp disabled. That problem's
      detail names the persona and its fix says to enable tumpelMcp on it before trying again.
      Refused SessionArchived or SessionFailed when the session is. Refused NotFound when crewId
      names a crew the tenant lacks.
      """)
    @post
    create(@body body: SubscriptionCreate): Subscription | ProblemResponse;

    @doc("Lists the tenant's subscription summaries with their goals and without their prompts, optionally only those of one session, one crew or in one state, newest first. `search` matches the subscription ID. Read one subscription to get its prompt.")
    @get
    list(...SubscriptionListQuery): SubscriptionPage | ProblemResponse;

    @doc("Reads one subscription with its failure counts, its last report and why it is Paused or Ended.")
    @route("/{subscriptionId}")
    @get
    get(...SubscriptionPath): Subscription | ProblemResponse;

    @doc("""
      Pauses a subscription with reason ByRequest and its message, and cancels its waiting delivery
      turn; its events wait after the cursor. Pausing a Paused subscription replaces its reason. The
      subscription's own session pauses it with a turn token to wait for a decision, which also
      records QuestionAsked. Refused SubscriptionEnded when it is Ended.
      """)
    @route("/{subscriptionId}/pause")
    @post
    pause(...SubscriptionPath, @body body: SubscriptionPause): Subscription | ProblemResponse;

    @doc("""
      Resumes a Paused subscription: it sets crewFailuresInARow to 0 and delivers the events after
      its cursor. Resuming an Active subscription answers it as it is. Only a person resumes one: a
      call with a turn token is refused Forbidden. Refused SubscriptionEnded when it is Ended, and
      SubscriptionCursorExpired when its cursor is older than the event log keeps.
      Refused InvalidRequest before activating a Paused subscription when crewTags is not empty
      and the session's persona has tumpelMcp disabled. That problem's detail names the persona
      and its fix says to enable tumpelMcp on it before trying again. The subscription stays Paused.
      """)
    @route("/{subscriptionId}/resume")
    @post
    resume(...SubscriptionPath): Subscription | ProblemResponse;

    @doc("Deletes a subscription and cancels its waiting delivery turn. Its own session deletes it with a turn token too.")
    @route("/{subscriptionId}")
    @delete
    delete(...SubscriptionPath): NoContentResponse | ProblemResponse;

    @doc("""
      Ends a subscription with reason GoalMet and cancels its waiting delivery turn. Its own session
      calls it with a turn token once the goal holds. Refused SubscriptionEnded when it is Ended.
      """)
    @route("/{subscriptionId}/complete")
    @post
    complete(...SubscriptionPath): Subscription | ProblemResponse;

    @doc("""
      Replaces the whole report of an Active or Paused subscription. Only a turn of its own session
      calls it; any other caller is refused Forbidden. Refused SubscriptionEnded when it is Ended.
      """)
    @route("/{subscriptionId}/report")
    @put
    report(...SubscriptionPath, @body body: WorkReport): Subscription | ProblemResponse;
  }

  @route("/subscription-settings")
  interface SubscriptionSettingsOperations {
    @doc("Reads the event types a new subscription gets by default.")
    @get
    get(): SubscriptionSettings | ProblemResponse;

    @doc("Replaces the default list. Subscriptions that exist keep their own list. Refused OwnerRequired for a Member and Forbidden for a turn.")
    @put
    set(@body body: SubscriptionSettings): SubscriptionSettings | ProblemResponse;
  }

  @route("/sessions")
  interface SmartSubscriptions {
    @doc("""
      Replaces the conditions that the calling session set on this session, all or none. An empty
      list removes them, and the answer then holds no conditions and the time of the call as its
      createdAt and updatedAt. The conditions count from the next turn that ends, a running one included.
      Only a turn may call it: a turn of its session must have started this session, and its session
      must have an Active subscription whose crew tags this session carries. Any other caller is
      refused Forbidden. Refused NotFound for an unknown session or arbiter, SessionArchived or
      SessionFailed for a session in that state, and InvalidRequest for a pattern that RE2 can't read.
      """)
    @route("/{sessionId}/smart-subscriptions")
    @put
    set(...SessionPath, @body body: SmartSubscriptionSet): SmartSubscription | ProblemResponse;
  }
}
