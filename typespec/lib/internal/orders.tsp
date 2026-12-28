import "../limits.tsp";
import "../order-answers.tsp";
import "../shared.tsp";

using Tumpel;

namespace TumpelInternal;

@doc("The host has no connection, or gave no answer by answerBy.")
model OrderUnanswered {
  type: "OrderUnanswered";
  detail: Detail;
}

interface HostOrders {
  @doc("Gives a host one order and waits for its answer until answerBy, 3 seconds after the person's request. It never tries again. order is a HostOrder, passed on unread.")
  order(hostId: EntityId, order: unknown, answerBy: utcDateTime):
    | Tumpel.Channel.OrderTaken
    | Tumpel.Channel.LineTurns
    | Tumpel.Channel.OrderRefused
    | OrderUnanswered;
}
