import "../channel-orders.tsp";
import "../limits.tsp";
import "../shared.tsp";

using Tumpel;

namespace TumpelInternal;

@doc("The host has no connection, or gave no answer within 3 seconds.")
model OrderUnanswered {
  type: "OrderUnanswered";
  detail: Detail;
}

interface HostOrders {
  @doc("Gives a host one order and waits for its answer, 3 seconds at most. It never tries again.")
  order(hostId: EntityId, order: Tumpel.Channel.HostOrder):
    | Tumpel.Channel.OrderTaken
    | Tumpel.Channel.OrderRefused
    | OrderUnanswered;
}
