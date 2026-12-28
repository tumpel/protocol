import "../limits.tsp";
import "../lists.tsp";
import "../models.tsp";
import "../triggers.tsp";
import "./work.tsp";

using Tumpel;

namespace TumpelInternal;

@doc("The name of a schedule, unique within its tenant. The caller picks it, such as trigger/{triggerId}.")
@minLength(1)
@maxLength(200)
scalar ScheduleName extends string;

@doc("Calls back once, at this moment. A moment that has passed calls back at once.")
model OnceSchedule {
  kind: "Once";
  at: utcDateTime;
}

@doc("When the clock calls back. CronSchedule is the public one: an expression and a time zone.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union ClockTiming {
  Once: OnceSchedule,
  Cron: CronSchedule,
}

model ScheduleKey {
  tenantId: EntityId;
  name: ScheduleName;
}

model ScheduleInput {
  ...ScheduleKey;
  timing: ClockTiming;

  @doc("The message the clock puts on the queue when the time has come.")
  work: Work;
}

model Schedule {
  ...ScheduleKey;
  timing: ClockTiming;
  nextAt: utcDateTime;
}

@doc("The expression never matches, or the time zone is unknown.")
model ScheduleRefused {
  kind: "ScheduleRefused";
  detail: Detail;
}

model ScheduleListInput {
  tenantId: EntityId;
  after?: ListCursor;
  limit?: PageLimit;
}

model SchedulePage is ListPage<Schedule>;

interface Clock {
  @doc("Stores. The same name again replaces the schedule.")
  schedule(...ScheduleInput): Schedule | ScheduleRefused;

  @doc("Stores. A name nobody scheduled is fine.")
  cancel(...ScheduleKey): void;

  @doc("Reads.")
  list(...ScheduleListInput): SchedulePage;
}
