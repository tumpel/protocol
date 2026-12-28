import "./models.tsp";
import "./operations.tsp";
import "./channel.tsp";
import "./prebuild.tsp";
import "./events.tsp";
import "./notifications.tsp";
import "./subscriptions.tsp";
import "./triggers.tsp";
import "./config.tsp";
import "./tool.tsp";
import "./release.tsp";
import "./connector.tsp";
import "./openrouter.tsp";

namespace Tumpel;

@doc("""
  The Tenant API versions the tenant Durable Object serves, from Oldest to Version. A caller always
  sends Version. Within a version only a new operation lands; every other change to an operation's
  input or result raises Version, and the Durable Object keeps serving Version - 1 for one deploy.
  At version 53, createPersona, updatePersona, patchPersona, createSecretSet,
  setSecretMember and removeSecretMember return TenantApiVersionUnsupported.
  At version 82, every persona file carries a mediaType, and a file of a text media type travels
  as plain UTF-8 instead of base64.
  At version 83, the host patch operation takes every supervisor runtime field as an optional
  input, and host reads return the runtime fields set on the host.
  At version 92, startSession and startSessionFromIssue carry the session's cache input, a
  prebuild commit start and its setup session name no persona, and startPrebuild and
  baseImageReleased are gone.
  At version 93, the session lifecycle timers, their read and set operations and the session's
  next lifecycle step are gone.
  At version 94, personas carry their lifecycle timeouts and the resolved values, a config apply
  sets the tenant's timeouts, and readSessionLifecycle and setSessionLifecycle read and set them.
  At version 95, the old prebuild contract is gone: the prebuild repository operations,
  listLatestPrebuilds, startHostPrebuild, primePrebuild, prebuildKeyAccess, the session cache
  input and the prebuild problem codes, and prebuilds carry no personaId, headSha or configSource.
  At version 96, prebuild configurations arrive with their status, their operations and the
  tenant's prebuild settings; prebuildPushed and baseImageReleased feed builds; a session start
  takes noPrebuild and is refused PrebuildFailing or PrebuildFailed; heldPrebuild is gone; and a
  prebuild carries its configuration, branch, head and two-part key.
  At version 97, a subscription carries its crewId and spineItem, listSubscriptions filters by
  crewId, a session read returns its spineItem, and a compact transcript line carries its parts.
  At version 98, a turn send can name the model it and the session's later turns run.
  At version 99, a session, a crew member, a trigger and a refused start can leave out their model.
  At version 100, a stored turn offer and a trigger's session mismatch can leave out their model.
  At version 101, a forwarded turn claim can carry retainedDisk.
  At version 102, a subscription in a listSubscriptions result can carry its goal.
  At version 103, a createSubscription refuses a crewId the tenant lacks with CrewNotFound.
  At version 104, listPins, pin, unpin and the pin writes of a config apply are gone.
  At version 105, a host heartbeat, a host and its usage can carry reportedHealthDetail.
  At version 106, a turn can carry its sender and its cost.
  At version 107, a limits result can carry the latest signals, and a subscription, a webhook endpoint
  and a push subscription can list SoftLimitPassed.
  At version 108, a turn can fail RepositoryUnreachable.
  At version 109, a host message can be TurnSteerDelivered, a forwarded turn claim can carry
  takesSteers, TurnCompleted and TurnFailed events can carry missedSteers, and a steerTurn refused
  Unsupported carries a detail.
  At version 110, admit charges one request to its client, recordSoftLimitPass records a host's
  signal, setLimits takes the limits it names, a limits result can carry limits and own, a
  SoftLimitPassed event can carry softBurst, a UsageNearLimit event can carry soft, and a
  connectorDelivered result can carry refused.
  At version 111, a session carries boxMemoryMib and a session start can name it, a turn can carry
  boxMemory, patchSession changes the memory of a session's later boxes, recordTurnMemory records
  what each turn's box used, and the operation a box read its steers with is gone.
  At version 112, patchSession changes a Queued session too and can answer NeverPlaceable.
  At version 113, groupTurnMemory and listTurnMemory read what the turns' boxes used, and
  recordTurnMemory answers an empty result.
  At version 114, patchSession can answer ReleaseUnreadable.
  At version 115, setLimits and a limits result can carry the limits on wake-up triggers, a limits
  result can carry WakeTriggersNearLimit, a subscription, a webhook endpoint and a push subscription
  can list it, a createTrigger refused LimitReached carries held and hard, and deleteSession can
  return up to 1000 triggerIds.
  At version 116, the lists of personas, secret sets, connectors, triggers and prebuild
  configurations take the orders of the columns a table shows, and a listed persona can carry
  lastUsedAt.
  At version 117, the lists of personas, secret sets, connectors, triggers and prebuild
  configurations count their matches when asked, and a trigger summary can carry lastRunAt.
  At version 118, readSubscriptionSettings and setSubscriptionSettings read and set the default
  event list, createSubscription can leave out events, pauseSubscription requires its caller, a
  TriggerStartRefused event can carry its sessionId, a webhook endpoint and a push subscription can
  list QuestionAsked and SessionAtRest, and a subscription can list QuestionAsked.
  At version 119, setSmartSubscription sets the conditions one session keeps on another, a session
  view can carry them as smartSubscription, and a read of events, a webhook endpoint and a push
  subscription can carry TurnJudged.
  """)
@minValue(TenantApiOldest)
@maxValue(TenantApiVersion)
@TypeSpec.OpenAPI.extension("x-bound-names", #["Oldest", "Version"])
scalar TenantApiProtocol extends int32;

const TenantApiOldest = 1;
const TenantApiVersion = 119;

namespace TenantApi {

@doc("A persona file as the tenant Durable Object stores it: the bytes live in the store under `digest`.")
model StoredFile {
  path: PersonaFilePath;
  mediaType: PersonaFileMediaType;
  digest: Sha256Digest;
  sizeBytes: PersonaFileSize;
}

@doc("A stored persona file with its timestamps, as a persona read carries it.")
model StoredFileRead {
  ...StoredFile;
  createdAt: int64;
  updatedAt: int64;
}

@doc("A persona as the tenant Durable Object stores it, its files named by digest.")
model StoredPersona {
  personaId: EntityId;
  tenantId: EntityId;
  name: DisplayName;
  harness: Harness;
  @doc("The first of the persona's secret sets by name.")
  secretSetId: EntityId;
  @minItems(1) @maxItems(100) secretSetIds: EntityId[];
  @maxItems(100) connectorIds: EntityId[];
  @maxItems(4) toolIds: EntityId[];
  @minValue(512) @maxValue(65536) boxMemoryMib?: int32;
  @minValue(1024) @maxValue(262144) boxDiskMib?: int32;
  @minValue(0) @maxValue(MaxIdleSecondsCeiling) maxIdleSeconds?: int32;
  boxRetention: BoxRetention;
  tumpelMcp: boolean;
  sessionLifecycle: SessionLifecycleTimeouts;
  resolvedSessionLifecycle: ResolvedSessionLifecycleTimeouts;
  @maxItems(100) files: StoredFileRead[];
  createdAt: int64;
  updatedAt: int64;
}

@doc("What a persona edit writes. The harness is fixed at create.")
model PersonaChange {
  name: DisplayName;
  secretSetId?: EntityId;
  @minItems(1) @maxItems(100) secretSetIds?: EntityId[];
  @maxItems(100) connectorIds: EntityId[];
  @maxItems(4) toolIds?: EntityId[];
  @minValue(512) @maxValue(65536) boxMemoryMib: int32;
  @minValue(1024) @maxValue(262144) boxDiskMib: int32;
  @doc("Left out, the stored value stays as it is.")
  @minValue(0) @maxValue(MaxIdleSecondsCeiling) maxIdleSeconds?: int32;
  boxRetention: BoxRetention;
  tumpelMcp: boolean;
  @doc("Left out, the stored timeouts stay as they are; a create that leaves it out stores none.")
  sessionLifecycle?: SessionLifecycleTimeouts;
  @maxItems(100) files: StoredFile[];
}

@doc("What a persona create writes.")
model PersonaWrite {
  ...OmitProperties<PersonaChange, "secretSetId" | "secretSetIds">;
  @minItems(1) @maxItems(100) secretSetIds: EntityId[];
  harness: Harness;
}

model ListPersonasInput {
  tenantId: EntityId;
  ...CountedListWindow<PersonaListOrder>;
  harness?: Harness;
  secretSetId?: EntityId;
}

model GetPersonaInput {
  tenantId: EntityId;
  personaId: EntityId;
}

model ReadPersonaSecretKeysInput {
  tenantId: EntityId;
  personaId: EntityId;
}

model ReadSecretSetKeysInput {
  tenantId: EntityId;
  @minItems(1) @maxItems(100) secretSetIds: EntityId[];
}

model CreatePersonaInput {
  tenantId: EntityId;
  caller: RequestCaller;
  persona: PersonaWrite;
  now: int64;
}

model UpdatePersonaInput {
  tenantId: EntityId;
  caller: RequestCaller;
  personaId: EntityId;
  persona: PersonaChange;
  role: PrincipalRole;
  now: int64;
}

@doc("What a persona patch writes: each field it names replaces the stored one, files as the persona's whole file set, and every field it leaves out stays as it is.")
model PersonaPatchChange is OptionalProperties<OmitProperties<PersonaChange, "files">> {
  @doc("The persona's whole file set: an empty list deletes every file, and left out, every file stays.")
  files?: StoredFileSet;
}

@doc("A persona's whole file set, named so a patch tells an empty set from a left-out one.")
@maxItems(100)
model StoredFileSet is StoredFile[];

@doc("A persona patch, which the tenant Durable Object reads, merges and writes in one transaction, so a concurrent write never loses a field neither names.")
model PatchPersonaInput {
  tenantId: EntityId;
  caller: RequestCaller;
  personaId: EntityId;
  patch: PersonaPatchChange;
  role: PrincipalRole;
  now: int64;
}

@doc("A persona file patch, which the tenant Durable Object commits in one transaction only while the stored files still equal expectedFiles, so it writes no other persona field and never loses a concurrent file change.")
model PatchPersonaFilesInput {
  tenantId: EntityId;
  personaId: EntityId;
  @doc("The stored files the patch was prepared against.")
  @maxItems(100)
  expectedFiles: StoredFile[];

  @doc("The persona's whole file set after the patch.")
  @maxItems(100)
  files: StoredFile[];

  now: int64;
}

model DeletePersonaInput {
  tenantId: EntityId;
  personaId: EntityId;
}

model StoredToolNoActiveVersion is ToolNoActiveVersion;

model StoredToolActiveVersion is ToolActiveVersion;

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union StoredTool {
  NoActiveVersion: StoredToolNoActiveVersion,
  ActiveVersion: StoredToolActiveVersion,
}

model StoredToolVersionPending {
  state: "Pending";
  toolVersion: ToolVersionNumber;
  ...ToolVersionCreate;
  uploadExpiresAt: offsetDateTime;
}

model StoredToolVersionReady {
  state: "Ready";
  toolVersion: ToolVersionNumber;
  ...ToolVersionCreate;
}

model StoredToolVersionRefused {
  state: "Refused";
  toolVersion: ToolVersionNumber;
  detail: Detail;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union StoredToolVersion {
  Pending: StoredToolVersionPending,
  Ready: StoredToolVersionReady,
  Refused: StoredToolVersionRefused,
}

model CreateToolInput {
  tenantId: EntityId;
  tool: ToolCreate;
  uploadExpiresAt: offsetDateTime;
  now: int64;
}

model ListToolsInput {
  tenantId: EntityId;
  ...ListWindow<ToolListOrder>;
  @maxItems(20) labels: HostLabel[];
  @maxItems(20) tags: SessionTag[];
}

model GetToolInput {
  tenantId: EntityId;
  toolId: EntityId;
}

model PatchToolInput {
  tenantId: EntityId;
  toolId: EntityId;
  updatedAt: int64;
  patch: ToolPatch;
  now: int64;
}

model CreateToolVersionInput {
  tenantId: EntityId;
  toolId: EntityId;
  ...ToolVersionCreate;
  uploadExpiresAt: offsetDateTime;
  now: int64;
}

model ListToolVersionsInput {
  tenantId: EntityId;
  toolId: EntityId;
  ...ListWindow<ToolVersionListOrder>;
}

@doc("One bucket event. The tenant reads the object, verifies it and writes the terminal state.")
model LandToolVersionInput {
  tenantId: EntityId;
  toolId: EntityId;
  toolVersion: ToolVersionNumber;
  digest: Sha256Digest;
}

model OpenInput {
  tenantId: EntityId;
  now: int64;
}

model SupervisorUpdateInput {
  hostId: EntityId;
  message: Channel.SupervisorUpdateStep | Channel.SupervisorUpdateFailed;
}

model SupervisorUpdatesInput {
  @maxItems(1000) hostIds: EntityId[];
}

model ListSecretSetsInput {
  tenantId: EntityId;
  ...CountedListWindow<SecretSetListOrder>;
}

model GetSecretSetInput {
  tenantId: EntityId;
  secretSetId: EntityId;
}

@doc("The GitHub account a repository token secret acts as, when the set holds one.")
model GitHubUser {
  githubUserId: int64;
  login: ShortText;
}

model CreateSecretSetInput {
  tenantId: EntityId;
  caller: RequestCaller;
  secretSet: SecretSetCreate;
  githubUser: GitHubUser | null;
  now: int64;
}

model UpdateSecretSetInput {
  tenantId: EntityId;
  secretSetId: EntityId;
  change: SecretSetUpdate;
  githubUser: GitHubUser | null;
  now: int64;
}

@doc("A secret set patch, which the tenant Durable Object reads, merges and writes in one transaction, so a concurrent write never loses a member neither names.")
model PatchSecretSetInput {
  tenantId: EntityId;
  secretSetId: EntityId;
  patch: SecretSetPatch;
  githubUser: GitHubUser | null;
  now: int64;
}

model SetSecretMemberInput {
  tenantId: EntityId;
  caller: RequestCaller;
  secretSetId: EntityId;
  member: SecretValue;
  githubUser: GitHubUser | null;
  now: int64;
}

model RemoveSecretMemberInput {
  tenantId: EntityId;
  caller: RequestCaller;
  secretSetId: EntityId;
  name: ShortText;
  now: int64;
}

model DeleteSecretSetInput {
  secretSetId: EntityId;
}

model CreateSecretSetWrite {
  kind: "CreateSecretSet";
  secretSetId: EntityId;
  secretSet: SecretSetCreate;
  githubUser: GitHubUser | null;
}

model RewriteSecretSetWrite {
  kind: "RewriteSecretSet";
  secretSetId: EntityId;
  secretSet: SecretSetCreate;
  githubUser: GitHubUser | null;
}

model DeleteSecretSetWrite {
  kind: "DeleteSecretSet";
  secretSetId: EntityId;
}

model CreatePersonaWrite {
  kind: "CreatePersona";
  persona: PersonaWrite;
}

model UpdatePersonaWrite {
  kind: "UpdatePersona";
  personaId: EntityId;
  persona: PersonaChange;
}

model DeletePersonaWrite {
  kind: "DeletePersona";
  personaId: EntityId;
}

@doc("Creates a trigger that names its persona by name, so it may name a persona the same apply creates.")
model CreateTriggerWrite {
  kind: "CreateTrigger";
  trigger: ConfigTrigger;
  principalId: EntityId;
}

model UpdateTriggerWrite {
  kind: "UpdateTrigger";
  triggerId: EntityId;
  trigger: ConfigTrigger;
  principalId: EntityId;
}

model DeleteTriggerWrite {
  kind: "DeleteTrigger";
  triggerId: EntityId;
}

model SetSessionLifecycleWrite {
  kind: "SetSessionLifecycle";
  timeouts: SessionLifecycleTimeouts;
}

@doc("One write of a config apply, which the tenant Durable Object commits with the others in one transaction.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union ConfigWrite {
  CreateSecretSet: CreateSecretSetWrite,
  RewriteSecretSet: RewriteSecretSetWrite,
  DeleteSecretSet: DeleteSecretSetWrite,
  CreatePersona: CreatePersonaWrite,
  UpdatePersona: UpdatePersonaWrite,
  DeletePersona: DeletePersonaWrite,
  CreateTrigger: CreateTriggerWrite,
  UpdateTrigger: UpdateTriggerWrite,
  DeleteTrigger: DeleteTriggerWrite,
  SetSessionLifecycle: SetSessionLifecycleWrite,
}

model ApplyConfigInput {
  tenantId: EntityId;
  @maxItems(5000) writes: ConfigWrite[];
  now: int64;
}

model ListConnectorsInput {
  tenantId: EntityId;
  now: int64;
  ...CountedListWindow<ConnectorListOrder>;
}

model GetConnectorInput {
  tenantId: EntityId;
  connectorId: EntityId;
  now: int64;
}

model CreateConnectorInput {
  tenantId: EntityId;
  auth: ConnectorAuth;
  name: ShortText;
  url: UrlText;
  now: int64;
}

model RenameConnectorInput {
  tenantId: EntityId;
  connectorId: EntityId;
  updatedAt: int64;
  name: ShortText;
  now: int64;
}

model DeleteConnectorInput {
  connectorId: EntityId;
  updatedAt: int64;
}

model SetStaticTokenInput {
  tenantId: EntityId;
  connectorId: EntityId;
  updatedAt: int64;
  value: Token;
  now: int64;
}

model ClearConnectorCredentialInput {
  tenantId: EntityId;
  connectorId: EntityId;
  updatedAt: int64;
  now: int64;
}

model StartConnectorAuthorizationInput {
  tenantId: EntityId;
  principalId: EntityId;
  connectorId: EntityId;
  updatedAt: int64;
  controlPlaneOrigin: UrlText;
  now: int64;
}

@doc("The signed state of a connector authorization, as the callback reads it back.")
model ConnectorStateClaims {
  purpose: "ConnectorAuthorization";
  @minLength(1) tenantId: ShortText;
  @minLength(1) connectorId: ShortText;
  @minLength(1) connectorAuthorizationId: ShortText;
  @minLength(1) principalId: ShortText;
}

model ConnectorCallbackCode {
  kind: "Code";
  code: Token;
  issuer: UrlText | null;
}

model ConnectorCallbackError {
  kind: "Error";
  error: ShortText;
}

model ConnectorCallbackInput {
  claims: ConnectorStateClaims;
  stateHash: Token;
  callback: ConnectorCallbackCode | ConnectorCallbackError;
  initiatorIsOwner: boolean;
  now: int64;
}

model ServeConnectorTokenInput {
  turnId: EntityId;
  connectorId: EntityId;
  now: int64;
}

model UnknownConnectorsInput {
  @maxItems(1000) connectorIds: EntityId[];
}

model NewOpenRouterAuthorization {
  secretSetId: EntityId;
  controlPlaneOrigin: UrlText;
}

model StartOpenRouterAuthorizationInput {
  tenantId: EntityId;
  principalId: EntityId;
  input: NewOpenRouterAuthorization;
  now: int64;
}

model GetOpenRouterAuthorizationInput {
  tenantId: EntityId;
  principalId: EntityId;
  openRouterAuthorizationId: EntityId;
}

model OpenRouterCallbackCode {
  kind: "Code";
  code: Token;
}

model OpenRouterCallbackNoCode {
  kind: "NoCode";
}

model OpenRouterCallbackInput {
  tenantId: EntityId;
  openRouterAuthorizationId: EntityId;
  callback: OpenRouterCallbackCode | OpenRouterCallbackNoCode;
  now: int64;
}

model OpenRouterAuthorizationDeadline {
  openRouterAuthorizationId: EntityId;
  at: int64;
}

model OpenRouterAuthorizationDeadlineReachedInput {
  deadline: OpenRouterAuthorizationDeadline;
}

model OpenRouterSecretSetsInput {}

model StartMistralSignInInput {
  tenantId: EntityId;
  principalId: EntityId;
  input: MistralSignInStart;
  now: int64;
}

model GetMistralSignInInput {
  tenantId: EntityId;
  principalId: EntityId;
  mistralSignInId: EntityId;
  now: int64;
}

@doc("A host as the control plane stores it, without its supervisor update reports and protocol ranges.")
model HostRecord {
  ...OmitProperties<HostBase, "supervisorUpdateStep" | "supervisorUpdateFailure" | "channelProtocol" | "guestProtocol">;
}

model NewClaudeSetup {
  principalId: EntityId;
  secretSetId: EntityId;
  harness: ClaudeSetupHarness;
  harnessVersion: ShortText;
  @maxItems(1000) hosts: HostRecord[];
  endpoint: UrlText;
}

model StartClaudeSetupInput {
  tenantId: EntityId;
  input: NewClaudeSetup;
  now: int64;
}

model GetClaudeSetupInput {
  tenantId: EntityId;
  claudeSetupId: EntityId;
  now: int64;
}

model ListClaudeSetupsInput {
  tenantId: EntityId;
  secretSetId: EntityId;
  now: int64;
  ...ListWindow<TimestampListOrder>;
  harness?: ClaudeSetupHarness;
}

model SubmitClaudeSetupCodeInput {
  tenantId: EntityId;
  claudeSetupId: EntityId;
  code: Token;
  now: int64;
}

model WriteClaudeSetupTokenInput {
  tenantId: EntityId;
  claudeSetupId: EntityId;
  credential: Token;
  token: Token;
  tokenExpiresAt?: ShortText;
  now: int64;
}

model ClaudeSetupDeadline {
  claudeSetupId: EntityId;
  at: int64;
}

model ClaudeSetupDeadlineReachedInput {
  tenantId: EntityId;
  deadline: ClaudeSetupDeadline;
}

model StoredClaudeSetupOffer {
  type: "ClaudeSetupBoxOffer";
  claudeSetupId: EntityId;
  boxId: EntityId;
}

model StoredClaudeSetupCode {
  type: "ClaudeSetupBoxCode";
  claudeSetupId: EntityId;
  boxId: EntityId;
}

model PrepareClaudeSetupInput {
  tenantId: EntityId;
  stored: StoredClaudeSetupOffer | StoredClaudeSetupCode;
  hostId: EntityId;
  now: int64;
}

model ListPrebuildsInput {
  tenantId: EntityId;
  repository: ShortText | null;
  ...ListWindow<TimestampListOrder>;
  state?: PrebuildState;
}

model GetPrebuildInput {
  tenantId: EntityId;
  prebuildId: EntityId;
}

model RecordPrebuildBuildingInput {
  tenantId: EntityId;
  prebuildId: EntityId;
  now: int64;
}

model PrebuildDeadline {
  prebuildId: EntityId;
  at: int64;
}

model PrebuildDispatchDue {
  name: "PrebuildDispatch";
  deadline: PrebuildDeadline;
}

model PrebuildBuildDue {
  name: "PrebuildBuild";
  deadline: PrebuildDeadline;
}

model PrebuildDeadlineReachedInput {
  tenantId: EntityId;
  due: PrebuildDispatchDue | PrebuildBuildDue;
  @minValue(0) retries: int32;
}

model RepositoryRef {
  owner: ShortText;
  name: ShortText;
}

model NewSession {
  principalId: EntityId;
  startedBy: SessionStartedBy;
  @maxItems(1000) hosts: HostRecord[];
  harness: Harness;
  harnessVersion: ShortText;
  endpoint: UrlText;
  start: SessionStart;
}

@doc("""
  Onboards a repository after the Worker's onboarding check passed. In one transaction the tenant
  Durable Object checks the secret sets against the tenant's maxSecretSets, stores the
  configuration Pending, writes its key read started by Onboarding and arms the alarm.
  """)
model CreatePrebuildConfigurationInput {
  tenantId: EntityId;

  @doc("The canonical repository URL.")
  repository: RepositoryUrl;

  @doc("The branch the check read: the requested one, or the default branch when the request left it out.")
  branch: ShortText;

  secretSetIds: PrebuildSecretSetIds;
  automaticBuilds: boolean;
  rebuildOnBaseImageChange: boolean;

  @doc("The Owner who onboards the repository.")
  principalId: EntityId;

  now: int64;
}

model ListPrebuildConfigurationsInput {
  tenantId: EntityId;

  @doc("The canonical repository URL to keep; null lists every configuration.")
  repository: RepositoryUrl | null;

  ...CountedListWindow<PrebuildConfigurationListOrder>;
}

model GetPrebuildConfigurationInput {
  tenantId: EntityId;
  prebuildConfigurationId: EntityId;
}

@doc("A configuration patch, which the tenant Durable Object reads, merges and writes in one transaction. The Worker checked a changed branch exists.")
model UpdatePrebuildConfigurationInput {
  tenantId: EntityId;
  prebuildConfigurationId: EntityId;
  patch: PrebuildConfigurationPatch;
  now: int64;
}

@doc("Attaches one secret set at the end of the configuration's list, in one transaction. An attached set stays where it is and nothing changes, also when the list is at or over the tenant's maxSecretSets.")
model AttachPrebuildConfigurationSecretSetInput {
  tenantId: EntityId;
  prebuildConfigurationId: EntityId;
  secretSetId: EntityId;
  now: int64;
}

@doc("Detaches one secret set from the configuration, in one transaction. A set that is not attached changes nothing.")
model DetachPrebuildConfigurationSecretSetInput {
  tenantId: EntityId;
  prebuildConfigurationId: EntityId;
  secretSetId: EntityId;
  now: int64;
}

@doc("""
  Active resets the failure run, sets Active and writes a key read started by the Owner, in one
  transaction. Inactive stops a running build, deletes that unfinished prebuild and the waiting key
  read, and keeps the newest Done prebuild.
  """)
model SetPrebuildConfigurationStatusInput {
  tenantId: EntityId;
  prebuildConfigurationId: EntityId;
  status: PrebuildConfigurationStatusChoice;

  @doc("The Owner who sets the status.")
  principalId: EntityId;

  now: int64;
}

@doc("Stops a running build and deletes the configuration, its prebuilds, its failure records and its key read in one transaction, and queues the layers for deletion.")
model DeletePrebuildConfigurationInput {
  tenantId: EntityId;
  prebuildConfigurationId: EntityId;
  now: int64;
}

model GetPrebuildSettingsInput {
  tenantId: EntityId;
}

@doc("A settings patch: the tenant Durable Object merges it with the current values and writes all three.")
model UpdatePrebuildSettingsInput {
  tenantId: EntityId;
  patch: PrebuildSettingsPatch;
  now: int64;
}

@doc("""
  A push to a branch of a repository, as one cheap call from the push webhook. When the repository's
  configuration builds from that branch, has automatic builds on and is not Inactive or Failed, the
  tenant Durable Object writes or replaces its key read started by Merge and arms the alarm. A
  duplicate delivery replaces the read with the same content.
  """)
model PrebuildPushedInput {
  tenantId: EntityId;

  @doc("The canonical repository URL.")
  repository: RepositoryUrl;

  branch: ShortText;
  deliveryId: TriggerDeliveryId;
  now: int64;
}

@doc("""
  A release brought a base image. A tenant with a configuration records the Amd64 base and writes
  its hold, drops every base past the newest keptBaseImages with their holds, and writes key reads
  started by BaseImageRelease for configurations with rebuildOnBaseImageChange on in Active,
  Pending or Failing. A tenant without a configuration writes nothing.
  """)
model BaseImageReleasedInput {
  tenantId: EntityId;
  @minLength(1) releaseVersion: ShortText;
  baseImage: ReleaseBaseImage;
  now: int64;
}

model GetPrebuildFailureInput {
  tenantId: EntityId;
  prebuildId: EntityId;
}

model RepositoryReadTokenInput {
  tenantId: EntityId;
  personaId: EntityId;
  repository: RepositoryRef;
  now: int64;
  @TypeSpec.JsonSchema.maxProperties(64) permissions: Record<"read" | "write">;
}

model StartSessionInput {
  tenantId: EntityId;
  input: NewSession;
  now: int64;
}

model IssueOfSession {
  ...OmitProperties<SessionIssue, "sessionId">;
}

model StartSessionFromIssueInput {
  tenantId: EntityId;
  input: NewSession;
  issue: IssueOfSession;
  now: int64;
}

model SendTurnInput {
  tenantId: EntityId;
  sessionId: EntityId;
  send: TurnSend;
  @maxItems(1000) hosts: HostRecord[];
  now: int64;

  @doc("The authenticated person or turn that requested the send.")
  caller: RequestCaller;
}

model StopSessionInput {
  tenantId: EntityId;
  sessionId: EntityId;
  cancelledBy: ShortText | null;
  now: int64;
}

model ArchiveSessionInput {
  tenantId: EntityId;
  sessionId: EntityId;
  now: int64;
}

model ArchiveBulkSessionsInput {
  tenantId: EntityId;
  ...BulkSessionIds;
  now: int64;
}

model GetBulkSessionsInput {
  tenantId: EntityId;
  ...BulkSessionIds;
}

model SetSessionTagsInput {
  tenantId: EntityId;
  sessionId: EntityId;
  ...SessionTags;
  now: int64;
}

@doc("Replaces tags for single-session and batch requests, checking each session's state in the same transaction that writes its tags.")
model SetBulkSessionTagsInput {
  tenantId: EntityId;
  ...BulkSessionIds;
  ...SessionTags;
  now: int64;
}

@doc("A tag patch, which the tenant Durable Object reads, merges and writes in one transaction.")
model PatchSessionTagsInput {
  tenantId: EntityId;
  sessionId: EntityId;
  patch: SessionTagsPatch;
  now: int64;
}

model PatchSessionInput {
  tenantId: EntityId;
  sessionId: EntityId;
  patch: SessionPatch;
}

model DeleteSessionInput {
  tenantId: EntityId;
  sessionId: EntityId;
}

model GetSessionInput {
  tenantId: EntityId;
  sessionId: EntityId;
}

model SessionFilter {
  state?: SessionState;
  hostId?: EntityId;
  lastTurnBefore?: int64;
  @doc("Keep only the sessions that carry every tag named.")
  @maxItems(16)
  tags?: SessionTag[];

  @doc("Keep only the sessions this trigger started.")
  triggerId?: EntityId;

  @doc("Keep only the sessions of this persona.")
  personaId?: EntityId;

  @doc("Keep only the sessions that run this harness.")
  harness?: Harness;

  ...PickProperties<ListWindow<SessionListOrder>, "search">;

  @minValue(1)
  @maxValue(50)
  limit: int32;

  @doc("Start after this page cursor in the list's order.")
  after?: SessionPageCursor;

  @doc("The order of the list; UpdatedDescending when left out.")
  order?: SessionListOrder;
}

model ListSessionsInput {
  tenantId: EntityId;
  filter: SessionFilter;
}

model ListTurnsInput {
  tenantId: EntityId;
  sessionId: EntityId;
  ...ListWindow<TimestampListOrder>;
  state?: TurnState;
}

model GetTurnInput {
  tenantId: EntityId;
  turnId: EntityId;
}

model SteerTurnInput {
  tenantId: EntityId;
  turnId: EntityId;
  steer: SteerCreate;
  now: int64;
}

model ListSteersInput {
  tenantId: EntityId;
  turnId: EntityId;
  ...ListWindow<CreatedListOrder>;
  state?: SteerState;
}

model CancelTurnInput {
  tenantId: EntityId;
  turnId: EntityId;
  cancelledBy: ShortText;
  now: int64;
}

@doc("A start refusal the Worker decided before calling the tenant to start the session.")
model RecordStartRefusalInput {
  tenantId: EntityId;
  ...OmitProperties<StartRefusedEvent, "event" | "eventId" | "tenantId" | "createdAt" | "operation" | "crewTags">;

  @doc("The tags requested for the session before the tenant adds inherited crew tags.")
  @maxItems(16)
  requestedTags: SessionTag[];
  now: int64;
}

model StartRefusalRecorded {
  kind: "Recorded";
}

@doc("The tenant records the refusal with the resolved tags, or returns TagsOverLimit without appending an event.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union RecordStartRefusalResult {
  Recorded: StartRefusalRecorded,
  TagsOverLimit: SessionTagsOverLimit,
}

model RecordStartRefusalRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "recordStartRefusal";
  input: RecordStartRefusalInput;
}

@doc("A turn send refusal the Worker asks the tenant to record.")
model RecordSendRefusalInput {
  tenantId: EntityId;
  ...PickProperties<StartRefusedEvent, "refusal" | "caller">;

  @doc("The target session whose persona, model and tags the tenant reads for the refusal.")
  sessionId: EntityId;
  now: int64;
}

@doc("The tenant records the refusal using the target session or returns NotFound without appending an event.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union RecordSendRefusalResult {
  Recorded: StartRefusalRecorded,
  NotFound: SessionNotFound,
}

model RecordSendRefusalRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "recordSendRefusal";
  input: RecordSendRefusalInput;
}

model ListEventsInput {
  tenantId: EntityId;

  @doc("The id after which the page starts; null starts at the current end of the log.")
  afterEventId: Sequence | null;

  @doc("The event types to keep; an empty list keeps every type.")
  @maxItems(100) events: TenantEventType[];

  @doc("The session whose events to keep; null keeps every session's.")
  sessionId: EntityId | null;

  @doc("The trigger whose events to keep; null keeps every trigger's.")
  triggerId: EntityId | null;
}

@doc("The event subscription to check before accepting a WebSocket upgrade.")
model FollowEventsInput {
  ...ListEventsInput;

  @doc("Whether the socket opts in to transcript follows and event cursor frames.")
  transcripts: boolean;
}

model ListWebhookEndpointsInput {
  tenantId: EntityId;
  ...ListWindow<CreatedListOrder>;
  event?: TenantEventType;
}

model CreateWebhookEndpointInput {
  tenantId: EntityId;
  endpoint: WebhookEndpointCreate;
  now: int64;
}

model GetWebhookEndpointInput {
  tenantId: EntityId;
  webhookEndpointId: EntityId;
}

model DeleteWebhookEndpointInput {
  tenantId: EntityId;
  webhookEndpointId: EntityId;
}

model SetWebhookEndpointStatusInput {
  tenantId: EntityId;
  webhookEndpointId: EntityId;
  status: WebhookDeliveryStatus;
}

model ListPushSubscriptionsInput {
  tenantId: EntityId;
  principalId: EntityId;
  ...ListWindow<CreatedListOrder>;
  event?: TenantEventType;
}

model CreatePushSubscriptionInput {
  tenantId: EntityId;
  principalId: EntityId;
  subscription: PushSubscriptionCreate;
  now: int64;
}

model DeletePushSubscriptionInput {
  tenantId: EntityId;
  principalId: EntityId;
  pushSubscriptionId: EntityId;
}

model ForgetPushSubscriptionInput {
  tenantId: EntityId;
  pushSubscriptionId: EntityId;
}

model PushTargetInput {
  tenantId: EntityId;
  pushSubscriptionId: EntityId;
}

model CreateSubscriptionInput {
  tenantId: EntityId;
  subscription: SubscriptionCreate;
  now: int64;
}

model SubscriptionFilter {
  sessionId?: EntityId;
  state?: SubscriptionState;
  crewId?: EntityId;
}

model ListSubscriptionsInput {
  tenantId: EntityId;
  filter: SubscriptionFilter;
  ...ListWindow<TimestampListOrder>;
}

model GetSubscriptionInput {
  tenantId: EntityId;
  subscriptionId: EntityId;
}

model PauseSubscriptionInput {
  tenantId: EntityId;
  subscriptionId: EntityId;
  ...SubscriptionPause;
  now: int64;

  @doc("The person or turn that pauses it. A turn of the subscription's own session asks a question, which records QuestionAsked.")
  caller: RequestCaller;
}

model ResumeSubscriptionInput {
  tenantId: EntityId;
  subscriptionId: EntityId;
  now: int64;
}

model DeleteSubscriptionInput {
  tenantId: EntityId;
  subscriptionId: EntityId;
  now: int64;
}

model CompleteSubscriptionInput {
  tenantId: EntityId;
  subscriptionId: EntityId;
  now: int64;
}

model ReadSubscriptionSettingsInput {
  tenantId: EntityId;
}

model SetSubscriptionSettingsInput {
  tenantId: EntityId;
  settings: SubscriptionSettings;
}

model SetSmartSubscriptionInput {
  tenantId: EntityId;
  sessionId: EntityId;

  @doc("The session whose turn makes the call.")
  foremanSessionId: EntityId;

  ...SmartSubscriptionSet;
  now: int64;
}

model CreateTriggerInput {
  tenantId: EntityId;
  trigger: TriggerCreate;

  @doc("The Owner who creates the trigger, whom its sessions run as, or the turn's principal for a trigger targeting the turn's own session.")
  principalId: EntityId;

  now: int64;
}

model ListTriggersInput {
  tenantId: EntityId;
  ...CountedListWindow<TriggerListOrder>;
  personaId?: EntityId;
  sessionId?: EntityId;
}

model GetTriggerInput {
  tenantId: EntityId;
  triggerId: EntityId;
}

@doc("A trigger patch, which the tenant Durable Object reads, merges and writes in one transaction.")
model UpdateTriggerInput {
  tenantId: EntityId;
  triggerId: EntityId;
  patch: TriggerPatch;

  @doc("The Owner who changes the trigger, whom its sessions run as from now on.")
  principalId: EntityId;

  now: int64;
}

model DeleteTriggerInput {
  tenantId: EntityId;
  triggerId: EntityId;
  now: int64;
}

@doc("The source adapter matched the delivery and filled the prompt from its payload.")
model TriggerFiredMatched {
  kind: "Matched";

  @doc("The repository the event names, such as GitHub's repository.html_url; the session clones it.")
  repository: RepositoryUrl;

  @doc("The trigger's prompt with every placeholder filled from the payload.")
  prompt: Prompt;
}

@doc("The source adapter matched the delivery and refused the start itself, such as for a prompt field the event lacks.")
model TriggerFiredRefused {
  kind: "Refused";
  refusal: TriggerStartRefusal;
}

@doc("""
  One delivery a trigger matched. The tenant Durable Object reads the trigger's persona, model and
  principalId as they are now and starts the session through the path of Sessions_start, with a
  TriggerOrigin as its startedBy, at most once per triggerId and deliveryId. A targeted trigger
  instead sends its session the turn through the path of Turns_send and deletes itself in the
  transaction that commits the send. It appends TriggerStartRefused when the adapter, the start or
  the send refuses the delivery; a refused send of a session that is gone also deletes the trigger.
  """)
model TriggerFiredInput {
  tenantId: EntityId;
  triggerId: EntityId;
  deliveryId: TriggerDeliveryId;
  fired: TriggerFiredMatched | TriggerFiredRefused;
  now: int64;
}

@doc("The Standard Webhooks headers as received.")
model ConnectorDeliveryHeaders {
  @minLength(1)
  webhookId: ShortText;

  @minLength(1)
  timestamp: ShortText;

  @minLength(1)
  signature: Token;
}

@doc("Verify a connector webhook against its registration, then catch up the connector's work events.")
model ConnectorDeliveredInput {
  tenantId: EntityId;
  connectorId: EntityId;
  @doc("The raw signed body in base64, up to 4,000,000 bytes before encoding.")
  @maxLength(5333336)
  body: string;
  headers: ConnectorDeliveryHeaders;
  now: int64;
}

model GetTurnFailureInput {
  tenantId: EntityId;
  turnId: EntityId;
}

model ListStopFailuresInput {
  tenantId: EntityId;
  sessionId: EntityId;
  ...ListWindow<CreatedListOrder>;
  reason?: StopFailureReason;
}

model ListSnapshotsInput {
  tenantId: EntityId;
  sessionId: EntityId;
  ...ListWindow<TimestampListOrder>;
  turnId?: EntityId;
}

model ListCredentialHandoversInput {
  tenantId: EntityId;
  sessionId: EntityId;
  ...ListWindow<CreatedListOrder>;
  turnId?: EntityId;
}

@doc("The turns one heartbeat reports a cost for, and the host that sent it.")
model ListHandedVariablesInput {
  hostId: EntityId;
  @maxItems(500) turnIds: EntityId[];
}

model GetSnapshotInput {
  tenantId: EntityId;
  snapshotId: EntityId;
}

model TranscriptCursorInput {
  tenantId: EntityId;
  sessionId: EntityId;
  after: int64;
  turnId: EntityId | null;
}

model HostHelloInput {
  tenantId: EntityId;
  hostId: EntityId;
  boxCapacity: int32;
  usage: HostUsage;
  diskFree: HostDiskFree;
  now: int64;
  channelProtocol: int32;
  @maxItems(1000) heldTurnIds: EntityId[];
}

@doc("One host Heartbeat: the tenant stores the report and reconciles the turns, sessions and Claude setups of the host against the held lists in one write.")
model HostHeartbeatInput {
  tenantId: EntityId;
  hostId: EntityId;
  boxCapacity: int32;
  usage: HostUsage;
  diskFree: HostDiskFree;
  reportedHealth: HostReportedHealth;
  reportedHealthDetail?: Detail;
  now: int64;
  channelProtocol: int32;
  @maxItems(1000) heldSessionIds: EntityId[];
  @maxItems(1000) heldClaudeSetupIds: EntityId[];
  @maxItems(1000) heldTurnIds: EntityId[];
}

@doc("""
  A host patch raised the host's memoryOversubscriptionPercent or diskOversubscriptionPercent. The
  tenant Durable Object appends CapacityAvailable when a refused send waits for room, then offers the
  waiting turns and setup boxes on the host, reading the host's current percentages right before
  it decides and reserves.
  """)
model HostAdmissionRaisedInput {
  tenantId: EntityId;
  hostId: EntityId;
  now: int64;
}

@doc("The host channel heard nothing from the host for heartbeatDeadlineSeconds after its last Hello or Heartbeat. The tenant Durable Object marks the host absent and keeps heardAt as its last report.")
model HostGoneInput {
  tenantId: EntityId;
  hostId: EntityId;
  heardAt: offsetDateTime;
}

model ForgetHostUsageInput {
  hostId: EntityId;
  hostName: DisplayName;
}

model RunningTurnsByHostInput {}

model ListHostUsageInput {
  tenantId: EntityId;
  ...ListWindow<TimestampListOrder>;
}

model ReadUsageInput {
  tenantId: EntityId;
}

model ReadLimitsInput {
  tenantId: EntityId;
}

model SetLimitsInput {
  tenantId: EntityId;
  limits: TenantLimitsSet;
  now: int64;
}

@doc("A call that a session's box sent for a turn. It counts for the turn's session, and a refused write wakes the turn.")
model AdmitTurn {
  kind: "Turn";
  turnId: EntityId;
}

@doc("Who sent a request that asks for admission. A host is counted in its own channel.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union AdmitSender {
  Turn: AdmitTurn,
  Device: DeviceClient,
  SignIn: SignInClient,
  Webhook: WebhookClient,
}

@doc("Which spent usage budgets refuse a request.")
enum AdmitBudgets {
  @doc("Every budget. For a route that is no GET.")
  All: "All",

  @doc("Every budget but Writes and RowsWritten. For a GET.")
  Reading: "Reading",

  @doc("None. For a request that reads the usage, or reads or changes the limits.")
  None: "None",
}

@doc("One request, charged after its sender is known and before any of its work starts.")
model AdmitInput {
  tenantId: EntityId;
  sender: AdmitSender;

  @doc("The method and path without its ids, or the webhook event.")
  call: ShortText;

  kind: RateLimitKind;
  budgets: AdmitBudgets;
  now: int64;
}

@doc("A host passed the soft value of its frames.")
model RecordSoftLimitPassInput {
  tenantId: EntityId;
  pass: SoftLimitPass;
  now: int64;
}

model ReadSessionLifecycleInput {
  tenantId: EntityId;
}

model SetSessionLifecycleInput {
  tenantId: EntityId;
  timeouts: SessionLifecycleTimeouts;
  now: int64;
}

model DeferredOffersInput {
  tenantId: EntityId;
  hostId: EntityId;
}

model TurnMetricDimensionsInput {
  @maxItems(1000) turnIds: EntityId[];
}

@doc("The most memory in MiB that was in use in the box of one turn, from its turn.memory.used point.")
model TurnMemory {
  turnId: EntityId;
  @minValue(1) usedMib: int32;
}

@doc("The memory of the turns one Heartbeat of the host reported. The tenant drops the number of a turn that is gone or never ran on the host.")
model RecordTurnMemoryInput {
  hostId: EntityId;
  @maxItems(500) turns: TurnMemory[];
}

enum TurnMemoryDimension {
  PersonaId: "personaId",
  PersonaName: "personaName",
  Repository: "repository",
}

@doc("Keeps the turns whose dimension holds one of the values.")
model TurnMemoryFilter {
  dimension: TurnMemoryDimension;
  @maxItems(32) values: Summary[];
}

@doc("The turns created from `from` up to `to`, in epoch milliseconds, that reported their memory and match every filter.")
model TurnMemorySelection {
  tenantId: EntityId;
  from: int64;
  to: int64;
  @maxItems(3) filter: TurnMemoryFilter[];
}

model GroupTurnMemoryInput {
  ...TurnMemorySelection;

  @doc("The length of a bucket in milliseconds. The buckets start at `from`.")
  @minValue(1)
  bucketMs: int64;

  @maxItems(3) groupBy: TurnMemoryDimension[];
}

@doc("The place of a turn in a listTurnMemory order.")
model TurnMemoryPosition {
  turnId: EntityId;
  createdAt: int64;
  usedMib: int32;
}

model ListTurnMemoryInput {
  ...TurnMemorySelection;
  sessionId?: EntityId;
  order: MetricTurnOrder;

  @minValue(1)
  @maxValue(200)
  limit: int32;

  @doc("The last turn of the previous page.")
  after?: TurnMemoryPosition;
}

model PrepareOfferInput {
  tenantId: EntityId;
  turnId: EntityId;
  hostId: EntityId;
  now: int64;
}

@doc("A host message as the control plane forwards it to the tenant that owns the session it names.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union ForwardedHostMessage {
  TurnImageFetching: Channel.TurnImageFetching,
  TurnClaim: Channel.TurnClaim,
  TurnRepositoryReady: Channel.TurnRepositoryReady,
  TurnLines: Channel.TurnLines,
  TurnComplete: Channel.TurnComplete,
  TurnRepositoryCloneFailed: Channel.TurnRepositoryCloneFailed,
  TurnFailed: Channel.TurnFailed,
  TurnSteerDelivered: Channel.TurnSteerDelivered,
  RestoreChunks: Channel.RestoreChunks,
  SnapshotDone: Channel.SnapshotDone,
  SnapshotFailed: Channel.SnapshotFailed,
  BoxGone: Channel.BoxGone,
  BoxSuspended: Channel.BoxSuspended,
  SuspendedDiskEvicted: Channel.SuspendedDiskEvicted,
  BoxTeardownFailed: Channel.BoxTeardownFailed,
  ClaudeSetupBoxUrl: Channel.ClaudeSetupBoxUrl,
  ClaudeSetupBoxFailed: Channel.ClaudeSetupBoxFailed,
}

model HostMessageInput {
  tenantId: EntityId;
  hostId: EntityId;
  message: ForwardedHostMessage;
}

model TurnDeadline {
  turnId: EntityId;
  at: int64;
}

enum SessionDeadlineName {
  FirstLine: "FirstLine",
  Total: "Total",
  Snapshot: "Snapshot",
  SnapshotAnswer: "SnapshotAnswer",
  Teardown: "Teardown",
  TeardownAnswer: "TeardownAnswer",
  HostOffline: "HostOffline",
}

model SessionDueDeadline {
  name: SessionDeadlineName;
  deadline: TurnDeadline;
}

model DeadlineReachedInput {
  tenantId: EntityId;
  due: SessionDueDeadline;
  @minValue(0) retries: int32;
}

model ListPersonasRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listPersonas";
  input: ListPersonasInput;
}

model GetPersonaRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getPersona";
  input: GetPersonaInput;
}

model ReadPersonaSecretKeysRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "readPersonaSecretKeys";
  input: ReadPersonaSecretKeysInput;
}

model ReadSecretSetKeysRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "readSecretSetKeys";
  input: ReadSecretSetKeysInput;
}

model CreatePersonaRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "createPersona";
  input: CreatePersonaInput;
}

model UpdatePersonaRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "updatePersona";
  input: UpdatePersonaInput;
}

model PatchPersonaRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "patchPersona";
  input: PatchPersonaInput;
}

model PatchPersonaFilesRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "patchPersonaFiles";
  input: PatchPersonaFilesInput;
}

model DeletePersonaRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deletePersona";
  input: DeletePersonaInput;
}

model CreateToolRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "createTool";
  input: CreateToolInput;
}

model ListToolsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listTools";
  input: ListToolsInput;
}

model GetToolRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getTool";
  input: GetToolInput;
}

model PatchToolRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "patchTool";
  input: PatchToolInput;
}

model CreateToolVersionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "createToolVersion";
  input: CreateToolVersionInput;
}

model ListToolVersionsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listToolVersions";
  input: ListToolVersionsInput;
}

model LandToolVersionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "landToolVersion";
  input: LandToolVersionInput;
}

model OpenRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "open";
  input: OpenInput;
}

model SupervisorUpdateRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "supervisorUpdate";
  input: SupervisorUpdateInput;
}

model SupervisorUpdatesRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "supervisorUpdates";
  input: SupervisorUpdatesInput;
}

model ListSecretSetsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listSecretSets";
  input: ListSecretSetsInput;
}

model GetSecretSetRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getSecretSet";
  input: GetSecretSetInput;
}

model CreateSecretSetRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "createSecretSet";
  input: CreateSecretSetInput;
}

model UpdateSecretSetRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "updateSecretSet";
  input: UpdateSecretSetInput;
}

model PatchSecretSetRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "patchSecretSet";
  input: PatchSecretSetInput;
}

model SetSecretMemberRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "setSecretMember";
  input: SetSecretMemberInput;
}

model RemoveSecretMemberRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "removeSecretMember";
  input: RemoveSecretMemberInput;
}

model DeleteSecretSetRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deleteSecretSet";
  input: DeleteSecretSetInput;
}

model ApplyConfigRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "applyConfig";
  input: ApplyConfigInput;
}

model ListConnectorsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listConnectors";
  input: ListConnectorsInput;
}

model GetConnectorRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getConnector";
  input: GetConnectorInput;
}

model CreateConnectorRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "createConnector";
  input: CreateConnectorInput;
}

model RenameConnectorRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "renameConnector";
  input: RenameConnectorInput;
}

model DeleteConnectorRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deleteConnector";
  input: DeleteConnectorInput;
}

model SetStaticTokenRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "setStaticToken";
  input: SetStaticTokenInput;
}

model ClearConnectorCredentialRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "clearConnectorCredential";
  input: ClearConnectorCredentialInput;
}

model StartConnectorAuthorizationRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "startConnectorAuthorization";
  input: StartConnectorAuthorizationInput;
}

model ConnectorCallbackRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "connectorCallback";
  input: ConnectorCallbackInput;
}

model ServeConnectorTokenRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "serveConnectorToken";
  input: ServeConnectorTokenInput;
}

model UnknownConnectorsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "unknownConnectors";
  input: UnknownConnectorsInput;
}

model StartOpenRouterAuthorizationRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "startOpenRouterAuthorization";
  input: StartOpenRouterAuthorizationInput;
}

model GetOpenRouterAuthorizationRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getOpenRouterAuthorization";
  input: GetOpenRouterAuthorizationInput;
}

model OpenRouterCallbackRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "openRouterCallback";
  input: OpenRouterCallbackInput;
}

model OpenRouterAuthorizationDeadlineReachedRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "openRouterAuthorizationDeadlineReached";
  input: OpenRouterAuthorizationDeadlineReachedInput;
}

model OpenRouterSecretSetsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "openRouterSecretSets";
  input: OpenRouterSecretSetsInput;
}

model StartMistralSignInRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "startMistralSignIn";
  input: StartMistralSignInInput;
}

model GetMistralSignInRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getMistralSignIn";
  input: GetMistralSignInInput;
}

model StartClaudeSetupRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "startClaudeSetup";
  input: StartClaudeSetupInput;
}

model GetClaudeSetupRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getClaudeSetup";
  input: GetClaudeSetupInput;
}

model ListClaudeSetupsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listClaudeSetups";
  input: ListClaudeSetupsInput;
}

model SubmitClaudeSetupCodeRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "submitClaudeSetupCode";
  input: SubmitClaudeSetupCodeInput;
}

model WriteClaudeSetupTokenRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "writeClaudeSetupToken";
  input: WriteClaudeSetupTokenInput;
}

model ClaudeSetupDeadlineReachedRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "claudeSetupDeadlineReached";
  input: ClaudeSetupDeadlineReachedInput;
}

model PrepareClaudeSetupRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "prepareClaudeSetup";
  input: PrepareClaudeSetupInput;
}

model ListPrebuildsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listPrebuilds";
  input: ListPrebuildsInput;
}

model GetPrebuildRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getPrebuild";
  input: GetPrebuildInput;
}

model RecordPrebuildBuildingRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "recordPrebuildBuilding";
  input: RecordPrebuildBuildingInput;
}

model PrebuildDeadlineReachedRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "prebuildDeadlineReached";
  input: PrebuildDeadlineReachedInput;
}

model CreatePrebuildConfigurationRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "createPrebuildConfiguration";
  input: CreatePrebuildConfigurationInput;
}

model ListPrebuildConfigurationsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listPrebuildConfigurations";
  input: ListPrebuildConfigurationsInput;
}

model GetPrebuildConfigurationRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getPrebuildConfiguration";
  input: GetPrebuildConfigurationInput;
}

model UpdatePrebuildConfigurationRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "updatePrebuildConfiguration";
  input: UpdatePrebuildConfigurationInput;
}

model AttachPrebuildConfigurationSecretSetRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "attachPrebuildConfigurationSecretSet";
  input: AttachPrebuildConfigurationSecretSetInput;
}

model DetachPrebuildConfigurationSecretSetRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "detachPrebuildConfigurationSecretSet";
  input: DetachPrebuildConfigurationSecretSetInput;
}

model SetPrebuildConfigurationStatusRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "setPrebuildConfigurationStatus";
  input: SetPrebuildConfigurationStatusInput;
}

model DeletePrebuildConfigurationRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deletePrebuildConfiguration";
  input: DeletePrebuildConfigurationInput;
}

model GetPrebuildSettingsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getPrebuildSettings";
  input: GetPrebuildSettingsInput;
}

model UpdatePrebuildSettingsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "updatePrebuildSettings";
  input: UpdatePrebuildSettingsInput;
}

model PrebuildPushedRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "prebuildPushed";
  input: PrebuildPushedInput;
}

model BaseImageReleasedRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "baseImageReleased";
  input: BaseImageReleasedInput;
}

model GetPrebuildFailureRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getPrebuildFailure";
  input: GetPrebuildFailureInput;
}

model RepositoryReadTokenRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "repositoryReadToken";
  input: RepositoryReadTokenInput;
}

model StartSessionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "startSession";
  input: StartSessionInput;
}

model StartSessionFromIssueRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "startSessionFromIssue";
  input: StartSessionFromIssueInput;
}

model SendTurnRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "sendTurn";
  input: SendTurnInput;
}

model StopSessionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "stopSession";
  input: StopSessionInput;
}

model ArchiveSessionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "archiveSession";
  input: ArchiveSessionInput;
}

model ArchiveBulkSessionsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "archiveBulkSessions";
  input: ArchiveBulkSessionsInput;
}

model GetBulkSessionsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getBulkSessions";
  input: GetBulkSessionsInput;
}

model SetSessionTagsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "setSessionTags";
  input: SetSessionTagsInput;
}

model SetBulkSessionTagsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "setBulkSessionTags";
  input: SetBulkSessionTagsInput;
}

model PatchSessionTagsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "patchSessionTags";
  input: PatchSessionTagsInput;
}

model PatchSessionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "patchSession";
  input: PatchSessionInput;
}

model DeleteSessionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deleteSession";
  input: DeleteSessionInput;
}

model GetSessionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getSession";
  input: GetSessionInput;
}

model ListSessionsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listSessions";
  input: ListSessionsInput;
}

model ListTurnsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listTurns";
  input: ListTurnsInput;
}

model GetTurnRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getTurn";
  input: GetTurnInput;
}

model CancelTurnRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "cancelTurn";
  input: CancelTurnInput;
}

model SteerTurnRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "steerTurn";
  input: SteerTurnInput;
}

model ListSteersRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listSteers";
  input: ListSteersInput;
}

model ListEventsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listEvents";
  input: ListEventsInput;
}

model FollowEventsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "followEvents";
  input: FollowEventsInput;
}

model ListWebhookEndpointsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listWebhookEndpoints";
  input: ListWebhookEndpointsInput;
}

model CreateWebhookEndpointRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "createWebhookEndpoint";
  input: CreateWebhookEndpointInput;
}

model GetWebhookEndpointRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getWebhookEndpoint";
  input: GetWebhookEndpointInput;
}

model DeleteWebhookEndpointRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deleteWebhookEndpoint";
  input: DeleteWebhookEndpointInput;
}

model SetWebhookEndpointStatusRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "setWebhookEndpointStatus";
  input: SetWebhookEndpointStatusInput;
}

model ListPushSubscriptionsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listPushSubscriptions";
  input: ListPushSubscriptionsInput;
}

model CreatePushSubscriptionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "createPushSubscription";
  input: CreatePushSubscriptionInput;
}

model DeletePushSubscriptionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deletePushSubscription";
  input: DeletePushSubscriptionInput;
}

model ForgetPushSubscriptionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "forgetPushSubscription";
  input: ForgetPushSubscriptionInput;
}

model PushTargetRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "pushTarget";
  input: PushTargetInput;
}

model CreateSubscriptionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "createSubscription";
  input: CreateSubscriptionInput;
}

model ListSubscriptionsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listSubscriptions";
  input: ListSubscriptionsInput;
}

model GetSubscriptionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getSubscription";
  input: GetSubscriptionInput;
}

model PauseSubscriptionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "pauseSubscription";
  input: PauseSubscriptionInput;
}

model ResumeSubscriptionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "resumeSubscription";
  input: ResumeSubscriptionInput;
}

model DeleteSubscriptionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deleteSubscription";
  input: DeleteSubscriptionInput;
}

model CompleteSubscriptionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "completeSubscription";
  input: CompleteSubscriptionInput;
}

model ReadSubscriptionSettingsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "readSubscriptionSettings";
  input: ReadSubscriptionSettingsInput;
}

model SetSubscriptionSettingsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "setSubscriptionSettings";
  input: SetSubscriptionSettingsInput;
}

model SetSmartSubscriptionRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "setSmartSubscription";
  input: SetSmartSubscriptionInput;
}

model CreateTriggerRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "createTrigger";
  input: CreateTriggerInput;
}

model ListTriggersRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listTriggers";
  input: ListTriggersInput;
}

model GetTriggerRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getTrigger";
  input: GetTriggerInput;
}

model UpdateTriggerRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "updateTrigger";
  input: UpdateTriggerInput;
}

model DeleteTriggerRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deleteTrigger";
  input: DeleteTriggerInput;
}

model TriggerFiredRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "triggerFired";
  input: TriggerFiredInput;
}

model ConnectorDeliveredRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "connectorDelivered";
  input: ConnectorDeliveredInput;
}

model GetTurnFailureRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getTurnFailure";
  input: GetTurnFailureInput;
}

model ListStopFailuresRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listStopFailures";
  input: ListStopFailuresInput;
}

model ListSnapshotsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listSnapshots";
  input: ListSnapshotsInput;
}

model ListCredentialHandoversRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listCredentialHandovers";
  input: ListCredentialHandoversInput;
}

model ListHandedVariablesRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listHandedVariables";
  input: ListHandedVariablesInput;
}

model GetSnapshotRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "getSnapshot";
  input: GetSnapshotInput;
}

model TranscriptCursorRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "transcriptCursor";
  input: TranscriptCursorInput;
}

model HostHelloRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "hostHello";
  input: HostHelloInput;
}

model HostHeartbeatRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "hostHeartbeat";
  input: HostHeartbeatInput;
}

model HostAdmissionRaisedRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "hostAdmissionRaised";
  input: HostAdmissionRaisedInput;
}

model HostGoneRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "hostGone";
  input: HostGoneInput;
}

model ForgetHostUsageRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "forgetHostUsage";
  input: ForgetHostUsageInput;
}

model RunningTurnsByHostRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "runningTurnsByHost";
  input: RunningTurnsByHostInput;
}

model ListHostUsageRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listHostUsage";
  input: ListHostUsageInput;
}

model ReadUsageRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "readUsage";
  input: ReadUsageInput;
}

model ReadLimitsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "readLimits";
  input: ReadLimitsInput;
}

model SetLimitsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "setLimits";
  input: SetLimitsInput;
}

model AdmitRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "admit";
  input: AdmitInput;
}

model RecordSoftLimitPassRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "recordSoftLimitPass";
  input: RecordSoftLimitPassInput;
}

model ReadSessionLifecycleRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "readSessionLifecycle";
  input: ReadSessionLifecycleInput;
}

model SetSessionLifecycleRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "setSessionLifecycle";
  input: SetSessionLifecycleInput;
}

model DeferredOffersRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deferredOffers";
  input: DeferredOffersInput;
}

model TurnMetricDimensionsRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "turnMetricDimensions";
  input: TurnMetricDimensionsInput;
}

model RecordTurnMemoryRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "recordTurnMemory";
  input: RecordTurnMemoryInput;
}

model GroupTurnMemoryRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "groupTurnMemory";
  input: GroupTurnMemoryInput;
}

model ListTurnMemoryRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "listTurnMemory";
  input: ListTurnMemoryInput;
}

model PrepareOfferRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "prepareOffer";
  input: PrepareOfferInput;
}

model HostMessageRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "hostMessage";
  input: HostMessageInput;
}

model DeadlineReachedRequest {
  tenantApiVersion: TenantApiProtocol;
  operation: "deadlineReached";
  input: DeadlineReachedInput;
}

@doc("One request to the tenant Durable Object's single entry point. `operation` names the operation the way a path names a REST operation.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "operation" })
union TenantRequest {
  listPersonas: ListPersonasRequest,
  getPersona: GetPersonaRequest,
  readPersonaSecretKeys: ReadPersonaSecretKeysRequest,
  readSecretSetKeys: ReadSecretSetKeysRequest,
  createPersona: CreatePersonaRequest,
  updatePersona: UpdatePersonaRequest,
  patchPersona: PatchPersonaRequest,
  patchPersonaFiles: PatchPersonaFilesRequest,
  deletePersona: DeletePersonaRequest,
  createTool: CreateToolRequest,
  listTools: ListToolsRequest,
  getTool: GetToolRequest,
  patchTool: PatchToolRequest,
  createToolVersion: CreateToolVersionRequest,
  listToolVersions: ListToolVersionsRequest,
  landToolVersion: LandToolVersionRequest,
  open: OpenRequest,
  supervisorUpdate: SupervisorUpdateRequest,
  supervisorUpdates: SupervisorUpdatesRequest,
  listSecretSets: ListSecretSetsRequest,
  getSecretSet: GetSecretSetRequest,
  createSecretSet: CreateSecretSetRequest,
  updateSecretSet: UpdateSecretSetRequest,
  patchSecretSet: PatchSecretSetRequest,
  setSecretMember: SetSecretMemberRequest,
  removeSecretMember: RemoveSecretMemberRequest,
  deleteSecretSet: DeleteSecretSetRequest,
  applyConfig: ApplyConfigRequest,
  listConnectors: ListConnectorsRequest,
  getConnector: GetConnectorRequest,
  createConnector: CreateConnectorRequest,
  renameConnector: RenameConnectorRequest,
  deleteConnector: DeleteConnectorRequest,
  setStaticToken: SetStaticTokenRequest,
  clearConnectorCredential: ClearConnectorCredentialRequest,
  startConnectorAuthorization: StartConnectorAuthorizationRequest,
  connectorCallback: ConnectorCallbackRequest,
  serveConnectorToken: ServeConnectorTokenRequest,
  unknownConnectors: UnknownConnectorsRequest,
  startOpenRouterAuthorization: StartOpenRouterAuthorizationRequest,
  getOpenRouterAuthorization: GetOpenRouterAuthorizationRequest,
  openRouterCallback: OpenRouterCallbackRequest,
  openRouterAuthorizationDeadlineReached: OpenRouterAuthorizationDeadlineReachedRequest,
  openRouterSecretSets: OpenRouterSecretSetsRequest,
  startMistralSignIn: StartMistralSignInRequest,
  getMistralSignIn: GetMistralSignInRequest,
  startClaudeSetup: StartClaudeSetupRequest,
  getClaudeSetup: GetClaudeSetupRequest,
  listClaudeSetups: ListClaudeSetupsRequest,
  submitClaudeSetupCode: SubmitClaudeSetupCodeRequest,
  writeClaudeSetupToken: WriteClaudeSetupTokenRequest,
  claudeSetupDeadlineReached: ClaudeSetupDeadlineReachedRequest,
  prepareClaudeSetup: PrepareClaudeSetupRequest,
  listPrebuilds: ListPrebuildsRequest,
  getPrebuild: GetPrebuildRequest,
  createPrebuildConfiguration: CreatePrebuildConfigurationRequest,
  listPrebuildConfigurations: ListPrebuildConfigurationsRequest,
  getPrebuildConfiguration: GetPrebuildConfigurationRequest,
  updatePrebuildConfiguration: UpdatePrebuildConfigurationRequest,
  attachPrebuildConfigurationSecretSet: AttachPrebuildConfigurationSecretSetRequest,
  detachPrebuildConfigurationSecretSet: DetachPrebuildConfigurationSecretSetRequest,
  setPrebuildConfigurationStatus: SetPrebuildConfigurationStatusRequest,
  deletePrebuildConfiguration: DeletePrebuildConfigurationRequest,
  getPrebuildSettings: GetPrebuildSettingsRequest,
  updatePrebuildSettings: UpdatePrebuildSettingsRequest,
  prebuildPushed: PrebuildPushedRequest,
  baseImageReleased: BaseImageReleasedRequest,
  recordPrebuildBuilding: RecordPrebuildBuildingRequest,
  prebuildDeadlineReached: PrebuildDeadlineReachedRequest,
  getPrebuildFailure: GetPrebuildFailureRequest,
  repositoryReadToken: RepositoryReadTokenRequest,
  startSession: StartSessionRequest,
  startSessionFromIssue: StartSessionFromIssueRequest,
  sendTurn: SendTurnRequest,
  stopSession: StopSessionRequest,
  archiveSession: ArchiveSessionRequest,
  archiveBulkSessions: ArchiveBulkSessionsRequest,
  getBulkSessions: GetBulkSessionsRequest,
  setSessionTags: SetSessionTagsRequest,
  setBulkSessionTags: SetBulkSessionTagsRequest,
  patchSessionTags: PatchSessionTagsRequest,
  patchSession: PatchSessionRequest,
  deleteSession: DeleteSessionRequest,
  getSession: GetSessionRequest,
  listSessions: ListSessionsRequest,
  listTurns: ListTurnsRequest,
  getTurn: GetTurnRequest,
  cancelTurn: CancelTurnRequest,
  steerTurn: SteerTurnRequest,
  listSteers: ListSteersRequest,
  listEvents: ListEventsRequest,
  followEvents: FollowEventsRequest,
  recordStartRefusal: RecordStartRefusalRequest,
  recordSendRefusal: RecordSendRefusalRequest,
  listWebhookEndpoints: ListWebhookEndpointsRequest,
  createWebhookEndpoint: CreateWebhookEndpointRequest,
  getWebhookEndpoint: GetWebhookEndpointRequest,
  deleteWebhookEndpoint: DeleteWebhookEndpointRequest,
  setWebhookEndpointStatus: SetWebhookEndpointStatusRequest,
  listPushSubscriptions: ListPushSubscriptionsRequest,
  createPushSubscription: CreatePushSubscriptionRequest,
  deletePushSubscription: DeletePushSubscriptionRequest,
  forgetPushSubscription: ForgetPushSubscriptionRequest,
  pushTarget: PushTargetRequest,
  createSubscription: CreateSubscriptionRequest,
  listSubscriptions: ListSubscriptionsRequest,
  getSubscription: GetSubscriptionRequest,
  pauseSubscription: PauseSubscriptionRequest,
  resumeSubscription: ResumeSubscriptionRequest,
  deleteSubscription: DeleteSubscriptionRequest,
  completeSubscription: CompleteSubscriptionRequest,
  readSubscriptionSettings: ReadSubscriptionSettingsRequest,
  setSubscriptionSettings: SetSubscriptionSettingsRequest,
  setSmartSubscription: SetSmartSubscriptionRequest,
  createTrigger: CreateTriggerRequest,
  listTriggers: ListTriggersRequest,
  getTrigger: GetTriggerRequest,
  updateTrigger: UpdateTriggerRequest,
  deleteTrigger: DeleteTriggerRequest,
  triggerFired: TriggerFiredRequest,
  connectorDelivered: ConnectorDeliveredRequest,
  getTurnFailure: GetTurnFailureRequest,
  listStopFailures: ListStopFailuresRequest,
  listSnapshots: ListSnapshotsRequest,
  listCredentialHandovers: ListCredentialHandoversRequest,
  listHandedVariables: ListHandedVariablesRequest,
  getSnapshot: GetSnapshotRequest,
  transcriptCursor: TranscriptCursorRequest,
  hostHello: HostHelloRequest,
  hostHeartbeat: HostHeartbeatRequest,
  hostAdmissionRaised: HostAdmissionRaisedRequest,
  hostGone: HostGoneRequest,
  forgetHostUsage: ForgetHostUsageRequest,
  runningTurnsByHost: RunningTurnsByHostRequest,
  listHostUsage: ListHostUsageRequest,
  readUsage: ReadUsageRequest,
  readLimits: ReadLimitsRequest,
  setLimits: SetLimitsRequest,
  admit: AdmitRequest,
  recordSoftLimitPass: RecordSoftLimitPassRequest,
  readSessionLifecycle: ReadSessionLifecycleRequest,
  setSessionLifecycle: SetSessionLifecycleRequest,
  deferredOffers: DeferredOffersRequest,
  turnMetricDimensions: TurnMetricDimensionsRequest,
  recordTurnMemory: RecordTurnMemoryRequest,
  groupTurnMemory: GroupTurnMemoryRequest,
  listTurnMemory: ListTurnMemoryRequest,
  prepareOffer: PrepareOfferRequest,
  hostMessage: HostMessageRequest,
  deadlineReached: DeadlineReachedRequest,
}

@doc("The request names a version outside the instance's window, or an older version an adapter cannot translate. The caller answers a retryable failure.")
model TenantApiVersionUnsupported {
  refusal: "TenantApiVersionUnsupported";
  oldestTenantApiVersion: int32;
  tenantApiVersion: int32;
}

@doc("The instance does not know the operation: it runs older code. The caller answers a retryable failure.")
model TenantOperationUnknown {
  refusal: "TenantOperationUnknown";
  operation: ShortText;
}

@doc("The input fails the operation's schema: a caller bug, which the caller fails as a 500.")
model TenantRequestInvalid {
  refusal: "TenantRequestInvalid";
  operation: ShortText;
  @maxItems(100) issues: Detail[];
}

@doc("The tenant reached one of its limits and the instance served nothing. The caller answers 429 naming the limit, retryable after the window resets.")
model TenantLimitReached {
  refusal: "TenantLimitReached";
  tier: TenantTier;
  ...TenantUsageCounter;
}

@doc("Why the tenant Durable Object served no result.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "refusal" })
union TenantRefusal {
  TenantApiVersionUnsupported: TenantApiVersionUnsupported,
  TenantOperationUnknown: TenantOperationUnknown,
  TenantRequestInvalid: TenantRequestInvalid,
  TenantLimitReached: TenantLimitReached,
}

@doc("A unique constraint refused the write.")
model WriteConflict {
  ok: false;
  constraint: ShortText;
}

model PersonaWritten {
  ok: true;
  value: StoredPersona;
}

model PersonaUpdated {
  ok: true;
  @doc("Null when no persona has the id.")
  value: StoredPersona | null;
}

@doc("A stored persona as a list returns it.")
model ListedPersona {
  ...StoredPersona;
  lastUsedAt?: int64;
}

model ListPersonasResult {
  @maxItems(10000) personas: ListedPersona[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;

  ...ListTotal;
}

model GetPersonaResult {
  persona: StoredPersona | null;
}

union PersonaWriteRefusal {
  Forbidden: "Forbidden",
  Overlap: "SecretSetOverlap",
  OverLimit: "UnionMembersOverLimit",
  SecretSetIdsRequired: "SecretSetIdsRequired",
}

@doc("""
  The caller answers Forbidden (403) for a refused set attachment and Conflict (409) for the other
  reasons. Forbidden names the set and the session that owns it, or says a person owns it. An
  overlap names the member, or the provider and both members, and both sets by name. A limit
  refusal names the count, the limit and the persona's sets. SecretSetIdsRequired lists the
  persona's sets and the caller's fix says to send secretSetIds. A duplicate persona name uses
  WriteConflict.
  """)
model PersonaWriteRefused {
  ok: false;
  reason: PersonaWriteRefusal;
  detail: Detail;
}

model CreatePersonaResult {
  written: PersonaWritten | WriteConflict | PersonaWriteRefused;
}

@doc("A Member's write would change the stored toolIds. The tenant compares the lists in the write's transaction and changes nothing.")
model PersonaToolsOwnerRequired {
  ok: false;
  reason: "ToolsOwnerRequired";
}

@doc("The persona edit would disable tumpel MCP while these crew subscriptions are Active or Paused. The tenant writes nothing.")
model PersonaHasCrewSubscriptions {
  kind: "PersonaHasCrewSubscriptions";
  personaId: EntityId;
  @maxItems(10000) subscriptionIds: EntityId[];
}

model UpdatePersonaResult {
  written: PersonaUpdated | WriteConflict | PersonaWriteRefused | PersonaToolsOwnerRequired | PersonaHasCrewSubscriptions;
}

model PatchPersonaResult {
  written: PersonaUpdated | WriteConflict | PersonaWriteRefused | PersonaToolsOwnerRequired | PersonaHasCrewSubscriptions;
}

@doc("The stored files no longer equal expectedFiles: another write changed them after the patch read them.")
model PersonaFilesChanged {
  ok: false;
  reason: "FilesChanged";
}

model PatchPersonaFilesResult {
  written: PersonaUpdated | PersonaFilesChanged;
}

model PersonaDeleted {
  kind: "Deleted";
}

model PersonaNotFound {
  kind: "NotFound";
}

model PersonaInUse {
  kind: "InUse";
  @maxItems(1000) sessions: EntityId[];
}

model DeletePersonaResult {
  deleted: PersonaDeleted | PersonaNotFound | PersonaInUse;
}

model ToolCreatedOk {
  kind: "Created";
  tool: StoredTool;
  firstVersion: StoredToolVersion;
}

model ToolPatchedOk {
  kind: "Patched";
  tool: StoredTool;
}

model ToolVersionCreatedOk {
  kind: "Created";
  ...StoredToolVersionPending;
}

model ToolVersionLandedReady {
  kind: "Landed";
  ...StoredToolVersionReady;
}

model ToolVersionLandedRefused {
  kind: "Landed";
  ...StoredToolVersionRefused;
}

@doc("A duplicate or late event matched no Pending row. Nothing was written.")
model ToolVersionNotPending {
  kind: "NotPending";
}

model ToolNotFound {
  kind: "NotFound";
}

model ToolNameTaken {
  kind: "NameTaken";
}

model ToolStale {
  kind: "Stale";
}

model ToolVersionNotFound {
  kind: "VersionNotFound";
}

model ToolVersionNotReady {
  kind: "VersionNotReady";
}

model ToolOverLimit {
  kind: "OverLimit";
  limit: ToolLimit;
}

model CreateToolResult {
  created: ToolCreatedOk | ToolNameTaken | ToolOverLimit;
}

model ListToolsResult {
  @maxItems(100) tools: StoredTool[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model GetToolResult {
  tool: StoredTool | null;
}

model PatchToolResult {
  patched: ToolPatchedOk | ToolNotFound | ToolStale | ToolVersionNotFound | ToolVersionNotReady;
}

model CreateToolVersionResult {
  created: ToolVersionCreatedOk | ToolNotFound | ToolOverLimit;
}

@maxItems(100)
model StoredToolVersions is StoredToolVersion[];

model ListToolVersionsResult {
  versions: StoredToolVersions | ToolNotFound;

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model LandToolVersionResult {
  landed: ToolVersionLandedReady | ToolVersionLandedRefused | ToolVersionNotPending;
}

  model OpenResult {}

  model SupervisorUpdateResult {}

  @doc("The latest update step and failure a host reported.")
  model SupervisorUpdates {
    supervisorUpdateStep: SupervisorUpdateLatestStep;
    supervisorUpdateFailure: SupervisorUpdateLatestFailure;
  }

  model SupervisorUpdatesResult {
    @TypeSpec.JsonSchema.maxProperties(1000) byHost: Record<SupervisorUpdates>;
  }

  @doc("A stored member no longer matches its kind, so the set cannot be read.")
  model SecretSetUnreadable {
    kind: "Unreadable";
    secretSetId: EntityId;
    name: ShortText;
    member: ShortText;
    detail: Detail;
  }

  @doc("The union of the sets' members as names and kinds, at most PersonaSecretLimit.UnionMembers, and the sets' names in name order. Values never leave the tenant.")
  model SecretSetKeys {
    kind: "Resolved";
    @maxItems(900) members: SecretKey[];
    @minItems(1) @maxItems(100) names: DisplayName[];
  }

  @doc("The union of a persona's sets, with the persona it belongs to.")
  model PersonaSecretKeys {
    ...SecretSetKeys;
    persona: StoredPersona;
  }

  @doc("The tenant has no secret set with this secretSetId.")
  model SecretSetIdNotFound {
    kind: "NotFound";
    secretSetId: EntityId;
  }

  model ReadPersonaSecretKeysResult {
    read: PersonaSecretKeys | TriggerPersonaNotFound | SecretSetUnreadable | SecretSetUnionRefused;
  }

  model ReadSecretSetKeysResult {
    read: SecretSetKeys | SecretSetIdNotFound | SecretSetUnreadable | SecretSetUnionRefused;
  }

  model SecretSetsRead {
    kind: "Read";
    @maxItems(10000) secretSets: SecretSet[];

    @doc("The cursor for the next page; null on the last page.")
    nextCursor: ListCursor | null;

    ...ListTotal;
  }

  model ListSecretSetsResult {
    read: SecretSetsRead | SecretSetUnreadable;
  }

  model SecretSetFound {
    kind: "Found";
    secretSet: SecretSet;
  }

  model SecretSetNotFound {
    kind: "NotFound";
  }

  model GetSecretSetResult {
    read: SecretSetFound | SecretSetNotFound | SecretSetUnreadable;
  }

  model SecretSetWritten {
    ok: true;
    value: SecretSet;
  }

  model CreateSecretSetResult {
    written: SecretSetWritten | WriteConflict | SecretSetForbidden;
  }

  model SecretSetUpdated {
    kind: "Updated";
    secretSet: SecretSet;
  }

  model SecretSetMissing {
    kind: "SetNotFound";
  }

  model SecretSetConflict {
    kind: "Conflict";
    constraint: ShortText;
  }

  model SecretSetNoStoredValue {
    kind: "NoStoredValue";
    name: ShortText;
    source: ShortText;
  }

  model SecretSetUncheckedToken {
    kind: "UncheckedToken";
    source: ShortText;
  }

  model UpdateSecretSetResult {
    updated: SecretSetUpdated | SecretSetMissing | SecretSetConflict | SecretSetNoStoredValue | SecretSetUncheckedToken;
  }

  model PatchSecretSetResult {
    patched: SecretSetUpdated | SecretSetMissing | SecretSetConflict | SecretSetNoStoredValue | SecretSetUncheckedToken;
  }

  model SecretMemberWritten {
    kind: "Set";
    secretSet: SecretSet;
  }

  @doc("The caller answers Forbidden (403). The detail identifies the ended turn or names the set and its owner.")
  model SecretSetForbidden {
    kind: "Forbidden";
    detail: Detail;
  }

  model SetSecretMemberResult {
    set: SecretMemberWritten | SecretSetMissing | SecretSetConflict | SecretSetUnreadable | SecretSetForbidden;
  }

  model SecretMemberRemoved {
    kind: "Removed";
    secretSet: SecretSet;
  }

  model SecretMemberNotFound {
    kind: "MemberNotFound";
  }

  model RemoveSecretMemberResult {
    removed: SecretMemberRemoved | SecretSetMissing | SecretMemberNotFound | SecretSetUnreadable | SecretSetForbidden;
  }

  model SecretSetDeleted {
    kind: "Deleted";
  }

  model SecretSetInUse {
    kind: "InUse";
    @maxItems(1000) personas: ShortText[];
  }

  @doc("Prebuild configurations list the set; change or offboard those configurations first.")
  model SecretSetOnboarded {
    kind: "Onboarded";
    @maxItems(1000) prebuildConfigurationIds: EntityId[];
  }

  model DeleteSecretSetResult {
    deleted: SecretSetDeleted | SecretSetNotFound | SecretSetInUse | SecretSetOnboarded;
  }

  @doc("A webhook route that a config apply removed, either by deleting the trigger or by changing it to a schedule at updatedAt.")
  model DroppedTriggerRoute {
    triggerId: EntityId;
    @doc("Present when the trigger stayed and changed to a Schedule; dropRoute deletes only routes at or before this revision.")
    updatedAt?: int64;
  }

  model ConfigApplied {
    kind: "Applied";
    @doc("Webhook triggers created or updated by this apply whose D1 routes must be projected.")
    @maxItems(5000) projectedTriggers: Trigger[];
    @doc("Webhook routes removed by this apply, with the revision bound when a trigger converted to a Schedule.")
    @maxItems(5000) droppedRoutes: DroppedTriggerRoute[];
  }

  model ConfigConflict {
    kind: "Conflict";
    constraint: ShortText;
  }

  model ConfigResourceDeleted {
    kind: "Deleted";
    resource: UrlText;
  }

  @doc("A persona refused the config apply. The caller answers Conflict (409) with the detail, which names the persona.")
  model ConfigPersonaRefused {
    kind: "PersonaRefused";
    reason: SecretSetUnionRefusal | "SecretSetIdsRequired";
    detail: Detail;
  }

  model ApplyConfigResult {
    applied: ConfigApplied | ConfigConflict | ConfigResourceDeleted | ConfigPersonaRefused;
  }

model ListConnectorsResult {
  @maxItems(10000) connectors: Connector[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;

  ...ListTotal;
}

model GetConnectorResult {
  connector: Connector | null;
}

model ConnectorWrittenOk {
  kind: "Written";
  connector: Connector;
}

model ConnectorNotFound {
  kind: "NotFound";
}

model ConnectorNameTaken {
  kind: "NameTaken";
}

model ConnectorChanged {
  kind: "Changed";
}

alias ConnectorWritten = ConnectorWrittenOk | ConnectorNotFound | ConnectorNameTaken | ConnectorChanged;

model ConnectorWrittenResult {
  written: ConnectorWritten;
}

model ConnectorDeletedOk {
  kind: "Deleted";
}

model ConnectorInUse {
  kind: "InUse";
  detail: Detail;
}

model DeleteConnectorResult {
  deleted: ConnectorDeletedOk | ConnectorNotFound | ConnectorChanged | ConnectorInUse;
}

model ConnectorAuthorizeStartedOk {
  kind: "Started";
  authorization: ConnectorAuthorization;
}

model ConnectorDiscoveryFailed {
  kind: "DiscoveryFailed";
  detail: Detail;
}

model ConnectorRegistrationUnsupported {
  kind: "RegistrationUnsupported";
  detail: Detail;
}

model StartConnectorAuthorizationResult {
  started: ConnectorAuthorizeStartedOk | ConnectorNotFound | ConnectorChanged | ConnectorDiscoveryFailed | ConnectorRegistrationUnsupported;
}

model ConnectorCallbackConnected {
  kind: "Connected";
  name: ShortText;
}

model ConnectorCallbackNotConnected {
  kind: "NotConnected";
  detail: Detail;
}

model ConnectorCallbackResult {
  settled: ConnectorCallbackConnected | ConnectorCallbackNotConnected;
}

model ConnectorTokenServedOk {
  kind: "Served";
  token: ConnectorAccessToken;
}

model ConnectorTokenRefused {
  kind: "Refused";
}

model ConnectorTurnNotRunning {
  kind: "NotRunning";
}

model ConnectorNoCredential {
  kind: "NoCredential";
  name: ShortText;
}

model ConnectorRefreshFailed {
  kind: "RefreshFailed";
  detail: Detail;
}

model ServeConnectorTokenResult {
  served: ConnectorTokenServedOk | ConnectorTokenRefused | ConnectorTurnNotRunning | ConnectorNoCredential | ConnectorRefreshFailed;
}

model UnknownConnectorsResult {
  @maxItems(10000) unknownConnectorIds: EntityId[];
}

model CreateConnectorResult {
  ...ConnectorWrittenResult;
}

model RenameConnectorResult {
  ...ConnectorWrittenResult;
}

model ConnectorRecallAccountConflict {
  kind: "RecallAccountConflict";
}

model SetStaticTokenResult {
  written: ConnectorWritten | ConnectorRecallAccountConflict;
}

model ClearConnectorCredentialResult {
  ...ConnectorWrittenResult;
}

model OpenRouterAuthorizationStartedOk {
  kind: "Started";
  authorization: OpenRouterAuthorization;
}

model AuthorizationNoSecretSet {
  kind: "NoSecretSet";
}

model AuthorizationOtherCredential {
  kind: "OtherCredential";
  name: ShortText;
}

model StartOpenRouterAuthorizationResult {
  started: OpenRouterAuthorizationStartedOk | AuthorizationNoSecretSet | AuthorizationOtherCredential;
}

model OpenRouterAuthorizationFound {
  kind: "Found";
  authorization: OpenRouterAuthorization;
}

model AuthorizationNotFound {
  kind: "NotFound";
}

model GetOpenRouterAuthorizationResult {
  read: OpenRouterAuthorizationFound | AuthorizationNotFound;
}

model OpenRouterReturned {
  kind: "Returned";
  secretSetId: EntityId;
}

model OpenRouterCallbackResult {
  settled: OpenRouterReturned | AuthorizationNotFound;
}

model OpenRouterAuthorizationDeadlineReachedResult {}

model OpenRouterSecretSetsResult {
  @maxItems(10000) names: ShortText[];
}

model MistralSignInStartedOk {
  kind: "Started";
  signIn: MistralSignIn;
}

@doc("Mistral started no sign-in attempt; nothing was stored.")
model MistralSignInUnavailable {
  kind: "MistralUnavailable";
}

model StartMistralSignInResult {
  started: MistralSignInStartedOk | AuthorizationNoSecretSet | AuthorizationOtherCredential | MistralSignInUnavailable;
}

model MistralSignInFound {
  kind: "Found";
  signIn: MistralSignIn;
}

model GetMistralSignInResult {
  read: MistralSignInFound | AuthorizationNotFound;
}

model AuthorizationNotWaiting {
  kind: "NotWaiting";
  detail: Detail;
}

model ImageAvailability {
  harness: ShortText;
  harnessVersion: ShortText;
  @maxItems(100) architectures: HostArchitecture[];
}

model UnplaceableNotOnline {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "NotOnline";
}

@doc("The host reports itself rate limited, so it takes no new work until it reports Healthy again.")
model UnplaceableNotHealthy {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "NotHealthy";
}

model UnplaceableNoImage {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "NoImage";
  image: ImageAvailability;
}

model UnplaceableFull {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "Full";
  usage: ReportedHostUsage;
}

model UnplaceableMemoryFull {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "MemoryFull";
  usage: ReportedHostUsage;
  boxMemoryMib: int32;
}

model UnplaceableNoMemory {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "NoMemory";
  usage: ReportedHostUsage;
  boxMemoryMib: int32;
}

model UnplaceableNoDisk {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "NoDisk";
  usage: ReportedHostUsage;
  boxDiskMib: int32;
}

model UnplaceableNoConnectors {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "NoConnectors";
  usage: ReportedHostUsage;
}

model UnplaceableNoTools {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "NoTools";
  usage: ReportedHostUsage;
}

@doc("""
  The host is under pressure, as HostDiskFree defines it. A send refusal answers PoolExhausted, and
  a send to a session whose box is warm on the host is refused before its turn exists. A start that
  some host can take once the pressure ends stays Queued. Pressure never fails a held turn, and
  running turns continue.
  """)
model UnplaceableUnderPressure {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "UnderPressure";
  usage: ReportedHostUsage;
}

@doc("A person paused the host, so placement puts no new box on it.")
model UnplaceablePaused {
  kind: "Unplaceable";
  host: HostRecord;
  reason: "Paused";
}

@doc("Why placement passed over a host.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "reason" })
union Unplaceable {
  NotOnline: UnplaceableNotOnline,
  NotHealthy: UnplaceableNotHealthy,
  NoImage: UnplaceableNoImage,
  Full: UnplaceableFull,
  MemoryFull: UnplaceableMemoryFull,
  NoMemory: UnplaceableNoMemory,
  NoDisk: UnplaceableNoDisk,
  NoConnectors: UnplaceableNoConnectors,
  NoTools: UnplaceableNoTools,
  UnderPressure: UnplaceableUnderPressure,
  Paused: UnplaceablePaused,
}

model ClaudeSetupStartedOk {
  kind: "Started";
  setup: ClaudeSetup;
}

model ClaudeSetupUnplaced {
  kind: "Unplaced";
  @maxItems(1000) hosts: Unplaceable[];
}

model ClaudeSetupReleaseUnreadable {
  kind: "ReleaseUnreadable";
  detail: Detail;
}

model StartClaudeSetupResult {
  started: ClaudeSetupStartedOk | ClaudeSetupUnplaced | ClaudeSetupReleaseUnreadable | AuthorizationNoSecretSet | AuthorizationOtherCredential;
}

model GetClaudeSetupResult {
  setup: ClaudeSetup | null;
}

model ListClaudeSetupsResult {
  @maxItems(10000) setups: ClaudeSetup[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model ClaudeSetupCodedOk {
  kind: "Coded";
  setup: ClaudeSetup;
}

model SubmitClaudeSetupCodeResult {
  coded: ClaudeSetupCodedOk | AuthorizationNotFound | AuthorizationNotWaiting;
}

model ClaudeSetupStoredOk {
  kind: "Stored";
}

model ClaudeSetupRefused {
  kind: "Refused";
}

model ClaudeSetupNotStored {
  kind: "NotStored";
  detail: Detail;
}

model WriteClaudeSetupTokenResult {
  stored: ClaudeSetupStoredOk | AuthorizationNotFound | ClaudeSetupRefused | AuthorizationNotWaiting | ClaudeSetupNotStored;
}

model ClaudeSetupDeadlineReachedResult {}

model ClaudeSetupReady {
  kind: "Ready";
  message: Channel.ClaudeSetupBoxOffer | Channel.ClaudeSetupBoxCode;
}

model ClaudeSetupWithdrawn {
  kind: "Withdrawn";
  message: Channel.ClaudeSetupBoxDiscard;
}

model PrepareClaudeSetupResult {
  prepared: ClaudeSetupReady | ClaudeSetupWithdrawn;
}

model ListPrebuildsResult {
  @maxItems(10000) prebuilds: Prebuild[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model GetPrebuildResult {
  prebuild: Prebuild | null;
}

model RecordPrebuildBuildingResult {}

model PrebuildDeadlineReachedResult {}

model PrebuildRefused {
  kind: "Refused";
  detail: Detail;
}

model StartDraining {
  kind: "Draining";
}

model StartUnplaced {
  kind: "Unplaced";
  @maxItems(1000) hosts: Unplaceable[];
}

@doc("No host of the tenant can ever take this box. The operation wrote nothing and armed no room wait.")
model StartNeverPlaceable {
  kind: "NeverPlaceable";
  cause: NeverPlaceableCause;
}

@doc("Why no host can ever take the box.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "reason" })
union NeverPlaceableCause {
  NoHost: NeverPlaceableNoHost,
  NotReleased: NeverPlaceableNotReleased,
  NoArchitecture: NeverPlaceableNoArchitecture,
  OverBudget: NeverPlaceableOverBudget,
}

@doc("The tenant has no host.")
model NeverPlaceableNoHost {
  reason: "NoHost";
}

@doc("The release carries no guest image for this harness version.")
model NeverPlaceableNotReleased {
  reason: "NotReleased";
  image: ImageAvailability;
}

@doc("No host has an architecture the image is released for.")
model NeverPlaceableNoArchitecture {
  reason: "NoArchitecture";
  image: ImageAvailability;
}

@doc("The box exceeds the admission budget of every host that carries the image. The budgets are the largest across those hosts.")
model NeverPlaceableOverBudget {
  reason: "OverBudget";
  boxMemoryMib: int32;
  boxDiskMib: int32;
  memoryBudgetMib: int32;
  diskBudgetMib: int32;
}

model StartConnectorDisconnected {
  kind: "ConnectorDisconnected";
  @maxItems(1000) names: ShortText[];
}

model PrebuildConfigurationWrittenOk {
  kind: "Written";
  prebuildConfiguration: PrebuildConfiguration;
}

@doc("The tenant already onboarded the repository; `prebuildConfiguration` is the stored one.")
model PrebuildConfigurationExistsRefused {
  kind: "Exists";
  prebuildConfiguration: PrebuildConfiguration;
}

@doc("The tenant has none of `secretSetIds`, which the create, patch or attach named.")
model PrebuildConfigurationSecretSetNotFound {
  kind: "SecretSetNotFound";
  @minItems(1) secretSetIds: EntityId[];
}

@doc("The create, patch or attach would leave the configuration with more secret sets than the tenant's maxSecretSets.")
model PrebuildConfigurationSecretSetLimit {
  kind: "SecretSetLimit";
  @minValue(0) maxSecretSets: int32;
}

model PrebuildConfigurationNotFound {
  kind: "NotFound";
}

model CreatePrebuildConfigurationResult {
  created: PrebuildConfigurationWrittenOk | PrebuildConfigurationExistsRefused | PrebuildConfigurationSecretSetNotFound | PrebuildConfigurationSecretSetLimit;
}

model ListPrebuildConfigurationsResult {
  @maxItems(10000) prebuildConfigurations: PrebuildConfiguration[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;

  ...ListTotal;
}

model GetPrebuildConfigurationResult {
  @doc("Null when the tenant has no configuration with the id.")
  prebuildConfiguration: PrebuildConfiguration | null;
}

model UpdatePrebuildConfigurationResult {
  updated: PrebuildConfigurationWrittenOk | PrebuildConfigurationNotFound | PrebuildConfigurationSecretSetNotFound | PrebuildConfigurationSecretSetLimit;
}

model AttachPrebuildConfigurationSecretSetResult {
  attached: PrebuildConfigurationWrittenOk | PrebuildConfigurationNotFound | PrebuildConfigurationSecretSetNotFound | PrebuildConfigurationSecretSetLimit;
}

model DetachPrebuildConfigurationSecretSetResult {
  detached: PrebuildConfigurationWrittenOk | PrebuildConfigurationNotFound;
}

model SetPrebuildConfigurationStatusResult {
  updated: PrebuildConfigurationWrittenOk | PrebuildConfigurationNotFound;
}

model DeletePrebuildConfigurationResult {
  @doc("False when the tenant has no configuration with the id.")
  deleted: boolean;
}

model GetPrebuildSettingsResult {
  settings: PrebuildSettings;
}

model UpdatePrebuildSettingsResult {
  settings: PrebuildSettings;
}

model PrebuildPushedResult {
  @doc("True when the push wrote a key read.")
  queued: boolean;
}

model BaseImageReleasedResult {
  @minValue(0) keyReadsWritten: int32;
}

model GetPrebuildFailureResult {
  failure: PrebuildFailure | null;
}

model ReadTokenOk {
  kind: "Token";
  token: Token;
}

model RepositoryReadTokenResult {
  read: ReadTokenOk | PrebuildRefused;
}

model SessionStartedOk {
  kind: "Started";
  started: StartedSession;
}

union SecretSetUnionRefusal {
  Overlap: "SecretSetOverlap",
  OverLimit: "UnionMembersOverLimit",
}

@doc("""
  The union of the persona's sets repeats a member name or credential provider, or exceeds
  PersonaSecretLimit.UnionMembers. The caller answers Conflict (409) with the detail. An overlap
  names the member, or the provider and both members, and both sets by name. A limit refusal
  names the count, the limit and the persona's sets.
  """)
model SecretSetUnionRefused {
  kind: "SecretSetUnionRefused";
  reason: SecretSetUnionRefusal;
  detail: Detail;
}

@doc("A new session's repository has a Failing prebuild configuration and the start has no noPrebuild. Nothing is stored.")
model StartPrebuildFailing {
  kind: "PrebuildFailing";
  prebuildConfigurationId: EntityId;
  reason: PrebuildFailingReason;
  detail: Detail;
  failedKey: PrebuildKey | null;
}

@doc("A new session's repository has a Failed prebuild configuration and the start has no noPrebuild. Nothing is stored.")
model StartPrebuildFailed {
  kind: "PrebuildFailed";
  prebuildConfigurationId: EntityId;
  detail: Detail;
  failedKey: PrebuildKey;
}

model StartSessionResult {
  started: SessionStartedOk | StartDraining | StartUnplaced | StartNeverPlaceable | StartConnectorDisconnected | ClaudeSetupReleaseUnreadable | SessionTagsOverLimit | SecretSetUnionRefused | TurnCredentialRefused | StartPrebuildFailing | StartPrebuildFailed;
}

model SessionFromIssueStartedOk {
  kind: "Started";
  started: StartedSessionFromIssue;
}

model StartSessionFromIssueResult {
  started: SessionFromIssueStartedOk | StartDraining | StartUnplaced | StartNeverPlaceable | StartConnectorDisconnected | ClaudeSetupReleaseUnreadable | SessionTagsOverLimit | SecretSetUnionRefused | TurnCredentialRefused | StartPrebuildFailing | StartPrebuildFailed;
}

model TurnSentOk {
  kind: "Sent";
  turn: Turn;
}

model TurnStranded {
  kind: "Stranded";
  @maxItems(1000) missingTurnIds: EntityId[];
}

model SessionNotFound {
  kind: "NotFound";
}

model TurnInFlight {
  kind: "InFlight";
  turnId: EntityId;
}

model SessionStopping {
  kind: "Stopping";
}

model SessionArchivedState {
  kind: "Archived";
}

model SessionFailedState {
  kind: "Failed";
}

model NoCredentialRefusal {
  kind: "NoCredential";
  @maxItems(100) accepted: HarnessCredential[];
}

model NoModelCredentialRefusal {
  kind: "NoModelCredential";
  `model`: ShortText;
  provider: ModelProvider;
  @maxItems(100) accepted: HarnessCredential[];
}

model UnsupportedCredentialRefusal {
  kind: "Unsupported";
  name: ShortText;
  credentialKind: ShortText;
  @maxItems(20) supported: ShortText[];
}

model ModelUnsupportedCredentialRefusal {
  kind: "ModelUnsupported";
  `model`: ModelName;
  name: ShortText;
  credentialKind: ShortText;
  @maxItems(1000) allowed: ModelName[];
}

model ExpiredCredentialRefusal {
  kind: "Expired";
  name: ShortText;
  expiresAt: ShortText;
}

model ToolVariableMissingCredentialRefusal {
  kind: "ToolVariableMissing";
  toolName: ToolName;
  variableName: SecretName;
}

model TurnCredentialRefused {
  kind: "CredentialRefused";
  personaId: EntityId;
  refusal: NoCredentialRefusal | NoModelCredentialRefusal | UnsupportedCredentialRefusal | ModelUnsupportedCredentialRefusal | ExpiredCredentialRefusal | ToolVariableMissingCredentialRefusal;
}

model SendTurnResult {
  sent: TurnSentOk | StartDraining | TurnStranded | StartUnplaced | StartConnectorDisconnected | ClaudeSetupReleaseUnreadable | SessionNotFound | SessionStopping | SessionArchivedState | SessionFailedState | TurnCredentialRefused | SecretSetUnionRefused;
}

model SessionStoppingWith {
  kind: "Stopping";
  session: Session;
}

model CancelUnspoken {
  kind: "CancelUnspoken";
  turnId: EntityId;
  host: ShortText;
}

model StopSessionResult {
  stopped: SessionStoppingWith | SessionNotFound | TurnInFlight | CancelUnspoken | SessionArchivedState;
}

model SessionArchivedOk {
  kind: "Archived";
  session: Session;
}

model SessionNotStopped {
  kind: "NotStopped";
  state: SessionState;
}

model ArchiveSessionResult {
  archived: SessionArchivedOk | SessionNotFound | SessionNotStopped;
}

model BulkSessionArchived {
  sessionId: EntityId;
  ...ArchiveSessionResult;
}

model ArchiveBulkSessionsResult {
  @maxItems(50) results: BulkSessionArchived[];
}

model GetBulkSessionsResult {
  @maxItems(50) sessions: Session[];
}

model SessionTagged {
  kind: "Tagged";
  session: Session;
}

@doc("The resolved session tags exceed the limit of 16. A start includes its inherited crew tags.")
model SessionTagsOverLimit {
  kind: "TagsOverLimit";
  @doc("The number of distinct resolved tags.")
  @minValue(17) tagCount: int32;
}

model SetSessionTagsResult {
  tagged: SessionTagged | SessionNotFound;
}

model BulkSessionTagged {
  sessionId: EntityId;
  tagged: SessionTagged | SessionNotFound | SessionArchivedState;
}

model SetBulkSessionTagsResult {
  @maxItems(50) results: BulkSessionTagged[];
}

model PatchSessionTagsResult {
  tagged: SessionTagged | SessionNotFound | SessionTagsOverLimit;
}

model SessionPatched {
  kind: "Patched";
  session: Session;
}

@doc("A Failed session boots no box again.")
model SessionNotPatchable {
  kind: "NotPatchable";
  state: SessionState.Failed;
}

@doc("""
  NeverPlaceable and ReleaseUnreadable answer a change while a turn waits in a session without a box,
  Queued or after an earlier box. The turn then waits on with the memory it had. The memory of a
  session whose box is up, or that has no waiting turn, is not checked against the hosts. The box of a
  Stopping session counts as up.
  """)
model PatchSessionResult {
  patched: SessionPatched | SessionNotFound | SessionNotPatchable | StartNeverPlaceable | ClaudeSetupReleaseUnreadable;
}

model SessionDeleted {
  kind: "Deleted";

  @doc("The targeted triggers of the session, deleted with it, whose routes the caller drops.")
  @maxItems(1000) triggerIds: EntityId[];
}

model DeleteSessionResult {
  deleted: SessionDeleted | SessionNotFound | SessionNotStopped;
}

model GetSessionResult {
  session: Session | null;
}

model ListSessionsResult {
  @doc("Null when the list cannot read the cursor.")
  @maxItems(10000) sessions: SessionSummary[] | null;

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: SessionPageCursor | null;

  @doc("The number of matching sessions across all pages; null for an unreadable cursor.")
  total: int64 | null;
}

model ListTurnsResult {
  @maxItems(10000) turns: TurnSummary[] | null;

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model GetTurnResult {
  turn: Turn | null;
}

model TurnCancelledOk {
  kind: "Cancelled";
  turn: Turn;
}

model TurnNotFound {
  kind: "NotFound";
}

model TurnNotWaiting {
  kind: "NotWaiting";
  state: TurnState;
}

model CancelTurnResult {
  cancelled: TurnCancelledOk | TurnNotFound | TurnNotWaiting;
}

model SteerSentOk {
  kind: "Sent";
  steer: Steer;
}

model TurnNotRunning {
  kind: "NotRunning";
  state: TurnState;
}

model SteerUnsupported {
  kind: "Unsupported";
  detail: Detail;
}

model SteerTurnResult {
  sent: SteerSentOk | TurnNotFound | TurnNotRunning | SteerUnsupported;
}

model ListSteersResult {
  @maxItems(10000) steers: Steer[] | null;

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model EventsRead {
  kind: "Read";
  page: EventPage;
}

@doc("The afterEventId is older than the oldest event the log keeps.")
model EventCursorExpired {
  kind: "CursorExpired";
  oldestEventId: Sequence;
}

model ListEventsResult {
  listed: EventsRead | EventCursorExpired;
}

model EventsFollowed {
  kind: "Followed";

  @doc("The cursor from which to replay events, or the end of the log when no cursor was supplied.")
  lastEventId: Sequence;
}

model FollowCursorExpired {
  ...EventCursorExpired;

  @doc("The current end of the log, used to reset an opted-in follower.")
  lastEventId: Sequence;
}

@doc("The starting cursor for the WebSocket, or the log bounds when its cursor expired.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union FollowEventsResult {
  Followed: EventsFollowed,
  CursorExpired: FollowCursorExpired,
}

@doc("Where and how a push subscription receives its notifications.")
model PushDeliveryTarget {
  endpoint: PushEndpointUrl;
  keys: PushSubscriptionKeys;
  @maxItems(100) events: TenantEventType[];
}

model ListWebhookEndpointsResult {
  @maxItems(10000) endpoints: WebhookEndpoint[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model CreateWebhookEndpointResult {
  endpoint: WebhookEndpoint;
}

model GetWebhookEndpointResult {
  @doc("Null when the tenant has no webhook endpoint with the id.")
  endpoint: WebhookEndpoint | null;
}

model DeleteWebhookEndpointResult {
  @doc("False when the tenant has no webhook endpoint with the id.")
  deleted: boolean;
}

model SetWebhookEndpointStatusResult {}

model ListPushSubscriptionsResult {
  @maxItems(10000) subscriptions: PushSubscription[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model CreatePushSubscriptionResult {
  subscription: PushSubscription;
}

model DeletePushSubscriptionResult {
  @doc("False when the principal has no push subscription with the id.")
  deleted: boolean;
}

model ForgetPushSubscriptionResult {}

model PushTargetResult {
  @doc("Null when the subscription is gone.")
  target: PushDeliveryTarget | null;
}

model SubscriptionCreatedOk {
  kind: "Created";
  subscription: Subscription;
}

@doc("A crew subscription cannot be created or resumed because the session's persona has tumpelMcp disabled. Enable tumpelMcp on the named persona before trying again.")
model SubscriptionPersonaLacksTumpelMcp {
  kind: "PersonaLacksTumpelMcp";
  personaId: EntityId;
  personaName: DisplayName;
}

model SubscriptionCrewNotFound {
  kind: "CrewNotFound";
  crewId: EntityId;
}

model CreateSubscriptionResult {
  created: SubscriptionCreatedOk | SessionNotFound | SessionArchivedState | SessionFailedState | SubscriptionPersonaLacksTumpelMcp | SubscriptionCrewNotFound;
}

model ListSubscriptionsResult {
  @maxItems(10000) subscriptions: SubscriptionSummary[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model GetSubscriptionResult {
  @doc("Null when the tenant has no subscription with the id.")
  subscription: Subscription | null;
}

model SubscriptionChangedOk {
  kind: "Changed";
  subscription: Subscription;
}

model SubscriptionNotFound {
  kind: "NotFound";
}

model SubscriptionEndedState {
  kind: "Ended";
  subscription: Subscription;
}

@doc("The subscription's cursor is older than the oldest event the log keeps; it stays Paused.")
model SubscriptionCursorExpired {
  kind: "CursorExpired";
  cursorEventId: Sequence;
  oldestEventId: Sequence;
}

model PauseSubscriptionResult {
  paused: SubscriptionChangedOk | SubscriptionNotFound | SubscriptionEndedState;
}

model ResumeSubscriptionResult {
  resumed: SubscriptionChangedOk | SubscriptionNotFound | SubscriptionEndedState | SubscriptionCursorExpired | SubscriptionPersonaLacksTumpelMcp;
}

model DeleteSubscriptionResult {
  @doc("False when the tenant has no subscription with the id.")
  deleted: boolean;
}

model CompleteSubscriptionResult {
  completed: SubscriptionChangedOk | SubscriptionNotFound | SubscriptionEndedState;
}

model ReadSubscriptionSettingsResult {
  settings: SubscriptionSettings;
}

model SetSubscriptionSettingsResult {
  settings: SubscriptionSettings;
}

model SmartSubscriptionSetOk {
  kind: "Set";
  smartSubscription: SmartSubscription;
}

@doc("No turn of the calling session started the session.")
model SessionNotStartedByCaller {
  kind: "NotStartedByCaller";
}

@doc("The calling session has no Active subscription whose crew tags the session carries.")
model SessionOutsideCrew {
  kind: "OutsideCrew";
}

model ConditionArbiterNotFound {
  kind: "ArbiterNotFound";
  arbiterId: EntityId;
}

model SetSmartSubscriptionResult {
  set: SmartSubscriptionSetOk | SessionNotFound | SessionArchivedState | SessionFailedState | SessionNotStartedByCaller | SessionOutsideCrew | ConditionArbiterNotFound;
}

model TriggerCreatedOk {
  kind: "Created";
  trigger: Trigger;
}

model TriggerUpdatedOk {
  kind: "Updated";
  trigger: Trigger;
}

model TriggerNotFound {
  kind: "NotFound";
}

@doc("The tenant has another trigger of the name.")
model TriggerNameTaken {
  kind: "NameTaken";
}

@doc("The tenant has no persona with this personaId.")
model TriggerPersonaNotFound {
  kind: "PersonaNotFound";
}

@doc("The trigger's personaId or model differs from its target session's.")
model TriggerSessionMismatch {
  kind: "SessionMismatch";
  personaId: EntityId;

  @doc("The target session's model. Left out when the session has none.")
  `model`?: ModelName;
}

@doc("The call would take the scope past its hard limit on wake-up triggers. Nothing was stored.")
model TriggerLimitReached {
  kind: "LimitReached";
  scope: TriggerLimitScope;

  @doc("How many wake-up triggers the scope holds without the ones this call replaces.")
  held: int32;

  hard: WakeTriggerCount;
}

model CreateTriggerResult {
  created: TriggerCreatedOk | TriggerNameTaken | TriggerPersonaNotFound | SessionNotFound | SessionArchivedState | SessionFailedState | TriggerSessionMismatch | TriggerLimitReached;
}

model ListTriggersResult {
  @maxItems(10000) triggers: TriggerSummary[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;

  ...ListTotal;
}

model GetTriggerResult {
  @doc("Null when the tenant has no trigger with the id.")
  trigger: Trigger | null;
}

@doc("The trigger targets a session, so it never changes.")
model TriggerTargeted {
  kind: "Targeted";
}

model UpdateTriggerResult {
  updated: TriggerUpdatedOk | TriggerNotFound | TriggerNameTaken | TriggerPersonaNotFound | TriggerTargeted;
}

model DeleteTriggerResult {
  @doc("False when the tenant has no trigger with the id.")
  deleted: boolean;
}

@doc("An earlier delivery with the same id already started a session, so this one starts nothing.")
model TriggerDeliveryRepeated {
  kind: "Repeated";
  sessionId: EntityId;
}

@doc("The start or send was refused and TriggerStartRefused appended with the refusal. Secret set overlap and union limit refusals carry Conflict and the refusal detail. The trigger stays, and so does its route.")
model TriggerStartRefusedOk {
  kind: "Refused";
  refusal: TriggerStartRefusal;
}

@doc("A targeted trigger sent its session the turn and deleted itself, so the caller drops its route.")
model TriggerTurnSentOk {
  kind: "Sent";
  sessionId: EntityId;
  turnId: EntityId;
}

@doc("""
  The session a targeted trigger sends to is gone: NotFound, Archived or Failed. The trigger is
  deleted and TriggerStartRefused appended with the refusal, so the caller drops its route.
  """)
model TriggerSendGone {
  kind: "Gone";
  refusal: TriggerStartRefusal;
}

model TriggerFiredResult {
  @doc("NotFound when the tenant has no trigger with the id, such as a targeted trigger an earlier delivery or a delete already took; the caller drops its route.")
  fired: SessionStartedOk | TriggerTurnSentOk | TriggerDeliveryRepeated | TriggerNotFound | TriggerStartRefusedOk | TriggerSendGone;
}

model ConnectorDeliveredResult {
  @doc("Whether the connector's registration verified the signature.")
  accepted: boolean;

  @doc("Present when the signature was right and the connector is past its hard rate. `accepted` is true then, and nothing of the delivery was handled. Only a caller at version 110 or above gets it. The delivery of an older caller is not counted and never refused for the rate.")
  refused?: AdmissionRefused;
}

model GetTurnFailureResult {
  failure: TurnFailure | null;
}

model ListStopFailuresResult {
  @maxItems(10000) failures: StopFailure[] | null;

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model ListSnapshotsResult {
  @maxItems(10000) snapshots: Snapshot[] | null;

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

model ListCredentialHandoversResult {
  @maxItems(10000) handovers: CredentialHandover[] | null;

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

@doc("The variables of a turn's latest credential handover to the host named by `hostId`.")
model HandedVariables {
  ...PickProperties<CredentialHandover, "turnId" | "variableNames">;
}

@doc("A turn that never handed that host a credential is left out.")
model ListHandedVariablesResult {
  @maxItems(500) handed: HandedVariables[];
}

model GetSnapshotResult {
  snapshot: Snapshot | null;
}

model ByteRange {
  offset: int64;
  length: int64;
}

model TranscriptChunk {
  kind: "Chunk";
  sessionState: SessionState;
  harness: Harness;
  @doc("The starting cursor for the read. A turnId read starts at the larger of after and the turn baseline. A session read starts at after.")
  start: Sequence;
  lastLineSeq: int64;
  inFlight: boolean;
  storageKey: StorageKey;
  range: ByteRange;
}

@doc("No stored chunk holds a line after the cursor yet.")
model TranscriptLines {
  kind: "Lines";
  sessionState: SessionState;
  harness: Harness;
  @doc("The starting cursor for the read. A turnId read starts at the larger of after and the turn baseline. A session read starts at after.")
  start: Sequence;
  lastLineSeq: int64;
  inFlight: boolean;
}

model TranscriptCursorResult {
  cursor: TranscriptChunk | TranscriptLines | null;
}

@doc("What the tenant answers a host Hello.")
model HostHelloResult {
  ...HostWakeDisk;
}

@doc("What the tenant answers a host Heartbeat.")
model HostHeartbeatResult {
  ...HostWakeDisk;
}

alias HostWakeDisk = {
  @doc("""
    The least free disk, in MiB, at which a turn or start that waits for room would fit on the
    host. The host forwards the first Heartbeat that reports at least that much free disk. Absent
    when there is no threshold.
    """)
  @minValue(0)
  wakeDiskAvailableMib?: int64;
};

model HostAdmissionRaisedResult {}

model HostGoneResult {}

model ForgetHostUsageResult {}

model RunningTurns {
  hostId: EntityId;
  runningTurns: int32;
}

model RunningTurnsByHostResult {
  @maxItems(10000) running: RunningTurns[];
}

model ReadUsageResult {
  usage: TenantUsage;
}

model ReadLimitsResult {
  limits: TenantLimits;
}

model SetLimitsResult {
  limits: TenantLimits;
}

model Admitted {
  kind: "Admitted";
}

@doc("The client is past a hard rate. The Worker answers 429 RateLimited.")
model AdmissionRefused {
  kind: "Refused";
  client: LimitClient;
  limit: RateLimitKind;
  hard: Rate;
  retryAt: offsetDateTime;
}

@doc("A spent usage budget is refused TenantLimitReached, as for every operation.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union AdmitResult {
  Admitted: Admitted,
  Refused: AdmissionRefused,
}

model RecordSoftLimitPassResult {}

model ReadSessionLifecycleResult {
  lifecycle: SessionLifecycleRead;
}

model SetSessionLifecycleResult {
  lifecycle: SessionLifecycleRead;
}

@doc("""
  A host's usage as listHostUsage returns it. `boxesWarm` counts the tenant's Idle and Stopping
  boxes on the host. `diskAllowanceHeldMib` is the disk allowance those boxes and the running ones
  hold: each box's disk size, capped at the per-box allowance.
  """)
model TenantHostUsage {
  ...ReportedHostUsage;
  @minValue(0) boxesWarm: int32;
  @minValue(0) diskAllowanceHeldMib: int64;
}

model ListHostUsageResult {
  @maxItems(10000) usage: TenantHostUsage[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: ListCursor | null;
}

@doc("A turn offer as the control plane stores it, before it adds the parts minted at each send.")
model StoredTurnOffer {
  ...OmitProperties<Channel.TurnOffer, "credential" | "lastLineSeq" | "snapshots" | "prebuildLayers" | "personaFiles" | "tools" | "image" | "gitAuthorName" | "gitAuthorEmail" | "personaId" | "personaName">;
}

model TurnHandoff {
  type: "TurnHandoff";
  hostId: EntityId;
  offer: StoredTurnOffer;
}

model DeferredOffersResult {
  @maxItems(10000) handoffs: TurnHandoff[];
}

@doc("The dimensions one turn reported, by name.")
@TypeSpec.JsonSchema.maxProperties(32)
model TurnMetricDimensions is Record<ShortText>;

model TurnMetricDimensionsResult {
  @TypeSpec.JsonSchema.maxProperties(10000) dimensions: Record<TurnMetricDimensions>;
}

model RecordTurnMemoryResult {}

@doc("The turns of one group in one bucket, with the dimensions of groupBy; personaName is also absent when the persona was deleted. The percentiles are values that a turn reported.")
model TurnMemoryGroup {
  bucketStart: int64;
  personaId?: EntityId;
  personaName?: ShortText;
  repository?: RepositoryUrl;
  count: int32;
  sumMib: int64;
  minMib: int32;
  maxMib: int32;
  p50Mib: int32;
  p90Mib: int32;
  p99Mib: int32;
}

model TurnMemoryGrouped {
  kind: "Grouped";
  @maxItems(10000) groups: TurnMemoryGroup[];
}

@doc("The selection has more than 10000 groups over all its buckets. The caller answers MetricRangeTooLarge.")
model TurnMemoryGroupsOverLimit {
  kind: "GroupsOverLimit";
}

model GroupTurnMemoryResult {
  grouped: TurnMemoryGrouped | TurnMemoryGroupsOverLimit;
}

model TurnMemoryPoint {
  ...TurnMemoryPosition;
  sessionId: EntityId;
  personaId: EntityId;

  @doc("Absent when the persona was deleted.")
  personaName?: ShortText;

  repository: RepositoryUrl;
  harness: Harness;

  @doc("The model the turn ran. Absent when the turn ran without a named one.")
  `model`?: ModelName;

  outcome: TurnState;
}

model ListTurnMemoryResult {
  @maxItems(200) turns: TurnMemoryPoint[];
}

model OfferReady {
  kind: "Ready";
  ...PickProperties<Channel.TurnOffer, "credential" | "lastLineSeq" | "snapshots" | "prebuildLayers" | "personaFiles" | "tools" | "image" | "gitAuthorName" | "gitAuthorEmail" | "personaId" | "personaName">;
}

model OfferWithdrawn {
  kind: "Withdrawn";
}

model PrepareOfferResult {
  prepared: OfferReady | OfferWithdrawn;
}

model HostFrameRefused {
  type: "Refused";
  reason: Detail;
}

model HostMessageResult {
  reply: HostFrameRefused | Channel.RestoreDownloads | Channel.BoxDiscard | Channel.ClaudeSetupBoxDiscard | Channel.TurnClaimed | Channel.TurnWithdrawn | StoredTurnOffer | TurnHandoff | null;
}

model DeadlineReachedResult {}
}
