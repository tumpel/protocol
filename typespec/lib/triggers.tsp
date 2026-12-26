import "@typespec/http";
import "./models.tsp";
import "./operations.tsp";

using TypeSpec.Http;

namespace Tumpel;

@doc("A GitHub webhook event type a trigger listens to, as GitHub names it in X-GitHub-Event.")
enum GitHubTriggerEvent {
  PullRequest: "pull_request",
  Push: "push",
  Status: "status",
  Issues: "issues",
  CheckSuite: "check_suite",
  PullRequestReview: "pull_request_review",
}

@doc("""
  A dotted path into an event's JSON payload, such as pull_request.base.ref. A path that crosses
  an array reaches every element, so pull_request.labels.name reaches each label's name.
  """)
@pattern("^[A-Za-z0-9_\\-]+(\\.[A-Za-z0-9_\\-]+)*$")
@maxLength(200)
scalar TriggerFieldPath extends string;

@doc("A value a condition compares against: the JSON text of a scalar, so true matches a boolean and 42 a number.")
@maxLength(500)
scalar TriggerConditionValue extends string;

@doc("The id the source gives one delivery of an event, such as GitHub's X-GitHub-Delivery. A redelivery keeps it.")
@minLength(1)
@maxLength(200)
scalar TriggerDeliveryId extends string;

@doc("""
  Holds when the event's value at `field` equals one of `values`. When the path crosses an array,
  it holds when any element equals one. A path the event leaves absent or null holds for no value.
  """)
model TriggerCondition {
  field: TriggerFieldPath;

  @minItems(1)
  @maxItems(20)
  values: TriggerConditionValue[];
}

@doc("Events of the stage's GitHub App: the event type and the conditions on its payload that must all hold.")
model GitHubTriggerSource {
  kind: "GitHub";
  event: GitHubTriggerEvent;

  @doc("None matches every event of the type.")
  @maxItems(20)
  conditions: TriggerCondition[];
}

@doc("""
  Events a connector's webhook delivers: the event name and the conditions on its payload that must
  all hold. With a sessionId, the trigger targets a session that has the connector attached. Without
  one, only an Owner creates it, and it starts a fresh session on every matching delivery, on its
  repository, with a persona that reaches the connector.
  """)
model ConnectorTriggerSource {
  kind: "Connector";
  connectorId: EntityId;

  @doc("An event of the connector's webhook catalog.")
  event: WebhookEventName;

  @doc("None matches every event of the name.")
  @maxItems(20)
  conditions: TriggerCondition[];

  @doc("The repository every started session runs on. Required without sessionId; refused with one.")
  repository?: RepositoryUrl;
}

@doc("A five-field cron expression: minute, hour, day of month, month, day of week. Ranges, lists, steps and names work as in the real cron.")
@maxLength(200)
scalar CronExpression extends string;

@doc("An IANA time zone name, such as Europe/Amsterdam or UTC.")
@maxLength(100)
scalar TimeZoneName extends string;

@doc("Fires at every minute the expression matches, read in the time zone.")
model CronSchedule {
  kind: "Cron";
  expression: CronExpression;
  timeZone: TimeZoneName;
}

@doc("Fires once at the time. A time already past fires at once.")
model AtSchedule {
  kind: "At";
  at: offsetDateTime;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union ScheduleWhen {
  Cron: CronSchedule,
  At: AtSchedule,
}

model ArmedSchedule {
  kind: "Armed";
  nextRunAt: offsetDateTime;
}

model PausedSchedule {
  kind: "Paused";
  pausedAt: offsetDateTime;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union ScheduleState {
  Armed: ArmedSchedule,
  Paused: PausedSchedule,
}

model NeverRun {
  kind: "Never";
}

model LastRun {
  kind: "Ran";
  @doc("The due time that fired, which is the delivery id of the run.")
  dueAt: offsetDateTime;
  firedAt: offsetDateTime;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union ScheduleLastRun {
  Never: NeverRun,
  Ran: LastRun,
}

@doc("""
  A time. The prompt is sent as written and takes no placeholders. With sessionId, the trigger
  sends that session a regular turn through the path of Turns_send, and repository is refused
  InvalidRequest. Without sessionId, including with handover, the trigger starts each session on
  repository, which is required.
  """)
model ScheduleTriggerSource {
  kind: "Schedule";
  when: ScheduleWhen;

  @doc("The repository every started session runs on. Required without sessionId, including for a handover; refused with sessionId.")
  repository?: RepositoryUrl;
  @visibility(Lifecycle.Read) state: ScheduleState;
  @visibility(Lifecycle.Read) lastRun: ScheduleLastRun;
}

@doc("Where a trigger's events come from and which of them it matches. Each source names its own event types and filter.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union TriggerSource {
  GitHub: GitHubTriggerSource,
  Connector: ConnectorTriggerSource,
  Schedule: ScheduleTriggerSource,
}

@doc("""
  The session a started session takes over from. The started session gets the trigger's prompt
  followed by a line naming the old session and telling it to read the old transcript with
  tumpel_transcript_read. It carries the old session's tags, so a Foreman's crew events still
  reach the Foreman. The old session may be in any state but deleted.
  """)
model TriggerHandover {
  sessionId: EntityId;
}

@doc("""
  Starts a fresh session whenever an event of its source and type arrives on which every condition
  holds. The session runs on the persona and model the trigger names, with the prompt filled from
  the event, as the principal who last created or changed the trigger. A GitHub trigger starts it
  on the event's repository.html_url, and a Connector trigger on its source's repository. Each
  delivery starts at most one session. Tumpel only listens: the session reports back to the source
  because its prompt tells it to.

  A trigger with a sessionId targets that session instead. For a GitHub or Connector trigger, the
  first matching delivery sends the session one turn with the filled prompt, through the path of
  Turns_send, and deletes itself in the same transaction. Cron schedules stay armed for their next
  match after firing, and At schedules delete themselves after firing, for session targets, fresh
  starts and handovers alike. A Cron schedule targeting a session instead deletes itself on firing
  when that session is Archived or Failed. A targeted trigger cannot be patched; to change one,
  delete it and create another. Config never declares one, and config apply never changes or deletes one.
  """)
model Trigger {
  @key @visibility(Lifecycle.Read) triggerId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;

  @doc("Unique in the tenant, such as agent-review.")
  name: DisplayName;

  source: TriggerSource;

  @doc("The session the trigger sends to. It must name a session of the tenant that is not Archived or Failed.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  sessionId?: EntityId;

  @doc("Only a Schedule source supports a handover. It starts a session on the source's required repository instead of starting a plain one. Refused with sessionId or on any other source.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  handover?: TriggerHandover;

  @doc("The persona of every session the trigger starts. A start after the persona is deleted is refused. A targeted trigger names its session's persona.")
  personaId: EntityId;

  @doc("The model of every session the trigger starts; it must be one the persona's harness runs. Left out, the model in the persona's harness settings applies, then the harness's own default. A targeted trigger names its session's model when it is created, and its turns run the model the session has when it fires.")
  `model`?: ModelName;

  @doc("""
    The first prompt, with {{field}} placeholders, each a TriggerFieldPath filled with the event's
    value at that path. An array fills as a comma-separated list. A placeholder the event lacks
    refuses the start.
    """)
  prompt: Prompt;

  @doc("The principal who created or last changed the trigger: an Owner, or the turn's principal for a trigger a session created on itself. Every session the trigger starts, or turn it sends, runs as this principal.")
  @visibility(Lifecycle.Read)
  principalId: EntityId;

  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

model TriggerCreate is Create<Trigger>;

@doc("Changes the trigger fields it names and leaves every other field as it is. A named source replaces the whole source, its event and conditions included.")
model TriggerPatch is OptionalProperties<Update<Trigger>>;

model TriggerPath {
  @path triggerId: EntityId;
}

@doc("An event's JSON payload as the source sent it, such as the body of a GitHub webhook delivery.")
@TypeSpec.JsonSchema.maxProperties(1000)
model TriggerPayload is Record<unknown>;

@doc("Tests a stored trigger against a payload.")
model StoredTriggerTest {
  kind: "Stored";
  triggerId: EntityId;
  payload: TriggerPayload;
}

@doc("Tests a trigger that is not stored yet, such as an unsaved form, against a payload.")
model DraftTriggerTest {
  kind: "Draft";
  trigger: TriggerCreate;
  payload: TriggerPayload;
}

@doc("A trigger and a pasted payload to match it against. The payload carries no event type, so the test takes it to be of the event its source names.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union TriggerTest {
  Stored: StoredTriggerTest,
  Draft: DraftTriggerTest,
}

@doc("One condition of a test with what the payload holds at its field.")
model TriggerConditionVerdict {
  ...TriggerCondition;

  @doc("The JSON text of each value the payload holds at the field: one for a scalar, one per element when the path crosses an array, none when the path leads nowhere.")
  @maxItems(1000) actual: Detail[];

  holds: boolean;
}

@doc("What a trigger would do with a payload. A test starts nothing.")
model TriggerTestResult {
  @doc("Whether every condition holds, so a delivery of the payload would start a session.")
  matched: boolean;

  @maxItems(10000) conditions: TriggerConditionVerdict[];

  @doc("The prompt the session would get. A placeholder the payload lacks stays as written.")
  prompt: Prompt;

  @doc("Each placeholder of the prompt the payload lacks; a delivery with any is refused TriggerFieldMissing.")
  @maxItems(10000) missingFields: TriggerFieldPath[];
}

@doc("Why a trigger matched a delivery and started no session, or for a targeted trigger sent no turn.")
model TriggerStartRefusal {
  @doc("The code Sessions_start, or Turns_send for a targeted trigger, answers for the same refusal, TriggerFieldMissing when the prompt names a field the event lacks, or InvalidRequest when the persona of a Connector trigger no longer lists the connector.")
  code: ProblemCode;

  @doc("What failed and the fix, in plain words.")
  detail: Detail;
}

enum TriggerListOrder {
  ...NamedListOrder,

  @doc("Soonest next run first, triggers without one last, then by trigger ID.")
  NextRunAscending: "NextRunAscending",

  @doc("Latest next run first, triggers without one last, then by trigger ID.")
  NextRunDescending: "NextRunDescending",

  @doc("Longest since its last run first, triggers that never ran last, then by trigger ID.")
  LastRunAscending: "LastRunAscending",

  @doc("Most recent run first, triggers that never ran last, then by trigger ID.")
  LastRunDescending: "LastRunDescending",
}

model TriggerListQuery is CountedListQuery<TriggerListOrder> {
  @doc("Keep only the triggers that start sessions of this persona.")
  @query
  personaId?: EntityId;

  @doc("Keep only the triggers that send turns to this session.")
  @query
  sessionId?: EntityId;
}

@doc("A trigger summary as a list returns it, without its prompt. Read one trigger to get the prompt.")
model TriggerSummary is OmitProperties<Trigger, "prompt"> {
  @doc("When the trigger last started a session, sent a turn or was refused either. Left out when it never ran. Older servers omit it.")
  @visibility(Lifecycle.Read)
  lastRunAt?: int64;
}

model TriggerPage is CountedListPage<TriggerSummary>;

@doc("The caller's name for one thing a session waits for, such as pr-123.")
@pattern("^[a-z0-9][a-z0-9-]*$")
@maxLength(40)
scalar WakeName extends string;

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union WakeTriggerSource {
  GitHub: GitHubTriggerSource,
  Connector: ConnectorTriggerSource,
}

model WakeTrigger {
  source: WakeTriggerSource;
  prompt: Prompt;
}

@doc("Every trigger a session holds under one wake name. An empty list removes them all.")
model WakeTriggerSet {
  @maxItems(10) triggers: WakeTrigger[];
}

model StoredWakeTriggerSet {
  wakeName: WakeName;
  @maxItems(10) triggers: TriggerSummary[];
}

namespace V1 {
  @route("/triggers")
  interface Triggers {
    @doc("""
      Creates a trigger that runs as the caller. An Owner may create any trigger, and a Member is
      refused OwnerRequired. A call with a turn token may create only a trigger whose sessionId is
      the turn's own session, or a Schedule trigger whose handover.sessionId is that session; any
      other call with a turn token is refused Forbidden. Either turn-created form runs as the turn's
      principal.
      Refused NotFound for an unknown persona or target
      session, ModelUnsupported for a model the persona's harness does not run, Conflict when the
      tenant has a trigger of the same name, SessionArchived or SessionFailed for a target in that
      state, and InvalidRequest when personaId or model differs from the target session's, with a
      detail naming the session's. Creating a targeted GitHub or Connector trigger is refused
      TriggerLimitReached when its target session or the tenant already holds as many as its limit
      allows, with a detail naming the limit, how many triggers it holds and how many it may hold.
      Both limits count only targeted GitHub and Connector triggers; Schedule triggers are exempt
      and do not count toward them. A Connector source is
      refused NotFound for an unknown connector and InvalidRequest for an event outside the
      connector's webhook catalog. A targeted one is refused Forbidden when the target session does not have the
      connector attached, and InvalidRequest when the source carries a repository. An untargeted one
      is refused InvalidRequest when the repository is missing or is not a repository URL, and when
      the persona does not list the connector. A Schedule source is refused InvalidRequest for an
      expression cron-parser rejects, an unknown time zone, a prompt with placeholders, a missing
      repository on a trigger that starts sessions, including a handover, or a repository with
      sessionId. A handover is Schedule-only and starts its session on that required repository.
      handover with sessionId or on any other source is refused InvalidRequest, and a handover from
      an unknown or deleted session NotFound.
      """)
    @post
    create(@body body: TriggerCreate): Trigger | ProblemResponse;

    @doc("Lists the tenant's trigger summaries without their prompts, newest first. `search` matches the name and prompt. Read one trigger to get its prompt. In the orders by run, only an armed Schedule has a next run, and a run is a session the trigger started, a turn it sent, or a refusal of either.")
    @get
    list(...TriggerListQuery): TriggerPage | ProblemResponse;

    @doc("Reads one trigger.")
    @route("/{triggerId}")
    @get
    get(...TriggerPath): Trigger | ProblemResponse;

    @doc("""
      Changes the fields the patch names and keeps the rest; the trigger then runs as the caller.
      Only an Owner changes one, and refusals are those of create. A targeted trigger or a stored
      handover trigger is refused InvalidRequest for every caller: delete it and create another.
      Changing a Cron schedule's when re-arms it from now.
      """)
    @route("/{triggerId}")
    @patch(#{ implicitOptionality: false })
    update(...TriggerPath, @body body: TriggerPatch): Trigger | ProblemResponse;

    @doc("""
      Deletes a trigger; sessions it started stay. A turn may delete a trigger whose sessionId is
      its own session or, for a Schedule trigger, whose handover.sessionId is its own session.
      Anything else is Owner-only, with any other turn refused Forbidden. Other refusals are those
      of create.
      """)
    @route("/{triggerId}")
    @delete
    delete(...TriggerPath): NoContentResponse | ProblemResponse;

    @doc("""
      Pauses a schedule: drops its due time so it never fires. Pausing a paused schedule answers it
      unchanged. A turn may pause a Schedule trigger only when sessionId or handover.sessionId is
      its own session; anything else is Owner-only. Refused InvalidRequest for a trigger whose
      source is not Schedule, NotFound for an unknown trigger, OwnerRequired for a Member, and
      Forbidden for a turn whose session is neither the target nor the handover source.
      """)
    @route("/{triggerId}/pause")
    @post
    pause(...TriggerPath): Trigger | ProblemResponse;

    @doc("""
      Resumes a paused schedule from now: a Cron schedule at its next matching minute, an At schedule
      at its time or at once if that is past. Resuming an already armed schedule answers it
      unchanged, including its current nextRunAt. A turn may resume a Schedule trigger only when
      sessionId or handover.sessionId is its own session; anything else is Owner-only. Other
      refusals are those of pause.
      """)
    @route("/{triggerId}/resume")
    @post
    resume(...TriggerPath): Trigger | ProblemResponse;

    @doc("""
      Matches a stored or draft trigger against a pasted payload and answers each condition's
      verdict and the prompt it would fill. It starts nothing, and every member may call it.
      Refused NotFound for an unknown stored trigger.
      """)
    @route("/test")
    @post
    test(@body body: TriggerTest): TriggerTestResult | ProblemResponse;
  }

  @route("/sessions")
  interface WakeTriggers {
    @doc("""
      Replaces the triggers a session holds under one wake name, all or none. A repeat of the same
      call leaves the same set. The server names each trigger after the session, the wake name and
      its place in the list. An Owner may set the triggers of any session, and a Member is refused
      OwnerRequired. A call with a turn token sets the triggers of the turn's own session only; any
      other call with a turn token is refused Forbidden. The same rules cover an empty list, which
      only deletes triggers. A Connector source is refused Forbidden when the session named in the
      path does not have the connector attached. The other refusals are those of creating a trigger
      on the session, such as NotFound, SessionArchived, SessionFailed, TriggerLimitReached and
      InvalidRequest. A list no longer than the one it replaces is never refused TriggerLimitReached.
      A refused call changes nothing and names the trigger that was refused.
      """)
    @route("/{sessionId}/wake-triggers/{wakeName}")
    @put
    set(...SessionPath, @path wakeName: WakeName, @body body: WakeTriggerSet): StoredWakeTriggerSet | ProblemResponse;
  }
}
