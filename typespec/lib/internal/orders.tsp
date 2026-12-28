import "../limits.tsp";
import "../order-answers.tsp";
import "../shared.tsp";

using Tumpel;

namespace TumpelInternal;

@doc("The host has no connection, or gave no answer within 3 seconds.")
model OrderUnanswered {
  type: "OrderUnanswered";
  detail: Detail;
}

interface HostOrders {
  @doc("Gives a host one order and waits for its answer, 3 seconds at most. It never tries again. order is a HostOrder, passed on unread.")
  order(hostId: EntityId, order: unknown):
    | Tumpel.Channel.OrderTaken
    | Tumpel.Channel.LineTurns
    | Tumpel.Channel.OrderRefused
    | OrderUnanswered;
}
