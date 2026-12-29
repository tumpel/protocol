import "./models.tsp";
import "./order-answers.tsp";
import "./claude-setup.tsp";
import "./tool.tsp";

namespace Tumpel.Channel;

@doc("A box the control plane holds a host runs, as HostStanding names it.")
model BoxHold {
  sessionId: EntityId;
  boxId: EntityId;

  @doc("The box mode stored on the offer, kept for compatibility and never sent.")
  boxRetention?: BoxRetention;

  @doc("The offer's idleSeconds, kept for compatibility and never sent.")
  @minValue(1)
  idleSeconds?: int32;

  @doc("""
    Whether a stored snapshot holds the session's latest turn, whatever that turn's end state, or the
    session has no turn. False means the box may hold work no snapshot holds, so BoxTeardown fails BoxDirty.
    """)
  snapshotCurrent: boolean;

  @doc("The turn the box runs, left out when the box is paused.")
  turn?: BoxHoldTurn;
}

@doc("The running turn of a BoxHold.")
model BoxHoldTurn {
  turnId: EntityId;

  @doc("When the turn's budget ends; a host that adopts the turn fails it TurnTimedOut then.")
  deadline: offsetDateTime;

  @doc("Whether the control plane asked to stop the turn and has not yet stored TurnFailed.")
  cancelPending: boolean;
}

@doc("""
  The control plane sends this in an Order on the orders connection when the release bucket stores a
  new current release, naming it in `releaseVersion`. HostStanding also carries the current release
  on every report. The host reads GET /v1/releases/current on the supervisor API and updates its
  supervisor when the release names another binary.
  """)
model ReleasePublished {
  type: "ReleasePublished";
  @minLength(1) releaseVersion: ShortText;
}

@doc("""
  A legacy sequenced host frame from channel.json, kept while supervisors migrate any unacked frames
  on disk into the signed message queue at start.
  """)
model StoredHostFrame {
  type: "Frame";
  seq: Sequence;
  ack: Sequence;
  message: unknown;
}

@doc("One environment variable for one turn. It lives in box memory only and is never written to the host's disk.")
model DispatchVariable {
  @minLength(1) name: ShortText;
  @minLength(1) value: CredentialText;

  @doc("The guest scrubs every secret value from turn output and changed files. A variable is secret unless marked false.")
  secret?: boolean = true;
}

@doc("""
  The dispatch variables for one offer: the union of the persona's secret sets, the credential for
  the harness's provider under the variable its kind maps to and every other member under its own
  name. The control plane decrypts them from their sets each time it sends or resends a
  TurnOffer, keeps no plaintext copy and records the variable names in an append-only handover log;
  `credentialHandoverId` names this handover in the supervisor's errors. `expiresAt`, the end of
  the turn's credential span (the longer of dispatchGrantTtlSeconds and turnOfferTtlSeconds plus
  turnImageFetchBudgetSeconds, from when the offer was sent), is when the supervisor stops handing
  the variables to a box and fails the turn DispatchCredentialExpired instead.

  For a persona with tumpelMcp, the control plane adds TUMPEL_ENDPOINT, the session's API endpoint.
  The guest exports TUMPEL_TOKEN_URL for the built-in tumpel connector's loopback token route.
  Both values stay fixed for the session.
  """)
model DispatchGrant {
  credentialHandoverId: EntityId;
  expiresAt: offsetDateTime;
  @maxItems(1000) variables: DispatchVariable[];

  @doc("The secret set that holds the harness credential. Absent on a prebuild offer.")
  secretSetId?: EntityId;

  @doc("The harness arguments the catalog maps the credential to; they hold no secret. A grant without them gives the guest none.")
  @maxItems(64) arguments?: Summary[];

  @doc("A CredentialFile credential: the guest writes `value` to `path` under the harness home, mode 0600, before the harness starts, and deletes it at the end of the turn.")
  credentialFile?: {
    @minLength(1) path: PathText;
    @minLength(1) value: CredentialText;
  };

  @doc("The session's connectors, none when its persona lists none. The guest forwarder serves each at its loopback route and fetches its access token from tokenUrl with tokenCredential. Neither reaches the harness.")
  @maxItems(1000) connectors: DispatchConnector[];

  @doc("The GitHub accounts git and gh reach, the session's own first. Absent on a prebuild offer and when GITHUB_TOKEN does not come from the GitHub App. A guest that predates the field uses the tokens among the variables, which expire an hour after the offer.")
  @maxItems(1000) gitHubAccounts?: DispatchGitHubAccount[];
}

@doc("""
  One connector of a turn. `url` is the upstream MCP server. `tokenUrl` is the control plane's
  ConnectorTokens_fetch for this turn and connector, and `tokenCredential` its ConnectorTurnToken,
  valid while the turn is Running. The guest keeps both in forwarder memory only: never in the
  harness environment, a file, a log or a snapshot, and a new tokenCredential never restarts the
  harness. `name` is the connector's name; the guest derives each harness's MCP server name from it,
  and from `connectorId` when a control plane leaves it out.
  """)
model DispatchConnector {
  connectorId: EntityId;
  name?: DisplayName;
  url: HttpUrl;
  tokenUrl: HttpUrl;
  @minLength(43) tokenCredential: Token;
}

@doc("""
  One GitHub account a turn reaches: an active installation of the tenant's GitHub App. `owner` is
  the account's login in lower case. `tokenUrl` is the control plane's GitHubTokens_fetch for this
  turn and account, and `tokenCredential` its ConnectorTurnToken, valid while the turn is Running.
  The guest keeps both in forwarder memory only: never in the harness environment, a file, a log or
  a snapshot, and a new tokenCredential never restarts the harness.
  """)
model DispatchGitHubAccount {
  owner: GitHubLogin;
  tokenUrl: HttpUrl;
  @minLength(43) tokenCredential: Token;
}

@doc("The restore format of a stored session snapshot.")
enum SnapshotFormat {
  @doc("A tar of the session's work.")
  Work: "Work",

  @doc("A legacy SnapshotRoot that names chunks stored in packs.")
  LegacyRoot: "LegacyRoot",
}

@doc("A stored session snapshot for a cold box. The presigned GET is valid until the turn credential expires.")
model SnapshotDownload {
  snapshotId: EntityId;
  snapshotSeq: Sequence;
  storageKey: StorageKey;
  downloadUrl: HttpUrl;
  downloadExpiresAt: offsetDateTime;
  format: SnapshotFormat;
}

@doc("A prebuild's Layer SquashFS. The host verifies its digest before keeping it in the layer cache.")
model PrebuildLayerDownload {
  ...OmitProperties<SnapshotDownload, "format">;
  digest: Sha256Digest;
}

@doc("""
  One file of the session's persona. `downloadUrl` is a presigned GET of the blob stored under
  `digest`, valid until `downloadExpiresAt`, the DispatchGrant's expiresAt. The supervisor
  checks the bytes against `digest` and keeps them in its cache, so a digest it already holds is
  not fetched again. `mediaType` is the file's media type, so the supervisor reads the blob's
  encoding instead of guessing it: the bytes are the file's UTF-8 text when the media type
  selects UTF-8, raw binary otherwise, and `digest` is of those bytes.
  """)
model PersonaFileDownload {
  path: PersonaFilePath;
  mediaType: PersonaFileMediaType;
  digest: Sha256Digest;
  sizeBytes: PersonaFileSize;
  downloadUrl: HttpUrl;
  downloadExpiresAt: offsetDateTime;
}

@doc("A verified tool zip pinned to the turn. The supervisor checks its size and digest before sending the bytes to the guest.")
model ToolDownload {
  name: ToolName;
  ...PickProperties<ToolVersionReady, "toolVersion" | "digest" | "sizeBytes" | "downloadUrl" | "downloadExpiresAt">;
}

@doc("""
  The full guest image of the turn, from the current ReleaseManifest, for the session's harness version
  and the architecture the host enrolled with, offered while the release lacks a base image or a
  harness layer for them. `imageUrl`, `kernelUrl` and `manifestUrl` are presigned
  GETs of the ext4 image, the kernel and the GuestImageManifest document stored under
  `imageDigest`, `kernelDigest` and `manifestDigest` in the release bucket, valid until
  `downloadExpiresAt`, turnOfferTtlSeconds plus `fetchSeconds` after the send of the offer. A supervisor whose
  image cache lacks `imageDigest` sends TurnImageFetching and downloads the three within `fetchSeconds` of
  sending it, counting the wait for another image the host is fetching; it fetches one image at a time,
  checks each against its digest and only then moves them into the cache, replacing the cached image
  of the same harness version; it skips the kernel when the cache holds `kernelDigest`. A download
  that fails, misses its digest or names another image in its manifest fails the turn ImageFetchFailed,
  one that outlasts `fetchSeconds` fails it ImageFetchTimedOut.
  """)
model GuestImageDownload {
  kind: "Full";
  imageDigest: Sha256Digest;
  kernelDigest: Sha256Digest;
  manifestDigest: Sha256Digest;
  imageUrl: HttpUrl;
  kernelUrl: HttpUrl;
  manifestUrl: HttpUrl;
  downloadExpiresAt: offsetDateTime;
  @minValue(1) fetchSeconds: int32;
}

@doc("""
  The base image of a layered boot, the current release's ReleaseBaseImage for the host's
  architecture. `imageUrl`, `kernelUrl` and `manifestUrl` are presigned GETs of the SquashFS image,
  the kernel and the BaseImageManifest document stored under `imageDigest`, `kernelDigest` and
  `manifestDigest` in the release bucket.
  """)
model BaseImageDownload {
  imageDigest: Sha256Digest;
  kernelDigest: Sha256Digest;
  manifestDigest: Sha256Digest;
  imageUrl: HttpUrl;
  kernelUrl: HttpUrl;
  manifestUrl: HttpUrl;
}

@doc("""
  The harness layer of a layered boot, the current release's ReleaseHarnessLayer for the session's
  harness version and the host's architecture. `layerUrl` and `manifestUrl` are presigned GETs of
  the squashfs file and the HarnessLayerManifest document stored under `layer.layerDigest` and
  `layer.manifestDigest` in the release bucket.
  """)
model HarnessLayerDownload {
  layer: ReleaseHarnessLayer;
  layerUrl: HttpUrl;
  manifestUrl: HttpUrl;
}

@doc("""
  The layered boot of the turn, offered when the current release carries a base image for the
  host's architecture and a harness layer for the session's harness version on it. The box boots
  from the base, the guest drive of the host's supervisor and the layer. The URLs are valid until
  `downloadExpiresAt`, turnOfferTtlSeconds plus `fetchSeconds` after the send of the offer. A supervisor whose
  cache lacks the base or the layer sends TurnImageFetching naming the first part it lacks, then
  fetches base, kernel and layer within one `fetchSeconds` of sending it, counting the wait for
  another fetch on the host, and checks each against its digest before it moves it into the cache. A
  download that fails, misses its digest or names another part in its manifest fails the turn
  ImageFetchFailed, one that outlasts `fetchSeconds` fails it ImageFetchTimedOut. The host keeps the
  base and the layer in its cache while a box runs on them.
  """)
model LayeredImageDownload {
  kind: "Layered";
  base: BaseImageDownload;
  layer: HarnessLayerDownload;
  downloadExpiresAt: offsetDateTime;
  @minValue(1) fetchSeconds: int32;
}

@doc("What a box boots from: a full guest image, or a base image with a harness layer.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union BootImage {
  Full: GuestImageDownload,
  Layered: LayeredImageDownload,
}

@doc("""
  The control plane's turn payload inside TurnGo. `lastLineSeq` is the session's last transcript
  line, so the box numbers the turn's first line `lastLineSeq` + 1. `snapshots` holds the session's
  latest stored snapshot, which a box that boots cold restores from; it is empty for a session with
  none. `personaFiles` is the persona's file set as it stands when TurnGo is built, each entry with
  its media type. `gitAuthorName` and `gitAuthorEmail` are the git identity the box commits as: the
  bot of the stage's GitHub App when the tenant installed it, else the GitHub user of the secret
  set's GITHUB_TOKEN, with its noreply address. `image` is the guest image the box boots. A repeated
  TurnReady receives a TurnGo with fresh `credential`, `lastLineSeq`, `snapshots`, `prebuildLayers`,
  `personaFiles`, `image` and git identity.
  """)
model TurnOffer {
  type: "TurnOffer";
  turnId: EntityId;
  sessionId: EntityId;
  boxId: EntityId;
  repository: RepositoryUrl;
  harness: Harness;
  @minLength(1) harnessVersion: ShortText;

  @doc("The model the turn runs. Left out when neither the session nor the persona's harness settings name one, so the harness runs its own default and the turn's metric points carry no model dimension. Always sent to a host whose guest protocol range lacks 23.")
  `model`?: ModelName;

  prompt: Prompt;
  credential: DispatchGrant;
  lastLineSeq: Sequence;
  @maxItems(1) snapshots: SnapshotDownload[];
  @doc("""
    The newest Done prebuild of the repository's Active configuration, offered on the base image it
    was built on. A box that boots fresh mounts it read-only between its upper and the base, and its
    work snapshot or transcript restores on top. Empty for a prebuild, for a session started with
    noPrebuild, on other architectures, for a host below guest protocol 22, or when the
    boot rules give the plain base image. The host verifies the layer's digest.
    """)
  @maxItems(1) prebuildLayers: PrebuildLayerDownload[];
  @maxItems(100) personaFiles: PersonaFileDownload[];
  @doc("Tools in PATH order, empty when the turn uses none. Repeated answers keep the pinned versions and digests and renew the download URLs.")
  @maxItems(4) tools: ToolDownload[];
  image: BootImage;
  gitAuthorName: DisplayName;
  gitAuthorEmail: EmailAddress;

  @doc("The persona the session runs, for grouping and display in metrics.")
  personaId: EntityId;

  @doc("The display name of the persona the session runs.")
  personaName: DisplayName;

  @doc("The box mode stored on the offer, kept for compatibility and never sent.")
  boxRetention?: BoxRetention;

  @doc("How long the running turn may run before the host fails it TurnTimedOut; the control plane's turnTotalBudgetSeconds.")
  @minValue(1)
  turnSeconds: int32;

  @doc("The idle time stored on the offer, kept for compatibility and never sent.")
  @minValue(1)
  idleSeconds?: int32;

  @doc("An idle limit for the host, kept for compatibility and never sent.")
  @minValue(1)
  @maxValue(MaxIdleSecondsCeiling)
  maxIdleSeconds?: int32;

  @doc("""
    The memory in MiB of the box the turn runs in, set when the control plane chose the box's host. A
    later change of the session's boxMemoryMib does not reach a box that is already up. A supervisor
    given an offer without it boots the box with memoryMib of its runtime config.
    """)
  @minValue(128)
  @maxValue(65536)
  boxMemoryMib?: int32;

  @doc("""
    The disk in MiB the box boots with: the persona's boxDiskMib, or BoxDiskLimit.DefaultMib. A box that
    is already warm keeps the disk it booted with. A supervisor given an offer without it boots the
    box with overlayMib of its runtime config, and refuses the turn PoolExhausted when the disk does
    not fit its disk budget.
    """)
  @minValue(64)
  @maxValue(262144)
  boxDiskMib?: int32;

  @doc("""
    Set when the turn builds a prebuild: the box clones the repository at this commit and runs the
    repository's setup step, /opt/tumpel/prebuild.mjs run, in place of the harness, its output lines
    being the turn's lines. The credential then holds a GITHUB_TOKEN that reads the repository's
    contents and exactly the members of the configuration's secret sets, no persona's, and the
    snapshot the control plane asks for after the turn is the prebuild's layer. The control plane
    offers such a turn only to an Amd64 host whose guest protocol range includes 22, checked before
    it picks the host.
    """)
  @pattern("^[0-9a-f]{40}$")
  prebuildCommitSha?: ShortText;
}

@doc("""
  The host's cache lacks part of the offer's image and the host has started to download it: `imageDigest` names
  the full image, or the base image or harness layer of a layered boot, whichever it lacks first.
  It follows TurnGo; the host fails the turn ImageFetchTimedOut when the fetch outlasts the
  offer's `image.fetchSeconds`.
  """)
model TurnImageFetching {
  type: "TurnImageFetching";
  turnId: EntityId;
  imageDigest: Sha256Digest;
}

@doc("The box holds the session's repository and the harness is about to get the prompt; the first-line budget starts here.")
model TurnRepositoryReady {
  type: "TurnRepositoryReady";
  turnId: EntityId;

  @doc("The input digest of the checkout's key files, sent when the box booted a prebuild layer. The supervisor copies it from the guest's frame.")
  prebuildInputDigest?: Sha256Digest;
}

@doc("""
  Consecutive harness-native JSONL lines of one turn: the first has `lineSeq` `firstLineSeq` and
  each next one the next `lineSeq`, continuing the session's line count. The supervisor sends one
  at 200 lines, 256 KB of text, or 2 seconds after its first line, whichever comes first. The
  control plane stores the lines before it answers 200. A message whose lines the turn already
  holds is a duplicate the control plane accepts again, and a message that starts past the turn's
  last stored line fails the turn TranscriptGap.
  """)
model TurnLines {
  type: "TurnLines";
  turnId: EntityId;
  @minValue(1) firstLineSeq: Sequence;
  @minItems(1) @maxItems(200) lines: LongText[];
}

@doc("The harness finished the turn. `lastLineSeq` is the turn's final line; the control plane holds every line up to it and stores the snapshot after it before the turn reads Completed, and fails the turn SnapshotNotStored when that snapshot is not stored.")
model TurnComplete {
  type: "TurnComplete";
  turnId: EntityId;
  lastLineSeq: Sequence;
  completedAt: offsetDateTime;

  @doc("The turn's credential file as the harness rewrote it. The control plane stores it only if the set that supplied it still holds the member at the revision sent with the turn.")
  @minLength(1)
  credentialFile?: CredentialText;

  @doc("The guest's warning for a turn the harness completed, such as a box disk with less than a hundredth of it free; the control plane shows it on the turn read.")
  @minLength(1)
  warning?: Detail;
}

@doc("The box could not clone the session's repository; the turn fails RepositoryUnreachable when the box could not reach the repository host, and RepositoryCloneFailed otherwise. `detail` carries what git reported.")
model TurnRepositoryCloneFailed {
  type: "TurnRepositoryCloneFailed";
  turnId: EntityId;
  cause: RepositoryCloneFailureCause;
  detail: Detail;
  failedAt: offsetDateTime;
}

model TurnFailed {
  type: "TurnFailed";
  turnId: EntityId;
  reason: TurnFailureReason;
  detail: Detail;
  failedAt: offsetDateTime;

  @doc("When the harness's plan usage window resets. A supervisor sets this only for PlanLimitReached.")
  resetsAt?: offsetDateTime;

  @doc("The turn's credential file as the harness rewrote it. The control plane stores it only if the set that supplied it still holds the member at the revision sent with the turn.")
  @minLength(1)
  credentialFile?: CredentialText;
}

@doc("""
  Internal cancel message kept for consumers that translate it into TurnStop on the wire. On the
  wire, the control plane sends TurnStop inside an Order.
  """)
model TurnCancel {
  type: "TurnCancel";
  turnId: EntityId;
}

@doc("""
  A prompt for the harness of running turn `turnId`. The control plane sends it once inside an Order
  on the orders connection without storing or resending it, and the host refuses it with
  OrderRefusal.Unsupported when the turn's harness takes no steer or OrderRefusal.NotRunning when
  the turn does not run there. The guest hands each `steerId` to the harness once, and answers one
  that it already confirmed with TurnSteerDelivered again.
  """)
model TurnSteer {
  type: "TurnSteer";
  turnId: EntityId;
  steerId: EntityId;
  prompt: Prompt;
}

@doc("""
  The steer joined the conversation of the harness of turn `turnId`, so it now reads Delivered. The
  guest sends this only once it knows that. An echo of the steer alone does not prove it, because a
  hook of the persona can still refuse the steer after the echo. The host sends it ahead of the turn's
  TurnComplete or TurnFailed. It can arrive more than once for a steer. A repeated one changes nothing,
  and neither does one that arrives after the turn ended at the control plane.
  """)
model TurnSteerDelivered {
  type: "TurnSteerDelivered";
  turnId: EntityId;
  steerId: EntityId;
}

@doc("Puts a turn in the host's line. The host writes it to disk before it answers. The same turnId again changes nothing.")
model TurnStart {
  type: "TurnStart";
  turnId: EntityId;
  sessionId: EntityId;
  prompt: Prompt;
  goal?: Goal;
  @minValue(128) @maxValue(65536) boxMemoryMib: int32;
  @minValue(64) @maxValue(262144) boxDiskMib: int32;
}

@doc("Ends these turns: takes them out of the line, or ends the harness that runs. For each turn it ended, the host then sends TurnFailed Cancelled.")
model TurnStop {
  type: "TurnStop";
  @minItems(1) @maxItems(1000) turnIds: EntityId[];
}

@doc("Asks for the prompts of these waiting turns.")
model LineRead {
  type: "LineRead";
  @minItems(1) @maxItems(100) turnIds: EntityId[];
}

@doc("""
  One order the control plane sends to a host on the orders connection. HostStanding.openOrders
  carries only open box and setup orders that have no answer yet.
  """)
@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union HostOrder {
  TurnStart: TurnStart,
  TurnSteer: TurnSteer,
  TurnStop: TurnStop,
  LineRead: LineRead,
  SnapshotRequest: SnapshotRequest,
  BoxTeardown: BoxTeardown,
  BoxDiscard: BoxDiscard,
  BoxSuspend: BoxSuspend,
  SnapshotNotStored: SnapshotNotStored,
  ClaudeSetupBoxOffer: ClaudeSetupBoxOffer,
  ClaudeSetupBoxCode: ClaudeSetupBoxCode,
  ClaudeSetupBoxDiscard: ClaudeSetupBoxDiscard,
  ReleasePublished: ReleasePublished,
}

@doc("""
  One order to the host on the orders WebSocket. `orderId` pairs it with its OrderTaken, LineTurns
  or OrderRefused on the same connection.
  """)
model Order {
  type: "Order";
  orderId: EntityId;
  order: HostOrder;
}

@doc("""
  May this turn run? The first one in waiting is at the front. The others wait for the same session,
  as many as fit one prompt. The host sends it to POST /v1/hosts/{hostId}/messages and retries as it
  does for every host message. The answer comes in the same response. When the first turn in waiting
  already reads Running, the answer is its same TurnGo, with the same `joinedTurnIds` and fresh
  credentials and links, also when more turns wait behind it by then. For a turn that has ended, or
  that the control plane does not know, the answer is TurnNotWanted.
  """)
model TurnReady {
  type: "TurnReady";
  sessionId: EntityId;

  @doc("The box or the kept disk this host has for the session.")
  boxId?: EntityId;

  @minItems(1) @maxItems(1000) waiting: WaitingTurn[];
}

@doc("""
  Yes: the turn reads Running from now on. `offer.prompt` holds the prompts of all `joinedTurnIds`.
  The host first takes all `joinedTurnIds` out of its line on disk, and then starts the turn. A
  TurnGo whose `offer.turnId` no longer waits in the line starts nothing: the turn already started,
  or a TurnStop overtook its TurnGo.
  """)
model TurnGo {
  type: "TurnGo";
  offer: TurnOffer;
  @minItems(1) @maxItems(1000) joinedTurnIds: EntityId[];
}

@doc("No. The host takes these turns out of its line.")
model TurnNotWanted {
  type: "TurnNotWanted";
  @minItems(1) @maxItems(1000) turnIds: EntityId[];
}

@doc("What the host stores for a snapshot request.")
enum SnapshotCapture {
  @doc("One tar of the unpushed commits, staged and unstaged diffs, untracked files that git does not ignore, and guest and harness state.")
  Work: "Work",

  @doc("A prebuild box's upper directory as a read-only SquashFS compressed with zstd.")
  Layer: "Layer",
}

@doc("""
  Asks the host to PUT one snapshot object to `uploadUrl` under `storageKey` and answer
  SnapshotDone. The URL expires at `uploadExpiresAt`, after which the control plane records
  a pending request as NotAnswered.
  """)
model SnapshotRequest {
  type: "SnapshotRequest";
  snapshotId: EntityId;
  sessionId: EntityId;
  boxId: EntityId;
  turnId: EntityId;
  snapshotSeq: Sequence;
  storageKey: StorageKey;
  uploadUrl: HttpUrl;
  uploadExpiresAt: offsetDateTime;
  capture: SnapshotCapture;
}

@doc("""
  Where one chunk is stored: the chunk whose bytes have the lower-case hex SHA-256 `digest` lies
  `length` bytes long at byte `offset` of the pack `packDigest`. A pack is chunks concatenated, about
  8 MiB of them, stored under `<tenantId>/packs/<packDigest>`, where `packDigest` is the SHA-256 of
  the whole pack.
  """)
model ChunkPlacement {
  digest: Sha256Digest;
  packDigest: Sha256Digest;
  @minValue(0) offset: int64;
  @minValue(1) length: int32;
}

@doc("""
  One pack object stored under `<tenantId>/packs/<packDigest>`, `sizeBytes` long, and `url` a
  presigned URL of that object alone.
  """)
model PackUrl {
  packDigest: Sha256Digest;
  @minValue(1) sizeBytes: int64;
  url: HttpUrl;
}

@doc("""
  Part `part` of the chunks a box that boots cold needs for turn `turnId` and lacks in the host's
  chunk cache, each at the placement its manifest or root names, at most
  ChunkExchange.DigestsPerPart of them, grouped by pack. The host sends each next part once the
  answer to the one before arrived, and starts the downloads of each part as its answer arrives.
  The control plane answers RestoreDownloads.
  """)
model RestoreChunks {
  type: "RestoreChunks";
  turnId: EntityId;
  @minValue(1) part: int32;
  @maxItems(DigestsPerPart) chunks: ChunkPlacement[];
}

@doc("""
  The answer to RestoreChunks part `part`: a presigned GET for each pack that holds chunks of that
  part, valid until `downloadExpiresAt`, the DispatchGrant's expiresAt. A pack is left out when
  any chunk asked in it is no chunk of the session at that placement, and the host fails the turn
  SnapshotUnreadable.
  """)
model RestoreDownloads {
  type: "RestoreDownloads";
  turnId: EntityId;
  @minValue(1) part: int32;
  @maxItems(DigestsPerPart) packs: PackUrl[];
  downloadExpiresAt: offsetDateTime;
}

@doc("The host stored one snapshot object under the requested storage key.")
model SnapshotDone {
  type: "SnapshotDone";
  snapshotId: EntityId;
  @minValue(1) sizeBytes: int64;
  digest: Sha256Digest;
}

@doc("Why the control plane did not store a snapshot the host answered SnapshotDone for.")
enum SnapshotNotStoredReason {
  @doc("The control plane refused the SnapshotDone.")
  Rejected: "Rejected",

  @doc("The SnapshotRequest was no longer pending: answered already, failed or past its deadline.")
  RequestNotPending: "RequestNotPending",
}

@doc("""
  The control plane answered SnapshotDone for `snapshotId` but did not store the snapshot. The host
  keeps the box dirty until the control plane stores a snapshot of its latest turn.
  """)
model SnapshotNotStored {
  type: "SnapshotNotStored";
  snapshotId: EntityId;
  reason: SnapshotNotStoredReason;
}

@doc("Why the host could not store a snapshot.")
enum SnapshotFailureReason {
  BoxNotFound: "BoxNotFound",
  UpperDirectoryUnreadable: "UpperDirectoryUnreadable",

  @doc("Git could not read the work for the tar. The detail carries its error.")
  WorkUnreadable: "WorkUnreadable",

  @doc("The host could not write or sync the snapshot file. The box drive may be full. If it is, free up space.")
  SnapshotUnwritable: "SnapshotUnwritable",

  @doc("The layer is larger than the 5 GiB a single PUT to the tenant store carries.")
  LayerTooLarge: "LayerTooLarge",
  UploadExpired: "UploadExpired",
  UploadRejected: "UploadRejected",
  SnapshotTimedOut: "SnapshotTimedOut",

  @doc("The control plane's own: the host did not answer within snapshotDeadlineSeconds of the request.")
  NotAnswered: "NotAnswered",

  @doc("The control plane's own: the host sent more channel frames in a minute than the tenant's limits allow; the detail names the limit.")
  RateLimited: "RateLimited",
}

@doc("The host could not store the snapshot. `detail` states what failed and what fixes it.")
model SnapshotFailed {
  type: "SnapshotFailed";
  snapshotId: EntityId;
  reason: SnapshotFailureReason;
  detail: Detail;
  failedAt: offsetDateTime;
}

@doc("""
  Asks the host to tear down the box of a session once a snapshot holds its last completed turn:
  when a person stops or archives the session, at the Stop step of the session lifecycle, or when the
  control plane stops the earliest Suspended session of a host under disk pressure. The ask deletes
  the retained disk of a suspended session too, so Stop and an archive never leave an overlay
  behind. The host answers BoxGone, also when it runs no box of the session with that boxId, or
  BoxTeardownFailed.
  """)
model BoxTeardown {
  type: "BoxTeardown";
  sessionId: EntityId;
  boxId: EntityId;
}

@doc("""
  Asks the host to drop a box of a session that moved to another host, even when the box holds a
  completed turn no snapshot holds, or of a session whose repository the box could not clone. The host answers BoxGone, also when it runs no such box.
  """)
model BoxDiscard {
  type: "BoxDiscard";
  sessionId: EntityId;
  boxId: EntityId;
}

@doc("""
  Asks the host to stop the box of a session and keep its overlay disk; the host answers
  BoxSuspended. The control plane sends it at the Suspend step of the session lifecycle, when it
  evicts an Idle session of a host under memory pressure or to make room for a turn, and after the
  snapshot of an evicted Running session.
  """)
model BoxSuspend {
  type: "BoxSuspend";
  sessionId: EntityId;
  boxId: EntityId;
}

@doc("""
  The host runs no box of the session any more and returned its TAP device to the pool. It answers
  BoxTeardown or BoxDiscard, or comes unsolicited: after the host lost the retained disk of a
  session it suspended, for example after a restart, or for any box the host stopped or does not
  run, such as a HostStanding hold whose box it does not run or a box it could not adopt. An
  unsolicited BoxGone is valid. It acts only on the session's current assignment in the control
  plane: when that assignment names the sending host and `boxId`, the control plane releases the
  box and fails its Running turn with a reason, whether the host stopped the box or found it
  missing. Otherwise, such as a report resent after the session moved to a replacement box, the
  control plane accepts it and changes nothing, so the replacement box and its turn carry on.
  """)
model BoxGone {
  type: "BoxGone";
  sessionId: EntityId;
  boxId: EntityId;
}

@doc("""
  The host reports that it stopped the box and kept its overlay disk, which holds `diskBytes` on the
  host. The control plane applies the report only when the sending host and `boxId` match the
  session's current assignment. It accepts other reports without changing the session.
  """)
model BoxSuspended {
  type: "BoxSuspended";
  sessionId: EntityId;
  boxId: EntityId;
  @minValue(0) diskBytes: int64;
}

@doc("""
  The host reports the retained disk it deleted on its own to make room for a turn that waits in its
  line. The control plane moves only a Suspended session whose retained disk matches the sending
  host and `boxId` to Stopped, keeps its snapshots and starts its Stopped timeout. It accepts other
  reports without changing state or snapshots.
  """)
model SuspendedDiskEvicted {
  type: "SuspendedDiskEvicted";
  sessionId: EntityId;
  boxId: EntityId;
  @minValue(0) diskBytes: int64;
}

@doc("Why the host kept a box it was asked to tear down.")
enum BoxTeardownFailureReason {
  @doc("The box holds a completed turn no snapshot holds yet.")
  BoxDirty: "BoxDirty",

  @doc("The host could not stop the box, or could not delete its files after it stopped. The host keeps the box, its device and its record until a person stops it by hand or the supervisor starts again; `detail` names the box scope and the command. The supervisor sends it unasked when the stop fails and in answer to each BoxTeardown or BoxDiscard after that.")
  BoxNotStopped: "BoxNotStopped",
}

@doc("The host kept the box. `detail` states what failed and what fixes it.")
model BoxTeardownFailed {
  type: "BoxTeardownFailed";
  sessionId: EntityId;
  boxId: EntityId;
  reason: BoxTeardownFailureReason;
  detail: Detail;
  failedAt: offsetDateTime;
}

@doc("""
  Asks the host to boot box `boxId` from `image` with no repository, no persona files and no
  credential, and run `claude setup-token` in it for Claude setup `claudeSetupId`. The host answers
  ClaudeSetupBoxUrl once the command prints its sign-in URL, hands the code of a ClaudeSetupBoxCode
  to the command's standard input, and answers ClaudeSetupBoxFailed when the box stops without
  storing the token. `harness` names the harness at `harnessVersion` that `image` boots, and an offer
  without it names ClaudeCode. Only the box writes the token: it POSTs it to `tokenUrl` with `tokenCredential`
  as its bearer token, and the host never sees it. `tokenCredential` is bound to this setup and
  writes its token once, while the setup is Minting. The host stops the box at `expiresAt`, when it stores the token, or on
  ClaudeSetupBoxDiscard, and deletes its drive.
  """)
model ClaudeSetupBoxOffer {
  type: "ClaudeSetupBoxOffer";
  claudeSetupId: EntityId;
  tenantId: EntityId;
  boxId: EntityId;
  harness?: ClaudeSetupHarness;
  harnessVersion: HarnessVersion;
  image: BootImage;
  tokenUrl: HttpUrl;
  @minLength(43) tokenCredential: Token;
  expiresAt: offsetDateTime;

  @doc("How long the box may take from this offer to printing the sign-in URL before the host fails the setup SetupUrlMissing.")
  @minValue(1)
  @maxValue(3600)
  urlSeconds: int32;

  @doc("How long the person may take from the sign-in URL to submitting the code before the host fails the setup SetupTimedOut.")
  @minValue(1)
  @maxValue(3600)
  codeSeconds: int32;

  @doc("The memory in MiB the box boots with. A supervisor given an offer without it boots the box with memoryMib of its runtime config.")
  @minValue(128)
  @maxValue(65536)
  boxMemoryMib?: int32;

  @doc("The disk in MiB the box boots with. A supervisor given an offer without it boots the box with overlayMib of its runtime config.")
  @minValue(64)
  @maxValue(262144)
  boxDiskMib?: int32;
}

@doc("""
  The code the person submitted, for the standard input of the setup's `claude setup-token`; the
  host forwards it to the box once and keeps no copy. The box fails the setup MintTimedOut when
  Claude Code prints no token within `mintBudgetSeconds` of the code.
  """)
model ClaudeSetupBoxCode {
  type: "ClaudeSetupBoxCode";
  claudeSetupId: EntityId;
  boxId: EntityId;
  code: ClaudeSetupCodeText;

  @minValue(1)
  @maxValue(3600)
  mintBudgetSeconds: int32;
}

@doc("Asks the host to stop the setup's box and delete its drive. The host answers nothing, and does nothing when it runs no such box.")
model ClaudeSetupBoxDiscard {
  type: "ClaudeSetupBoxDiscard";
  claudeSetupId: EntityId;
  boxId: EntityId;
}

@doc("The setup's `claude setup-token` printed the URL where the person signs in.")
model ClaudeSetupBoxUrl {
  type: "ClaudeSetupBoxUrl";
  claudeSetupId: EntityId;
  signInUrl: HttpUrl;
  @minLength(1) @maxLength(64) userCode?: string;
}

@doc("""
  The setup's box stopped without storing the token and is gone. `detail` states what failed and
  what fixes it, and never holds the token.
  """)
model ClaudeSetupBoxFailed {
  type: "ClaudeSetupBoxFailed";
  claudeSetupId: EntityId;
  reason: ClaudeSetupFailureReason;
  detail: Detail;
  failedAt: offsetDateTime;
}

@doc("""
  The host's supervisor update from the binary `fromSha256` to `toSha256` entered `phase`. The new
  binary sends Online once its first signed report succeeds after the swap.
  """)
model SupervisorUpdateStep {
  type: "SupervisorUpdateStep";
  ...SupervisorUpdateStepReport;
}

@doc("""
  The host's supervisor update stopped. `detail` states what failed and what fixes it.
  `outputTail` holds the last lines the candidate printed in its dry run, token-shaped runs
  hidden, and is empty for every other reason.
  """)
model SupervisorUpdateFailed {
  type: "SupervisorUpdateFailed";
  ...SupervisorUpdateFailureReport;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union HostMessage {
  TurnImageFetching: TurnImageFetching,
  TurnReady: TurnReady,
  TurnRepositoryReady: TurnRepositoryReady,
  TurnLines: TurnLines,
  TurnComplete: TurnComplete,
  TurnRepositoryCloneFailed: TurnRepositoryCloneFailed,
  TurnFailed: TurnFailed,
  TurnSteerDelivered: TurnSteerDelivered,
  RestoreChunks: RestoreChunks,
  SnapshotDone: SnapshotDone,
  SnapshotFailed: SnapshotFailed,
  BoxGone: BoxGone,
  BoxSuspended: BoxSuspended,
  SuspendedDiskEvicted: SuspendedDiskEvicted,
  BoxTeardownFailed: BoxTeardownFailed,
  ClaudeSetupBoxUrl: ClaudeSetupBoxUrl,
  ClaudeSetupBoxFailed: ClaudeSetupBoxFailed,
  SupervisorUpdateStep: SupervisorUpdateStep,
  SupervisorUpdateFailed: SupervisorUpdateFailed,
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union ControlMessage {
  TurnOffer: TurnOffer,
  TurnGo: TurnGo,
  TurnNotWanted: TurnNotWanted,
  TurnCancel: TurnCancel,
  SnapshotRequest: SnapshotRequest,
  RestoreDownloads: RestoreDownloads,
  BoxTeardown: BoxTeardown,
  BoxDiscard: BoxDiscard,
  BoxSuspend: BoxSuspend,
  ClaudeSetupBoxOffer: ClaudeSetupBoxOffer,
  ClaudeSetupBoxCode: ClaudeSetupBoxCode,
  ClaudeSetupBoxDiscard: ClaudeSetupBoxDiscard,
  SnapshotNotStored: SnapshotNotStored,
}

@doc("""
  The host's periodic report, carrying its versions, capacity, usage, held boxes and turns, health
  and telemetry. `sentAt` is when the host read the lists of what it holds. Requests can overtake
  each other, so a report counts against a Running turn, for BoxLost and for HostDropped, only when
  its `sentAt` is later than the `Tumpel-Signed-At` of the TurnReady that set the turn Running. Both
  times come from the host's clock.
  """)
model HostReport {
  sentAt: offsetDateTime;
  usage: HostUsage;
  ...HostDiskRoom;

  @doc("""
    Every session the host holds a box for, whether the box runs a turn, waits warm or still boots,
    plus every session with an in-flight TurnReady, empty when it holds none. On each report the
    control plane fails a Running turn with BoxLost only when two reports in a row leave its
    session out. BoxLost wins over HostDropped when both lists leave the turn out.
    """)
  @maxItems(1000)
  heldSessionIds: EntityId[];

  @doc("""
    The turnId of every turn the host holds: every turn it runs, every turn from the moment it asks
    TurnReady until TurnGo starts it or TurnNotWanted drops it, and every ended turn whose
    TurnComplete or TurnFailed the control plane has not stored yet. On each report the control
    plane fails a Running turn with HostDropped only when two reports in a row leave it out and its
    session stays in heldSessionIds.
    """)
  @maxItems(1000)
  heldTurnIds: EntityId[];

  @doc("The claudeSetupId of every Claude setup whose box the host holds, empty when it holds none; the control plane fails each live setup on the host that the list does not name.")
  @maxItems(1000)
  heldClaudeSetupIds: EntityId[];

  @doc("The health the supervisor reports of itself; a supervisor that leaves it out reports Healthy.")
  health?: HostReportedHealth;

  @doc("Why the host is not Healthy and what fixes it. Left out on a Healthy host and when the supervisor has no reason to give.")
  healthDetail?: Detail;

  @doc("""
    The metric points the host gathered since its previous report, including each turn's image
    fetch and first output durations. The control plane overwrites each point's `hostId` dimension
    with the host that signed the request, drops a turn.cost point whose costBasis is NotReported,
    keeps every turn.memory.used point out of the tenant's metrics store, and writes the rest to
    that store; a batch the store refuses is logged as TelemetryRejected. The value of a
    turn.memory.used point becomes the turn's boxMemory.usedMib, unless the turn is gone or never
    ran on the host. When the control plane answers with a HostStanding, every point it keeps is
    stored or on a durable queue. The host never resends a report with old points, so a failed
    request can lose its points.
    """)
  telemetry: MetricBatch;

  @minLength(1) supervisorVersion: ShortText;
  @minValue(1) protocolVersion: int32;
  @minValue(1) channelProtocolOldest: int32;
  @minValue(1) @maxValue(256) boxCapacity: int32;
  guestProtocol?: GuestProtocolRange;
}

@doc("What the control plane expects of the host, from what it has stored.")
model HostStanding {
  @doc("""
    Every box the control plane holds the host runs, from what it has stored. The host compares
    this list only in the first answer after it starts or after a break in heartbeats: it adopts
    each box it runs that a hold names, stops each box no hold names, and answers a hold whose box
    it does not run with an unsolicited BoxGone. The host sends no BoxGone for a hold whose `turn`
    still waits in its line: the TurnGo of that turn is on its way, and the box boots with it.
    """)
  @maxItems(1000)
  holds: BoxHold[];

  @doc("""
    Every box or setup order whose answer the control plane has not stored yet, such as SnapshotDone
    for a SnapshotRequest or BoxGone for a BoxTeardown; OrderTaken is not that answer.
    SnapshotNotStored and ClaudeSetupBoxDiscard have no answer, so this list never holds them. The
    same order can also arrive in an Order on the orders connection. The host knows it by its `type`
    and the id of what it is about: `snapshotId`, `claudeSetupId`, or else `boxId`. It skips an order
    it is carrying out or whose answer still waits on its disk, and carries out every other one, also
    a later one of the same type for the same box. For a box that is already gone or suspended, that
    gives the same answer again.
    """)
  @maxItems(1000)
  openOrders: HostOrder[];

  @doc("""
    How far, in percent of memoryBudgetMib, the host may admit boxes past its memory budget. The
    host admits a box while the held boxes and the new one fit
    floor(memoryBudgetMib * (100 + memoryOversubscriptionPercent) / 100).
    """)
  @minValue(0)
  @maxValue(100)
  memoryOversubscriptionPercent: int32;

  @doc("The release that is current now.")
  @minLength(1)
  releaseVersion: ShortText;
}

@doc("The control plane stored the host message, and the host has nothing to do next.")
model MessageStored {
  type: "MessageStored";
}

@doc("The control plane stored the host message. `reply` is what the host does next.")
model MessageStoredWithReply {
  type: "MessageStoredWithReply";
  reply: ControlMessage;
}

@doc("""
  Everything the host sends on the orders WebSocket at /v1/hosts/{hostId}/orders on the supervisor
  API: OrderTaken, LineTurns or OrderRefused. Each message is one JSON text message.
  """)
@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union HostEnvelope {
  OrderTaken: OrderTaken,
  LineTurns: LineTurns,
  OrderRefused: OrderRefused,
}

@doc("""
  Messages on the orders WebSocket from the control plane to the host. Only Order travels on
  /v1/hosts/{hostId}/orders; TurnSteer stays on this union for consumers that still derive it here.
  """)
@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union ControlEnvelope {
  TurnSteer: TurnSteer,
  Order: Order,
}
