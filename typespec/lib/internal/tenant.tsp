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
}
