import "@typespec/http";
import "./models.tsp";
import "./github.tsp";
import "./release.tsp";
import "./issuer.tsp";
import "./prebuild.tsp";
import "./prebuild-template.tsp";
import "./connection.tsp";
import "./config.tsp";
import "./claude-setup.tsp";

using TypeSpec.Http;

namespace Tumpel;

enum ProblemCode {
  InvalidRequest: "InvalidRequest",
  SignedOut: "SignedOut",
  Forbidden: "Forbidden",
  NotFound: "NotFound",
  Conflict: "Conflict",
  NotInvited: "NotInvited",
  EnrolmentTokenSpent: "EnrolmentTokenSpent",
  EnrolmentTokenExpired: "EnrolmentTokenExpired",
  HostRevoked: "HostRevoked",
  NoHostAvailable: "NoHostAvailable",
  PoolExhausted: "PoolExhausted",

  @doc("The tenant has hosts but none is healthy: every host missed its heartbeat plus the grace period and counts as Degraded until a heartbeat or reconnect shows otherwise.")
  HostDegraded: "HostDegraded",
  HostOffline: "HostOffline",
  HarnessNotInCatalog: "HarnessNotInCatalog",
  NoCredential: "NoCredential",
  CredentialExpired: "CredentialExpired",

  @doc("The harness would lack a variable a tool requires. The detail names the tool and the variable. Status 422.")
  ToolVariableMissing: "ToolVariableMissing",

  CredentialKindUnsupported: "CredentialKindUnsupported",

  @doc("The harness does not run the named model with the credential the turn would use; the detail lists the models it runs.")
  ModelUnsupported: "ModelUnsupported",
  TurnInFlight: "TurnInFlight",

  @doc("The turn does not wait behind another turn of its session: it started or ended; the detail names its state.")
  TurnNotWaiting: "TurnNotWaiting",

  @doc("The turn takes no steer: it is not Running, or its harness finished and the turn waits for its snapshot; the detail names which.")
  TurnNotRunning: "TurnNotRunning",

  @doc("The turn's box takes no steer: its harness reads no prompt mid-turn, or its host, its box or its persona's settings take none; the detail names which. Send the prompt as the session's next turn.")
  SteerUnsupported: "SteerUnsupported",
  SessionStopping: "SessionStopping",
  SessionNotStopped: "SessionNotStopped",
  SessionArchived: "SessionArchived",
  SessionFailed: "SessionFailed",
  GitHubAppMissing: "GitHubAppMissing",

  @doc("The stage has a GitHub App and no installation of the tenant covers what was asked: the tenant holds none, or none on the repository's owner.")
  GitHubNotConnected: "GitHubNotConnected",

  @doc("The GitHub issue is closed, or the number names a pull request.")
  IssueNotOpen: "IssueNotOpen",

  @doc("The GitHub issue does not exist or was deleted.")
  IssueNotFound: "IssueNotFound",

  NoRelease: "NoRelease",

  @doc("The current.json in the release bucket is not JSON, does not match ReleaseManifest, or repeats an architecture or image; the detail names the problem.")
  ReleaseUnreadable: "ReleaseUnreadable",
  TranscriptLineUnreadable: "TranscriptLineUnreadable",

  @doc("The current release carries no guest image of the harness version for any architecture of the tenant's hosts, or the published release is unreadable; the detail names which.")
  ImageNotReleased: "ImageNotReleased",
  @doc("The GitHub App installation lacks a write permission the operation needs; the detail names it and the fix says how to accept it on GitHub.")
  GitHubAppPermissionMissing: "GitHubAppPermissionMissing",

  RepositoryUnreadable: "RepositoryUnreadable",

  @doc("GitHub did not answer the one-time read of the account type of an installation linked before the control plane stored account types; the detail quotes GitHub.")
  GitHubInstallationUnreadable: "GitHubInstallationUnreadable",

  @doc("Only an Owner of the tenant runs this operation.")
  OwnerRequired: "OwnerRequired",

  @doc("Only an operator of the deployment runs this operation: a person who is signed in to the tenant the deployment config names and is an Owner of it. The detail names the config value when it is not set. Status 403.")
  OperatorRequired: "OperatorRequired",

  @doc("The operation would leave the tenant without an Owner.")
  LastOwner: "LastOwner",

  InvitationExpired: "InvitationExpired",

  @doc("The afterEventId of an events read is older than the oldest event the log keeps.")
  EventCursorExpired: "EventCursorExpired",

  @doc("The subscription is Ended and takes no pause, resume or completion; the detail names its reason. Create a new one to go on.")
  SubscriptionEnded: "SubscriptionEnded",

  @doc("The subscription stayed Paused past the 7 days the event log keeps, so events after its cursor are gone. Delete it and create a new one.")
  SubscriptionCursorExpired: "SubscriptionCursorExpired",

  @doc("The persona edit would disable tumpel MCP while the named crew subscriptions are Active or Paused. End or complete those subscriptions first. Status 409.")
  PersonaHasCrewSubscriptions: "PersonaHasCrewSubscriptions",

  @doc("No host of the tenant is Online with a free box slot and a guest image of the current release's Claude Code for its architecture.")
  NoHostOnline: "NoHostOnline",

  @doc("A trigger matched an event whose payload lacks a field its prompt names, so it started no session. Test the trigger on a sample payload and fix the placeholder.")
  TriggerFieldMissing: "TriggerFieldMissing",

  @doc("The Claude setup is not in the state the operation needs, such as a code sent twice or after the setup ended.")
  ClaudeSetupNotWaiting: "ClaudeSetupNotWaiting",

  @doc("The setup box token is missing, unknown, spent or meant for another setup.")
  ClaudeSetupBoxTokenRefused: "ClaudeSetupBoxTokenRefused",

  @doc("A control plane deploy is draining running turns, so no new session or turn starts until it ends.")
  DeployInProgress: "DeployInProgress",

  @doc("Object storage failed while the control plane served the request; the detail names the storage error. Rows may already be written. Status 503 with Retry-After.")
  StorageFailed: "StorageFailed",

  @doc("The bearer is not the drainToken of the deploy drain in place.")
  DeployDrainTokenRefused: "DeployDrainTokenRefused",

  @doc("The metric query covers more than 500 buckets, starts more than 90 days ago, or has more groups over all its buckets than one read holds; the fix names a range that fits or says how to ask for less.")
  MetricRangeTooLarge: "MetricRangeTooLarge",

  @doc("The tenant has no metric of that name.")
  MetricNotFound: "MetricNotFound",

  @doc("No shipped template has that id, or the template has no such version; the detail lists the valid ones.")
  PrebuildTemplateNotFound: "PrebuildTemplateNotFound",

  @doc("The branch holds neither .devcontainer/devcontainer.json nor .devcontainer.json; the fix names the templates.")
  DevcontainerMissing: "DevcontainerMissing",

  @doc("The branch already holds a devcontainer.json and the request does not ask to replace it; the detail names the file.")
  DevcontainerExists: "DevcontainerExists",

  @doc("The branch's devcontainer config sets no customizations.tumpel.prebuild.cacheKey; the fix names the field and the templates that set it. Status 409.")
  CacheKeyMissing: "CacheKeyMissing",

  @doc("A build would refuse the branch's devcontainer config; the detail names each blocker and the fix says how to clear it. Status 409.")
  PrebuildConfigInvalid: "PrebuildConfigInvalid",

  @doc("GitHub truncated the repository's tree, so the key files cannot be listed; the detail names the repository. Status 409.")
  RepositoryTreeTruncated: "RepositoryTreeTruncated",

  @doc("The tenant already onboarded the repository; the detail names the stored prebuildConfigurationId, its branch and its status. Status 409.")
  PrebuildConfigurationExists: "PrebuildConfigurationExists",

  @doc("The repository has no branch of that name; the detail names the branch. Status 409.")
  BranchNotFound: "BranchNotFound",

  @doc("A new session's repository has a Failing prebuild configuration; the detail names the reason and any failed key, and the fix names noPrebuild. Nothing is stored. Status 409.")
  PrebuildFailing: "PrebuildFailing",

  @doc("A new session's repository has a Failed prebuild configuration; the detail names the failed key, and the fix names noPrebuild and setting the configuration Active. Nothing is stored. Status 409.")
  PrebuildFailed: "PrebuildFailed",

  @doc("GitHub refused a call the operation makes, such as creating a branch or a pull request; the detail quotes GitHub's message.")
  GitHubRefused: "GitHubRefused",

  @doc("A persona lists the connector or a Running turn uses it; the detail names them.")
  ConnectorInUse: "ConnectorInUse",

  @doc("The connector changed after the caller read it: the request's updatedAt is not the stored one. Read the connector again and send the write with its updatedAt.")
  ConnectorChanged: "ConnectorChanged",

  @doc("This connector belongs to another Recall account. Add a new connector. Status 409.")
  RecallAccountConflict: "RecallAccountConflict",

  @doc("The connector's protected-resource or authorization-server metadata could not be read within 10 seconds, or named a non-HTTPS, private or loopback address, or no S256 support; the detail names the server.")
  ConnectorDiscoveryFailed: "ConnectorDiscoveryFailed",

  @doc("The connector's authorization server advertises no dynamic client registration endpoint, or refused the registration; connect it with a static token if the server takes one.")
  ConnectorRegistrationUnsupported: "ConnectorRegistrationUnsupported",

  @doc("The session's persona lists a connector that is Disconnected, NotConnected or AuthorizationFailed; reconnect it, or choose a persona without it. For a GitHub account of a turn: the GitHub App was removed from the account or suspended there.")
  ConnectorDisconnected: "ConnectorDisconnected",

  @doc("The connector's provider refused the refresh or did not answer within 10 seconds; the tool call failed and the turn goes on. On invalid_grant the connector reads AuthorizationFailed until an Owner authorizes it again. For a GitHub account of a turn: GitHub refused to mint a token or did not answer, and the detail carries GitHub's reason.")
  ConnectorRefreshFailed: "ConnectorRefreshFailed",

  @doc("The box asked for a connector's or a GitHub account's token while its turn is not Running.")
  ConnectorTurnNotRunning: "ConnectorTurnNotRunning",

  @doc("The ConnectorTurnToken is missing, or does not name this tenant, turn and connector or GitHub account.")
  ConnectorTurnTokenRefused: "ConnectorTurnTokenRefused",

  @doc("A connector webhook delivery's signature does not verify, its timestamp is more than five minutes off, or the connector's credential changed since the webhook was registered. Status 401.")
  ConnectorWebhookRefused: "ConnectorWebhookRefused",

  @doc("The connector's server answered 401 or 403, or its token expired with no refresh token; the tool call failed and the turn goes on. Reconnect the connector.")
  ConnectorAuthRefused: "ConnectorAuthRefused",

  @doc("The connector's server could not be reached, or sent no first byte within 10 seconds; the tool call failed and the turn goes on.")
  ConnectorUnreachable: "ConnectorUnreachable",

  @doc("The request body, or a message, is larger than the bound the operation names in detail; the control plane read none of it. Status 413.")
  BodyTooLarge: "BodyTooLarge",

  @doc("A client passed the hard value of a rate limit, and nothing of the request was written. The detail names the client, the hard value and when the next request fits. Retry after the retry-after header. Status 429.")
  RateLimited: "RateLimited",

  @doc("The tenant spent a usage limit of its tier, such as the rows it may write in an hour; detail names the limit and when its window resets. Status 429.")
  UsageLimitReached: "UsageLimitReached",

  @doc("The call would give a session or the tenant more wake-up triggers than it may hold, and nothing of it was stored. The detail names the limit, how many triggers it holds and how many it may hold. Status 409.")
  TriggerLimitReached: "TriggerLimitReached",

  @doc("The tenant has ToolLimit.ToolsPerTenant tools, or the tool has ToolLimit.VersionsPerTool versions. The detail names the limit. Status 409.")
  ToolLimitReached: "ToolLimitReached",

  @doc("A Free tenant asked for the Configured preset or a limit above the Free preset. A deployment operator changes the Free preset through the API. Status 403.")
  AboveFreeTier: "AboveFreeTier",

  @doc("Mistral did not start a sign-in: it failed, did not answer within 15 seconds, or answered without a valid attempt. Nothing was stored. Status 502.")
  MistralUnavailable: "MistralUnavailable",

  @doc("The control plane met a fault it does not expect while it served the request, and the operator's logs hold the error. Part of the request may already be written. Read the resource before you send a write again. Status 500.")
  UnexpectedFault: "UnexpectedFault",

  @doc("The arbiter's secret set holds no ApiKey for the arbiter's provider, so no call was made. Add the key to the set, or name a set that holds one. Status 409.")
  ArbiterCredentialMissing: "ArbiterCredentialMissing",

  @doc("The arbiter's provider answered an error, did not answer within arbiterCallSeconds, or answered without a choice and a confidence or with a choice outside the keys sent. The detail names the provider's status and message. Nothing was recorded and nothing is retried. Status 502.")
  ArbiterProviderFailed: "ArbiterProviderFailed",

  @doc("The arbiter's model refused to answer the question; the detail quotes its refusal. Nothing was recorded. Status 422.")
  ArbiterDeclined: "ArbiterDeclined",
}

@doc("Every refusal: what failed and what fixes it.")
model Problem {
  code: ProblemCode;
  title: Summary;
  detail: Detail;
  fix: Detail;
}

@error
model ProblemResponse {
  @statusCode statusCode: 400 | 401 | 403 | 404 | 409 | 410 | 413 | 422 | 429 | 500 | 502 | 503;
  @body body: Problem;
}

model SessionPath {
  @doc("""
    The session's sessionId or its name, within the caller's tenant. A sessionId reads the session as
    it always has. A name, two words of letters joined by one space, matches the tenant's session with
    that name without regard to case, never an Archived one. Always act on an Archived session by its
    sessionId: a live session may have taken its name, and a request by name then acts on the live
    session. A reference that is neither a UUID nor such a name is refused InvalidRequest (400); a
    well-formed reference that matches no session of the tenant is refused NotFound (404).
    """)
  @path
  sessionId: EntityId;
}

model TurnPath {
  @path turnId: EntityId;
}

model HostPath {
  @path hostId: EntityId;
}

model DevicePath {
  @path deviceId: EntityId;
}

model EnrolmentTokenPath {
  @path enrolmentTokenId: EntityId;
}

model OAuthGrantPath {
  @path grantId: EntityId;
}

model SnapshotPath {
  @path snapshotId: EntityId;
}

model PersonaPath {
  @path personaId: EntityId;
}

model CrewPath {
  @path crewId: EntityId;
}

model MemberPath {
  @path principalId: EntityId;
}

model InvitationPath {
  @path invitationId: EntityId;
}

model SecretSetPath {
  @path secretSetId: EntityId;
}

model SecretMemberPath {
  ...SecretSetPath;
  @path name: SecretName;
}

model GitHubInstallationPath {
  @path installationId: GitHubId;
}

model GitHubRepositoryPath {
  @path owner: GitHubLogin;
  @path name: GitHubRepositoryName;
}

model GitHubInstallStartQuery {
  @doc("A page on the dashboard's origin the browser returns to once GitHub sends the installer back.")
  @query
  returnUrl?: HttpUrl;

  @doc("The GitHub account to install on; GitHub then opens on that account instead of asking which one.")
  @query
  gitHubAccountId?: GitHubId;
}

model SignUp is Create<Tenant> {}

model Whoami {
  tenant: Tenant;
  principal: Principal;
}

@doc("The tenant and principal the caller acts as, whether the caller is a person or a turn, and the origin of the API that answered.")
model WhoamiWithEndpoint {
  ...Whoami;
  endpoint: HttpUrl;
  caller: RequestCaller;

  @doc("Whether the caller may change the limits of the deployment. Absent from a deployment that knows no operator.")
  operator?: boolean;
}

@doc("The OAuth error codes of RFC 6749, RFC 7591, RFC 8628 and RFC 8707 the control plane answers with.")
enum OAuthErrorCode {
  InvalidRequest: "invalid_request",
  InvalidClient: "invalid_client",
  InvalidGrant: "invalid_grant",
  UnsupportedGrantType: "unsupported_grant_type",
  UnsupportedResponseType: "unsupported_response_type",
  InvalidTarget: "invalid_target",
  InvalidClientMetadata: "invalid_client_metadata",
  InvalidRedirectUri: "invalid_redirect_uri",
  AuthorizationPending: "authorization_pending",
  SlowDown: "slow_down",
  AccessDenied: "access_denied",
  ExpiredToken: "expired_token",
}

@doc("An OAuth refusal, in the wire shape RFC 6749 gives it, so stock OAuth and device-flow clients read it.")
model OAuthError {
  error: OAuthErrorCode;
  error_description: Detail;
}

@error
model OAuthErrorResponse {
  @statusCode statusCode: 400 | 405 | 429;
  @body body: OAuthError;
}

model DeviceCodeRequest {
  device_name: DisplayName;
}

@doc("RFC 8628 device authorization, in its snake_case wire shape.")
model DeviceAuthorization {
  device_code: Token;
  user_code: Token;
  verification_uri: HttpUrl;
  verification_uri_complete: HttpUrl;
  @minValue(1) expires_in: int32;
  @minValue(1) interval: int32;
}

@doc("A user code the signed-in principal approves or denies, as the terminal printed it.")
model DeviceDecision {
  userCode: Token;
}

@doc("A user code the signed-in principal approves, and the tenant of theirs the device acts in.")
model DeviceApproval {
  userCode: Token;
  tenantId: EntityId;
}

model InvitationCreate is Create<Invitation>;

@doc("""
  A new invitation. `acceptUrl` carries the signed, single-use token and is shown here once: the
  control plane sends no email, so pass the link to the invitee yourself.
  """)
model InvitationCreated {
  invitation: Invitation;
  acceptUrl: HttpUrl;
}

@doc("The token of an invitation's accept link.")
model InvitationAccept {
  @minLength(1) token: Token;
}

model DeviceTokenRequest {
  grant_type: "urn:ietf:params:oauth:grant-type:device_code";
  device_code: Token;
}

model DeviceToken {
  access_token: Token;
  token_type: "Bearer";
}

@doc("RFC 9728 metadata for the hosted MCP endpoint.")
model ProtectedResourceMetadata {
  resource: HttpUrl;
  @maxItems(20) authorization_servers: HttpUrl[];
  @maxItems(20) scopes_supported: ShortText[];
  @maxItems(20) bearer_methods_supported: ShortText[];
  resource_name: Summary;
}

@doc("RFC 8414 metadata for the control plane's OAuth authorization server.")
model AuthorizationServerMetadata {
  issuer: HttpUrl;
  authorization_endpoint: HttpUrl;
  token_endpoint: HttpUrl;
  revocation_endpoint: HttpUrl;
  registration_endpoint: HttpUrl;
  @maxItems(20) scopes_supported: ShortText[];
  @maxItems(20) response_types_supported: ShortText[];
  @maxItems(20) response_modes_supported: ShortText[];
  @maxItems(20) grant_types_supported: ShortText[];
  @maxItems(20) token_endpoint_auth_methods_supported: ShortText[];
  @maxItems(20) code_challenge_methods_supported: ShortText[];
  authorization_response_iss_parameter_supported: boolean;
  resource_indicators_supported: boolean;
}

@doc("RFC 7591 dynamic client registration. Only the redirect addresses and the name are read.")
model OAuthClientRegistration {
  @minItems(1) @maxItems(10) redirect_uris: HttpUrl[];
  client_name?: Summary;
}

model OAuthClient {
  client_id: ShortText;
  client_id_issued_at: int64;
  client_name: Summary;
  @maxItems(20) redirect_uris: HttpUrl[];
  @maxItems(1000) grant_types: ShortText[];
  @maxItems(1000) response_types: ShortText[];
  token_endpoint_auth_method: "none";
  scope: Summary;
}

model OAuthClientRegistered {
  @statusCode statusCode: 201;
  @body body: OAuthClient;
}

model OAuthAuthorizeQuery {
  @query response_type: ShortText;
  @query client_id: ShortText;
  @query redirect_uri?: UrlText;
  @query state?: ShortText;
  @query code_challenge: Token;
  @query code_challenge_method: ShortText;
  @query resource?: UrlText;
}

@doc("Where the browser goes next: the consent page, or the client's callback carrying an error.")
model SeeOther {
  @statusCode statusCode: 303;
  @header location: UrlText;
}

@doc("An RFC 6749 authorization code redemption, with the PKCE verifier and the RFC 8707 resource.")
model OAuthAuthorizationCodeRequest {
  grant_type: "authorization_code";
  client_id: ShortText;
  code: Token;
  code_verifier: Token;
  redirect_uri: UrlText;
  resource?: UrlText;
}

@doc("An RFC 6749 refresh, which spends the refresh token and issues a new pair.")
model OAuthRefreshTokenRequest {
  grant_type: "refresh_token";
  client_id: ShortText;
  refresh_token: Token;
  resource?: UrlText;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "grant_type" })
union OAuthTokenRequest {
  authorization_code: OAuthAuthorizationCodeRequest,
  refresh_token: OAuthRefreshTokenRequest,
}

model OAuthToken {
  access_token: Token;
  token_type: "Bearer";
  expires_in: int32;
  refresh_token: Token;
  scope: Summary;
}

@doc("An RFC 7009 revocation by a public client: the token and every token of its grant stop working. An unknown token is answered as revoked.")
model OAuthRevocationRequest {
  token: Token;
  client_id: ShortText;
  token_type_hint?: ShortText;
}

model OAuthRevoked {
  @statusCode statusCode: 200;
}

model EnrolmentTokenMint {
  @minValue(60) @maxValue(86400) expiresInSeconds: int32;
}

@doc("A freshly minted enrolment token. `token` is shown here once and never again.")
model MintedEnrolmentToken {
  enrolmentToken: EnrolmentToken;
  token: Token;

  @doc("Downloads, installs and enrols the supervisor on a new host. It holds no token: it reads `token` from stdin.")
  installCommand: Detail;
}

model HostEnrol is Create<HostBase> {
  @minLength(1) enrolmentToken: Token;
}

@doc("""
  Changes the host fields it names and leaves every other field as it is. It names at least one
  field, never null, and no other key.
  """)
@TypeSpec.OpenAPI.extension("minProperties", 1)
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model HostPatch is OptionalProperties<PickProperties<HostBase, "name" | "memoryOversubscriptionPercent" | "diskOversubscriptionPercent" | "placement" | "weight" | "runtime">>;

@doc("A host as enrolment returns it to the supervisor, without the admission policy, the weight and the runtime patch the control plane keeps.")
model EnrolledHost is OmitProperties<TenantApi.HostRecord, "memoryOversubscriptionPercent" | "diskOversubscriptionPercent" | "placement" | "weight" | "runtime">;

@doc("Replaces every label of a host.")
model HostLabels {
  @maxItems(64) labels: HostLabel[];
}

@doc("Adds and removes labels of a host; every label it names in neither list stays.")
model HostLabelsPatch {
  @doc("Labels to add; a label the host already has stays once.")
  @maxItems(64) add?: HostLabel[];

  @doc("Labels to remove; a label the host does not have is ignored.")
  @maxItems(64) remove?: HostLabel[];
}

model SessionStart is Create<SessionBase> {
  prompt: Prompt;
  @doc("The box mode the session stores, which takes no effect, as BoxRetention defines; left out, the session stores its persona's boxRetention.")
  boxRetention?: BoxRetention;

  @doc("The session's tags, each once; none when left out.")
  @maxItems(16)
  tags?: SessionTag[];

  @doc("Boot the plain base image and skip the prebuild on every box the session ever boots, in every configuration status; false when left out.")
  noPrebuild?: boolean;

  @doc("The memory in MiB of the boxes the session boots; left out, the session takes its persona's boxMemoryMib at the start.")
  @minValue(512)
  @maxValue(65536)
  boxMemoryMib?: int32;
}

@doc("A start from an open GitHub issue: the control plane reads the issue and writes the first prompt, which asks for the branch ticket/<issueNumber>-<slug of the title> and a draft pull request that closes the issue.")
model SessionStartFromIssue {
  personaId: EntityId;
  owner: GitHubLogin;
  name: GitHubRepositoryName;
  issueNumber: GitHubIssueNumber;

  @doc("The model the session runs. Left out, the model in the persona's harness settings applies, then the harness's own default.")
  `model`?: ModelName;

  @doc("The box mode the session stores, which takes no effect, as BoxRetention defines; left out, the session stores its persona's boxRetention.")
  boxRetention?: BoxRetention;

  @doc("The session's tags, each once; none when left out.")
  @maxItems(16)
  tags?: SessionTag[];

  @doc("Boot the plain base image and skip the prebuild on every box the session ever boots, in every configuration status; false when left out.")
  noPrebuild?: boolean;

  @doc("The memory in MiB of the boxes the session boots; left out, the session takes its persona's boxMemoryMib at the start.")
  @minValue(512)
  @maxValue(65536)
  boxMemoryMib?: int32;
}

@doc("Changes the memory of the boxes a session boots from now on.")
model SessionPatch {
  @minValue(512)
  @maxValue(65536)
  boxMemoryMib: int32;
}

@doc("Replaces every tag of a session.")
model SessionTags {
  @maxItems(16)
  tags: SessionTag[];
}

model BulkSessionIds {
  @minItems(1)
  @maxItems(50)
  sessionIds: EntityId[];
}

model BulkSessionArchive {
  kind: "Archive";
}

model BulkSessionSetTags {
  kind: "SetTags";
  ...SessionTags;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union BulkSessionChange {
  Archive: BulkSessionArchive,
  SetTags: BulkSessionSetTags,
}

model BulkSessionEdit {
  ...BulkSessionIds;
  edit: BulkSessionChange;
}

model BulkSessionEdited {
  kind: "Edited";
  sessionId: EntityId;
  session: Session;
}

model BulkSessionEditRefused {
  kind: "Refused";
  sessionId: EntityId;
  problem: Problem;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union BulkSessionEditOutcome {
  Edited: BulkSessionEdited,
  Refused: BulkSessionEditRefused,
}

model BulkSessionEditResult {
  @maxItems(50)
  results: BulkSessionEditOutcome[];
}

@doc("Adds and removes tags of a session; every tag it names in neither list stays.")
model SessionTagsPatch {
  @doc("Tags to add; a tag the session already has stays once.")
  @maxItems(16) add?: SessionTag[];

  @doc("Tags to remove; a tag the session does not have is ignored.")
  @maxItems(64) remove?: SessionTag[];
}

@doc("The answer to a start, sent before the harness writes anything.")
model StartedSession {
  session: Session;
  turn: Turn;
}

@doc("The answer to a start from an issue: the start's answer and the issue the session works.")
model StartedSessionFromIssue {
  ...StartedSession;
  issue: SessionIssue;
}

model SessionListQuery {
  ...PickProperties<ListQuery<SessionListOrder>, "search">;

  @query state?: SessionState;

  @query
  @format("uuid")
  hostId?: EntityId;

  @doc("Keep only the sessions whose latest turn last changed state at or before this time.")
  @query
  lastTurnBefore?: offsetDateTime;

  @doc("Keep only the sessions that carry this tag; repeat it to keep those that carry every tag named.")
  @query(#{ explode: true })
  @maxItems(16)
  tag?: SessionTag[];

  @doc("Keep only the sessions this trigger started.")
  @query
  triggerId?: EntityId;

  @doc("Keep only the sessions of this persona.")
  @query
  @format("uuid")
  personaId?: EntityId;

  @doc("Keep only the sessions that run this harness.")
  @query
  harness?: Harness;

  @query
  @minValue(1)
  @maxValue(50)
  limit: int32;

  @doc("Start after this page cursor of the previous page in the list's order.")
  @query
  after?: SessionPageCursor;

  @doc("The order of the list; UpdatedDescending when left out.")
  @query
  order?: SessionListOrder;

  @doc("Whether the page carries its total. True when left out.")
  @query
  withTotal?: boolean;
}

model SessionPage is ListPage<SessionSummary, SessionPageCursor> {
  @doc("The number of sessions matching the filters across all pages. Left out when withTotal is false. Older servers omit it.")
  @minValue(0)
  total?: int64;
}

enum MembershipListOrder {
  @doc("Newest membership first, then by tenant ID.")
  CreatedDescending: "CreatedDescending",

  @doc("Oldest membership first, then by tenant ID.")
  CreatedAscending: "CreatedAscending",

  @doc("By tenant name from A to Z, then by tenant ID.")
  NameAscending: "NameAscending",

  @doc("By tenant name from Z to A, then by tenant ID.")
  NameDescending: "NameDescending",
}

model MembershipListQuery is ListQuery<MembershipListOrder> {
  @doc("Keep only the memberships in this role.")
  @query
  role?: PrincipalRole;
}

model MembershipPage is ListPage<Membership>;

enum PrincipalListOrder {
  @doc("Newest first by creation time, then by principal ID.")
  CreatedDescending: "CreatedDescending",

  @doc("Oldest first by creation time, then by principal ID.")
  CreatedAscending: "CreatedAscending",

  @doc("Most recently updated first, then by principal ID.")
  UpdatedDescending: "UpdatedDescending",

  @doc("Least recently updated first, then by principal ID.")
  UpdatedAscending: "UpdatedAscending",

  @doc("By email from A to Z, then by principal ID.")
  EmailAscending: "EmailAscending",

  @doc("By email from Z to A, then by principal ID.")
  EmailDescending: "EmailDescending",

  @doc("By role from A to Z, then by principal ID.")
  RoleAscending: "RoleAscending",

  @doc("By role from Z to A, then by principal ID.")
  RoleDescending: "RoleDescending",
}

model PrincipalListQuery is CountedListQuery<PrincipalListOrder> {
  @doc("Keep only the principals in this role.")
  @query
  role?: PrincipalRole;
}

model PrincipalPage is CountedListPage<Principal>;

enum InvitationListOrder {
  @doc("Newest first by creation time, then by invitation ID.")
  CreatedDescending: "CreatedDescending",

  @doc("Oldest first by creation time, then by invitation ID.")
  CreatedAscending: "CreatedAscending",

  @doc("Soonest to expire first, then by invitation ID.")
  ExpiresAscending: "ExpiresAscending",

  @doc("Latest to expire first, then by invitation ID.")
  ExpiresDescending: "ExpiresDescending",

  @doc("By email from A to Z, then by invitation ID.")
  EmailAscending: "EmailAscending",

  @doc("By email from Z to A, then by invitation ID.")
  EmailDescending: "EmailDescending",

  @doc("By role from A to Z, then by invitation ID.")
  RoleAscending: "RoleAscending",

  @doc("By role from Z to A, then by invitation ID.")
  RoleDescending: "RoleDescending",
}

model InvitationListQuery is CountedListQuery<InvitationListOrder> {
  @doc("Keep only the invitations to this role.")
  @query
  role?: PrincipalRole;
}

model InvitationPage is CountedListPage<Invitation>;

enum DeviceListOrder {
  @doc("Newest first by sign-in time, then by device ID.")
  CreatedDescending: "CreatedDescending",

  @doc("Oldest first by sign-in time, then by device ID.")
  CreatedAscending: "CreatedAscending",

  @doc("Most recently used first, then by device ID.")
  LastUsedDescending: "LastUsedDescending",

  @doc("Least recently used first, then by device ID.")
  LastUsedAscending: "LastUsedAscending",

  @doc("By name from A to Z, then by device ID.")
  NameAscending: "NameAscending",

  @doc("By name from Z to A, then by device ID.")
  NameDescending: "NameDescending",
}

model DeviceListQuery is CountedListQuery<DeviceListOrder>;

model DevicePage is CountedListPage<Device>;

model EnrolmentTokenListQuery is ListQuery<TimestampListOrder>;

model EnrolmentTokenPage is ListPage<EnrolmentToken>;

enum HostListOrder {
  ...NamedListOrder,

  @doc("By state from A to Z, then by host ID.")
  StateAscending: "StateAscending",

  @doc("By state from Z to A, then by host ID.")
  StateDescending: "StateDescending",

  @doc("Longest since its last report first, hosts without one last, then by host ID.")
  LastReportAscending: "LastReportAscending",

  @doc("Most recent report first, hosts without one last, then by host ID.")
  LastReportDescending: "LastReportDescending",
}

model HostListQuery is CountedListQuery<HostListOrder> {
  @doc("Keep only the hosts in this state.")
  @query
  state?: HostState;

  @doc("Keep only the hosts of this architecture.")
  @query
  architecture?: HostArchitecture;

  @doc("Keep only the hosts with this label; repeat it to keep those with every label named.")
  @query(#{ explode: true })
  @maxItems(64)
  label?: HostLabel[];
}

model HostPage is CountedListPage<Host>;

model HostUsageListQuery is ListQuery<TimestampListOrder>;

model HostUsagePage is ListPage<HostUsageRead>;

model CredentialHandoverListQuery is ListQuery<CreatedListOrder> {
  @doc("Keep only the handovers of this turn.")
  @query
  turnId?: EntityId;
}

model CredentialHandoverPage is ListPage<CredentialHandover>;

model StopFailureListQuery is ListQuery<CreatedListOrder> {
  @doc("Keep only the stop failures with this reason.")
  @query
  reason?: StopFailureReason;
}

model StopFailurePage is ListPage<StopFailure>;

model TurnListQuery is ListQuery<TimestampListOrder> {
  @doc("Keep only the turns in this state.")
  @query
  state?: TurnState;
}

model TurnPage is ListPage<TurnSummary>;

model SteerListQuery is ListQuery<CreatedListOrder> {
  @doc("Keep only the steers in this state.")
  @query
  state?: SteerState;
}

model SteerPage is ListPage<Steer>;

model SnapshotListQuery is ListQuery<TimestampListOrder> {
  @doc("Keep only the snapshots of this turn.")
  @query
  turnId?: EntityId;
}

model SnapshotPage is ListPage<Snapshot>;

alias TurnStatusFields = {
  turnId: EntityId;

  @doc("When the turn last changed state.")
  changedAt: offsetDateTime;
};

model OfferedTurnStatus {
  ...TurnStatusFields;
  state: TurnState.Offered;
}

model RunningTurnStatus {
  ...TurnStatusFields;
  state: TurnState.Running;
}

model CompletedTurnStatus {
  ...TurnStatusFields;
  state: TurnState.Completed;
}

model FailedTurnStatus {
  ...TurnStatusFields;
  state: TurnState.Failed;
  reason: TurnFailureReason;
}

model UnknownTurnStatus {
  ...TurnStatusFields;
  state: TurnState.Unknown;
}

@doc("The state of a session's latest turn. Read the turn for its prompt, goal and failure text.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union TurnStatus {
  Offered: OfferedTurnStatus,
  Running: RunningTurnStatus,
  Completed: CompletedTurnStatus,
  Failed: FailedTurnStatus,
  Unknown: UnknownTurnStatus,
}

@doc("What an open session does now. A session is open until it is Archived.")
model SessionStatus {
  sessionId: EntityId;

  @doc("The session's name, or its sessionId when it has none.")
  label: ShortText;

  state: SessionState;

  @doc("When the session entered this state.")
  enteredAt: offsetDateTime;

  personaId: EntityId;
  repository: RepositoryUrl;
  @maxItems(16) tags: SessionTag[];
  lastTurn: TurnStatus;

  @doc("The turns that wait behind the running one.")
  @minValue(0)
  waitingTurns: int32;
}

model SessionStatusQuery is PickProperties<SessionListQuery, "tag" | "limit" | "after">;

model SessionStatusPage is ListPage<SessionStatus, SessionPageCursor>;

@doc("Everything a session's page shows. Each page is the first 20 of its list, and its nextCursor continues on the list operation of that name.")
model SessionView {
  session: SessionSummary;
  turns: TurnPage;
  snapshots: SnapshotPage;
  credentialHandovers: CredentialHandoverPage;
  stopFailures: StopFailurePage;
  triggers: TriggerPage;

  @doc("The conditions the session that started this one set on it. Left out when it set none.")
  smartSubscription?: SmartSubscription;
}

model HarnessListQuery is CountedListQuery<HarnessListOrder> {
  @doc("Keep only this harness.")
  @query
  harness?: Harness;
}

model HarnessCatalogPage is CountedListPage<HarnessCatalogEntry>;

enum PersonaListOrder {
  @doc("Newest first by creation time, then by persona ID.")
  CreatedDescending: "CreatedDescending",

  @doc("Oldest first by creation time, then by persona ID.")
  CreatedAscending: "CreatedAscending",

  @doc("Most recently updated first, then by persona ID.")
  UpdatedDescending: "UpdatedDescending",

  @doc("Least recently updated first, then by persona ID.")
  UpdatedAscending: "UpdatedAscending",

  @doc("By name from A to Z, then by persona ID.")
  NameAscending: "NameAscending",

  @doc("By name from Z to A, then by persona ID.")
  NameDescending: "NameDescending",

  @doc("By harness from A to Z, then by name.")
  HarnessAscending: "HarnessAscending",

  @doc("By harness from Z to A, then by name.")
  HarnessDescending: "HarnessDescending",

  @doc("Least recently used first, personas never used last, then by persona ID.")
  LastUsedAscending: "LastUsedAscending",

  @doc("Most recently used first, personas never used last, then by persona ID.")
  LastUsedDescending: "LastUsedDescending",
}

model PersonaListQuery is CountedListQuery<PersonaListOrder> {
  @doc("Keep only the personas of this harness.")
  @query
  harness?: Harness;

  @doc("Keep only the personas that list this secret set.")
  @query
  secretSetId?: EntityId;
}

model PersonaPage is CountedListPage<PersonaSummaryRead>;

model CrewListQuery is ListQuery<NamedListOrder> {
  @doc("Keep only the crews with this foreman persona.")
  @query
  foremanPersonaId?: EntityId;
}

model CrewPage is ListPage<Crew>;

enum ConnectionListOrder {
  @doc("By kind from A to Z.")
  KindAscending: "KindAscending",

  @doc("By kind from Z to A.")
  KindDescending: "KindDescending",
}

model ConnectionListQuery is ListQuery<ConnectionListOrder> {
  @doc("Keep only the connections in this state.")
  @query
  state?: ConnectionState;
}

model ConnectionPage is ListPage<ConnectionSummary>;

enum OAuthGrantListOrder {
  @doc("Most recently issued a token first, then by grant ID.")
  LastIssuedDescending: "LastIssuedDescending",

  @doc("Least recently issued a token first, then by grant ID.")
  LastIssuedAscending: "LastIssuedAscending",

  @doc("By client name from A to Z, then by grant ID.")
  ClientNameAscending: "ClientNameAscending",

  @doc("By client name from Z to A, then by grant ID.")
  ClientNameDescending: "ClientNameDescending",
}

model OAuthGrantListQuery is ListQuery<OAuthGrantListOrder>;

model OAuthGrantPage is ListPage<OAuthGrant>;

enum SecretSetListOrder {
  ...NamedListOrder,

  @doc("By the soonest expiry of a member, soonest first, sets that never expire last, then by secret set ID.")
  ExpiresAscending: "ExpiresAscending",

  @doc("By the soonest expiry of a member, latest first, sets that never expire last, then by secret set ID.")
  ExpiresDescending: "ExpiresDescending",
}

model SecretSetListQuery is CountedListQuery<SecretSetListOrder>;

model SecretSetPage is CountedListPage<SecretSet>;

model SessionStopQuery {
  @doc("""
    Also cancel the session's turns: the running turn ends at once, it and every queued turn fail
    Cancelled, the host stops its harness, then snapshots and frees the box as a plain stop does. Left
    out, a stop is refused while any turn runs or waits.
    """)
  @query
  cancelTurn?: boolean;
}

model TurnSend is Create<TurnBase> {
  @doc("The model this turn and the session's later turns run. Left out, the session keeps its model.")
  `model`?: ModelName;
}

model MetricWindow {
  @doc("The start of the window; Day buckets start at midnight in its offset, and every answered time is in its offset.")
  @query
  from: offsetDateTime;

  @doc("The end of the window, after `from`.")
  @query
  to: offsetDateTime;

  @doc("dimension:value; one key repeated is OR, different keys AND")
  @query(#{ explode: true })
  @maxItems(32) filter?: Summary[];
}

model MetricPath {
  @path metric: MetricName;
}

model MetricSeriesQuery {
  ...MetricWindow;
  @query bucket: MetricBucket;

  @doc("Up to two dimensions to group the series by; left out, every series merges into one.")
  @query(#{ explode: true })
  @maxItems(2)
  groupBy?: ShortText[];
}

enum MetricTurnOrder {
  @doc("Newest first by creation time, then by turn ID.")
  CreatedDescending: "CreatedDescending",

  @doc("Oldest first by creation time, then by turn ID.")
  CreatedAscending: "CreatedAscending",

  @doc("Highest value first, then by turn ID.")
  ValueDescending: "ValueDescending",
}

model MetricTurnQuery {
  ...MetricWindow;

  @doc("Read the points of this session alone.")
  @query
  sessionId?: EntityId;

  @doc("The order of the points; left out, CreatedAscending. CreatedDescending reads the newest points first, such as a credential's last quota.used readings.")
  @query
  order?: MetricTurnOrder;

  @doc("The cursor of the previous page; leave it out to read from the first point in `order`.")
  @query
  cursor?: Summary;
}

model TranscriptQuery {
  @doc("The cursor of an earlier page: the lineSeq after which this page starts. Leave it out to read from the first line.")
  @query
  after?: Sequence;

  @doc("Read the lines of this turn alone.")
  @query
  turnId?: EntityId;

  @doc("The most lines the page holds, counting kept lines on a compact page. Left out, a raw page holds up to the transcript chunk size and a compact page has no line cap. A page reads on across stored chunks until it holds `limit` lines, reaches `maxBytes` or reaches the last line.")
  @query
  @minValue(1)
  @maxValue(1000)
  limit?: int32;

  @doc("The most bytes the page holds, cut on a line boundary; 32768 when left out. A raw page counts the stored JSONL lines it reads, a compact page the text it returns. A page always holds at least one line.")
  @query
  @minValue(1)
  @maxValue(1048576)
  maxBytes?: int32;

  @doc("Keep the text the assistant wrote, shorten each tool call to one line naming the tool and its first argument, keep one line per token, cost or error report the harness writes, show a line that is not JSON as a short report of its own text, and drop tool results and every other line. The host stores such a line in place of a harness line over 1 MiB. Only a session whose harness has compactTranscript in the harness catalog accepts it. An older control plane refuses the read at a line that is not JSON with TranscriptLineUnreadable. Dropped lines still advance the cursor, and a compact page reads on past them, up to 8 reads of transcriptChunkLines lines each, until it holds `limit` lines, reaches `maxBytes` or reaches the last line; a page that reaches 8 reads answers with the lines it holds, none when every line it read was dropped, and moves the cursor on.")
  @query
  compact?: boolean;
}

@doc("""
  A page of a session's transcript: Raw holds the stored lines, Compact (a read with compact) the
  kept text grouped by turn. `cursor` is the lineSeq the page read up to, dropped lines included,
  or the `after` the read passed when nothing was read; pass it as `after` to read on.
  `finished` is true when no turn is in flight and no line follows `cursor`.
  """)
@discriminated(#{ envelope: "none", discriminatorPropertyName: "form" })
union TranscriptPage {
  Raw: RawTranscriptPage,
  Compact: CompactTranscriptPage,
}

@doc("A page of a session's harness-native JSONL lines.")
model RawTranscriptPage {
  form: "Raw";
  sessionState: SessionState;
  @maxItems(10000) lines: TranscriptLine[];
  cursor: Sequence;
  finished: boolean;
}

@doc("A page of a session's compact transcript: the session named once, and each turn once above its kept lines.")
model CompactTranscriptPage {
  form: "Compact";
  sessionId: EntityId;
  sessionState: SessionState;
  @maxItems(10000) turns: CompactTranscriptTurn[];
  cursor: Sequence;
  finished: boolean;
}

@doc("The kept lines of one turn on a compact page, in order.")
model CompactTranscriptTurn {
  turnId: EntityId;
  @maxItems(1000) lines: CompactTranscriptLine[];
}

model CompactTextPart {
  kind: "Text";
  text: LongText;
}

model CompactToolCallPart {
  kind: "ToolCall";
  tool: ShortText;
  argument: LongText;
}

@doc("What the harness reported one step or one run of the turn used. A turn holds several when the harness reports per step or runs more than once, and their amounts add up to the cost the harness reported. A report without an amount is not in that sum.")
model CompactReportUsage {
  @doc("The cost in micro-US-dollars. Left out when the harness reports tokens only.")
  @minValue(0)
  costMicroUsd?: int64;
}

model CompactReportPart {
  kind: "Report";
  text: LongText;

  @doc("Set on a token or cost report, and left out on an error and on a line that is not JSON. An older control plane leaves it out on every report.")
  usage?: CompactReportUsage;
}

@doc("One piece of a compact line: what the assistant wrote, one tool call, one token, cost or error report, or the text of a line that is not JSON.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union CompactTranscriptPart {
  Text: CompactTextPart,
  ToolCall: CompactToolCallPart,
  Report: CompactReportPart,
}

@doc("One kept line of a compact page: assistant text, or a tool call shortened to one line.")
model CompactTranscriptLine {
  lineSeq: Sequence;
  text: LongText;

  @doc("The line split into its parts, in order. A control plane before this field sends only text.")
  @maxItems(1000)
  parts?: CompactTranscriptPart[];

  @doc("When the control plane received the line, in Unix epoch milliseconds. Lines that arrive in one batch share it. An older control plane leaves it out.")
  createdAt?: int64;
}

@doc("A page of the tenant's personas with file metadata and no file content.")
model PersonaMetadataList is CountedListPage<PersonaMetadataRead>;

@doc("A new persona with its whole file set: at most PersonaFileLimit.PersonaBytes together, each at a path its harness accepts.")
model PersonaCreate is Create<Persona> {
  @doc("The persona's whole list of secret sets. Left out, secretSetId names its only set.")
  @minItems(1) @maxItems(100) secretSetIds?: EntityId[];

  @doc("The persona's files; none when left out.")
  @maxItems(100) files?: PersonaFileWrite[];

  @doc("The tools in PATH order. Left out, the persona has no tools.")
  @maxItems(4) toolIds?: EntityId[];

  @doc("The box mode the persona stores, which takes no effect, as BoxRetention defines; left out, the persona stores Auto.")
  boxRetention?: BoxRetention;

  @doc("Whether the persona's sessions reach the Tumpel MCP server; left out, false.")
  tumpelMcp?: boolean;

  @doc("The persona's lifecycle timeouts. Left out, the persona sets none.")
  sessionLifecycle?: SessionLifecycleTimeouts;
}

@doc("Replaces the persona's name, connectors, box memory, box retention, Tumpel MCP and whole file set: a file the update leaves out is deleted, a box memory it leaves out goes back to BoxMemoryLimit.DefaultMib, a stored box retention it leaves out goes back to Auto, and a tumpelMcp it leaves out goes back to false. The harness is fixed at create.")
model PersonaUpdate is Update<Persona> {
  @doc("The singleton secret set for a legacy write. When the write sends both fields, secretSetId must appear in secretSetIds. A write with only secretSetId for a persona listing several sets returns Conflict (409), lists the sets and asks for secretSetIds. Leave out both set fields to keep the list.")
  secretSetId?: EntityId;

  @doc("Replaces the persona's whole list of secret sets.")
  @minItems(1) @maxItems(100) secretSetIds?: EntityId[];

  @maxItems(100) files: PersonaFileWrite[];

  @doc("Replaces the tools in PATH order. Left out, the list stays as it is.")
  @maxItems(4) toolIds?: EntityId[];

  @doc("The box mode the persona stores, which takes no effect, as BoxRetention defines; left out, the persona stores Auto.")
  boxRetention?: BoxRetention;

  @doc("Whether the persona's sessions reach the Tumpel MCP server; left out, false.")
  tumpelMcp?: boolean;

  @doc("The persona's lifecycle timeouts: a sent object replaces all three, and {} clears them. Left out, the persona keeps its timeouts.")
  sessionLifecycle?: SessionLifecycleTimeouts;
}

@doc("Changes the persona fields it names and keeps every other field and file. A patch with secretSetIds replaces the list. A patch with only secretSetId for a persona listing several sets returns Conflict (409), lists the sets and asks for secretSetIds. The harness is fixed at create, and files change through a file patch.")
model PersonaPatch is OptionalProperties<Update<Persona>> {
  @doc("The singleton secret set for a legacy write. When the patch sends both fields, secretSetId must appear in secretSetIds.")
  secretSetId?: EntityId;

  @doc("Replaces the persona's whole list of secret sets.")
  @minItems(1) @maxItems(100) secretSetIds?: EntityId[];

  @doc("Replaces the tools in PATH order. Left out, the list stays as it is.")
  @maxItems(4) toolIds?: EntityId[];

  @doc("The box mode the persona stores, which takes no effect, as BoxRetention defines; left out, it stays as it is.")
  boxRetention?: BoxRetention;

  @doc("Whether the persona's sessions reach the Tumpel MCP server; left out, it stays as it is.")
  tumpelMcp?: boolean;

  @doc("The persona's lifecycle timeouts: a sent object replaces all three, and {} clears them. Left out, they stay as they are.")
  sessionLifecycle?: SessionLifecycleTimeouts;
}

enum PersonaFilePatchKind {
  @doc("Adds the file, or replaces the file at its path.")
  Put: "Put",

  @doc("Deletes the file at the path.")
  Remove: "Remove",

  @doc("Replaces the one occurrence of oldText in the file at the path with newText.")
  Edit: "Edit",
}

model PutPersonaFilePatch {
  kind: PersonaFilePatchKind.Put;
  file: PersonaFileWrite;
}

model RemovePersonaFilePatch {
  kind: PersonaFilePatchKind.Remove;
  path: PersonaFilePath;
}

model EditPersonaFilePatch {
  kind: PersonaFilePatchKind.Edit;
  path: PersonaFilePath;
  @minLength(1) oldText: PersonaFileContent;
  newText: PersonaFileContent;
}

@doc("One change to one file of a persona; every other file is left as it is.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union PersonaFilePatch {
  Put: PutPersonaFilePatch,
  Remove: RemovePersonaFilePatch,
  Edit: EditPersonaFilePatch,
}

@doc("Asks for a presigned upload of one persona file larger than PersonaFileLimit.InlineFileBytes, named by the sha256 of its bytes.")
model PersonaFileUploadRequest {
  digest: Sha256Digest;
  sizeBytes: PersonaFileSize;
}

@doc("""
  Where to PUT the file's bytes: `uploadUrl` is a presigned PUT of the blob stored under `digest`
  alone, valid until `uploadExpiresAt`. Once uploaded, name the file in a persona write as a
  Stored file with this digest and size; the control plane checks the stored object before it
  accepts the write.
  """)
model PersonaFileUpload {
  digest: Sha256Digest;
  sizeBytes: PersonaFileSize;
  uploadUrl: HttpUrl;
  uploadExpiresAt: offsetDateTime;
}

model SecretSetCreate is Create<SecretSet> {
  @maxItems(200) secrets: SecretValue[];
}

@doc("""
  Sets the set's name and its list of members. A member the update leaves out is deleted with its
  value. A member sent without a value keeps the value stored under its previousName, or under its
  name when it is not renamed.
  """)
model SecretSetUpdate is Update<SecretSet> {
  @maxItems(200) secrets: SecretMemberUpdate[];
}

@doc("""
  Changes the set's name when it names one, and writes each member it lists as an update does: a
  member sent without a value keeps the value stored under its previousName, or under its name when
  it is not renamed. Every member it leaves out keeps its value.
  """)
model SecretSetPatch is OptionalProperties<Update<SecretSet>> {
  @maxItems(200) secrets?: SecretMemberUpdate[];
}

@route("/healthz")
@useAuth(NoAuth)
@get
op health(): Health;

@route("/.well-known")
namespace WellKnown {
  @route("/oauth-protected-resource")
  @useAuth(NoAuth)
  @get
  op protectedResource(): ProtectedResourceMetadata;

  @route("/oauth-protected-resource/mcp")
  @useAuth(NoAuth)
  @get
  op protectedResourceForMcp(): ProtectedResourceMetadata;

  @route("/oauth-authorization-server")
  @useAuth(NoAuth)
  @get
  op authorizationServer(): AuthorizationServerMetadata;

  @route("/oauth-authorization-server/mcp")
  @useAuth(NoAuth)
  @get
  op authorizationServerForMcp(): AuthorizationServerMetadata;

  @doc("The issuer discovery document; answers on the issuer hostname only.")
  @route("/openid-configuration")
  @useAuth(NoAuth)
  @get
  op openIdConfiguration(): OpenIdConfiguration;

  @doc("The issuer public keys; answers on the issuer hostname only.")
  @route("/jwks.json")
  @useAuth(NoAuth)
  @get
  op jwks(): IssuerJwks;
}

@doc("The OAuth 2.1 surface a web MCP client walks to reach the hosted MCP endpoint, copied from an earlier hosted MCP service.")
@route("/oauth")
namespace OAuth {
  @route("/register")
  @useAuth(NoAuth)
  @post
  op register(@body body: OAuthClientRegistration): OAuthClientRegistered | OAuthErrorResponse;

  @doc("Judges the authorization request and sends the browser on to the consent page behind the identity proxy.")
  @route("/authorize")
  @useAuth(NoAuth)
  @get
  op authorize(...OAuthAuthorizeQuery): SeeOther | ProblemResponse;

  @route("/token")
  @useAuth(NoAuth)
  @post
  op token(
    @header contentType: "application/x-www-form-urlencoded",
    @body body: OAuthTokenRequest,
  ): OAuthToken | OAuthErrorResponse;

  @route("/revoke")
  @useAuth(NoAuth)
  @post
  op revoke(
    @header contentType: "application/x-www-form-urlencoded",
    @body body: OAuthRevocationRequest,
  ): OAuthRevoked | OAuthErrorResponse;
}

@route("/v1")
namespace V1 {
  @route("/tenants")
  interface Tenants {
    @doc("""
      Creates a tenant with the signed-in identity as its Owner, and its default persona. A person
      who already owns a tenant with that name gets that tenant back, so a repeated or concurrent
      sign-up of one name creates one tenant; another name creates another tenant.
      """)
    @useAuth(IdentityAssertion)
    @post
    signUp(@body body: SignUp): Whoami | ProblemResponse;
  }

  @route("/whoami")
  interface Identity {
    @doc("Names the tenant and principal the caller acts as, whether the caller is a person or a turn, and the API origin that answered.")
    @get
    whoami(): WhoamiWithEndpoint | ProblemResponse;

    @doc("""
      Lists every tenant the caller's principal belongs to, with its role there, newest membership
      first. `search` matches the tenant name. A token acts in one tenant; to act in another, sign in
      again and choose it on the device or consent page.
      """)
    @route("/tenants")
    @get
    listTenants(...MembershipListQuery): MembershipPage | ProblemResponse;
  }

  @route("/members")
  interface Members {
    @doc("Lists the principals of the tenant with their roles there, newest first. `search` matches the email.")
    @get
    list(...PrincipalListQuery): PrincipalPage | ProblemResponse;

    @doc("""
      Removes a principal from the tenant and signs out its devices and tokens there. Owner only;
      refused LastOwner when it would leave the tenant without an Owner.
      """)
    @route("/{principalId}")
    @delete
    remove(...MemberPath): NoContentResponse | ProblemResponse;
  }

  @route("/invitations")
  interface Invitations {
    @doc("""
      Invites an email to the tenant in a role for seven days. Owner only. Answers the accept link
      once; no email is sent.
      """)
    @post
    create(@body body: InvitationCreate): InvitationCreated | ProblemResponse;

    @doc("Lists the tenant's open invitations, newest first. `search` matches the email.")
    @get
    list(...InvitationListQuery): InvitationPage | ProblemResponse;

    @doc("Revokes an open invitation; its link stops working. Owner only.")
    @route("/{invitationId}")
    @delete
    revoke(...InvitationPath): NoContentResponse | ProblemResponse;

    @doc("""
      Accepts an invitation as the signed-in email, from the accept page: creates the principal
      when the email has none and its membership of the tenant, and spends the invitation.
      """)
    @useAuth(IdentityAssertion)
    @route("/accept")
    @post
    accept(@body body: InvitationAccept): Whoami | ProblemResponse;
  }

  @route("/device")
  interface DeviceFlow {
    @route("/code")
    @useAuth(NoAuth)
    @post
    start(@body body: DeviceCodeRequest): DeviceAuthorization | OAuthErrorResponse;

    @doc("Approves a user code for the signed-in principal in one of its tenants, from the browser; the device acts in that tenant.")
    @useAuth(IdentityAssertion)
    @route("/approve")
    @post
    approve(@body body: DeviceApproval): Device | ProblemResponse;

    @doc("Denies a user code for the signed-in principal, from the browser. The code is deleted and its terminal is refused.")
    @useAuth(IdentityAssertion)
    @route("/deny")
    @post
    deny(@body body: DeviceDecision): NoContentResponse | ProblemResponse;

    @route("/token")
    @useAuth(NoAuth)
    @post
    token(@body body: DeviceTokenRequest): DeviceToken | OAuthErrorResponse;
  }

  @route("/devices")
  interface Devices {
    @doc("Lists the devices signed in as the caller, newest first. `search` matches the device name.")
    @get
    list(...DeviceListQuery): DevicePage | ProblemResponse;

    @doc("Signs a device out; its token stops working at once.")
    @route("/{deviceId}")
    @delete
    revoke(...DevicePath): NoContentResponse | ProblemResponse;
  }

  @route("/enrolment-tokens")
  interface EnrolmentTokens {
    @doc("""
      Mints a one-time enrolment token for a new host; expiresInSeconds is how long it enrols one.
      The token is shown once; save it on the host in the file the install command names.
      """)
    @post
    mint(@body body: EnrolmentTokenMint): MintedEnrolmentToken | ProblemResponse;

    @doc("Lists the tenant's enrolment tokens that are unused and unexpired, without their token values, newest first. `search` matches the enrolment token ID.")
    @get
    list(...EnrolmentTokenListQuery): EnrolmentTokenPage | ProblemResponse;

    @doc("Revokes an unused enrolment token; no host can enrol with it.")
    @route("/{enrolmentTokenId}")
    @delete
    revoke(...EnrolmentTokenPath): NoContentResponse | ProblemResponse;
  }

  @route("/hosts")
  interface Hosts {
    @doc("Enrols a host with a one-time enrolment token, which this spends.")
    @route("/enrol")
    @useAuth(NoAuth)
    @post
    enrol(@body body: HostEnrol): EnrolledHost | ProblemResponse;

    @doc("Lists the tenant's hosts with their state and their presence: Online, Degraded or Offline, newest first. `search` matches the host name and labels.")
    @get
    list(...HostListQuery): HostPage | ProblemResponse;

    @doc("Lists the box slots, running and warm boxes, load and available memory of each of the tenant's hosts that has connected since it enrolled and is not revoked, newest first. `search` matches the host ID.")
    @route("/usage")
    @get
    listUsage(...HostUsageListQuery): HostUsagePage | ProblemResponse;

    @doc("Reads one host with its presence and labels.")
    @route("/{hostId}")
    @get
    get(...HostPath): Host | ProblemResponse;

    @doc("Changes the host fields the request body names and keeps every other field; refused HostRevoked for a revoked host and Conflict when the host changed during the patch.")
    @route("/{hostId}")
    @patch(#{ implicitOptionality: false })
    patch(...HostPath, @body body: HostPatch): Host | ProblemResponse;

    @doc("Revokes a host: its channel closes and it cannot connect again.")
    @route("/{hostId}/revoke")
    @post
    revoke(...HostPath): Host | ProblemResponse;

    @doc("Removes a host: completes the revocation revoke does, closing the host channel, before it deletes the host with its labels and usage, so it leaves the host list. A host that reads Revoked, also after an interrupted revoke, is revoked again before it is deleted.")
    @route("/{hostId}")
    @delete
    remove(...HostPath): NoContentResponse | ProblemResponse;

    @doc("Replaces every label of a host.")
    @route("/{hostId}/labels")
    @put
    setLabels(...HostPath, @body body: HostLabels): Host | ProblemResponse;

    @doc("Adds and removes labels of a host and keeps every other label.")
    @route("/{hostId}/labels")
    @patch(#{ implicitOptionality: false })
    patchLabels(...HostPath, @body body: HostLabelsPatch): Host | ProblemResponse;
  }

  @route("/releases")
  interface Releases {
    @doc("Reads the current release: its version, commit, channel protocol version, supervisor binaries, CLI binaries and guest images.")
    @route("/current")
    @useAuth(NoAuth)
    @get
    current(): ReleaseManifest | ProblemResponse;

    @doc("Redirects to the current release's supervisor binary for one architecture, so a fresh host downloads it with the endpoint alone.")
    @route("/supervisor/{architecture}")
    @useAuth(NoAuth)
    @get
    supervisor(...ReleaseSupervisorPath): SupervisorDownload | ProblemResponse;

    @doc("Redirects to the current release's tumpel CLI binary for one architecture, so a client downloads the CLI that matches the deployed release.")
    @route("/cli/{architecture}")
    @useAuth(NoAuth)
    @get
    cli(...ReleaseCliPath): CliDownload | ProblemResponse;

    @doc("Serves the script that installs the current release's tumpel CLI, so a person installs it with one command piped to sh.")
    @route("/install.sh")
    @useAuth(NoAuth)
    @get
    install(): CliInstallScript | ProblemResponse;

    @doc("""
      Reads the rollout while a deploy drains: the commit the control plane was deployed from and the
      hosts with turns Offered or Running. Refused NotFound (404) when no deploy drain is in place, and
      DeployDrainTokenRefused (401) when the bearer is not its drainToken.
      """)
    @route("/rollout")
    @useAuth(DeployDrainToken)
    @get
    rollout(): ReleaseRollout | ProblemResponse;
  }

  @route("/sessions")
  interface Sessions {
    @doc("""
      Starts a session with its first prompt on the online host of the tenant with the most free box slots, then the most memory available. A slot is free when no running turn and no held box takes it; an Idle box frees its slot for placement. When the chosen host is short of memory for the new box, the start evicts its Idle sessions, the one whose last turn ended earliest first, and when it is short of disk, its Suspended sessions, the one suspended earliest first, until the new box fits there. A start that some host can take eventually but none can take now, because the hosts are full, offline or under memory or disk pressure, answers a Queued session with an Offered first turn, and the control plane places it when a host has room. A start that no host can ever take, because the tenant has no host, no host runs the image's architecture or the box exceeds every host's admission budget, is refused NoHostAvailable.

      The session runs its persona's harness at the version the current release carries, with the persona's files and the
      union of its secret sets. A turn may start any persona in its tenant. The start returns
      Conflict (409) before a turn exists if a member name or credential provider repeats or the
      union exceeds PersonaSecretLimit.UnionMembers. The overlap detail names the member, or the
      provider and both members, and both sets by name. The limit detail names the count, the limit
      and the persona's sets. If either check fails at the offer, the turn fails CredentialRefused.
      Refused ToolVariableMissing (422) before creating a turn when the harness would lack a
      variable a tool requires. Refused PrebuildFailing or PrebuildFailed (409), with nothing
      stored, when the repository's prebuild configuration is Failing or Failed and noPrebuild is
      not set; a turn sent to an existing session is never refused for its prebuild.
      Answers before the harness writes anything. A covered refusal appends StartRefused.
      """)
    @post
    start(@body body: SessionStart): StartedSession | ProblemResponse;

    @doc("""
      Starts a session from an open issue of a GitHub repository, as start does, with the first prompt
      the control plane writes from the issue's number, title, URL and body. The answer names the
      issue and the branch the prompt asks for. Reads the issue with the token a turn on the
      repository gets, using GITHUB_TOKEN from the persona's union if no GitHub App installation
      covers the repository; refused IssueNotFound when the issue is missing, IssueNotOpen when it is closed or
      a pull request, and RepositoryUnreadable when no token reads it. Returns Conflict (409) on
      secret set overlap or when the union exceeds PersonaSecretLimit.UnionMembers, with the same
      details as a prompt start, and refused PrebuildFailing or PrebuildFailed as start is.
      """)
    @route("/from-issue")
    @post
    startFromIssue(@body body: SessionStartFromIssue): StartedSessionFromIssue | ProblemResponse;

    @doc("""
      Lists the tenant's session summaries with a summary of each latest turn without its prompt or goal, newest first by updatedAt, then by session ID, or in the `order` asked for. `search` matches the session name, repository and tags. Filters can select sessions in one state, on one host, with no turn since a time, carrying every tag named, started by one trigger, of one persona or running one harness. Read one session to get the full latest turn.

      Pass the previous page's `nextCursor` as `after`. A null cursor marks the last page. If the list cannot read the cursor, it returns 400 and names `after` in the error.
      """)
    @get
    list(...SessionListQuery): SessionPage | ProblemResponse;

    @doc("Reads one session.")
    @route("/{sessionId}")
    @get
    get(...SessionPath): Session | ProblemResponse;

    @doc("""
      Changes the memory of the boxes the session boots from now on. A box that is already up keeps
      its memory and its reservation, so the change starts with the session's next box. To use it at
      once, stop the session and then send the next turn. The last change wins. On a Queued session
      the change sets the memory of the first box and the control plane tries to place the session at
      once; the session keeps its place in the queue, its prompts, its tags and its subscription. When
      a host took the session just before the change, the change counts for the next box. A turn that
      waits in a session without a box is tried at once too, and a change never ends it.

      While a turn waits in a session without a box, Queued or after an earlier box, the change is
      refused NoHostAvailable when no host can ever hold a box of that memory, and ImageNotReleased when
      the published release is unreadable or carries no guest image of the session's harness version.
      Nothing is stored then, and the turn waits on with the memory it had. A session whose box is up, or
      that has no waiting turn, takes a memory no host can hold. A turn that then needs a new box waits
      until a smaller memory is set or a larger host joins. The box of a Stopping session counts as up,
      also while a turn waits there for the next box. Refused SessionFailed for a Failed session.
      """)
    @route("/{sessionId}")
    @patch(#{ implicitOptionality: false })
    patch(...SessionPath, @body body: SessionPatch): Session | ProblemResponse;

    @doc("""
      Stops a session: its host snapshots the session and tears its box down, and the next send boots
      a fresh box from the snapshots. Answers Stopping before the box is gone; refused TurnInFlight
      while any turn runs or waits unless cancelTurn is true, which fails the running turn and every
      queued turn Cancelled first, and refused while the session's host is offline.
      """)
    @route("/{sessionId}/stop")
    @post
    stop(...SessionPath, ...SessionStopQuery): Session | ProblemResponse;

    @doc("""
      Archives an idle, stopped or failed session: discards an idle session's box without a snapshot,
      deletes its snapshots and keeps its transcript readable. A later send wakes an archived session
      on a fresh box from its transcript, and archiving an archived session answers it as it is.
      Refused SessionNotStopped while a turn runs or the session stops, and HostOffline when an idle
      session's host is offline.
      """)
    @route("/{sessionId}/archive")
    @post
    archive(...SessionPath): Session | ProblemResponse;

    @doc("Archives or replaces the tags of up to 50 sessions in one write request. Each distinct session ID appears once in the result, in request order. Each session follows the rules for the matching single-session edit. A session refused by those rules stays unchanged and the other edits proceed. If the request fails while editing sessions, edits already applied stay in place.")
    @route("/bulk-edit")
    @post
    bulkEdit(@body body: BulkSessionEdit): BulkSessionEditResult | ProblemResponse;

    @doc("""
      Deletes an idle, stopped, failed or archived session and everything stored for it: its turns,
      transcript, snapshots and the rulings that judged its finished turns. A ruling the session asked
      for itself stays, with its outcome. A snapshot chunk or prebuild layer another session or a
      prebuild still holds stays. Refused SessionNotStopped and HostOffline as archive is.
      """)
    @route("/{sessionId}")
    @delete
    delete(...SessionPath): NoContentResponse | ProblemResponse;

    @doc("Replaces every tag of a session; refused InvalidRequest above 16 tags.")
    @route("/{sessionId}/tags")
    @put
    setTags(...SessionPath, @body body: SessionTags): Session | ProblemResponse;

    @doc("Adds and removes tags of a session and keeps every other tag; refused InvalidRequest when the result holds more than 16.")
    @route("/{sessionId}/tags")
    @patch(#{ implicitOptionality: false })
    patchTags(...SessionPath, @body body: SessionTagsPatch): Session | ProblemResponse;

    @doc("Lists the credential handovers of a session, newest first: which variables each turn offer carried, never their values. `search` matches the variable names.")
    @route("/{sessionId}/credential-handovers")
    @get
    listCredentialHandovers(...SessionPath, ...CredentialHandoverListQuery): CredentialHandoverPage | ProblemResponse;

    @doc("Lists the stops of a session that failed, newest first; each returned the session to Idle with its box kept. `search` matches the detail.")
    @route("/{sessionId}/stop-failures")
    @get
    listStopFailures(...SessionPath, ...StopFailureListQuery): StopFailurePage | ProblemResponse;
  }

  @route("/session-statuses")
  interface SessionStatuses {
    @doc("Lists what every open session does now, newest session first by creation time, then by session ID, without prompts.")
    @get
    list(...SessionStatusQuery): SessionStatusPage | ProblemResponse;
  }

  @route("/sessions")
  interface SessionViews {
    @doc("Reads everything a session's page shows, without prompts.")
    @route("/{sessionId}/view")
    @get
    read(...SessionPath): SessionView | ProblemResponse;
  }

  interface Turns {
    @doc("""
      Sends a session its next prompt; answers before any output. A turn sent while another turn of the session is in flight waits Offered, and waiting turns start in send order, each when the turn before it ends, with its time budget counted from its start. When the session's host is offline, the turn boots on another online host of the tenant if the snapshots hold the last completed turn, and is refused HostOffline, naming the turns they miss, if not. A covered refusal appends StartRefused.

      Checks the union of the persona's secret sets as session start does. Returns Conflict (409)
      before a turn exists on secret set overlap or when the union exceeds
      PersonaSecretLimit.UnionMembers, with the same details as a session start. If either check
      fails at the offer, the turn fails CredentialRefused.
      Refused ToolVariableMissing (422) before creating a turn when the harness would lack a
      variable a tool requires.
      Refused ModelUnsupported (422) before creating a turn when the persona's harness does not run
      the named model, as a session start is.
      """)
    @route("/sessions/{sessionId}/turns")
    @post
    send(...SessionPath, @body body: TurnSend): Turn | ProblemResponse;

    @doc("Lists a session's turn summaries without their prompts or goals, newest first. `search` matches the prompt. Read one turn to get its prompt and goal.")
    @route("/sessions/{sessionId}/turns")
    @get
    list(...SessionPath, ...TurnListQuery): TurnPage | ProblemResponse;

    @doc("Reads one turn; its state is Offered, Running, Completed or Failed.")
    @route("/turns/{turnId}")
    @get
    get(...TurnPath): Turn | ProblemResponse;

    @doc("Reads why a Failed turn failed.")
    @route("/turns/{turnId}/failure")
    @get
    getFailure(...TurnPath): TurnFailure | ProblemResponse;

    @doc("""
      Cancels a turn that waits behind another turn of its session and has not started: it fails
      Cancelled with a detail that names who cancelled it, and the turns behind it keep their order.
      Refused NotFound when the turnId names no turn of the tenant, and TurnNotWaiting when the turn
      started or ended.
      """)
    @route("/turns/{turnId}/cancel")
    @post
    cancel(...TurnPath): Turn | ProblemResponse;

    @doc("""
      Sends a prompt to a running turn and answers Pending at once. The harness can read it after the
      tool calls that are running, also when they fail, or after the answer it is writing, and then keeps
      working inside the same turn. An accepted steer misses its turn when the turn ends first. listSteers
      gives the outcome: Delivered when the steer joined the harness's conversation, TurnEnded when the
      turn ended before that was confirmed. The TurnCompleted or TurnFailed event counts the missed ones
      in missedSteers. Refused NotFound when the turnId names no turn of the tenant, TurnNotRunning when
      the turn is not Running or its harness finished, and SteerUnsupported when the turn's box takes no
      steer.
      """)
    @route("/turns/{turnId}/steers")
    @post
    steer(...TurnPath, @body body: SteerCreate): Steer | ProblemResponse;

    @doc("Lists a turn's steers, newest first, with whether each one joined the harness's conversation. `search` matches the prompt.")
    @route("/turns/{turnId}/steers")
    @get
    listSteers(...TurnPath, ...SteerListQuery): SteerPage | ProblemResponse;
  }

  interface Transcripts {
    @doc("""
      Reads a page of a session's harness-native JSONL transcript; turnId keeps one turn's lines.
      Pass the cursor of the previous page as after to read on; an empty page means nothing new.
      """)
    @route("/sessions/{sessionId}/transcript")
    @get
    read(...SessionPath, ...TranscriptQuery): TranscriptPage | ProblemResponse;
  }

  interface Snapshots {
    @doc("Lists a session's snapshots, newest first, each stored or failed with its reason. `search` matches the snapshot and turn IDs.")
    @route("/sessions/{sessionId}/snapshots")
    @get
    list(...SessionPath, ...SnapshotListQuery): SnapshotPage | ProblemResponse;

    @doc("Reads one snapshot: its stored size, or why it was not stored.")
    @route("/snapshots/{snapshotId}")
    @get
    get(...SnapshotPath): Snapshot | ProblemResponse;
  }

  @route("/metrics")
  interface Metrics {
    @doc("Lists every metric with series seen in the window, with its dimensions and their values; filter narrows the series counted. The metric turn.memory.used counts the turns of the last 90 days alone, also in a longer window. The catalog also reads the tenant's tier and its usage against each of its limits in the current windows.")
    @get
    catalog(...MetricWindow): TenantMetricCatalog | ProblemResponse;

    @doc("""
      Reads a metric's buckets in the window, grouped by up to two dimensions. Refused
      MetricRangeTooLarge past 500 buckets, for a window that starts more than 90 days ago or for more
      groups over all its buckets than one read holds, and MetricNotFound for a metric the tenant does
      not have.
      """)
    @route("/{metric}/series")
    @get
    query(...MetricPath, ...MetricSeriesQuery): MetricSeriesSet | ProblemResponse;

    @doc("Lists the turn points behind a metric in the window, oldest first unless order says otherwise, a page at a time; sessionId keeps one session's points. The metric turn.memory.used lists the turns of the last 90 days alone, also in a longer window. It filters by personaId, personaName and repository alone, and a filter on another dimension is refused InvalidRequest.")
    @route("/{metric}/turns")
    @get
    turns(...MetricPath, ...MetricTurnQuery): MetricTurnPage | ProblemResponse;
  }

  @route("/limits")
  interface Limits {
    @doc("Reads the limits the tenant runs under, where they come from and the latest signals.")
    @get
    get(): TenantLimits | ProblemResponse;

    @doc("""
      Sets the limits it names and keeps the others, or resets the tenant to the preset of its tier.
      Owner only. Refused InvalidRequest for a value past the deployment's ceiling, a soft value past
      its hard one, a usage list that repeats a budget or leaves out one of the tenant's maximum, or a
      change that names no limit or an unknown one, and AboveFreeTier for a Free tenant past the Free
      preset. The maximum is the ceiling, or the Free preset for a Free tenant. It takes effect with
      the tenant's next request, and on a connected host within about a minute.
      """)
    @put
    set(@body body: TenantLimitsSet): TenantLimits | ProblemResponse;
  }

  @route("/deployment-limits")
  interface DeploymentLimitsOperations {
    @doc("Reads the default limits and the ceiling of this deployment. Every signed-in caller may read them.")
    @get
    get(): DeploymentLimits | ProblemResponse;

    @doc("""
      Sets the limits it names and keeps the others. A tenant follows them for each limit its Owner
      did not set, and a lower maximum also lowers what an Owner set. Refused OperatorRequired (403)
      for anyone but an operator, and InvalidRequest for a value of `configured` past the ceiling, a
      soft value past its hard one, a usage list that repeats a budget, a usage list of `configured`
      that leaves out one of the ceiling, or a change that names no limit or an unknown one.
      """)
    @patch(#{ implicitOptionality: false })
    update(@body body: DeploymentLimitsPatch): DeploymentLimits | ProblemResponse;
  }

  @route("/session-lifecycle")
  interface SessionLifecycle {
    @doc("Reads the tenant's lifecycle timeouts and the values they resolve to.")
    @get
    get(): SessionLifecycleRead | ProblemResponse;

    @doc("Replaces the tenant's lifecycle timeouts. Owner only; a Member is refused OwnerRequired. A field left out falls back to the built-in default. A session already in a state keeps the timeout it resolved when it entered it.")
    @put
    set(@body body: SessionLifecycleTimeouts): SessionLifecycleRead | ProblemResponse;
  }

  @route("/harnesses")
  interface HarnessCatalog {
    @doc("Lists the harness catalog: every harness with the version the current release carries, by harness from A to Z. `search` matches the harness and version.")
    @get
    list(...HarnessListQuery): HarnessCatalogPage | ProblemResponse;
  }

  @route("/personas")
  interface Personas {
    @doc("""
      Creates a persona with its harness, its secret sets and its files, each inline or stored by
      digest. A person may attach any set in the tenant. A turn that tries to attach a set its
      session does not own receives Forbidden (403). The detail names the set and the session
      that owns it, or says a person owns it. Returns Conflict (409) if a member name or credential
      provider repeats or the union exceeds PersonaSecretLimit.UnionMembers. The overlap detail
      names the member, or the provider and both members, and both sets by name. The limit detail
      names the count, the limit and the persona's sets.
      Only an Owner, including one calling with a turn token, can attach tools. A Member can leave
      toolIds out or send an empty list. A non-empty list from a Member is refused OwnerRequired
      (403).
      """)
    @post
    create(@body body: PersonaCreate): PersonaRead | ProblemResponse;

    @doc("Presigns the upload of one persona file larger than PersonaFileLimit.InlineFileBytes; name it by digest in a persona write afterwards.")
    @route("/file-uploads")
    @post
    uploadFile(@body body: PersonaFileUploadRequest): PersonaFileUpload | ProblemResponse;

    @doc("Lists the tenant's persona summaries without file content or download URLs, newest first. `search` matches the persona name and harness. Read one persona to get file content.")
    @get
    list(...PersonaListQuery): PersonaPage | ProblemResponse;

    @doc("Reads one persona.")
    @route("/{personaId}")
    @get
    get(...PersonaPath): PersonaRead | ProblemResponse;

    @doc("""
      Replaces a persona's name, connectors and whole file set. Leave out both set fields to keep
      the list. Set attachments can return Forbidden (403) under the same ownership rule as create.
      Returns Conflict (409) on secret set overlap, a union over PersonaSecretLimit.UnionMembers, or
      an update with only secretSetId for a persona listing several sets. The legacy refusal lists
      those sets and asks for secretSetIds. Sessions already started keep the connectors they copied.
      Only an Owner, including one calling with a turn token, can change the tool list. A Member
      can leave toolIds out or send the stored IDs in the same order. Any other list is refused
      OwnerRequired (403).
      """)
    @route("/{personaId}")
    @put
    update(...PersonaPath, @body body: PersonaUpdate): PersonaRead | ProblemResponse;

    @doc("""
      Changes the persona fields the patch names and keeps every other field and file. A supplied list
      of secret sets replaces the whole list. Set attachments can return Forbidden (403) under the
      same ownership rule as create. Returns Conflict (409) on secret set overlap, a union over
      PersonaSecretLimit.UnionMembers, or a patch with only secretSetId for a persona listing several
      sets. The legacy refusal lists those sets and asks for secretSetIds.
      Only an Owner, including one calling with a turn token, can change the tool list. A Member
      can leave toolIds out or send the stored IDs in the same order. Any other list is refused
      OwnerRequired (403).
      """)
    @route("/{personaId}")
    @patch(#{ implicitOptionality: false })
    patch(...PersonaPath, @body body: PersonaPatch): PersonaRead | ProblemResponse;

    @doc("""
      Changes one file of a persona and leaves every other file, and its digest, as it is: Put adds
      or replaces the file at its path, Remove deletes the file at the path, and Edit replaces the one
      occurrence of oldText in the UTF-8 file at the path with newText. Refused NotFound when Remove
      or Edit names no file of the persona, and InvalidRequest when oldText occurs other than once,
      or the result breaks the limits and paths a create checks.
      """)
    @route("/{personaId}/file-patches")
    @post
    patchFile(...PersonaPath, @body body: PersonaFilePatch): PersonaRead | ProblemResponse;

    @doc("Deletes a persona and its files; a file another persona holds stays. Refused with 409 naming the persona's sessions that are neither Failed nor Archived, and with 409 naming the crews that name the persona as foreman or member.")
    @route("/{personaId}")
    @delete
    delete(...PersonaPath): NoContentResponse | ProblemResponse;
  }

  @route("/crews")
  interface Crews {
    @doc("Creates a crew. Refused NotFound naming the persona or arbiter it names that the tenant lacks, InvalidRequest when a persona and model pair repeats, and Conflict when another crew of the tenant has the name.")
    @post
    create(@body body: CrewCreate): Crew | ProblemResponse;

    @doc("Lists the tenant's crews, newest first. `search` matches the crew name.")
    @get
    list(...CrewListQuery): CrewPage | ProblemResponse;

    @doc("Reads one crew with everything an arbiter needs to choose a member.")
    @route("/{crewId}")
    @get
    get(...CrewPath): Crew | ProblemResponse;

    @doc("Replaces a crew's name, foreman, members and picker, with the same refusals as create.")
    @route("/{crewId}")
    @put
    update(...CrewPath, @body body: CrewUpdate): Crew | ProblemResponse;

    @doc("Deletes a crew. Once auto dispatch exists, its dispatch records go with it and their metric points stay.")
    @route("/{crewId}")
    @delete
    delete(...CrewPath): NoContentResponse | ProblemResponse;
  }

  @route("/github-connection")
  interface GitHubConnections {
    @doc("Reads the stage's GitHub App as the tenant sees it: Ready with the App's slug, or AppMissing while the stage has no GitHub App. The tenant's installations are listed by list.")
    @get
    get(): GitHubConnection | ProblemResponse;

    @doc("Lists every installation of the stage's GitHub App the tenant holds, one per connected account or organization, with its account type and its last reported status, newest first. `search` matches the account login. Refused GitHubInstallationUnreadable when GitHub does not answer the one-time read of the account type of an installation linked before the control plane stored it.")
    @route("/installations")
    @get
    list(...GitHubInstallationListQuery): GitHubInstallationPage | ProblemResponse;

    @doc("""
      Answers the URL where a person installs the stage's GitHub App on one more account or
      organization for the tenant. Once GitHub sends the installer back, the installation is added
      to the tenant's installations, and every turn on a repository of that account gets an
      installation token as GITHUB_TOKEN and GH_TOKEN in place of the persona's secret set member. Each call
      answers a fresh state, so running it again adds another installation. Refused with
      GitHubAppMissing while the stage has no App. With `gitHubAccountId`, GitHub opens on that
      account. With `returnUrl`, a page on the dashboard's origin, GitHub sends the browser back
      through the control plane to that page with from=github, also when an organization owner must
      approve the installation first; a refused install adds refused=<GitHubInstallRefusal> and
      account=<login>, a failed GitHub call failed=<detail>.
      """)
    @route("/start")
    @post
    start(...GitHubInstallStartQuery): GitHubInstallStart | ProblemResponse;

    @doc("Removes one installation from the tenant, for an Owner. Turns on repositories of its account then use GITHUB_TOKEN from the union of the persona's secret sets. Refused NotFound when the tenant holds no installation with that id. The installation itself stays on GitHub until a person uninstalls the App there.")
    @route("/installations/{installationId}")
    @delete
    delete(...GitHubInstallationPath): NoContentResponse | ProblemResponse;

    @doc("Lists the repositories every installation of the tenant covers, by owner and name from A to Z. `search` matches the owner and name. Refused GitHubAppMissing while the stage has no App, GitHubNotConnected while the tenant holds no installation, and RepositoryUnreadable when GitHub refuses the listing of any of them.")
    @route("/repositories")
    @get
    listRepositories(...GitHubRepositoryListQuery): GitHubRepositoryPage | ProblemResponse;

    @doc("Lists the open issues of a repository, read with the installation on its owner, most recently updated first; pull requests are left out. `search` matches the title.")
    @route("/repositories/{owner}/{name}/issues")
    @get
    listIssues(...GitHubRepositoryPath, ...GitHubIssueListQuery): GitHubIssuePage | ProblemResponse;
  }

  @route("/prebuild-configurations")
  interface PrebuildConfigurations {
    @doc("""
      Onboards a repository and starts its first build, for an Owner. It reads the branch's tree and
      devcontainer config from GitHub once, and stores the configuration Pending. Refused
      PrebuildConfigurationExists naming the stored configuration, BranchNotFound, DevcontainerMissing,
      CacheKeyMissing, PrebuildConfigInvalid naming each blocker, RepositoryTreeTruncated and
      RepositoryUnreadable, each 409 with nothing stored; NotFound naming each secret set the tenant
      does not have; InvalidRequest naming the tenant's maxSecretSets when the list is longer; and
      OwnerRequired. A turn is refused Forbidden.
      """)
    @post
    create(@body body: PrebuildConfigurationCreate): PrebuildConfiguration | ProblemResponse;

    @doc("Lists the tenant's configurations, newest first. `search` matches the repository. `repository` answers discovery with an empty page or one configuration.")
    @get
    list(...PrebuildConfigurationListQuery): PrebuildConfigurationPage | ProblemResponse;

    @doc("Reads one configuration with its status.")
    @route("/{prebuildConfigurationId}")
    @get
    get(...PrebuildConfigurationPath): PrebuildConfiguration | ProblemResponse;

    @doc("""
      Changes the branch, the secret sets or either build setting, for an Owner. Refused NotFound for
      the configuration or naming each secret set the tenant does not have, BranchNotFound, InvalidRequest
      naming the tenant's maxSecretSets when the list is longer, and OwnerRequired. A turn is refused
      Forbidden.
      """)
    @route("/{prebuildConfigurationId}")
    @patch(#{ implicitOptionality: false })
    update(...PrebuildConfigurationPath, @body body: PrebuildConfigurationPatch): PrebuildConfiguration | ProblemResponse;

    @doc("""
      Sets Active, which resets the failure run and builds the branch head even when the key
      matches, or Inactive, which stops any running build, future builds and use of the prebuild and
      keeps the newest one. For an Owner; refused NotFound and OwnerRequired. A turn is refused
      Forbidden.
      """)
    @route("/{prebuildConfigurationId}/status")
    @put
    setStatus(...PrebuildConfigurationPath, @body body: PrebuildConfigurationStatusSet): PrebuildConfiguration | ProblemResponse;

    @doc("Offboards the repository: stops any running build and deletes the configuration, its prebuilds, their layers and its failure records, for an Owner. Refused NotFound and OwnerRequired. A turn is refused Forbidden.")
    @route("/{prebuildConfigurationId}")
    @delete
    delete(...PrebuildConfigurationPath): NoContentResponse | ProblemResponse;
  }

  @route("/prebuild-configurations/{prebuildConfigurationId}/secret-sets/{secretSetId}")
  interface PrebuildConfigurationSecretSets {
    @doc("""
      Attaches one secret set at the end of the configuration's list and keeps every other set, for an
      Owner. Attaching an attached set succeeds and changes nothing. Refused NotFound for the
      configuration or a secret set the tenant does not have, InvalidRequest naming the tenant's
      maxSecretSets when one more set exceeds it, and OwnerRequired. A turn is refused Forbidden.
      """)
    @put
    attach(...PrebuildConfigurationPath, ...SecretSetPath): PrebuildConfiguration | ProblemResponse;

    @doc("""
      Detaches one secret set from the configuration and keeps every other set in its order, for an
      Owner. Detaching a set that is not attached succeeds and changes nothing. Refused NotFound for
      the configuration, and OwnerRequired. A turn is refused Forbidden.
      """)
    @delete
    detach(...PrebuildConfigurationPath, ...SecretSetPath): PrebuildConfiguration | ProblemResponse;
  }

  @route("/prebuild-settings")
  interface PrebuildSettingsOperations {
    @doc("Reads the tenant's prebuild limits: the values an Owner set, else the built-in defaults.")
    @get
    get(): PrebuildSettings | ProblemResponse;

    @doc("Changes the tenant's prebuild limits, for an Owner; a field left out keeps its current value. Refused OwnerRequired. A turn is refused Forbidden. A lower keptBaseImages takes effect at the next release.")
    @patch(#{ implicitOptionality: false })
    update(@body body: PrebuildSettingsPatch): PrebuildSettings | ProblemResponse;
  }

  @route("/prebuilds")
  interface Prebuilds {
    @doc("Lists the prebuilds of one repository, or of every repository of the tenant when repository is left out, newest first: every prebuild a configuration keeps, which is its running build, its newest successful one and the Failed builds since that success, so `state=Failed` finds a failed build's log and failure. `search` matches the repository.")
    @get
    list(...PrebuildListQuery): PrebuildPage | ProblemResponse;

    @doc("""
      Reads what a prebuild of a repository's branch would run, without starting one or storing
      anything: the config source, the commands in run order, containerEnv, the input digest, the key
      files and the findings a build would refuse or fail on, each worded as the build words it. With
      source Supplied it reads the supplied text as the repository's .devcontainer/devcontainer.json.
      It compares rust-toolchain.toml, .nvmrc and .python-version with the current release's Amd64
      base image. Each GitHub call answers within 10 s. Refused DevcontainerMissing
      when the branch holds no devcontainer.json and none is supplied, BranchNotFound,
      RepositoryUnreadable when GitHub refuses to show the repository or no token reads it,
      RepositoryTreeTruncated when GitHub truncates the repository tree, and NoRelease or
      ImageNotReleased when the current release carries no Amd64 base image.
      """)
    @route("/preview")
    @post
    preview(@body body: PrebuildPreviewRequest): PrebuildPreview | ProblemResponse;

    @doc("Reads one prebuild; its state is Dispatched, Building, Converting, Done or Failed.")
    @route("/{prebuildId}")
    @get
    get(...PrebuildPath): Prebuild | ProblemResponse;

    @doc("Reads why a Failed prebuild failed: the phase and its fix.")
    @route("/{prebuildId}/failure")
    @get
    getFailure(...PrebuildPath): PrebuildFailure | ProblemResponse;
  }

  @route("/prebuild-templates")
  interface PrebuildTemplates {
    @doc("Lists every devcontainer.json template the control plane ships, by id from A to Z, each with its versions newest first and the toolchains each version pins. `search` matches the template id.")
    @get
    list(...PrebuildTemplateListQuery): PrebuildTemplatePage | ProblemResponse;

    @doc("Reads one template version with its devcontainer.json text. Refused PrebuildTemplateNotFound, listing the valid ids or versions, for an unknown template or version.")
    @route("/{prebuildTemplateId}/versions/{prebuildTemplateVersion}")
    @get
    get(...PrebuildTemplateVersionPath): PrebuildTemplateVersion | ProblemResponse;

    @doc("""
      Commits a template version's devcontainer.json as .devcontainer/devcontainer.json on the
      branch tumpel/prebuild-setup-<the first 16 hex digits of the sha256 of the target branch name>, cut from the target branch's head, and opens a pull request to the target
      branch with the installation of the tenant's GitHub App on the repository's owner. The name is
      flat and bounded, and no earlier template flow used it. When an open pull request has both that
      head and that base, the branch moves to the new commit and the answer is that pull request.
      When an open pull request from that head targets another base, it is refused Conflict naming
      that pull request, before any ref changes. With replace true, an existing devcontainer.json is
      replaced and the pull request says so. Each GitHub call answers within 10 s. Refused
      PrebuildTemplateNotFound for an unknown template or version, GitHubAppMissing while the stage
      has no App, GitHubNotConnected when no installation of the tenant is on the owner,
      BranchNotFound, DevcontainerExists naming the file when the target branch holds a devcontainer.json and
      replace is false, and GitHubRefused quoting GitHub when it refuses a read, the branch, the file
      or the pull request.
      """)
    @route("/pull-request")
    @post
    openPullRequest(@body body: PrebuildTemplatePullRequestOpen): PrebuildTemplatePullRequest | ProblemResponse;

    @doc("""
      Reads the newest pull request from the template branch openPullRequest uses for the target
      branch, the default branch when branch is left out, whose head is in the repository itself (a
      fork's branch of the same name does not match) and whose base is that target branch, with the
      installation of the tenant's GitHub App on the repository's owner: Open, Merged or Closed.
      Refused NotFound when the branch has no pull request, GitHubAppMissing, GitHubNotConnected and
      GitHubRefused as openPullRequest is.
      """)
    @route("/pull-request")
    @get
    getPullRequest(...PrebuildTemplatePullRequestQuery): PrebuildTemplatePullRequest | ProblemResponse;
  }

  @route("/connections")
  interface Connections {
    @doc("Lists one row per connection kind, the GitHub App and OpenRouter, with its state and, once Connected, the account, by kind from A to Z. `search` matches the kind and account.")
    @get
    list(...ConnectionListQuery): ConnectionPage | ProblemResponse;
  }

  @route("/tenant-config")
  interface TenantConfigs {
    @doc("""
      Plans the changes that make the tenant match a tenant config, as tumpel config plan prints
      them, and changes nothing. A persona or secret set the config leaves out is deleted, and
      an enrolled host it leaves out loses its labels. Refused InvalidRequest when the plan stops: a name repeats, a persona with a session that is not Failed is left out, a secret set a prebuild
      configuration lists is left out, a persona's harness differs, a host
      is not enrolled, a file digest or expiry value the config names is missing, a trigger names a
      persona the config lacks, or secretValues is not empty and leaves out a variable the config
      names. A config with secretSetName for a persona listing several sets fails the plan.
      """)
    @route("/plan")
    @post
    plan(@body body: TenantConfigPlanRequest): ConfigPlan | ProblemResponse;

    @doc("""
      Replaces the tenant config with the one sent, all of it or nothing, as tumpel config apply
      does: writes everything the config describes and deletes what its lists leave out. Every change is
      checked first, then personas, secret sets and secret values are written in one
      transaction, so a refused change leaves the tenant as it was. Every host is checked before
      that commit and its labels are written after it; a host revoked while the apply runs keeps
      the commit and is refused HostRevoked for its labels. An empty secretValues keeps the stored values of every kept secret set; any other
      must cover every variable the config names and writes every kept set again. Refused
      InvalidRequest, changing nothing, when the plan stops, secretValues is not empty and leaves out
      a variable, or it is empty and a set the plan creates or updates needs values. Returns
      Conflict (409) on secret set overlap, a union over PersonaSecretLimit.UnionMembers, or a config
      that uses secretSetName for a persona listing several sets. The detail names the persona.
      Apply is person-only and refuses a turn with Forbidden (403). A config that creates, changes or deletes a
      trigger is refused OwnerRequired for a Member; each trigger it writes runs as the caller.
      """)
    @route("/apply")
    @post
    apply(@body body: TenantConfigApply): ConfigPlan | ProblemResponse;
  }

  @route("/oauth-grants")
  interface OAuthGrants {
    @doc("Lists the OAuth clients, such as an MCP connector or the dashboard, that hold a live token for the caller in this tenant, most recently issued first. `search` matches the client name.")
    @get
    list(...OAuthGrantListQuery): OAuthGrantPage | ProblemResponse;

    @doc("Revokes one of the caller's OAuth grants: every access and refresh token of the grant stops working at once.")
    @route("/{grantId}")
    @delete
    revoke(...OAuthGrantPath): NoContentResponse | ProblemResponse;
  }

  @doc("A write to a secret set checks the set itself. Persona writes, starts, sends and offers check the union of the persona's sets.")
  @route("/secret-sets")
  interface SecretSets {
    @doc("Creates a secret set of variables and provider credentials with their values. If a turn creates the set, its session owns the set. The response carries member names and kinds, never values.")
    @post
    create(@body body: SecretSetCreate): SecretSet | ProblemResponse;

    @doc("Lists the tenant's secret sets with their member names and kinds, newest first; values are write-only and never returned. `search` matches the set name and member names.")
    @get
    list(...SecretSetListQuery): SecretSetPage | ProblemResponse;

    @doc("Reads one secret set with its member names and kinds; values are write-only and never returned.")
    @route("/{secretSetId}")
    @get
    get(...SecretSetPath): SecretSet | ProblemResponse;

    @doc("Sets a secret set's name and members. A member sent without a value keeps its stored value; a member left out is deleted. This operation is person-only.")
    @route("/{secretSetId}")
    @put
    update(...SecretSetPath, @body body: SecretSetUpdate): SecretSet | ProblemResponse;

    @doc("Changes a secret set's name when the patch names one, and writes each member it lists; every member it leaves out keeps its value. This operation is person-only.")
    @route("/{secretSetId}")
    @patch(#{ implicitOptionality: false })
    patch(...SecretSetPath, @body body: SecretSetPatch): SecretSet | ProblemResponse;

    @doc("Writes one member of a secret set with its value, replacing a member of the same name; every other member keeps its value. A turn may write only a set its session owns and only while that turn runs. All other turn writes are refused Forbidden (403). The response carries member names and kinds, never values.")
    @route("/{secretSetId}/members")
    @put
    setMember(...SecretSetPath, @body body: SecretValue): SecretSet | ProblemResponse;

    @doc("Deletes one member of a secret set and its stored value; every other member keeps its value. A turn may remove a member only from a set its session owns and only while that turn runs. All other turn removals are refused Forbidden (403). The response carries member names and kinds, never values.")
    @route("/{secretSetId}/members/{name}")
    @delete
    removeMember(...SecretMemberPath): SecretSet | ProblemResponse;

    @doc("Deletes a secret set and its stored values; refused while any persona or prebuild configuration lists it. A prebuild that used the set does not hold it. This operation is person-only.")
    @route("/{secretSetId}")
    @delete
    delete(...SecretSetPath): NoContentResponse | ProblemResponse;
  }

  @route("/claude-setups")
  interface ClaudeSetups {
    @doc("""
      Starts a short-lived box on an Online host of the tenant, placed as a session is, that runs
      claude setup-token from the current release's Claude Code with no secret set member and no
      GitHub token. Answers Starting before the box prints anything; read it with get until it is
      AwaitingCode with its signInUrl, then submit the code the sign-in page shows. Once Claude Code
      mints the token, the box stores it in the secret set as the SubscriptionToken member
      CLAUDE_CODE_OAUTH_TOKEN for Anthropic, replacing that member and keeping every other one.
      With harness Codex the box runs codex login --device-auth from the current release's Codex instead:
      AwaitingCode carries the userCode to enter at signInUrl, no code is submitted, and once the
      person signs in the box stores its auth.json as the CredentialFile CODEX_AUTH_JSON for OpenAi.
      Refused NotFound for a secret set the tenant does not own, Conflict when the set holds a
      credential of the harness's provider under another name, HarnessNotInCatalog, NoRelease, and NoHostOnline when
      no Online host has a free slot and the guest image for its architecture. A set runs one
      setup at a time: a start fails the set's running setup Superseded and discards its box.
      """)
    @post
    start(@body body: ClaudeSetupStart): ClaudeSetup | ProblemResponse;

    @doc("Lists the running Claude setups of one secret set, each read as get reads it, newest first: at most one, still Starting, AwaitingCode or Minting, for a client to resume. `search` matches the harness version.")
    @get
    list(...ClaudeSetupListQuery): ClaudeSetupPage | ProblemResponse;

    @doc("Reads one Claude setup: Starting until urlDueAt, AwaitingCode with the sign-in URL until codeDueAt, Minting until tokenDueAt, Completed with the member it wrote, or Failed with its reason. A setup read past the end of its phase fails with that phase's reason before it answers. Never carries the token.")
    @route("/{claudeSetupId}")
    @get
    get(...ClaudeSetupPath): ClaudeSetup | ProblemResponse;

    @doc("""
      Sends the code the sign-in page showed to the setup's box once; the setup reads Minting.
      Refused ClaudeSetupNotWaiting unless the setup is AwaitingCode. The code is a secret value, so
      the MCP server offers no tool for this operation.
      """)
    @route("/{claudeSetupId}/code")
    @post
    submitCode(...ClaudeSetupPath, @body body: ClaudeSetupCodeSubmit): ClaudeSetup | ProblemResponse;
  }

  @doc("""
    The setup box's side of a Claude setup. No principal signs in: the box presents the single-use
    token its ClaudeSetupBoxOffer carried, which writes this setup's member once while it is Minting.
    """)
  @route("/claude-setups/{claudeSetupId}/token")
  interface ClaudeSetupBoxes {
    @doc("""
      Stores the minted token in the setup's secret set as the SubscriptionToken member
      CLAUDE_CODE_OAUTH_TOKEN for Anthropic, expiring one year after it is stored, or for a Codex
      setup the auth.json as the CredentialFile CODEX_AUTH_JSON for OpenAi, expiring at expiresAt, sealed as every member is, and
      completes the setup. Refused ClaudeSetupBoxTokenRefused (401) for a missing, unknown or spent
      token, and ClaudeSetupNotWaiting unless the setup is Minting, or AwaitingCode for Codex. The answer never echoes the token.
      """)
    @useAuth(ClaudeSetupBoxToken)
    @post
    writeToken(...ClaudeSetupPath, @body body: ClaudeSetupTokenWrite): NoContentResponse | ProblemResponse;
  }
}

@route("/v2")
namespace V2 {
  @route("/personas")
  interface Personas {
    @doc("Lists the tenant's persona metadata and each file's path, digest, size and timestamps without content or download URLs, newest first. `search` matches the persona name and harness. Read one persona to get file content.")
    @get
    listMetadata(...PersonaListQuery): PersonaMetadataList | ProblemResponse;
  }
}
