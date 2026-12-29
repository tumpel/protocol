import "../conditions.tsp";
import "../limits.tsp";
import "../shared.tsp";
import "./work.tsp";

using Tumpel;

namespace TumpelInternal;

@doc("Nothing to do any more: the listener is gone, or the work is done.")
model NothingToDo {
  kind: "NothingToDo";
}

@doc("Work that calls an address outside. Each kind has its own model with a type literal.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union OutsideWork {
  CallWebhook: CallWebhook,
  SendPush: SendPush,
}

@doc("One POST, signed and ready to send.")
model OutsideCall {
  kind: "OutsideCall";
  url: url;
  headers: Record<string>;
  body: bytes;
}

model CallAnswered {
  kind: "Answered";
  status: int32;
}

model CallUnanswered {
  kind: "Unanswered";
  detail: Detail;
}

@doc("How one call ended. Each way has its own model with a kind literal.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union CallEnd {
  Answered: CallAnswered,
  Unanswered: CallUnanswered,
}

model OutsideCallEnd {
  work: OutsideWork;
  end: CallEnd;

  @doc("Whether the queue gives up after this try.")
  lastTry: boolean;
}

enum HostDoor {
  @doc("The host connects through the supervisor API.")
  SupervisorApi: "SupervisorApi",
}

@doc("Methods of the tenant's object. The caller picks the tenant by the object it calls.")
interface TenantWork {
  hostDoor(hostId: EntityId, door?: HostDoor): void;
  wakeSubscription(work: WakeSubscription): void;
  outsideCall(work: OutsideWork): OutsideCall | NothingToDo;
  outsideCallEnded(...OutsideCallEnd): void;

  @doc("Writes the points to the tenant's metrics store. A batch the store refuses, such as one with a reserved metric name, a point without a declared instrument or a point of the wrong kind, is logged as TelemetryRejected and dropped. Only a fault throws, so the queue tries again.")
  recordMetrics(work: RecordMetrics): void;
}

@doc("The method of the tenant's object that the clock's call backs reach. The caller picks the tenant by the object it calls.")
interface TenantClock {
  @doc("Does this one thing if its time has come and it still applies. Otherwise nothing. lastTry tells whether the queue gives up after this try, so a turn that can't be sent then keeps its failure.")
  due(work: DueWork, lastTry: boolean): void;
}

@doc("The tenant stored the host report. `standing` is a HostStanding without `releaseVersion`, carrying `holds`, `openOrders` and `memoryOversubscriptionPercent`; the supervisor API adds `releaseVersion`.")
model ReportTaken {
  kind: "Taken";
  standing: unknown;
}

@doc("The tenant stored the host message, and the host has nothing to do next.")
model MessageTaken {
  kind: "Taken";
}

@doc("The tenant stored the host message. `reply` is a ControlMessage: what the host does next.")
model MessageTakenWithReply {
  kind: "TakenWithReply";
  reply: unknown;
}

@doc("The host report or message does not fit its schema or what the tenant has stored, so the host drops it.")
model Refused {
  kind: "Refused";
  detail: Detail;
}

@doc("How the tenant answers a host report. Each outcome has its own model with a kind literal.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union HostReportResult {
  Taken: ReportTaken,
  Refused: Refused,
}

@doc("How the tenant answers a host message. Each outcome has its own model with a kind literal.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union HostMessageResult {
  Taken: MessageTaken,
  TakenWithReply: MessageTakenWithReply,
  Refused: Refused,
}

@doc("Methods of the tenant's object for signed host requests. The caller picks the tenant by the object it calls.")
interface TenantHosts {
  @doc("Stores a host report and returns the host's standing without `releaseVersion`. `report` is a HostReport, passed on unread.")
  hostReported(hostId: EntityId, report: unknown): HostReportResult;

  @doc("Stores a host message and returns any follow-up ControlMessage. `signedAt` is the request's `Tumpel-Signed-At`; the tenant keeps the one of the TurnReady that sets a turn Running, for the rule in HostReport. `message` is a HostMessage, passed on unread.")
  hostSent(hostId: EntityId, signedAt: offsetDateTime, message: unknown): HostMessageResult;
}

@doc("One prompt a turn was asked to do.")
model Asked {
  prompt: Prompt;
  goal?: Goal;
}

@doc("What the judge needs of the turn, beside the end of its transcript.")
model Judgement {
  kind: "Judgement";
  sessionId: EntityId;
  principalId: EntityId;
  harness: Harness;

  @minItems(1)
  @maxItems(10)
  conditions: SmartCondition[];

  @doc("The prompts of the session's first turn, and then those of the judged turn when that is another one.")
  @minItems(1)
  @maxItems(2)
  asked: Asked[][];
}

model Verdicts {
  turnId: EntityId;

  @doc("One for each condition of the Judgement.")
  @minItems(1)
  @maxItems(10)
  verdicts: ConditionVerdict[];
}

model JudgingFailed {
  turnId: EntityId;

  @doc("What stopped the last try, cut to fit.")
  detail: Summary;
}

@doc("Methods of the tenant's object for the judge. The caller picks the tenant by the object it calls.")
interface TenantJudge {
  @doc("What the judge needs, while the turn waits for its verdicts. Stores nothing: a queue can deliver the same work twice, and each time gets the same answer.")
  judgement(work: JudgeTurn): Judgement | NothingToDo;

  @doc("Stores the verdicts of this turn. The first ones that arrive count. Later ones change nothing.")
  judged(...Verdicts): void;

  @doc("The queue's last try failed. Stores Unsure with this detail for each condition, so the turn stops waiting. Changes nothing when its verdicts are stored already.")
  judgingFailed(...JudgingFailed): void;
}
