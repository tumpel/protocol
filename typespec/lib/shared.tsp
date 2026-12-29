namespace Tumpel;

@minLength(1)
@maxLength(64)
scalar EntityId extends string;

@minLength(1)
@maxLength(100000)
scalar Prompt extends string;

@doc("A condition the harness keeps working toward until it holds.")
@minLength(1)
@maxLength(100000)
scalar Goal extends string;

@minValue(0)
scalar Sequence extends int64;

enum Harness {
  ClaudeCode: "ClaudeCode",
  Codex: "Codex",
  OpenCode: "OpenCode",
  PiDev: "PiDev",
  MistralAgent: "MistralAgent",
  Gemini: "Gemini",
  Antigravity: "Antigravity",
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
