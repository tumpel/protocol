import "./limits.tsp";
import "./shared.tsp";

namespace Tumpel.Channel;

@doc("One waiting turn in the host's line.")
model WaitingTurn {
  turnId: EntityId;
  prompt: Prompt;
  goal?: Goal;
}

@doc("The host carried out the order.")
model OrderTaken {
  type: "OrderTaken";
  orderId: EntityId;
}

@doc("The turns that still wait in the host's line, in answer to a LineRead.")
model LineTurns {
  type: "LineTurns";
  orderId: EntityId;
  @maxItems(100) waiting: WaitingTurn[];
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
