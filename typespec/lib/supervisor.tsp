import "./models.tsp";
import "./channel.tsp";
import "./tool.tsp";

namespace Tumpel;

@doc("""
  The supervisor's enrolment, supervisor.json in the supervisor directory: $TUMPEL_SUPERVISOR_DIR,
  or $XDG_STATE_HOME/tumpel-supervisor, or ~/.local/state/tumpel-supervisor. The directory is mode
  700 and every file in it mode 600. `tumpel-supervisor enrol` writes it; `run` reads it.
  """)
model SupervisorConfig {
  @doc("The base URL of the control plane the host enrolled with, such as https://tumpel.example.com.")
  endpoint: HttpUrl;

  hostId: EntityId;
  tenantId: EntityId;
}

@doc("""
  The host's Ed25519 key pair, host-key.json in the supervisor directory, made at enrolment.
  `privateKey` is the base64 PKCS#8 document; `publicKey` is the base64 raw 32-byte key the control
  plane holds. Revoke deletes this file.
  """)
model SupervisorHostKey {
  @minLength(1) publicKey: Token;
  @minLength(1) privateKey: Token;
}

@doc("""
  The host side of the channel's sequencing, channel.json in the supervisor directory, written
  before every frame the host sends. `received` is the highest control-plane `seq` accepted with no
  gap, `sent` the highest `seq` the host assigned, and `unacked` every host frame the control plane
  has not acked yet, in `seq` order. A supervisor that finds this file missing exits with failure
  ChannelStateLost.
  """)
model SupervisorChannelState {
  received: Sequence;
  sent: Sequence;
  @maxItems(10000) unacked: Channel.StoredHostFrame[];
}

@doc("The named ways `tumpel-supervisor run` stops.")
enum SupervisorFailure {
  NotEnrolled: "NotEnrolled",
  ChannelStateLost: "ChannelStateLost",
  HostRevoked: "HostRevoked",
  ProtocolError: "ProtocolError",

  @doc("The supervisor could not read the host's usage from /proc for its Heartbeat.")
  UsageUnreadable: "UsageUnreadable",

  @doc("The supervisor could not write the guest drive it carries to the guest directory of imageCacheDir.")
  GuestDriveUnwritable: "GuestDriveUnwritable",

  @doc("""
    A supervisor on its update trial failed to start, or did not reach Welcome within 120 s of its
    start. systemd starts the unit again, and its ExecStartPre puts the previous binary back.
    """)
  UpdateNotOnline: "UpdateNotOnline",
}

@doc("""
  A swap from the binary `fromSha256` to `toSha256`. The updater writes it as update-pending.json
  in the supervisor directory before it moves the candidate over the running binary. The new binary
  renames it to update-trial.json as it starts and deletes that once it reaches Welcome. The unit's
  ExecStartPre puts the previous binary back when update-trial.json is still there, and renames it
  to update-rolled-back.json, which the restored binary reports and deletes.
  """)
model SupervisorUpdatePending {
  fromSha256: Sha256Digest;
  toSha256: Sha256Digest;
  swappedAt: offsetDateTime;
}

@doc("""
  The boxes a supervisor hands to the binary it swapped in, handover.json in the supervisor
  directory. Once every running turn reached a point it can resume from, the old supervisor writes
  this file, renames update-pending.json to update-trial.json and execs the new binary with
  `run --handover` in its own process, so each Firecracker process stays its child and every
  descriptor named here stays open. The new binary reads the file as it starts, adopts each box
  whose process is still its child, resumes its turn or keeps it paused, fails the turn of a box
  whose process ended, and deletes the file once it reaches Welcome. A binary started without
  `--handover`, such as the previous one systemd puts back, fails the turns the file names and
  deletes it.
  """)
model SupervisorHandover {
  handedAt: offsetDateTime;
  @maxItems(1000) boxes: SupervisorHandoverBox[];
}

@doc("""
  One box of a handover. `queued` holds the commands that reached the box's session while its turn
  was parked, in arrival order; the new binary runs them once the turn ends.
  """)
model SupervisorHandoverBox {
  sessionId: EntityId;
  boxId: EntityId;
  @minValue(0) @maxValue(255) tapIndex: int32;
  machine: SupervisorHandoverMachine;
  image: SupervisorHandoverImage;
  dirty: boolean;
  credentialFile?: CredentialText;

  @doc("What the box does after each turn, from the offer that booted it; the successor tears an Off box down and keeps a Warm or Auto one as BoxRetention defines.")
  boxRetention: BoxRetention;

  @doc("The idle time a paused box with an idle limit has left at the handover, counting down from that limit as turnMilliseconds does for the turn, so an update does not reset it. The limit is idleSeconds for an Auto box, or the shorter of it and maxIdleSeconds, and maxIdleSeconds for a Warm box, as BoxRetention defines.")
  @minValue(0)
  idleMilliseconds: int64;

  @doc("""
    The maxIdleSeconds of the offer that last warmed the box. A paused box with an idle limit resumes
    its remaining idle time, idleMilliseconds, on the successor. A box handed over mid-turn starts its
    full idle limit when that turn ends on the successor. Left out, a Warm box has no idle limit and the
    successor arms no timer for it, and an Auto box idles at idleSeconds.
    """)
  @minValue(1)
  @maxValue(MaxIdleSecondsCeiling)
  maxIdleSeconds?: int32;

  state: SupervisorHandoverBoxState;
  @maxItems(1000) queued: SupervisorHandoverCommand[];
}

@doc("""
  The Firecracker process of a handed box and the descriptors the exec keeps open: the guest
  connection on the box's vsock and the read ends of the process's standard output and error.
  `guestBuffer` and `consoleTail` are base64: the bytes read from the guest and not decoded yet, and
  the console tail kept for failure details.
  """)
model SupervisorHandoverMachine {
  @minValue(1) processId: int32;
  apiSocket: PathText;
  vsock: PathText;
  @minValue(0) guestFd: int32;
  guestBuffer: GuestBufferText;
  @doc("The version the box reported in GuestHello. Older supervisor records omit it.")
  @minValue(1) guestProtocolVersion?: int32;
  @minValue(0) stdoutFd: int32;
  @minValue(0) stderrFd: int32;
  consoleTail: Detail;
}

@doc("Guest bytes read and not decoded yet, base64: up to one whole guest frame of 4 MiB and its 4-byte length.")
@maxLength(5592412)
scalar GuestBufferText extends string;

@doc("The image a handed box booted from, so the new binary holds it in its cache and reads its harness.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union SupervisorHandoverImage {
  Full: SupervisorHandoverFullImage,
  Layered: SupervisorHandoverLayeredImage,
}

model SupervisorHandoverFullImage {
  kind: "Full";
  manifest: GuestImageManifest;
}

model SupervisorHandoverLayeredImage {
  kind: "Layered";
  base: BaseImageManifest;
  layer: HarnessLayerManifest;
  layerPath: PathText;
}

@doc("What a handed box was doing: paused, or running a turn.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union SupervisorHandoverBoxState {
  Warm: SupervisorHandoverWarm,
  Turn: SupervisorHandoverTurn,
}

@doc("A paused box. It stays as BoxRetention defines; the idle time it has left is the box's idleMilliseconds.")
model SupervisorHandoverWarm {
  kind: "Warm";
}

@doc("""
  A box running a turn whose harness started. The milliseconds are what was left of the turn's
  budget and of its first-line budget at the handover; `error` is the error result the harness
  printed so far.
  """)
model SupervisorHandoverTurn {
  kind: "Turn";
  turnId: EntityId;
  @minValue(0) turnMilliseconds: int64;
  @minValue(0) firstLineMilliseconds: int64;
  repositoryReady: boolean;
  seenLine: boolean;
  error?: SupervisorHandoverTurnError;

  @doc("The control plane cancelled the turn, so the successor sends the guest TurnCancel when it resumes the turn.")
  cancelled?: boolean;

  @doc("What the successor needs to continue the turn's metric points. A record from an older supervisor and a turn offered without a model have none, so the resumed turn reports no points.")
  telemetry?: SupervisorHandoverTurnTelemetry;
}

@doc("""
  The turn's metric dimensions and when the turn started. The successor measures the resumed turn's
  duration from `startedAt`, so it spans the handover.
  """)
model SupervisorHandoverTurnTelemetry {
  startedAt: offsetDateTime;
  harness: ShortText;
  harnessVersion: HarnessVersion;
  `model`: ModelName;
  secretSetId?: EntityId;
  personaId: EntityId;
  personaName: DisplayName;
  startKind: TurnStartKind;
}

@doc("Whether the turn took a warm box or booted a cold one.")
enum TurnStartKind {
  @doc("The turn ran in a paused box that was already warm.")
  Warm: "Warm",

  @doc("The turn booted its box.")
  Cold: "Cold",
}

model SupervisorHandoverTurnError {
  reason: TurnFailureReason;
  detail: Detail;
}

@doc("A command that reached a handed box's session while its turn was parked: a snapshot, a teardown or a discard of the box.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union SupervisorHandoverCommand {
  Snapshot: SupervisorHandoverSnapshot,
  Teardown: SupervisorHandoverTeardown,
  Discard: SupervisorHandoverDiscard,
}

model SupervisorHandoverSnapshot {
  kind: "Snapshot";
  snapshotId: EntityId;
  snapshotSeq: Sequence;
  uploadUrl: UrlText;
  uploadExpiresAt: offsetDateTime;
  @doc("The snapshot capture requested by the control plane. Legacy pack requests omit it.")
  capture?: Channel.SnapshotCapture;
}

model SupervisorHandoverTeardown {
  kind: "Teardown";
}

model SupervisorHandoverDiscard {
  kind: "Discard";
}

@doc("""
  The candidate binary the updater refuses, update-refusal.json in the supervisor directory, after
  its dry run, its swap or its first start failed. The updater skips a release that names this
  sha256 again.
  """)
model SupervisorUpdateRefusal {
  toSha256: Sha256Digest;
  reason: SupervisorUpdateFailureReason;
  refusedAt: offsetDateTime;
}

@doc("""
  What `tumpel-supervisor check` prints on standard output as one JSON line once every check
  passed: its own version and the channel and guest protocol versions it speaks.
  """)
model SupervisorCheckReport {
  @minLength(1) supervisorVersion: ShortText;
  @minValue(1) channelProtocolVersion: int32;
  @minValue(1) guestProtocolVersion: int32;
}

@doc("How the guest hands a turn to the harness and reads where the turn ends.")
enum GuestHarnessProtocol {
  @doc("""
    Claude Code with --input-format stream-json --output-format stream-json: one user message per
    turn on standard input; the turn ends with the line whose `type` is `result`. From guest protocol
    24 each TurnSteer is one more user message whose `uuid` is its `steerId`. A steer is over once a
    `result` names it in `user_message_uuids`, or once Claude Code reports it `completed`, `cancelled`,
    `discarded` or `refused`. A steered turn ends once the prompt has its `result`, every steer is over,
    and a `result` came after the last steer it reported `started`. A steer can join the answer to a
    background task, so that last `result` can be the background task's. A `result` also names a steer
    that a hook refused, so being named does not prove that the steer joined the conversation.
    """)
  ClaudeStreamJson: "ClaudeStreamJson",

  @doc("""
    Pi with --mode rpc: one `prompt` command per turn on standard input; the turn ends with the
    line whose `type` is `agent_settled`, or with the `response` to that prompt when Pi refuses it
    or handles it without a run. The guest leaves out the `message_update` and
    `tool_execution_update` deltas; the `_end` events carry the same content whole.
    """)
  PiRpc: "PiRpc",

  @doc("""
    A shell reading standard input: the prompt is written as script text, followed by a command
    that prints an end marker; every line before the marker belongs to the turn. For tests.
    """)
  ShellLines: "ShellLines",

  @doc("""
    One process per turn, such as opencode run --format json: the guest starts the command with
    --model and the turn's model, and --continue from the session's second turn on, writes the
    prompt to standard input and closes it. Every line on standard output belongs to the turn,
    which ends when the process exits: Completed on status 0, HarnessExited otherwise.
    """)
  PromptOnStdin: "PromptOnStdin",

  @doc("""
    Codex with exec --json: one process per turn. The guest starts the command with --model and
    the turn's model, then the arguments of the turn's credential, which name the model provider,
    then resume and the thread id once a turn recorded one; a credential without arguments fails
    the turn before Codex starts. The guest records the `thread_id` of each `thread.started` line
    under /var/lib/tumpel, so the session's snapshot carries it. It writes the prompt to standard
    input and closes it, and leaves out the `item.updated` deltas, because `item.completed` carries
    the same item whole. Every other line on standard output belongs to the turn, which ends when
    the process exits: Completed on status 0, HarnessExited otherwise.
    """)
  CodexExecJson: "CodexExecJson",

  @doc("""
    Gemini CLI with --output-format stream-json: one process per turn. The guest starts the command
    with --model and the turn's model, and --resume latest from the session's second turn on,
    writes the prompt to standard input and closes it. Every line on standard output belongs to the
    turn, which ends when the process exits; the guest reads usage from the line whose `type` is
    `result`. The guest ends the turn Completed on status 0, CredentialRefused on status 41, which
    Gemini CLI exits with when its Google sign-in needs the person again, and HarnessExited
    otherwise.
    """)
  GeminiStreamJson: "GeminiStreamJson",

  @doc("""
    Antigravity CLI with streaming JSON input and output: one process per turn. The guest sends
    the prompt as a user event on standard input, closes it, and resumes the conversation by ID
    on later turns. The result event carries usage. Exit status zero ends the turn Completed.
    A nonzero exit ends the turn HarnessExited. The supervisor translates an error result into the
    normalized failure reasons shared by every harness: an authentication failure becomes
    CredentialRefused and any other error becomes HarnessReportedError.
    """)
  AntigravityStreamJson: "AntigravityStreamJson",

  @doc("""
    Vibe with -p --output streaming: one process per turn. The guest starts the command with
    --model and the turn's model on the session's first turn only, and with --continue instead from
    the second turn on, writes the prompt to standard input and closes it. Every line on standard
    output belongs to the turn, which ends when the process exits: Completed on status 0,
    HarnessExited otherwise.
    """)
  VibeStreaming: "VibeStreaming",
}

@doc("""
  The harness a guest image runs, /etc/tumpel/guest.json in the image. `harness` is the catalog's
  harness name, such as ClaudeCode, or Shell for the test image, which the catalog does not list.
  `cloneSeconds` is how long the clone of the session's repository may take before git is stopped
  and the guest reports TurnRepositoryCloneFailed with cause TimedOut, 120 in the images `npm run guest:image` builds.
  `fixedVariables` are the non-secret variables the harness always runs with, such as the switches that
  turn off its self-updater and version check; the guest sets them after the image environment and
  before the turn's credential variables, so a credential variable of the same name wins.
  """)
model GuestHarness {
  @minLength(1) harness: ShortText;
  @minLength(1) harnessVersion: ShortText;
  protocol: GuestHarnessProtocol;
  @minItems(1) @maxItems(256) command: Detail[];
  @minLength(1) workingDirectory: PathText;
  @minValue(1) cloneSeconds: int32;

  environment: GuestEnvironment;
  @maxItems(100) fixedVariables: FixedVariable[];

  @doc("The paths under HOME a Work snapshot carries so the harness can continue its conversation. Older harness images omit them.")
  @maxItems(16) statePaths?: PathText[];
}

@doc("""
  The image's environment. The guest starts the harness with it, the OCI image config carries it,
  and the prebuild script runs the devcontainer commands with it.
  """)
model GuestEnvironment {
  @minLength(1) PATH: Detail;
  @minLength(1) HOME: ShortText;
  @minLength(1) LANG: ShortText;
}

@doc("A pinned piece of a guest image besides the harness, such as the Node runtime.")
model GuestImageComponent {
  @minLength(1) name: ShortText;
  @minLength(1) version: ShortText;
  url: HttpUrl;
  digest: Sha256Digest;
}

@doc("""
  What `npm run guest:image` built, <imageDigest>.json in the image cache next to
  <imageDigest>.ext4 and <kernelDigest>.vmlinux.
  """)
model GuestImageManifest {
  imageDigest: Sha256Digest;
  kernelUrl: HttpUrl;
  kernelDigest: Sha256Digest;
  baseRootfsUrl: HttpUrl;
  baseRootfsDigest: Sha256Digest;
  harness: GuestHarness;
  components: GuestImageComponent[];
}

@doc("The time limits of a box's phases. Each one that runs out ends its phase with a named failure.")
model BoxBudgets {
  @doc("""
    Cold boot until the guest says GuestHello, after the session's latest snapshot is restored,
    or resuming a warm box; BoxBootFailed. A snapshot that cannot be downloaded or read fails
    SnapshotUnreadable.
    """)
  @minValue(1)
  bootSeconds: int32;

  @doc("TurnRepositoryReady until the harness's first line, and TurnStart until the first line within the image's cloneSeconds plus this; NoFirstOutput.")
  @minValue(1)
  firstLineSeconds: int32;

  @doc("Capturing the snapshot in the guest and reading it from the paused drive; SnapshotTimedOut. The upload runs until the request's uploadExpiresAt; UploadExpired.")
  @minValue(1)
  snapshotSeconds: int32;
}

@doc("""
  How the supervisor runs boxes, runtime.json in the supervisor directory, written with defaults by
  `tumpel-supervisor enrol`. `imageCacheDir` holds the images by digest, the harness layers under
  layers/<digest>.squashfs, and the snapshot chunks the host built or downloaded under chunks/<digest>.
  After a new harness layer lands, the supervisor deletes the least recently attached layers no box
  holds until the layers fit `layerCacheMib`, 8192 by default. `dataDir` holds each box's
  sockets under box<k>/, each session's overlay drive and snapshot files under
  sessions/<sessionId>/, and the persona file blobs it fetched under persona-files/<digest>.
  `boxCapacity` is the size of the TAP pool `tumpel-supervisor install` makes: devices tumpel0 up to
  tumpel<boxCapacity - 1>, device k with gateway 172.16.<k>.1/30 and guest 172.16.<k>.2. Each box
  claims one device and returns it at teardown; a turn past the pool fails PoolExhausted.
  `memoryMib` is the memory of a box whose TurnOffer names no boxMemoryMib, BoxMemoryLimit.DefaultMib by default.
  `overlayMib` is the disk of a box whose TurnOffer names no boxDiskMib, BoxDiskLimit.DefaultMib by default; the drive
  is a sparse file, so the host's disk holds only what the box wrote.
  A paused box stays as BoxRetention defines or until BoxTeardown or BoxDiscard names it, and a box that does not fit is
  refused PoolExhausted without touching another box.
  `heartbeatIntervalSeconds` is how often the supervisor sends a Heartbeat after Welcome, 10 by
  default; it matches heartbeatIntervalSeconds of the control plane, whose heartbeatDeadlineSeconds
  stays above it.
  `updateGraceSeconds` is how long a supervisor told of a new release waits while a box runs a turn,
  600 by default. It updates at once when no box runs a turn, and when the wait ends it hands its
  boxes to the new supervisor anyway.
  `telemetryIntervalSeconds` is how often the supervisor sends the metric points it collected, 30
  by default. It sends them at most once per interval, at turn end and shutdown included.
  """)
model SupervisorRuntime {
  @minLength(1) firecrackerPath: PathText;
  @minLength(1) imageCacheDir: PathText;
  @minLength(1) dataDir: PathText;
  @minValue(1) @maxValue(256) boxCapacity: int32;
  @minValue(1) vcpuCount: int32;
  @minValue(128) memoryMib: int32;
  @minValue(64) overlayMib: int32;
  @minValue(1) layerCacheMib: int32;
  budgets: BoxBudgets;
  @minValue(1) @maxValue(300) heartbeatIntervalSeconds: int32;
  @minValue(0) updateGraceSeconds: int32;
  @minValue(1) @maxValue(3600) telemetryIntervalSeconds: int32;
}

@doc("""
  The supervisor runtime fields a person sets on a host through the host patch operation: every
  field it names overrides the host's runtime.json value at runtime, and every field it leaves
  out keeps it. runtime.json stays the local default; patched values are not written back to it.
  It names at least one field, never null, and no other key.
  """)
@TypeSpec.OpenAPI.extension("minProperties", 1)
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model SupervisorRuntimePatch is OptionalProperties<SupervisorRuntime>;

@doc("""
  The guest's first frame on every vsock connection, and the frame it sends once to the host's
  ready port after it starts listening. `protocolVersion` is the guest's GuestProtocol.Version.
  `lastLineSeq` is the session's line count so far.
  Frames on the guest's vsock connection are a 4-byte big-endian length followed by that many
  bytes of UTF-8 JSON: one GuestMessage from the guest, one GuestInput from the host.
  """)
model GuestHello {
  type: "GuestHello";
  @minValue(1) protocolVersion: int32;
  @minLength(1) harness: ShortText;
  @minLength(1) harnessVersion: ShortText;
  lastLineSeq: Sequence;
}

@doc("One persona file for the guest to write under the harness home, as the host sends it to a guest on protocol 17 or earlier: its path, digest and base64 bytes.")
model GuestPersonaFile {
  path: PersonaFilePath;
  digest: Sha256Digest;
  content: GuestPersonaFileContent;
}

@doc("One persona file for the guest to write under the harness home, as the host sends it to a guest on protocol 18 or later: its path, digest, media type and content, plain UTF-8 when the media type selects UTF-8 and base64 otherwise.")
model GuestPersonaFileWithMediaType {
  path: PersonaFilePath;
  digest: Sha256Digest;
  mediaType: PersonaFileMediaType;
  content: GuestPersonaFileContent;
}

@doc("A tool zip staged and verified by the supervisor.")
model GuestTool {
  name: ToolName;
  digest: Sha256Digest;
  @doc("The base64 zip bytes, up to ToolLimit.VersionBytes before encoding.")
  @maxLength(349528) content: string;
}

@doc("""
  The host hands a turn to the guest. The guest starts the harness with every variable of the
  credential in its environment and never writes them to disk or logs them. Before the harness
  starts it writes each of the persona's files under the harness home, decoding them as base64,
  or as plain UTF-8 when it received them with a media type that selects UTF-8, and deletes the
  files of an earlier
  set the new one leaves out. The guest keeps one harness process per box and starts it again,
  continuing the conversation, only when the variables, files, ordered tool names and digests, or
  model differ from the ones it runs on, or the process has exited.
  Before the harness starts, a harness working directory that holds no repository gets a clone of
  `repository` at its default branch. For every account in the credential's `gitHubAccounts`, git,
  through a credential helper, and gh ask the guest forwarder for a token each time they run. The
  forwarder keeps a fetched token in memory and fetches another from the account's `tokenUrl` once
  fewer than 30 minutes remain before it expires. The guest adds each fetched token to the values it
  scrubs from turn output and changed files before the forwarder hands it out. A fetch that fails fails the command with the
  reason. Without `gitHubAccounts` both use GITHUB_TOKEN from the environment. The token is never
  in the URL or on disk; a clone that fails, or runs past
  the image's cloneSeconds, ends the turn with TurnRepositoryCloneFailed. Once the directory holds the repository the guest sends
  TurnRepositoryReady, at once when it held one already. The harness environment carries `gitAuthorName` and `gitAuthorEmail` as
  the git author and committer, and GITHUB_TOKEN also as GH_TOKEN.
  `lastLineSeq` is the TurnOffer's: the guest numbers the turn's first line `lastLineSeq` + 1.
  """)
model GuestTurnStart {
  type: "TurnStart";
  turnId: EntityId;

  @doc("The TurnOffer's model. Left out when the offer names none; the guest then starts the harness without naming a model. The host leaves it out only to guests on protocol 23 or later.")
  `model`?: ModelName;

  prompt: Prompt;
  credential: Channel.DispatchGrant;
  @doc("The persona's files as base64, for a guest on protocol 17 or earlier. Always on the wire, an empty list included; the host leaves it empty for a guest on protocol 18 or later, whose files arrive in `filesWithMediaType`.")
  @maxItems(100) files: GuestPersonaFile[];
  @doc("The persona's files with their media types, for a guest on protocol 18 or later, which reads these instead of `files`: plain UTF-8 content when the media type selects UTF-8 and base64 otherwise. Sent only to guests on protocol 18 or later.")
  @maxItems(100) filesWithMediaType?: GuestPersonaFileWithMediaType[];
  @doc("Tools for the guest to extract and add to PATH in order. An omitted list means no tools. The host sends this field only to guests on protocol 16 or later.")
  @maxItems(4) tools?: GuestTool[];
  repository: RepositoryUrl;
  gitAuthorName: DisplayName;
  gitAuthorEmail: EmailAddress;
  lastLineSeq: Sequence;

  @doc("""
    The TurnOffer's: once the working directory holds the repository, the guest resets its branch
    to this commit, writes the marker .git/tumpel-prebuilt and runs /opt/tumpel/prebuild.mjs run as
    the turn's process, in place of the harness, with the image environment plus the turn's
    credential environment: the GITHUB_TOKEN that reads the repository and the members of the
    configuration's secret sets, so private dependency installs can authenticate. A
    later turn that finds the marker, in a box restored from the prebuild's snapshot, pulls the
    branch fast-forward before the harness starts and deletes the marker.
    """)
  @pattern("^[0-9a-f]{40}$")
  prebuildCommitSha?: ShortText;

  @doc("The turn budget, the TurnOffer's turnSeconds, which the guest names to the harness beside the box's memory, disk and CPUs.")
  @minValue(1)
  turnSeconds?: int32;
}

@doc("The harness working directory holds the session's repository; the first-line budget starts here.")
model GuestTurnRepositoryReady {
  type: "TurnRepositoryReady";
  turnId: EntityId;

  @doc("The input digest of the checkout's key files, which /opt/tumpel/prebuild.mjs start wrote, sent when the box booted a prebuild layer. Guest protocol 22 and later.")
  prebuildInputDigest?: Sha256Digest;
}

@doc("One line the harness wrote. `lineSeq` continues the session's line count from GuestHello.")
model GuestTurnLine {
  type: "TurnLine";
  turnId: EntityId;
  lineSeq: Sequence;
  text: LongText;
}

enum GuestTurnEndReason {
  Completed: "Completed",
  HarnessExited: "HarnessExited",
  HarnessStartFailed: "HarnessStartFailed",

  @doc("The kernel killed a process in the box for lack of memory during the turn, and the harness then exited or was killed without finishing the turn. Any process counts, not only the harness. The guest sends it ahead of HarnessExited. The detail names the box memory, the killed process and the kernel's kill line, and carries no standard error or console dump. A turn the harness finished keeps its own end reason, even when the kernel killed a process during it.")
  HarnessOutOfMemory: "HarnessOutOfMemory",

  @doc("The host sent TurnCancel for the turn and the guest killed the harness; a guest older than guest protocol 12 never sends it.")
  Cancelled: "Cancelled",

  @doc("The harness failed while the box's disk was full; the detail names its size. A guest older than guest protocol 13 never sends it.")
  BoxDiskFull: "BoxDiskFull",

  @doc("The harness refused the turn's credential: a GeminiStreamJson process exited with status 41. The host fails the turn CredentialRefused. Only a Gemini guest sends it.")
  CredentialRefused: "CredentialRefused",

  @doc("The guest could not apply restored work. The host fails the turn SnapshotUnreadable.")
  SnapshotUnreadable: "SnapshotUnreadable",
}

@doc("The guest could not clone the session's repository and did not start the harness. `detail` carries what git reported.")
model GuestTurnRepositoryCloneFailed {
  type: "TurnRepositoryCloneFailed";
  turnId: EntityId;
  cause: RepositoryCloneFailureCause;
  detail: Detail;
}

@doc("The turn ended. `detail` carries the tail of the harness's standard error when it did not complete.")
model GuestTurnEnd {
  type: "TurnEnd";
  turnId: EntityId;
  reason: GuestTurnEndReason;
  lastLineSeq: Sequence;
  detail: Detail;

  @doc("The turn's credential file as the harness left it, when it differs from the one the turn wrote; the guest deletes the file at the end of the turn.")
  @minLength(1)
  credentialFile?: CredentialText;

  @doc("""
    What the harness reported the turn used, read from its lines: turn.tokens per TokenKind,
    turn.requests (unit {request}, kind Turn) for the model requests the turn made when the harness
    reports them and, when the harness reported a cost the provider charges, turn.cost.

    A quota.used point (unit %, kind Turn) reports how much of a plan window the turn's credential
    had used at its last reading, from 0 to 100, one point per window the harness reported. Its
    dimensions are window (QuotaWindow) and resetsAt (when that window resets, as an ISO 8601 time
    with an explicit offset). Every harness reports it whenever its lines carry a reading. A harness
    that reports a window only when it refuses a request, such as a plan or quota limit error,
    reports the refused window at 100 percent. Claude Code's readings come from
    `rate_limit_info.unifiedWindows`, the top-level `rate_limit_info.rateLimitType` with its
    utilization and reset time, and `api_error_params.rate_limit_info` on `usage_limit_reached`
    assistant lines.

    A turn.memory.used point (unit MiB, kind Turn, no dimensions of its own) reports the most memory
    in use in the box at any reading of the turn, on every end reason. The guest reads /proc/meminfo
    once a second, from the start of the turn until the harness ends, and a reading is MemTotal less
    MemAvailable. The point is MemTotal when the kernel killed a process because the whole box was out
    of memory, also when the turn completed, and not for a kill inside a group with its own limit. The
    guest sends no point when a reading fails, and an older guest never sends one. The control plane
    stores the value as the turn's boxMemory.usedMib and adds the session's repository to the point.

    Empty when there is none of these points. A guest older than guest protocol 11
    sends no metrics. A guest older than guest protocol 21 sends no turn.requests and names its
    readings claude.quota.used for Claude Code and codex.quota.used for Codex, with the same unit,
    kind and dimensions as quota.used.
    """)
  @maxItems(1000) metrics?: GuestMetric[];

  @doc("""
    A warning can appear on any end and carries a bounded diagnostic when the guest cannot read a
    Claude rate limit event. On a Completed end with less than one percent of the box's disk free,
    it also carries the disk size and the boxDiskMib that raises it. A guest older than guest
    protocol 13 sends no warning.
    """)
  @minLength(1)
  warning?: Detail;

  @doc("When the limiting plan window resets after the harness reports a plan usage limit. A guest older than guest protocol 15 leaves it out.")
  planLimitResetsAt?: offsetDateTime;
}

@doc("""
  One value the guest read from the harness or measured in the box, sent at the end of a turn. The
  supervisor records it as a turn point with the turn's dimensions beside its own: harness, harnessVersion, model, personaId,
  personaName and, when the turn has a credential, the secretSetId of the secret set that holds it.
  Grouped by harness and secretSetId, the points show each credential's usage.
  """)
model GuestMetric {
  ...MetricInstrument;
  value: float64;
  @TypeSpec.JsonSchema.maxProperties(32) dimensions: Record<ShortText>;
}

@doc("""
  The host hands the guest a Claude setup. The guest runs the image harness's program with the
  argument `setup-token` on a pseudo-terminal, with the image's environment and nothing else, and
  sends GuestClaudeSetupUrl once it prints a sign-in URL. Once Claude Code prints the token, the
  guest POSTs it to `tokenUrl` as a ClaudeSetupTokenWrite naming `tenantId`, with
  `tokenCredential` as its bearer token, keeps it in memory only and never logs it or sends it to
  the host. A Codex image runs `codex login --device-auth` instead and sends GuestClaudeSetupUrl
  with the one-time code it prints; once Codex exits signed in, the guest reads
  its auth.json and POSTs the whole file with the expiry of the exp claim of its access token.
  A Gemini image runs `gemini` with NO_BROWSER=true after writing ~/.gemini/settings.json with
  `security.auth.selectedType` oauth-personal, and sends GuestClaudeSetupUrl once it prints a
  Google sign-in URL; the person's code arrives as GuestClaudeSetupCode. Interactive Gemini CLI
  keeps running once signed in, so the guest counts it signed in as soon as ~/.gemini/oauth_creds.json
  holds a `refresh_token`, stops it and POSTs the whole file with no expiry, which stores the
  one-year expiry of a Claude Code token: the file's `expiry_date` is the access token's, which
  Gemini CLI refreshes itself. When the CLI prints "Failed to authenticate with authorization code"
  or a second sign-in URL, the guest stops it and sends GuestClaudeSetupFailed CodeRejected.
  An Antigravity image runs `agy acp --login`, sends GuestClaudeSetupUrl once the command prints
  a Google sign-in URL, and passes the person's code to the same process. After a successful exit
  the guest reads the antigravity-oauth-token file once and POSTs it with no expiry. The guest
  shares the child-exit wait and credential-file handoff with Codex, with the mint deadline
  covering Antigravity through child exit. An explicit code rejection sends CodeRejected.
  Other unsuccessful exits send ClaudeCodeExited.
  """)
model GuestClaudeSetupStart {
  type: "ClaudeSetupStart";
  claudeSetupId: EntityId;
  tenantId: EntityId;
  tokenUrl: HttpUrl;
  @minLength(43) tokenCredential: Token;
}

@doc("""
  The code for the standard input of the setup's `claude setup-token`, followed by Enter. The guest
  sends GuestClaudeSetupFailed MintTimedOut when Claude Code prints no token within
  `mintBudgetSeconds` of the code.
  """)
model GuestClaudeSetupCode {
  type: "ClaudeSetupCode";
  claudeSetupId: EntityId;
  code: ClaudeSetupCodeText;

  @minValue(1)
  @maxValue(3600)
  mintBudgetSeconds: int32;
}

@doc("""
  The host ends turn `turnId`: the guest reads its connection while a turn runs, kills the harness
  and every process it started, whatever the harness protocol, and sends TurnEnd Cancelled with the
  turn's credential file. A guest that runs no such turn
  ignores it. A guest older than guest protocol 12 reads nothing mid-turn, so the host's cancel
  budget runs out and the host ends the turn by closing the connection.
  """)
model GuestTurnCancel {
  type: "TurnCancel";
  turnId: EntityId;
}

@doc("""
  Asks the guest to write the snapshot to /rom/overlay/snapshot/<snapshotId>, outside the upper
  directory, and sync it. Work uses git in the workspace. Layer uses mksquashfs with zstd and
  xattrs to retain overlay whiteouts and trusted.overlay attributes. A guest on guest protocol 20
  or later answers it; an older guest ignores it.
  """)
model GuestSnapshotCapture {
  type: "SnapshotCapture";
  snapshotId: EntityId;
  capture: Channel.SnapshotCapture;
}

@doc("One frame from the host to the guest.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union GuestInput {
  TurnStart: GuestTurnStart,
  TurnCancel: GuestTurnCancel,
  TurnSteer: Channel.TurnSteer,
  SnapshotCapture: GuestSnapshotCapture,
  ClaudeSetupStart: GuestClaudeSetupStart,
  ClaudeSetupCode: GuestClaudeSetupCode,
}

@doc("The setup's `claude setup-token` or `codex login --device-auth` printed the URL where the person signs in, and Codex the one-time code to enter there.")
model GuestClaudeSetupUrl {
  type: "ClaudeSetupUrl";
  claudeSetupId: EntityId;
  signInUrl: HttpUrl;
  userCode?: ClaudeSetupUserCode;
}

@doc("Why a guest Claude setup ended without storing the token.")
enum GuestClaudeSetupFailureReason {
  @doc("Claude Code exited before it printed a sign-in URL.")
  UrlNotPrinted: "UrlNotPrinted",

  @doc("Claude Code printed an OAuth error for the code.")
  CodeRejected: "CodeRejected",

  @doc("Claude Code exited after the code without printing a token, or Codex exited without signing in.")
  ClaudeCodeExited: "ClaudeCodeExited",

  @doc("Claude Code printed a token and the control plane did not store it.")
  TokenNotStored: "TokenNotStored",

  @doc("Claude Code printed no token within the code's mintBudgetSeconds; the detail quotes the last lines it printed after the code, with every token- or code-shaped run hidden.")
  MintTimedOut: "MintTimedOut",
}

@doc("The control plane stored the setup's token.")
model GuestClaudeSetupStored {
  type: "ClaudeSetupStored";
  claudeSetupId: EntityId;
}

@doc("The setup ended without storing the token. `detail` states what failed and never holds the token or the code.")
model GuestClaudeSetupFailed {
  type: "ClaudeSetupFailed";
  claudeSetupId: EntityId;
  reason: GuestClaudeSetupFailureReason;
  detail: Detail;
}

@doc("The guest wrote and synced the snapshot file.")
model GuestSnapshotWritten {
  type: "SnapshotWritten";
  snapshotId: EntityId;
  @minValue(1) sizeBytes: int64;
  digest: Sha256Digest;
}

enum GuestSnapshotFailureReason {
  @doc("The guest could not read the work. The detail carries its error.")
  WorkUnreadable: "WorkUnreadable",

  @doc("mksquashfs could not read the upper directory. The detail carries its error.")
  UpperDirectoryUnreadable: "UpperDirectoryUnreadable",

  @doc("The guest could not write or sync the snapshot file, for example when the overlay drive is full.")
  SnapshotUnwritable: "SnapshotUnwritable",
}

model GuestSnapshotFailed {
  type: "SnapshotFailed";
  snapshotId: EntityId;
  reason: GuestSnapshotFailureReason;
  detail: Detail;
}

@doc("One frame from the guest to the host.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "type" })
union GuestMessage {
  GuestHello: GuestHello,
  TurnRepositoryReady: GuestTurnRepositoryReady,
  TurnLine: GuestTurnLine,
  TurnRepositoryCloneFailed: GuestTurnRepositoryCloneFailed,
  TurnSteerDelivered: Channel.TurnSteerDelivered,
  TurnEnd: GuestTurnEnd,
  SnapshotWritten: GuestSnapshotWritten,
  SnapshotFailed: GuestSnapshotFailed,
  ClaudeSetupUrl: GuestClaudeSetupUrl,
  ClaudeSetupStored: GuestClaudeSetupStored,
  ClaudeSetupFailed: GuestClaudeSetupFailed,
}

@doc("""
  The fields every entry of a SnapshotManifest carries: `path` relative to the overlay upper
  directory, the permission bits in `mode`, the owner and the modification time in seconds and
  nanoseconds.
  """)
model SnapshotEntryCommon {
  @minLength(1) path: PathText;
  @minValue(0) @maxValue(4095) mode: int32;
  @minValue(0) uid: int64;
  @minValue(0) gid: int64;
  mtimeSeconds: int64;
  @minValue(0) @maxValue(999999999) mtimeNanos: int32;
}

@doc("A regular file: its bytes are its chunks in `chunks` order, `sizeBytes` in all, each at the placement it names.")
model SnapshotFileEntry {
  kind: "File";
  ...SnapshotEntryCommon;
  @minValue(0) sizeBytes: int64;
  @maxItems(1000000) chunks: Channel.ChunkPlacement[];
}

@doc("A directory that merges with the directory of the same path in the image.")
model SnapshotDirectoryEntry {
  kind: "Directory";
  ...SnapshotEntryCommon;
}

@doc("A directory that replaces the image's directory of the same path, marked trusted.overlay.opaque.")
model SnapshotOpaqueDirectoryEntry {
  kind: "OpaqueDirectory";
  ...SnapshotEntryCommon;
}

@doc("A symbolic link to `target`.")
model SnapshotSymlinkEntry {
  kind: "Symlink";
  ...SnapshotEntryCommon;
  @minLength(1) target: PathText;
}

@doc("A file or directory of the image that the box deleted, an overlay whiteout: a character device 0/0.")
model SnapshotWhiteoutEntry {
  kind: "Whiteout";
  ...SnapshotEntryCommon;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union SnapshotEntry {
  File: SnapshotFileEntry,
  Directory: SnapshotDirectoryEntry,
  OpaqueDirectory: SnapshotOpaqueDirectoryEntry,
  Symlink: SnapshotSymlinkEntry,
  Whiteout: SnapshotWhiteoutEntry,
}

@doc("""
  Every entry of the box's overlay upper directory, in byte order of `path`. The contents of each
  file are chunks cut by content-defined chunking (FastCDC, 16 KiB minimum, 64 KiB average, 256 KiB
  maximum) and stored in packs under `<tenantId>/packs/<packDigest>`, so a chunk any snapshot of
  the tenant holds already is not uploaded again. The encoded manifest is cut by the same chunker
  and its chunks packed with the file chunks; SnapshotRoot names them.
  """)
model SnapshotManifest {
  @maxItems(1000000) entries: SnapshotEntry[];
}

@doc("""
  A legacy snapshot root names the chunks of the manifest in stream order. Format 1 is a JSON
  SnapshotManifest and restore reassembles each file from its chunks. Format 2 is a chunk list
  and restore concatenates its chunks into the upper directory's tar stream.

  The chunk list starts with a 16-byte header: TPCL magic, version u32 = 1, pack count P u32
  and record count N u32. A table of P SHA-256 pack digests of 32 bytes each follows in ascending
  order. Then come N records of 44 bytes: chunk digest (32 bytes), pack table index (u32), offset
  (u32) and length (u32). Integers are little-endian.
  """)
model SnapshotRoot {
  @maxItems(1000000) manifest: Channel.ChunkPlacement[];
}
