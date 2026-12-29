import "./limits.tsp";
import "./shared.tsp";

namespace Tumpel;

@doc("One sentence a judge can answer with yes or no from what the session was asked to do and what it did.")
@minLength(1)
@maxLength(500)
scalar ConditionText extends string;

@doc("A regular expression in RE2 syntax, which has no lookahead, lookbehind or backreferences.")
@minLength(1)
@maxLength(500)
scalar ConditionPattern extends string;

@doc("An arbiter decides from the session's prompt and goal and the end of its transcript, which go to the arbiter's model.")
model ArbiterCondition {
  judge: "Arbiter";
  arbiterId: EntityId;
  condition: ConditionText;
}

@doc("The condition holds when the pattern matches anywhere in the last answer of the finished turn.")
model RegexCondition {
  judge: "Regex";
  pattern: ConditionPattern;
}

@doc("A condition on a session and the judge that decides whether it holds after each finished turn.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "judge" })
union SmartCondition {
  Arbiter: ArbiterCondition,
  Regex: RegexCondition,
}

model ConditionHolds {
  verdict: "Yes";
  condition: SmartCondition;
}

model ConditionFails {
  verdict: "No";
  condition: SmartCondition;
}

model ConditionUnsure {
  verdict: "Unsure";
  condition: SmartCondition;

  @doc("The low confidence, or how the judge failed, cut to fit.")
  detail: Summary;
}

@doc("Whether a condition holds after a finished turn. A judge that fails or has a low confidence answers Unsure.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "verdict" })
union ConditionVerdict {
  Yes: ConditionHolds,
  No: ConditionFails,
  Unsure: ConditionUnsure,
}
