import "@typespec/http";
import "./models.tsp";
import "./operations.tsp";

using TypeSpec.Http;

namespace Tumpel;

@doc("The providers an arbiter calls: the ModelProvider values that speak System One.")
enum ArbiterProvider {
  @doc("TypeSafe's System One API.")
  TypeSafe: "TypeSafe",

  @doc("OpenRouter's System One API, which serves decision models from several makers with the same body.")
  OpenRouter: "OpenRouter",
}

@doc("A decision model the control plane calls for a ruling: one question about a state, a set of choices, one pick. It has no harness, no box and no turns.")
model Arbiter {
  @key @visibility(Lifecycle.Read) arbiterId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;

  @doc("Unique in the tenant.")
  name: DisplayName;

  @doc("Where the control plane sends the call: TypeSafe's System One API, or OpenRouter's, which serves decision models from several makers with the same body.")
  provider: ArbiterProvider;

  @doc("The model as the provider names it, such as jev-latest at TypeSafe or typesafe/jev-1.14 at OpenRouter.")
  `model`: ModelName;

  @doc("The secret set whose ApiKey for the provider authenticates the call. A turn may name only a set its session owns, under the rule persona writes follow.")
  secretSetId: EntityId;

  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

model ArbiterCreate is Create<Arbiter>;
model ArbiterUpdate is Update<Arbiter>;

@doc("One answer a ruling may pick: the key the model returns, and when the answer applies.")
model ArbiterChoice {
  @minLength(1) key: ShortText;
  @minLength(1) description: Detail;
}

@doc("A question for an arbiter about a state, with the choices it picks from. Each key appears once.")
model RulingRequest {
  @minLength(1) question: Summary;

  @doc("""
    What the question is about, such as a task prompt, a review summary or a turn failure, as the
    caller writes it. For a ruling on a condition of a smart subscription, the control plane writes
    it: the prompts and goals of the judged session and the end of its transcript. That ruling goes
    when the session is deleted.
    """)
  state: Prompt;

  @minItems(2) @maxItems(100) choices: ArbiterChoice[];
}

@doc("The probability the model gave one choice.")
model ChoiceProbability {
  key: ShortText;
  @minValue(0) @maxValue(1) probability: float64;
}

model RulingBilled {
  costBasis: CostBasis.Billed;

  @doc("What the provider billed for the call, in micro-US-dollars.")
  costMicroUsd: int64;
}

model RulingCostNotReported {
  costBasis: CostBasis.NotReported;
}

@doc("The cost of a ruling as the provider reports it. TypeSafe reports tokens only; OpenRouter reports usage.cost.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "costBasis" })
union RulingCost {
  Billed: RulingBilled,
  NotReported: RulingCostNotReported,
}

@doc("The caller took the choice the arbiter picked.")
model RulingFollowed {
  verdict: "Followed";
}

@doc("The caller took another choice than the one the arbiter picked.")
model RulingOverruled {
  verdict: "Overruled";

  @doc("The key of the choice the caller took instead.")
  chosenKey: ShortText;
}

@doc("Whether the caller followed the ruling.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "verdict" })
union RulingVerdict {
  Followed: RulingFollowed,
  Overruled: RulingOverruled,
}

@doc("How the work a ruling decided turned out.")
enum WorkResult {
  Succeeded: "Succeeded",
  Failed: "Failed",
  Abandoned: "Abandoned",
}

@doc("What the caller did with a ruling and how the work turned out.")
model RulingOutcomeWrite {
  verdict: RulingVerdict;
  result: WorkResult;
  note: Summary;
}

@doc("No caller has recorded an outcome yet.")
model RulingOutcomePending {
  kind: "Pending";
}

@doc("The outcome a caller recorded last, and who recorded it when.")
model RulingOutcomeRecorded {
  kind: "Recorded";
  ...RulingOutcomeWrite;
  recordedBy: RequestCaller;
  recordedAt: offsetDateTime;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union RulingOutcome {
  Pending: RulingOutcomePending,
  Recorded: RulingOutcomeRecorded,
}

@doc("The person or turn that asked for a ruling. For a ruling on a condition of a smart subscription, it is the finished turn that was judged.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union RulingCaller {
  Person: PersonOrigin,
  Turn: TurnOrigin,
}

@doc("One answer of an arbiter, with what it cost, how long it took and what the caller did with it.")
model Ruling {
  @key rulingId: EntityId;
  tenantId: EntityId;
  arbiterId: EntityId;
  provider: ModelProvider;

  @doc("The model version the provider says answered, such as jev-1.14.0.")
  `model`: ModelName;

  caller: RulingCaller;
  ...RulingRequest;

  @doc("The key of the choice the model picked; always one of the choices.")
  pick: ShortText;

  @minValue(0) @maxValue(1) confidence: float64;
  @maxItems(100) probabilities: ChoiceProbability[];
  inputTokens: int64;
  outputTokens: int64;
  cost: RulingCost;
  latencyMilliseconds: int64;
  outcome: RulingOutcome;
  createdAt: int64;
}

@doc("A ruling without the content the control plane keeps in object storage.")
model RulingMetadata {
  ...OmitProperties<Ruling, "state" | "choices" | "probabilities">;
}

model ArbiterPath {
  @path arbiterId: EntityId;
}

model RulingPath {
  @path rulingId: EntityId;
}

model RulingListQuery is ListQuery<CreatedListOrder> {
  @doc("Keeps the rulings of this arbiter.")
  @query
  arbiterId?: EntityId;

  @doc("Keeps the rulings whose caller is a turn of this session.")
  @query
  sessionId?: EntityId;
}

model RulingPage is ListPage<RulingMetadata>;

enum ArbiterListOrder {
  ...NamedListOrder,

  @doc("By provider from A to Z, then by arbiter ID.")
  ProviderAscending: "ProviderAscending",

  @doc("By provider from Z to A, then by arbiter ID.")
  ProviderDescending: "ProviderDescending",

  @doc("By model from A to Z, then by arbiter ID.")
  ModelAscending: "ModelAscending",

  @doc("By model from Z to A, then by arbiter ID.")
  ModelDescending: "ModelDescending",
}

model ArbiterListQuery is CountedListQuery<ArbiterListOrder> {
  @doc("Keeps the arbiters of this provider.")
  @query
  provider?: ArbiterProvider;
}

model ArbiterPage is CountedListPage<Arbiter>;

namespace V1 {
  @route("/arbiters")
  interface Arbiters {
    @doc("""
      Creates an arbiter. A person may name any secret set in the tenant. A turn that names a set
      its session does not own is refused Forbidden, under the rule persona writes follow. Refused
      Conflict when the name is taken.
      """)
    @post
    create(@body body: ArbiterCreate): Arbiter | ProblemResponse;

    @doc("Lists the tenant's arbiters, newest first. `search` matches the name and model.")
    @get
    list(...ArbiterListQuery): ArbiterPage | ProblemResponse;

    @doc("Reads one arbiter.")
    @route("/{arbiterId}")
    @get
    get(...ArbiterPath): Arbiter | ProblemResponse;

    @doc("Replaces an arbiter's name, provider, model and secret set, under the same rules as create.")
    @route("/{arbiterId}")
    @put
    update(...ArbiterPath, @body body: ArbiterUpdate): Arbiter | ProblemResponse;

    @doc("Deletes an arbiter and its rulings. Their metric points stay.")
    @route("/{arbiterId}")
    @delete
    delete(...ArbiterPath): NoContentResponse | ProblemResponse;

    @doc("""
      Asks the arbiter one question, with one call to its provider and no retry. Refused
      ArbiterCredentialMissing when its set holds no ApiKey for its provider, ArbiterProviderFailed
      on any provider error, timeout or invalid answer, and ArbiterDeclined when the model refuses
      the question. A ruling exists only when the call succeeded.
      """)
    @route("/{arbiterId}/rulings")
    @post
    rule(...ArbiterPath, @body body: RulingRequest): Ruling | ProblemResponse;
  }

  @route("/rulings")
  interface Rulings {
    @doc("Lists the tenant's rulings without their state, choices and probabilities, newest first. `search` matches the question and pick.")
    @get
    list(...RulingListQuery): RulingPage | ProblemResponse;

    @doc("Reads one ruling in full.")
    @route("/{rulingId}")
    @get
    get(...RulingPath): Ruling | ProblemResponse;

    @doc("Records, or replaces, what the caller did with the ruling and how the work turned out. Refused InvalidRequest when chosenKey names no choice of the ruling.")
    @route("/{rulingId}/outcome")
    @put
    recordOutcome(...RulingPath, @body body: RulingOutcomeWrite): Ruling | ProblemResponse;
  }
}
