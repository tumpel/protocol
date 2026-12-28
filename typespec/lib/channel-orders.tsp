import "./limits.tsp";
import "./shared.tsp";

namespace Tumpel.Channel;

@doc("""
  A prompt for the harness of running turn `turnId`, whose claim named takesSteers. It travels
  outside frames, as ReleasePublished does. The control plane sends it in the request that stores
  the steer. After each Welcome, and after the claim that sets a turn Running, it sends every steer
  of the turn that is not Delivered again, oldest first. So a host can receive a steer twice, and
  passes it on each time. The guest hands each `steerId` to the harness once, and answers one that it
  already confirmed with TurnSteerDelivered again. A host that does not hold the turn drops it.
  """)
model TurnSteer {
  type: "TurnSteer";
  turnId: EntityId;
  steerId: EntityId;
  prompt: Prompt;
}

@doc("Puts a turn in the host's line. The host writes it to disk before it answers. The same turnId again changes nothing.")
model TurnStart {
  type: "TurnStart";
  turnId: EntityId;
  sessionId: EntityId;
  prompt: Prompt;
  goal?: Goal;
  @minValue(128) @maxValue(65536) boxMemoryMib: int32;
  @minValue(64) @maxValue(262144) boxDiskMib: int32;
}

@doc("Ends these turns: takes them out of the line, or ends the harness that runs.")
model TurnStop {
  type: "TurnStop";
  @minItems(1) @maxItems(1000) turnIds: EntityId[];
}

@doc("Asks for the prompts of these waiting turns.")
model LineRead {
  type: "LineRead";
  @minItems(1) @maxItems(100) turnIds: EntityId[];
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union HostOrder {
  TurnStart: TurnStart,
  TurnSteer: TurnSteer,
  TurnStop: TurnStop,
  LineRead: LineRead,
}

@doc("One waiting turn in the host's line.")
model WaitingTurn {
  turnId: EntityId;
  prompt: Prompt;
  goal?: Goal;
}

@doc("The host carried out the order. For a LineRead, waiting holds the turns that still wait.")
model OrderTaken {
  type: "OrderTaken";
  orderId: EntityId;
  @maxItems(100) waiting?: WaitingTurn[];
}

enum OrderRefusal {
  @doc("The turn does not run here, or not any more.")
  NotRunning: "NotRunning",

  @doc("The harness of this turn takes no steer.")
  Unsupported: "Unsupported",

  @doc("The host cannot write its line to disk.")
  LineNotStored: "LineNotStored",
}

@doc("The host refused an order.")
model OrderRefused {
  type: "OrderRefused";
  orderId: EntityId;
  reason: OrderRefusal;
  detail: Detail;
}
