import "@typespec/openapi";
import "@typespec/http";
import "./shared.tsp";
import "./triggers.tsp";
import "./limits.tsp";
import "./tool.tsp";
import "./supervisor.tsp";
import "./lists.tsp";
import "./events.tsp";

using TypeSpec.Http;

namespace Tumpel;

@minLength(1)
@maxLength(100)
scalar DisplayName extends string;

@doc("A session's friendly name: two lower-case words joined by one space, such as wise owl. The space keeps it from ever matching a UUID, and it fits the 64 characters a session path takes.")
@pattern("^[a-z]+ [a-z]+$")
@minLength(3)
@maxLength(64)
scalar SessionName extends string;

@minLength(3)
@maxLength(320)
scalar EmailAddress extends string;

@minLength(1)
@maxLength(200)
scalar ModelName extends string;

@minLength(1)
@maxLength(500)
scalar RepositoryUrl extends string;

@doc("The HTTPS URL of the tracker item, issue or pull request a session or subscription works on.")
@pattern("^https://[A-Za-z0-9.:\\[\\]-]+([/?#][!-~]*)?$")
@maxLength(2048)
scalar TrackerItemUrl extends string;

@minLength(1)
@maxLength(1000)
scalar StorageKey extends string;

@doc("The name of a secret set member, which is also the environment variable a box gets its value in.")
@pattern("^[A-Z_][A-Z0-9_]*$")
@maxLength(100)
scalar SecretName extends string;

@minLength(1)
@maxLength(100)
scalar HarnessVersion extends string;

@doc("A lower-case hex SHA-256 digest: the name of a file in the image cache, or of a persona file blob.")
@pattern("^[0-9a-f]{64}$")
@maxLength(64)
scalar Sha256Digest extends string;

@doc("""
  A host channel protocol version, from Oldest, the oldest version whose data types
  the releases still ship, to Version, the one in Hello and Welcome; the control plane closes a
  connection that speaks another with UnsupportedVersion. Version 39 lacks SnapshotChunkCheck,
  SnapshotChunkCheckHeld, SnapshotIndexAsk and SnapshotIndexUpload, versions 39 and 40 lack the
  harness Gemini, versions 39 to 41 lack SnapshotNotStored, versions 39 to 42 lack the turn
  failure reason HostOutOfMemory, versions 39 to 43 lack diskAvailableMib and diskFloorMib on
  Hello and Heartbeat, versions 39 to 44 lack boxMemoryMib and boxDiskMib on
  ClaudeSetupBoxOffer, and versions 39 to 46 lack Welcome's holds and run the HostDropped check at
  Hello instead of the first Heartbeat after Welcome. Versions 39 to 47 lack PlanLimitReached and
  resetsAt on TurnFailed. Versions 39 to 48 lack tools on TurnOffer and the failure reasons
  ToolsUnsupported and GuestFrameTooLarge. Versions 39 to 49 lack the Deteriorated health.
  Versions 39 to 50 lack the failure reason StorageFailed and reconnect on a StoreFailed close
  without the 10-close bound. Antigravity turn and setup offers require a negotiated host channel
  of at least 50 and a host whose guest protocol range includes 17. Check both before sending
  or replaying either offer. When a reconnected host no longer meets both, the replay sends
  TurnWithdrawn in place of the turn offer and ClaudeSetupBoxDiscard in place of the setup offer,
  at the offer's original seq. Versions 39 to 55 lack mediaType on PersonaFileDownload.
  Version 57 replaces pack uploads with a single snapshot object and keeps legacy pack restore.
  Version 58 leaves boxRetention, idleSeconds and maxIdleSeconds out of TurnOffer and boxRetention
  and idleSeconds out of BoxHold. From 58 on the supervisor never idles a box out and stops no box
  when it reports itself Deteriorated: the control plane decides both. From 58 to 63 it also never
  evicts a box or a retained disk on its own.
  Version 59 adds prebuildInputDigest to TurnRepositoryReady and the failure reason BaseImageGone,
  which the control plane records itself. The control plane offers a prebuild layer, and a setup
  turn with prebuildCommitSha, only to a host that negotiated 59 or later and whose guest protocol
  range includes 22; it checks both before it picks the host for a setup turn.
  Version 60 lets TurnOffer leave out its model. The control plane leaves it out only for a host
  that negotiated 60 or later and whose guest protocol range includes 23. It checks both before it
  sends or replays the offer. When a reconnected host no longer meets both, the replay sends
  TurnWithdrawn in place of the offer, at the offer's original seq.
  Version 61 adds retainedDisk to TurnClaim.
  Version 62 adds the failure reason RepositoryUnreachable, which the control plane records itself.
  Version 63 adds TurnSteer, TurnSteerDelivered and takesSteers on TurnClaim. The control plane sends
  TurnSteer only to a host that negotiated 63 or later, for a turn whose claim names takesSteers.
  While such a turn's host is connected below 63, it gets no TurnSteer and the turn's undelivered
  steers stay Pending until the turn ends.
  Version 64 adds the host's line of waiting turns: Order on ControlEnvelope, OrderTaken, LineTurns
  and OrderRefused on HostEnvelope, TurnReady on HostMessage, and TurnGo and TurnNotWanted on
  ControlMessage. The control plane sends Order, TurnGo and TurnNotWanted only to a host that
  negotiated 64 or later behind the supervisor API. Below 64, or on the old endpoint, the control
  plane keeps offering turns with TurnOffer and TurnClaim. From 64 on a host makes
  room for a waiting turn on its own. When memory is short, it suspends the idle session that is
  idle the longest and whose last snapshot is stored, and reports BoxSuspended. When disk is short,
  it deletes the oldest retained disk of a suspended session and reports SuspendedDiskEvicted. It
  repeats this until the turn fits or nothing is left to clear.
  Version 65 splits host sign-in and transport behind the supervisor API: each host request carries
  its own Ed25519 signature, HostReport and HostStanding replace Hello, Welcome and Heartbeat on
  POST /v1/hosts/{hostId}/heartbeat, each HostMessage travels as its own POST to
  /v1/hosts/{hostId}/messages answering MessageStored, and GET /v1/hosts/{hostId}/orders opens an
  orders-only WebSocket carrying Order down and OrderTaken, LineTurns and OrderRefused up.
  HostOrder gains SnapshotRequest, BoxTeardown, BoxDiscard, BoxSuspend, SnapshotNotStored,
  ClaudeSetupBoxOffer, ClaudeSetupBoxCode, ClaudeSetupBoxDiscard and ReleasePublished. Hosts on 63
  or 64 keep using /v1/hosts/{hostId}/channel unchanged, and on 64 Order carries only TurnStart,
  TurnSteer, TurnStop and LineRead.
  """)
@minValue(ChannelProtocolOldest)
@maxValue(ChannelProtocolVersion)
@TypeSpec.OpenAPI.extension("x-bound-names", #["Oldest", "Version"])
scalar ChannelProtocol extends int32;

const ChannelProtocolOldest = 39;
const ChannelProtocolVersion = 65;

const MaxIdleSecondsCeiling = 2147483647;

@doc("DigestsPerPart bounds the placements in a legacy RestoreChunks part and the packs in its answer.")
@TypeSpec.OpenAPI.extension("type", "integer")
@TypeSpec.OpenAPI.extension("x-enum-varnames", #["DigestsPerPart"])
enum ChunkExchange {
  DigestsPerPart: 500,
}

const DigestsPerPart = 500;

@doc("""
  A guest protocol version, from Oldest, the oldest version the supervisor still speaks, to Version,
  the one this build's guest names in GuestHello; the supervisor fails a box whose guest speaks a
  version outside it. Guest protocol 16 adds tools to the turn start. Guest protocol 17 adds the Antigravity harness. Guest protocol 18 sends each persona file of a turn start with its mediaType, as plain UTF-8 when the media type selects UTF-8 and base64 otherwise; earlier versions get the base64 shape without a mediaType.
  Guest protocol 19 captures work and prebuild layers and restores work into the workspace.
  Guest protocol 20 is the first guest that answers SnapshotCapture.
  Guest protocol 21 reports every harness's plan window readings as quota.used and its model requests as turn.requests.
  Guest protocol 22 sends the checkout's prebuild input digest on TurnRepositoryReady when the box booted a prebuild layer.
  Guest protocol 23 takes a turn start without a model and starts the harness without naming one. The host never sends an older guest such a turn start: it fails the turn BoxBootFailed, with a detail that names both versions.
  Guest protocol 24 takes TurnSteer while a turn runs and sends TurnSteerDelivered ahead of the turn's TurnEnd. The host never sends an older guest a TurnSteer.
  """)
@minValue(GuestProtocolOldest)
@maxValue(GuestProtocolVersion)
@TypeSpec.OpenAPI.extension("x-bound-names", #["Oldest", "Version"])
scalar GuestProtocol extends int32;

const GuestProtocolOldest = 9;
const GuestProtocolVersion = 24;

@doc("""
  The contract between the base image's stub init and the guest drive's init: the base writes it to
  /etc/tumpel/base-layout and the guest drive holds it as base-layout. The guest drive's init fails
  base-layout when they differ.
  """)
@TypeSpec.OpenAPI.extension("type", "integer")
@TypeSpec.OpenAPI.extension("x-enum-varnames", #["Version"])
enum BaseLayout {
  Version: 1,
}

@doc("""
  The byte caps on a persona's files. A file of at most InlineFileBytes travels in the request body;
  a larger one is uploaded through a presigned URL and then named by digest. A persona's files
  together hold at most PersonaBytes.
  """)
@TypeSpec.OpenAPI.extension("type", "integer")
@TypeSpec.OpenAPI.extension("x-enum-varnames", #["InlineFileBytes", "PersonaBytes"])
enum PersonaFileLimit {
  InlineFileBytes: 65536,
  PersonaBytes: 262144,
}

@doc("The maximum number of members across a persona's secret sets, leaving room in the dispatch grant for fixed variables.")
@TypeSpec.OpenAPI.extension("type", "integer")
@TypeSpec.OpenAPI.extension("x-enum-varnames", #["UnionMembers"])
enum PersonaSecretLimit {
  UnionMembers: 900,
}

@doc("""
  The memory of a box in MiB. A persona that names no boxMemoryMib runs its boxes with DefaultMib;
  one that names it may ask for MinMib up to MaxMib, and so may a session.
  """)
@TypeSpec.OpenAPI.extension("type", "integer")
@TypeSpec.OpenAPI.extension("x-enum-varnames", #["MinMib", "DefaultMib", "MaxMib"])
enum BoxMemoryLimit {
  MinMib: 512,
  DefaultMib: 2048,
  MaxMib: 65536,
}

@doc("""
  The disk of a box in MiB, a sparse drive that costs the host only what the box writes. A persona
  that names no boxDiskMib runs its boxes with DefaultMib; one that names it may ask for MinMib up to MaxMib.
  """)
@TypeSpec.OpenAPI.extension("type", "integer")
@TypeSpec.OpenAPI.extension("x-enum-varnames", #["MinMib", "DefaultMib", "MaxMib"])
enum BoxDiskLimit {
  MinMib: 1024,
  DefaultMib: 131072,
  MaxMib: 262144,
}

@doc("""
  The box mode a turn offer names to a host below channel 58. The session lifecycle decides every
  box: each session moves from Idle to Suspended, Stopped and Archived as its timeouts run out, and
  the control plane evicts boxes under host pressure, whatever the mode. A persona or a start that
  names a mode keeps it stored, and the mode takes no effect. The control plane offers every box
  Warm with no maxIdleSeconds to a host below channel 58, and sends no mode from 58. A snapshot
  follows every turn.
  """)
enum BoxRetention {
  @doc("Below channel 58, the host tears the box down as soon as the turn ends and reports BoxGone. The control plane never offers it.")
  Off: "Off",

  @doc("Below channel 58, the host keeps the box paused until the control plane sends BoxSuspend or BoxTeardown, or, when the offer sets maxIdleSeconds, until it has been idle that long. Every offer the control plane sends names Warm and sets no maxIdleSeconds.")
  Warm: "Warm",

  @doc("Below channel 58, the host takes the box down once it has been idle for the offer's idleSeconds, or the offer's maxIdleSeconds when that is shorter. From channel 52 it suspends the box and reports BoxSuspended; on channels 39 to 51 it tears the box down and reports BoxGone. The control plane never offers it.")
  Auto: "Auto",
}

@doc("A path relative to the harness home in the box, such as .claude/settings.json. The harness catalog lists the paths each harness accepts.")
@pattern("^[A-Za-z0-9._-]+(/[A-Za-z0-9._-]+)*$")
@maxLength(200)
scalar PersonaFilePath extends string;

@doc("The size of a persona file in bytes, at most PersonaFileLimit.PersonaBytes.")
@minValue(0)
@maxValue(262144)
scalar PersonaFileSize extends int64;

@doc("""
  A persona file's media type (RFC 6838), derived from the file's path at upload: text/markdown for
  AGENTS.md, application/json for settings.json, and so on. Type and subtype compare ASCII
  case-insensitively, so Application/LD+JSON and application/ld+json are the same media type, and
  the writer and the reader both apply the selection below to the case-insensitive form. A media
  type selects UTF-8 exactly when its type is text, or its subtype is json or xml, or its subtype
  ends in +json or +xml, or the media type is one of application/javascript, application/ecmascript,
  application/yaml, application/toml, application/csv or application/x-www-form-urlencoded; every
  other media type is binary. A file whose media type selects UTF-8 travels as plain UTF-8; only a
  binary media type travels as base64.
  """)
@pattern("^[A-Za-z0-9!#$%&'*+.^_`|~-]+/[A-Za-z0-9!#$%&'*+.^_`|~-]+$")
@maxLength(255)
scalar PersonaFileMediaType extends string;

@doc("""
  A persona file's content: plain UTF-8 when its mediaType selects UTF-8, base64 when it does not;
  at most PersonaFileLimit.InlineFileBytes before encoding. The write boundary rejects a file whose
  content is not valid UTF-8 when its mediaType selects UTF-8, or not valid base64 when it does not.
  """)
@maxLength(87384)
scalar PersonaFileContent extends string;

@doc("""
  A persona file the host hands its guest: base64 in the legacy shape sent to guests below protocol
  18, plain UTF-8 when the mediaType selects UTF-8 and base64 otherwise in the protocol 18 shape;
  at most PersonaFileLimit.PersonaBytes before encoding, since a file uploaded by digest may exceed
  InlineFileBytes.
  """)
@maxLength(349528)
scalar GuestPersonaFileContent extends string;

@doc("A label a host carries for placement, such as gpu or region-eu.")
@pattern("^[a-z0-9][a-z0-9._=-]{0,62}$")
@maxLength(63)
scalar HostLabel extends string;

@doc("A tag that groups sessions, such as crew:docs. A session carries at most 16.")
@pattern("^[a-z0-9][a-z0-9:._-]{0,62}$")
@maxLength(63)
scalar SessionTag extends string;

enum HealthStatus {
  Ok: "Ok",
}

enum PrincipalRole {
  Owner: "Owner",
  Member: "Member",
}

enum HostState {
  Enrolled: "Enrolled",
  Online: "Online",
  Offline: "Offline",
  Revoked: "Revoked",
}

@doc("Whether placement may put new boxes on the host. A person sets it; boxes already on the host keep running.")
enum HostPlacement {
  @doc("Placement may put new boxes on the host.")
  Open: "Open",

  @doc("Placement puts no new box on the host after the pause commits. Boxes placed before it start and finish their turns, and the host stays enrolled and connected.")
  Paused: "Paused",
}

@doc("Whether the control plane offers a host work. It is the control plane's own judgement of the host, kept by its tenant and written once per change.")
enum HostHealth {
  @doc("The host stays within the tenant's limits and gets offers.")
  Healthy: "Healthy",
}

@doc("Whether the control plane has heard from a host lately, derived when read from the time of the host's latest Hello or Heartbeat. Nothing is written when it changes.")
enum HostPresence {
  @doc("The host sent a Hello or Heartbeat within the last 90 seconds and is not revoked. Only an Online host is placeable.")
  Online: "Online",

  @doc("The host sent a Hello once, but nothing in the last 90 seconds. It gets no offers, and its Offered and Running turns and its Starting, Running, Idle and Stopping sessions read Unknown until it reports again.")
  Degraded: "Degraded",

  @doc("The host never sent a Hello, or it is revoked. It gets no offers.")
  Offline: "Offline",
}

@doc("The health a host reports of itself in its Heartbeat.")
enum HostReportedHealth {
  @doc("The supervisor sends at its normal pace and takes offers.")
  Healthy: "Healthy",

  @doc("The supervisor backs off after a rate refusal and refuses offers until a full window passes without one.")
  RateLimited: "RateLimited",

  @doc("For 10 seconds at least one held: MemAvailable under 10% of MemTotal, swap-in above 1000 pages a second, memory PSI full avg10 above 5, or free disk under 10%. The host refuses offers until 60 seconds pass with none of them. Below channel 58 such a host also stops boxes; from 58 it stops no box, and the control plane evicts boxes from the host's Heartbeat usage. A host whose supervisor cannot open /dev/kvm sends it too, without any of that pressure: it refuses offers until its supervisor restarts with access, and on every channel its running boxes and their turns carry on. A supervisor sends it only on channel 50 or later.")
  Deteriorated: "Deteriorated",
}

@doc("""
  The phase a supervisor update entered. Fetching downloads and verifies the candidate binary,
  DryRunning runs it with `check` beside the running binary and keeps it once it passes, Staged
  is what supervisors before the box handover send while a candidate waits for the host to run no
  box, Restarting swaps the binaries, parks every running turn and execs the new one, which takes
  over the running boxes, and Online is the new binary reaching Welcome. WaitingForIdle is what supervisors before the idle claim send between DryRunning and
  Restarting; the control plane accepts it and records nothing.
  """)
enum SupervisorUpdatePhase {
  Fetching: "Fetching",
  DryRunning: "DryRunning",
  Staged: "Staged",
  WaitingForIdle: "WaitingForIdle",
  Restarting: "Restarting",
  Online: "Online",
}

@doc("Why a supervisor update stopped. Every one but SupervisorUpdateRolledBack leaves the running binary in place.")
enum SupervisorUpdateFailureReason {
  @doc("Reading the current release or downloading the binary failed or ran past its limit.")
  SupervisorUpdateFetchFailed: "SupervisorUpdateFetchFailed",

  @doc("The downloaded binary does not hash to the sha256 the release names.")
  SupervisorUpdateChecksumMismatch: "SupervisorUpdateChecksumMismatch",

  @doc("The candidate's `check` exited non-zero, ran past its limit, or reported another channel protocol than the release.")
  SupervisorUpdateDryRunFailed: "SupervisorUpdateDryRunFailed",

  @doc("update-refusal.json in the supervisor directory does not match SupervisorUpdateRefusal; the host skips every update until it is deleted.")
  SupervisorUpdateStateUnreadable: "SupervisorUpdateStateUnreadable",

  @doc("Sent only by supervisors before the idle claim: the host ran a box for the whole wait, and the update starts over on the next trigger.")
  SupervisorUpdateIdleTimedOut: "SupervisorUpdateIdleTimedOut",

  @doc("Keeping the running binary as the previous one, or moving the candidate into place, failed.")
  SupervisorUpdateSwapFailed: "SupervisorUpdateSwapFailed",

  @doc("The new binary failed to start or did not reach Welcome in time, and systemd runs the previous binary again.")
  SupervisorUpdateRolledBack: "SupervisorUpdateRolledBack",
}

@doc("""
  A phase a host's supervisor update entered: from the binary `fromSha256` to `toSha256` of the
  release `releaseVersion`, at `at`. `boxesRunning` counts the boxes the host ran as it entered
  the phase; on Staged, the boxes the swap waits on, and on Restarting, the boxes handed over.
  """)
model SupervisorUpdateStepReport {
  fromSha256: Sha256Digest;
  toSha256: Sha256Digest;
  @minLength(1) releaseVersion: ShortText;
  @minValue(0) boxesRunning: int32;
  phase: SupervisorUpdatePhase;
  at: offsetDateTime;
}

@doc("""
  A host's supervisor update that stopped. `detail` states what failed and what fixes it.
  `outputTail` holds the last lines the candidate printed in its dry run, token-shaped runs
  hidden, and is empty for every other reason.
  """)
model SupervisorUpdateFailureReport {
  fromSha256: Sha256Digest;
  toSha256: Sha256Digest;
  reason: SupervisorUpdateFailureReason;
  detail: Detail;
  @maxItems(20) outputTail: Detail[];
  failedAt: offsetDateTime;
}

@doc("The host has reported no supervisor update step, or no failure, since it enrolled.")
model SupervisorUpdateNotReported {
  state: "NotReported";
}

@doc("The latest supervisor update phase the host reported.")
model SupervisorUpdateStepReported {
  state: "Reported";
  step: SupervisorUpdateStepReport;
}

@doc("The latest supervisor update failure the host reported.")
model SupervisorUpdateFailureReported {
  state: "Reported";
  failure: SupervisorUpdateFailureReport;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union SupervisorUpdateLatestStep {
  NotReported: SupervisorUpdateNotReported,
  Reported: SupervisorUpdateStepReported,
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union SupervisorUpdateLatestFailure {
  NotReported: SupervisorUpdateNotReported,
  Reported: SupervisorUpdateFailureReported,
}

@doc("The guest protocol versions a host accepts from a box, from `guestProtocolOldest` to `guestProtocolVersion`.")
model GuestProtocolRange {
  @minValue(1) guestProtocolOldest: int32;
  @minValue(1) guestProtocolVersion: int32;
}

@doc("The host has not announced this protocol range since it enrolled.")
model HostProtocolNotReported {
  state: "NotReported";
}

@doc("The channel protocol versions the host announced at its latest Hello.")
model HostChannelProtocolReported {
  state: "Reported";
  @minValue(1) channelProtocolOldest: int32;
  @minValue(1) channelProtocolVersion: int32;
}

@doc("The guest protocol versions the host announced at its latest Hello.")
model HostGuestProtocolReported {
  state: "Reported";
  @minValue(1) guestProtocolOldest: int32;
  @minValue(1) guestProtocolVersion: int32;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union HostChannelProtocol {
  NotReported: HostProtocolNotReported,
  Reported: HostChannelProtocolReported,
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union HostGuestProtocol {
  NotReported: HostProtocolNotReported,
  Reported: HostGuestProtocolReported,
}

@doc("""
  The free disk of a host and the least it keeps free under new boxes, which a host sends on Hello
  and Heartbeat from channel 44. `diskAvailableMib` is f_bavail of the filesystem under the host's
  dataDir, in MiB. The host keeps a headroom of max(total / 10, 8192) MiB free for active work,
  and a restore stages against it. A host stops boxes once its free disk stays under 10% of the
  disk. Each box the host holds takes a growth allowance of min(boxDiskMib, 8192) MiB.
  `diskFloorMib` is max(16384, headroom + 8192). The host admits a new box only while its free
  disk, less the allowances of the boxes it holds and the new one, stays at or above
  `diskFloorMib`, on an empty host too, so a new box grows one allowance above the line where a
  turn stops. Only the host knows its disk total, so it reports the floor.
  """)
model HostDiskRoom {
  @minValue(0) diskAvailableMib: int64;
  @minValue(1) diskFloorMib: int64;
}

@doc("The host's latest Hello negotiated a channel before 44, so it reports no free disk.")
model HostDiskFreeNotReported {
  state: "NotReported";
}

@doc("The free disk and floor of the host's latest Hello or Heartbeat on channel 44 or later.")
model HostDiskFreeReported {
  state: "Reported";
  ...HostDiskRoom;
}

@doc("""
  What the tenant keeps of the host's free disk. The control plane admits a box on a host that
  negotiated channel 44 or later only while the reported `diskAvailableMib`, less the growth
  allowances of the tenant's boxes on the host, every offer since the sample included, and of the
  new box, stays at or above `diskFloorMib`. A host is under pressure while its latest report
  shows memoryAvailableMib below 4096 MiB, on any channel version, or a reported
  `diskAvailableMib` below `diskFloorMib`; placement passes it over until a report ends the
  pressure.
  """)
@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union HostDiskFree {
  NotReported: HostDiskFreeNotReported,
  Reported: HostDiskFreeReported,
}

enum HostArchitecture {
  Amd64: "Amd64",
  Arm64: "Arm64",
}

@doc("""
  What a host holds at one moment, sent on Hello and on every host Heartbeat. `loadAverage` is the one-minute load average of the host,
  and `memoryAvailableMib` is MemAvailable of /proc/meminfo in MiB. `diskBudgetMib` is the disk the
  host gives box disks: the free disk under its dataDir and what its boxes already wrote, less the
  headroom it keeps free. `diskHeldMib` is the sum of the disk sizes of the boxes it holds, and
  `suspendedDiskMib`, from channel 52 and left out below it, is the disk the retained
  suspended overlays it holds take; the control plane counts both as held disk in its disk budget
  and floor checks. A host admits a box only while its disk fits the budget beside the held ones
  and, from channel 44, leaves its disk floor free. `memoryBudgetMib` is the memory the host gives
  boxes: MemTotal less the headroom it keeps free. `memoryHeldMib` is the sum of the `boxMemoryMib`
  of the boxes it holds.
  """)
model HostUsage {
  @minValue(0) loadAverage: float64;
  @minValue(0) memoryAvailableMib: int64;
  @minValue(0) diskBudgetMib: int64;
  @minValue(0) diskHeldMib: int64;
  @minValue(0) suspendedDiskMib?: int64;
  @minValue(0) memoryBudgetMib: int64;
  @minValue(0) memoryHeldMib: int64;
}

@doc("""
  A host's box slots and its last reported usage, kept by its tenant from the host's Hello and
  Heartbeats. `boxCapacity` comes from Hello. `boxesRunning` counts the tenant's Offered and
  Running turns on the host. Placement counts the boxes a host holds from the tenant's own
  sessions.
  `channelProtocol` is the protocol version the host's latest Hello negotiated; the control plane
  closes the connection with UnsupportedVersion instead of sending a frame of a newer version,
  and resends it once the host reconnects on a version that speaks it. A host that has not connected since it enrolled has none.
  """)
model ReportedHostUsage {
  @key @visibility(Lifecycle.Read) hostId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;
  @minValue(1) @maxValue(256) boxCapacity: int32;
  @minValue(0) boxesRunning: int32;
  ...HostUsage;
  @visibility(Lifecycle.Read) diskFree: HostDiskFree;
  @doc("The health the host reported in its latest Heartbeat; Healthy until its first Heartbeat.")
  @visibility(Lifecycle.Read)
  reportedHealth: HostReportedHealth;

  @doc("Why the host is not Healthy and what fixes it, from its latest Heartbeat. Left out when the host gave no reason.")
  @visibility(Lifecycle.Read)
  reportedHealthDetail?: Detail;

  @visibility(Lifecycle.Read) channelProtocol: int32;
  @doc("True from a Hello or forwarded Heartbeat until hostGone.") @visibility(Lifecycle.Read) present: boolean;
  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

@doc("""
  A host's usage as Hosts.listUsage returns it. `boxesRunning` stays the count of the tenant's
  Offered and Running turns on the host. `freeSlots` is the smaller of the unused box slots and the
  default-size boxes that still fit the memory and disk reservation limits.
  """)
model HostUsageRead {
  ...ReportedHostUsage;
  @minValue(0) freeSlots: int32;
}

enum EnrolmentTokenState {
  Unused: "Unused",
  Spent: "Spent",
}

enum SessionState {
  @doc("A started session that no host can take yet. Its first turn is Offered, and the control plane places it on a host when room frees.")
  Queued: "Queued",

  @doc("A turn of the session is offered to its host and not claimed yet.")
  Starting: "Starting",

  @doc("No turn of the session is in flight.")
  Idle: "Idle",

  @doc("The host claimed a turn of the session and its harness runs it.")
  Running: "Running",

  @doc("A stop asked the host to snapshot the session and tear its box down; a send waits until the box is gone.")
  Stopping: "Stopping",

  @doc("The session has no box; its next turn boots a fresh box from its snapshots.")
  Stopped: "Stopped",

  @doc("The box is stopped and its overlay disk stays on the host; the next turn boots from it.")
  Suspended: "Suspended",

  @doc("The session's snapshots are deleted and its transcript stays readable; its next turn boots a fresh box and clones the repository.")
  Archived: "Archived",

  @doc("The box could not clone the session's repository, and the failure of its last turn says why. The session takes no more turns; archive it and start a new session.")
  Failed: "Failed",

  @doc("The host is Degraded; the last stored state is unknown until it reports again. A read-only projection of a Starting, Running, Idle or Stopping session, never stored; heardAt says when the host last reported.")
  Unknown: "Unknown",
}

enum SessionListOrder {
  @doc("Oldest first by creation time, then by session ID.")
  CreatedAscending: "CreatedAscending",

  @doc("Newest first by creation time, then by session ID.")
  CreatedDescending: "CreatedDescending",

  @doc("Newest first by updatedAt, then by session ID.")
  UpdatedDescending: "UpdatedDescending",

  @doc("Oldest first by updatedAt, then by session ID.")
  UpdatedAscending: "UpdatedAscending",

  @doc("By name from A to Z, unnamed sessions last, then by session ID.")
  NameAscending: "NameAscending",

  @doc("By name from Z to A, unnamed sessions last, then by session ID.")
  NameDescending: "NameDescending",
}

@doc("""
  The continuation cursor uses `<key>:<sessionId>` for the last session on the previous page.
  The key is the session's `updatedAt` for updated-time orders and `createdAt` for creation-time
  orders. For either name order, the key is the session's name or `~` for an unnamed session.
  The server resumes from that key even if the boundary session changes or is deleted.
  """)
@pattern("^(\\d+|[a-z]+ [a-z]+|~):.+$")
@maxLength(129)
scalar SessionPageCursor extends string;

enum TurnState {
  Offered: "Offered",
  Running: "Running",
  Completed: "Completed",
  Failed: "Failed",

  @doc("The host is Degraded; the last stored state is unknown until it reports again. A read-only projection of an Offered or Running turn, never stored: on the host's next Hello or Heartbeat a turn the host still holds carries on, and one it no longer holds fails HostDropped.")
  Unknown: "Unknown",
}

@doc("Why a turn ended Failed. Each reason names the phase the turn stopped in.")
enum TurnFailureReason {
  @doc("The host reports the control plane did not answer its TurnClaim in time and the harness never started; the control plane offers the turn again, so no turn fails NotClaimed.")
  NotClaimed: "NotClaimed",

  @doc("The dead letter: no host claimed the turn within turnTotalBudgetSeconds of its offer, so it never ran. The detail names the host and whether it is online.")
  Undelivered: "Undelivered",

  NoFirstOutput: "NoFirstOutput",
  HostOffline: "HostOffline",
  @doc("The harness refused a credential, or the offer could not use the persona's credentials. The offer fails with this reason if the persona's secret sets overlap or exceed the union limit, or if a required tool variable is missing. For a missing variable, the detail names the tool and the variable.")
  CredentialRefused: "CredentialRefused",

  @doc("The dispatch credential of the offer expired before the turn reached a box.")
  DispatchCredentialExpired: "DispatchCredentialExpired",

  @doc("The session's subscription token expired before the turn was offered.")
  CredentialExpired: "CredentialExpired",

  BoxBootFailed: "BoxBootFailed",

  @doc("The host has no box slot, memory or disk budget left for the box; the detail names what ran out, what the host holds and what the box asked for. From channel 58 the host evicts nothing to make room and refuses an offer that exceeds its current budget.")
  PoolExhausted: "PoolExhausted",

  @doc("The tenant has hosts but none is healthy: every host missed its heartbeat plus the grace period and counts as Degraded until a heartbeat or reconnect shows otherwise, so the turn was refused. A host also sends it when it refuses an offer, or stops a running turn and its box, because it deteriorated. The control plane keeps a refused Offered turn and offers it again when the host is Healthy. A stopped turn's work is lost, along with any earlier turn of the session not yet in a snapshot; the session restores from its latest snapshot, so send the turn again.")
  HostDegraded: "HostDegraded",

  SnapshotUnreadable: "SnapshotUnreadable",
  HarnessExited: "HarnessExited",

  @doc("The kernel killed a process in the box for lack of memory during the turn, and the harness then exited or was killed without finishing the turn. Any process counts, not only the harness. The supervisor fails the turn HarnessOutOfMemory ahead of HarnessExited and HarnessReportedError, whatever error the harness printed. The detail names the box memory, the killed process and the kernel's kill line, so the turn can run lighter builds, or the session or its persona can ask for more boxMemoryMib, and carries no standard error or console dump. A turn the harness finished keeps its own outcome, even when the kernel killed a process during it.")
  HarnessOutOfMemory: "HarnessOutOfMemory",

  @doc("The boxes of the host together touched more memory than its budget, and the kernel killed a process of this turn's box; the detail names the budget, what the boxes held and the box size. A supervisor creates the frame only on a channel that negotiated 43 or later; the control plane accepts a stored frame replayed unchanged on any channel version it speaks.")
  HostOutOfMemory: "HostOutOfMemory",

  @doc("The harness failed while the box's disk was full, or the host's free disk was below its headroom when it restored the turn's box. For a full box disk the detail names the box disk's size and free space, so the persona can ask for more boxDiskMib; for the host it names the host's free disk and its headroom. A turn the harness completed on a full box disk stays Completed and carries a warning instead.")
  BoxDiskFull: "BoxDiskFull",

  @doc("The harness exited without printing a successful result, so the turn did not finish its work; the detail carries the tail of the harness's standard error.")
  HarnessExitedWithoutResult: "HarnessExitedWithoutResult",

  TurnTimedOut: "TurnTimedOut",

  @doc("A line or the turn's completion skipped a lineSeq the control plane never received.")
  TranscriptGap: "TranscriptGap",

  @doc("Object storage failed while the control plane prepared the turn's offer, so the turn never reached a host. Send the turn again.")
  StorageFailed: "StorageFailed",

  @doc("A persona file could not be fetched from the store or did not match its digest.")
  PersonaFileUnreadable: "PersonaFileUnreadable",

  @doc("The turn needs tools and the host's channel or guest protocol cannot carry them. The detail names both versions.")
  ToolsUnsupported: "ToolsUnsupported",

  @doc("The guest start message would exceed the guest's frame budget. The control plane fails the turn before sending the offer.")
  GuestFrameTooLarge: "GuestFrameTooLarge",

  @doc("The box could not clone or pull the session's repository for another reason than an unreachable host; the detail carries what git reported and names the set that supplied the repository credential when a set supplied it. The session fails only when the repository host answered that the repository is missing or refused access.")
  RepositoryCloneFailed: "RepositoryCloneFailed",

  @doc("The box could not reach the repository host while it cloned or pulled the session's repository: the name did not resolve, the connection failed, timed out or dropped, the host answered with a server error, or the clone ran past the image's cloneSeconds. The detail carries what git reported. The session takes the next turn. The control plane records it, so no host sends it.")
  RepositoryUnreachable: "RepositoryUnreachable",

  @doc("The harness ended the turn with an error result other than a refused credential or exhausted credit, such as a model the provider does not serve; the detail carries what the harness reported.")
  HarnessReportedError: "HarnessReportedError",

  @doc("The harness used up its plan usage window. Tumpel sends the turn again when the window resets. A supervisor sends PlanLimitReached only on a channel that negotiated 48 or later and sends HarnessReportedError on earlier versions. The control plane accepts a stored frame replayed unchanged on any channel version it speaks.")
  PlanLimitReached: "PlanLimitReached",

  @doc("The harness reported that the provider's credit balance is too low. Add credits to the provider account before starting another turn.")
  CreditExhausted: "CreditExhausted",

  @doc("The turn has no GitHub credential to clone, commit and push with when it is offered: GitHub did not mint an installation token for the session's repository, the persona's sets hold no GITHUB_TOKEN to take its place, or the GitHub user to commit as is unknown; the detail quotes GitHub where it answered and names the fix.")
  RepositoryTokenRefused: "RepositoryTokenRefused",

  @doc("The current release carries no guest image of the session's harness version for the architecture of the host the turn was offered to; the detail names both.")
  ImageNotReleased: "ImageNotReleased",

  @doc("The host's image cache lacks the offer's imageDigest and fetching it failed: a download failed, a file missed its digest, the manifest named another image or the host could not move the files into its image cache; the detail names the digest, what failed and the fix.")
  ImageFetchFailed: "ImageFetchFailed",

  @doc("The host did not fetch the offer's guest image within its fetch budget, the offer's image.fetchSeconds, or did not claim the turn within the claim budget after it; the detail names the digest.")
  ImageFetchTimedOut: "ImageFetchTimedOut",

  @doc("The host was handing its boxes to a new supervisor binary when the offer arrived, so it took no turn; the control plane offers the turn to another host at once, or keeps it Offered and offers it again once the host is back, so no turn fails HostUpdating.")
  HostUpdating: "HostUpdating",

  @doc("The host's first Heartbeat after it reconnected named no box for the turn's session, for example after its supervisor restarted, so the turn's work since its last snapshot is gone; the detail names the host.")
  BoxLost: "BoxLost",

  @doc("The host's Hello or Heartbeat did not name the turn among the turns it holds: a Running turn the host no longer runs, or an offer the host never took by the second Heartbeat after it was sent; the detail names the host. The control plane records it, so no host sends it.")
  HostDropped: "HostDropped",

  @doc("A person revoked the turn's host while the turn was Offered or Running; the detail names the host. The control plane records it, so no host sends it.")
  HostRevoked: "HostRevoked",

  @doc("A person stopped the session with cancelTurn while the turn was in flight or waiting, or cancelled the turn while it waited; the detail names who.")
  Cancelled: "Cancelled",

  @doc("A connector the session lists was disconnected before the turn began running; the detail names it. Reconnect it, or start a session on a persona without it.")
  ConnectorDisconnected: "ConnectorDisconnected",

  @doc("The harness finished the turn, but the snapshot of the box after it was not stored, so the turn holds no durable record of its work and does not complete; the detail names why the snapshot failed. The control plane records it, so no host sends it.")
  SnapshotNotStored: "SnapshotNotStored",

  @doc("The turn's host sent more channel frames in a minute than the tenant's limits allow, so the control plane failed every running turn on that host and dropped its further frames; the detail names the limit. The control plane records it, so no host sends it.")
  RateLimited: "RateLimited",

  @doc("The host ran short of memory, and the control plane evicted the session's box while the turn ran. A snapshot follows as after every turn, so the next turn resumes from it. The detail names the host and its free memory. The control plane records it, so no host sends it.")
  Evicted: "Evicted",

  @doc("The newest prebuild sits on a base image the tenant no longer keeps. The detail names the image. Set Active, or start with noPrebuild. The control plane records it before any host gets the turn, so no host sends it.")
  BaseImageGone: "BaseImageGone",
}

@doc("Why the box could not clone the session's repository.")
enum RepositoryCloneFailureCause {
  @doc("The repository host asked for credentials and did not accept the ones the box had, if any.")
  Refused: "Refused",

  @doc("The clone ran past the image's cloneSeconds and git was stopped.")
  TimedOut: "TimedOut",

  @doc("The harness working directory holds files but no repository.")
  DirectoryNotEmpty: "DirectoryNotEmpty",

  Other: "Other",
}

enum Harness {
  ClaudeCode: "ClaudeCode",
  Codex: "Codex",
  OpenCode: "OpenCode",
  PiDev: "PiDev",
  MistralAgent: "MistralAgent",
  Gemini: "Gemini",
  Antigravity: "Antigravity",
}

enum ModelProvider {
  Anthropic: "Anthropic",
  OpenAi: "OpenAi",
  Mistral: "Mistral",
  Google: "Google",
  OpenRouter: "OpenRouter",

  @doc("TypeSafe's System One API, which serves Jev. Only an arbiter reads a TypeSafe key; no harness accepts one.")
  TypeSafe: "TypeSafe",
}

@doc("""
  The limits a tenant runs under. Free keeps the tenant inside the allowances the hosting plan
  includes at no charge and refuses traffic past them; Configured runs under the limits its
  deployment configures.
  """)
enum TenantTier {
  Free: "Free",
  Configured: "Configured",
}

@doc("What a tenant limit counts.")
enum TenantUsageMeasure {
  @doc("Every request the tenant serves: API calls, MCP tool calls and host channel frames.")
  Requests: "Requests",

  @doc("The requests that change the tenant's state.")
  Writes: "Writes",

  @doc("The database rows the tenant's requests write.")
  RowsWritten: "RowsWritten",

  @doc("The database rows the tenant's requests read.")
  RowsRead: "RowsRead",
}

@doc("The fixed window a tenant limit counts over.")
enum TenantUsageWindow {
  Minute: "Minute",
  Hour: "Hour",
  Day: "Day",
}

@doc("""
  One limit of a tenant and how much of it the current window has used. A request past `limit`
  is refused 429 until the window ends at `resetsAt`.
  """)
model TenantUsageCounter {
  measure: TenantUsageMeasure;
  window: TenantUsageWindow;
  used: int64;
  limit: int64;
  resetsAt: offsetDateTime;
}

@doc("The tenant's tier and its usage against each of its limits, as of the current windows.")
model TenantUsage {
  tier: TenantTier;
  @maxItems(32) counters: TenantUsageCounter[];
}

@doc("One usage budget of a tenant: at most `limit` of `measure` in each `window`.")
model TenantLimit {
  measure: TenantUsageMeasure;
  window: TenantUsageWindow;
  @minValue(1) limit: int64;
}

@doc("""
  Every limit one tenant runs under. The tenant Durable Object counts the writing requests and the
  usage budgets, and the host channel counts the frames of each host. A request rate is a usage
  budget of Requests per Minute.
  """)
model TenantLimitsProfile {
  @doc("Requests a minute the tenant may send that change its state.")
  @minValue(1)
  writesPerMinute: int32;

  @doc("Numbered channel frames a minute one host of the tenant may send, counted in memory by its host channel. Past it the control plane fails the host's running turns, snapshots and setups RateLimited, refuses its further frames with FrameRateLimited and offers it nothing until the next window.")
  @minValue(1)
  hostFramesPerMinute: int32;

  @doc("The usage budgets of the tenant.")
  @maxItems(32)
  usage: TenantLimit[];
}

@doc("What a rate limit counts.")
enum RateLimitKind {
  Writes: "Writes",
  Reads: "Reads",
  WebhookDeliveries: "WebhookDeliveries",
  HostFrames: "HostFrames",
}

model SessionClient {
  kind: "Session";
  sessionId: EntityId;
}

model DeviceClient {
  kind: "Device";
  deviceId: EntityId;

  @doc("The device's name when the signal was made.")
  name?: DisplayName;
}

@doc("An MCP client or a dashboard that a person signed in.")
model SignInClient {
  kind: "SignIn";
  grantId: EntityId;

  @doc("The name the client registered with, as it was when the signal was made.")
  name?: Summary;
}

model WebhookClient {
  kind: "Webhook";
  source: ShortText;
}

model HostClient {
  kind: "Host";
  hostId: EntityId;
}

@doc("Who sent the requests a limit counts.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union LimitClient {
  Session: SessionClient,
  Device: DeviceClient,
  SignIn: SignInClient,
  Webhook: WebhookClient,
  Host: HostClient,
}

@doc("Whose requests one limit counts together.")
enum LimitScope {
  @doc("Every request of the tenant, counted per clock minute.")
  Tenant: "Tenant",

  @doc("The requests of one client.")
  Client: "Client",
}

@doc("One kind of call and how often a client sent it.")
model LimitedCall {
  @doc("The method and path without its ids, the webhook event or the frame type.")
  call: ShortText;

  used: int64;
}

@doc("The client that sent most of the counted requests, and its calls, the largest first.")
model LimitUse {
  client: LimitClient;

  @doc("How many of the counted requests this client sent.")
  used: int64;

  @maxItems(10) calls: LimitedCall[];
}

@doc("How a soft limit was passed. The count runs from `since` to the event's `createdAt`.")
model SoftLimitPass {
  limit: RateLimitKind;

  @doc("Whose requests `used` counts.")
  scope: LimitScope;

  @doc("The soft value that was passed, in requests a minute.")
  softPerMinute: int32;

  @doc("How many requests at once the soft value allows a client that was quiet. Absent for the scope Tenant, which has no burst.")
  softBurst?: int32;

  @doc("How many requests the scope sent since `since`. Refused requests do not count.")
  used: int64;

  @doc("When the count began. For the scope Tenant this is the start of the clock minute, and for the scope Client the moment the client's soft bucket was last full.")
  since: int64;

  @doc("For the scope Client this is that one client, which can also be a webhook source or a host. Absent when no signed-in client sent any of the requests.")
  most?: LimitUse;
}

@doc("How many a minute, or how many at once. The highest value keeps every settable rate below the fixed edge guard.")
@minValue(1)
@maxValue(5000)
scalar RateCount extends int32;

@doc("A bucket: it holds `burst` and fills again at `perMinute`.")
model Rate {
  @doc("How many a minute a client may keep sending.")
  perMinute: RateCount;

  @doc("How many a client that was quiet may send at once.")
  burst: RateCount;
}

@doc("The two values of a rate limit. Neither number of `soft` passes the same number of `hard`.")
model RateLimit {
  @doc("Passing it refuses nothing and sends SoftLimitPassed.")
  soft: Rate;

  @doc("A request past it is refused 429 RateLimited.")
  hard: Rate;
}

@doc("One usage budget of a tenant in each `window`. Passing `soft` sends UsageNearLimit. Once `hard` is used up, new requests are refused. `soft` never passes `hard`.")
model UsageBudget {
  measure: TenantUsageMeasure;
  window: TenantUsageWindow;
  @minValue(1) soft: int64;
  @minValue(1) hard: int64;
}

@doc("Whose wake-up triggers one limit counts together.")
enum TriggerLimitScope {
  @doc("The wake-up triggers of one session.")
  Session: "Session",

  @doc("The wake-up triggers of all sessions of the tenant.")
  Tenant: "Tenant",
}

@doc("How many wake-up triggers may exist at once.")
@minValue(1)
@maxValue(1000)
scalar WakeTriggerCount extends int32;

@doc("The two values of a limit on the wake-up triggers that exist. `soft` never passes `hard`.")
model WakeTriggerLimit {
  @doc("Going past it refuses nothing and sends WakeTriggersNearLimit.")
  soft: WakeTriggerCount;

  @doc("A call that adds triggers and goes past it is refused 409 TriggerLimitReached.")
  hard: WakeTriggerCount;
}

@doc("A session and how many wake-up triggers it holds.")
model WakeTriggerHolder {
  sessionId: EntityId;
  used: WakeTriggerCount;
}

@doc("""
  Every limit one tenant runs under. A client is one session, one CLI device, one MCP sign-in, one
  dashboard sign-in, one webhook source or one host, and each has its own buckets. A usage budget
  counts the whole tenant. The limits on wake-up triggers count the triggers that exist, and a
  deployment that cannot change them leaves them out.
  """)
model LimitsProfile {
  @doc("Requests of one client that write. A bulk edit is one write.")
  writes: RateLimit;

  @doc("Requests of one client that only read, the calls of a session's box included.")
  reads: RateLimit;

  @doc("Signed deliveries of one webhook source.")
  webhookDeliveries: RateLimit;

  @doc("Numbered channel frames of one host. Past the hard value the control plane answers FrameRateLimited, and the host keeps its frames and sends them again.")
  hostFrames: RateLimit;

  @doc("The usage budgets of the whole tenant, each measure and window once.")
  @maxItems(32)
  usage: UsageBudget[];

  @doc("The GitHub and Connector triggers that wait to wake one session. Schedule triggers do not count.")
  wakeTriggersPerSession?: WakeTriggerLimit;

  @doc("The GitHub and Connector triggers that wait to wake any session of the tenant. Schedule triggers do not count.")
  wakeTriggersPerTenant?: WakeTriggerLimit;
}

@doc("The limits a change sets, at least one and no other key. A limit left out keeps its value. A supplied limit is complete, and a supplied usage list replaces the whole list.")
@TypeSpec.OpenAPI.extension("minProperties", 1)
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model LimitsPatch is OptionalProperties<LimitsProfile>;

@doc("The limits an Owner set for the tenant. A reader accepts a limit it does not know.")
model OwnLimits is OptionalProperties<LimitsProfile>;

@doc("The limits a deployment gives its tenants. The control plane stores them, and an operator changes them while it runs.")
model DeploymentLimits {
  @doc("The tier a new tenant gets. An existing tenant keeps its tier.")
  defaultTier: TenantTier;

  @doc("What a Free tenant runs under, and the most its Owner may set, soft and hard alike.")
  free: LimitsProfile;

  @doc("What a Configured tenant runs under until its Owner sets a limit.")
  configured: LimitsProfile;

  @doc("The most a Configured tenant runs under and the most its Owner may set, soft and hard alike. It does not bound a Free tenant.")
  ceiling: LimitsProfile;
}

@doc("The deployment limits a change sets, at least one and no other key. A limit left out keeps its value.")
@TypeSpec.OpenAPI.extension("minProperties", 1)
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model DeploymentLimitsPatch {
  defaultTier?: TenantTier;
  free?: LimitsPatch;
  configured?: LimitsPatch;
  ceiling?: LimitsPatch;
}

@doc("Where the profile a tenant runs under comes from.")
enum TenantLimitsSource {
  @doc("The Free preset, which keeps the tenant inside the allowances the hosting plan includes at no charge.")
  Free: "Free",

  @doc("The deployment's default profile.")
  Configured: "Configured",

  @doc("The preset of the tenant's tier with at least one limit an Owner set for this tenant.")
  Custom: "Custom",
}

@doc("The limits a tenant runs under, where they come from and the latest signals. `profile` holds the hard values of `limits` in the old shape, for clients that do not know `limits`.")
model TenantLimits {
  source: TenantLimitsSource;
  profile: TenantLimitsProfile;

  @doc("The limits in force. Absent from a deployment that counts the whole tenant.")
  limits?: LimitsProfile;

  @doc("The limits an Owner set, as they were set. A limit left out follows the preset of the tier. `limits` holds a lower value where the ceiling or the Free preset is lower. Absent when no Owner set a limit.")
  own?: OwnLimits;

  @doc("The latest signals, newest first. Absent from a deployment that knows no signals.")
  @maxItems(20)
  signals?: LimitSignal[];
}

@doc("Drops every limit an Owner set for the tenant, so it runs under the preset of the tier it has. It never changes the tier.")
model TenantLimitsReset {
  reset: true;
}

@doc("What a limits change sets: a reset to the preset of the tenant's tier, a complete profile in the old shape, or the limits it names.")
union TenantLimitsSet {
  TenantLimitsReset,
  TenantLimitsProfile,
  LimitsPatch,
}

@doc("""
  The per-tenant limits of a deployment: the TUMPEL_LIMITS variable of the Worker, one JSON
  object. The free tier derives its limits from the Cloudflare free plan in the control plane's
  limits module; a configured tenant gets `configured`. The per-minute request rates are the
  limits of the Workers Rate Limiting bindings named beside them and must match them. A tenant
  with a profile of its own runs under it instead; `ceiling` bounds what a profile holds.
  """)
model ControlPlaneLimits {
  @doc("The tier a new tenant gets; an existing tenant keeps the tier it has.")
  defaultTier: TenantTier;

  @doc("How many free tenants share one Cloudflare free plan; each gets this share of every daily allowance.")
  @minValue(1)
  freeTenantsPerAccount: int32;

  @doc("The limits of a configured tenant, checked inside its Durable Object.")
  @maxItems(32)
  configured: TenantLimit[];

  @doc("Requests a minute one tenant may send that only read: binding TENANT_READ_RATE.")
  @minValue(1)
  readsPerMinute: int32;

  @doc("Requests a minute one tenant may send that write: binding TENANT_WRITE_RATE.")
  @minValue(1)
  writesPerMinute: int32;

  @doc("Requests a minute that write, from the whole tenant, before SoftLimitPassed is sent. Passing it refuses nothing. Without it there is no soft limit and no signal.")
  @minValue(1)
  softWritesPerMinute?: int32;

  @doc("Numbered channel frames a minute one host may send, counted in memory by its host channel, for every tier. Past it the control plane fails the host's running turns, snapshots and setups RateLimited, refuses its further frames with FrameRateLimited and offers it nothing until the next window.")
  @minValue(1)
  hostFramesPerMinute: int32;

  @doc("""
    The most a profile set through the API may hold: each rate at most the ceiling's, and each usage
    budget at most the ceiling's budget of the same measure and window. Its `writesPerMinute` and
    any Requests per Minute budget must not pass `writesPerMinute` and `readsPerMinute`, the limits
    of the Workers Rate Limiting bindings the Worker checks before it knows the tenant.
    """)
  ceiling: TenantLimitsProfile;
}

@doc("An account that owns principals, hosts and sessions.")
model Tenant {
  @key @visibility(Lifecycle.Read) tenantId: EntityId;
  name: DisplayName;

  @doc("The limits the tenant runs under; a new tenant gets its deployment's default tier.")
  @visibility(Lifecycle.Read) tier: TenantTier;

  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

@doc("""
  A person as a member of one tenant. One principal per email across every tenant it belongs
  to; `tenantId` and `role` are its membership of the tenant it is read in.
  """)
model Principal {
  @key @visibility(Lifecycle.Read) principalId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;
  @visibility(Lifecycle.Read) email: EmailAddress;
  @visibility(Lifecycle.Read) role: PrincipalRole;
  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

@doc("A tenant the caller's principal belongs to, the role it holds there and when it joined.")
model Membership {
  tenant: Tenant;
  role: PrincipalRole;
  createdAt: int64;
}

@doc("""
  An open invitation to join the tenant in a role. `principalId` is the owner who invited. It
  stays open until it is accepted, revoked or past `expiresAt`; only the person signed in to the
  identity proxy as `email` accepts it, once.
  """)
model Invitation {
  @key @visibility(Lifecycle.Read) invitationId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;
  @visibility(Lifecycle.Read) principalId: EntityId;
  email: EmailAddress;
  role: PrincipalRole;
  @visibility(Lifecycle.Read) expiresAt: offsetDateTime;
  @visibility(Lifecycle.Read) createdAt: int64;
}

@doc("A CLI or MCP client a principal signed in through the device flow.")
model Device {
  @key @visibility(Lifecycle.Read) deviceId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;
  @visibility(Lifecycle.Read) principalId: EntityId;
  name: DisplayName;
  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) lastUsedAt: int64;
}

@doc("One authorization of an OAuth client that holds a live token for the caller in this tenant.")
model OAuthGrant {
  @doc("The grant the client's tokens belong to; revoking it signs the client out.")
  @key
  grantId: EntityId;

  @doc("The client_id the client registered with, or tumpel-dashboard for the dashboard.")
  clientId: ShortText;

  @doc("The name the client registered with, such as Claude.")
  clientName: Summary;

  @doc("The origin of the client's registered callback, such as https://claude.ai.")
  redirectOrigin: HttpUrl;

  @doc("When the client was last issued a token for the caller.")
  lastIssuedAt: int64;
}

@doc("The fields every host carries, whatever its presence.")
model HostBase {
  @key @visibility(Lifecycle.Read) hostId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;
  name: DisplayName;
  @visibility(Lifecycle.Read) state: HostState;

  @doc("The control plane's judgement of the host; it offers work to a Healthy host only.")
  @visibility(Lifecycle.Read)
  health: HostHealth;

  @doc("The health the host reported in its latest Heartbeat, Healthy for a host that reports none.")
  @visibility(Lifecycle.Read)
  reportedHealth: HostReportedHealth;

  @doc("Why the host is not Healthy and what fixes it, from its latest Heartbeat. Left out when the host gave no reason.")
  @visibility(Lifecycle.Read)
  reportedHealthDetail?: Detail;

  architecture: HostArchitecture;
  @minValue(1) cpuCount: int32;
  @minValue(1) memoryBytes: int64;

  @doc("The host's Ed25519 public key, base64. The private key never leaves the host.")
  @minLength(1)
  publicKey: Token;

  @minLength(1) supervisorVersion: ShortText;
  @visibility(Lifecycle.Read) @maxItems(64) labels: HostLabel[];

  @doc("""
    How far, in percent of memoryBudgetMib, the control plane admits boxes past the host's memory
    budget, 25 by default. On a host whose latest Hello negotiated channel 43 or later, it admits a box while the held
    boxes and the new one fit floor(memoryBudgetMib * (100 + percent) / 100); on an older host,
    while they fit memoryBudgetMib. A person sets it; a change applies to later admissions only.
    """)
  @visibility(Lifecycle.Read, Lifecycle.Update)
  @minValue(0)
  @maxValue(100)
  memoryOversubscriptionPercent: int32;

  @doc("""
    How far, in percent of diskBudgetMib, the control plane admits box disks past the host's disk
    budget, 100 by default. On a host whose latest Hello negotiated channel 44 or later, it admits
    a box while the held disks and the new one fit floor(diskBudgetMib * (100 + percent) / 100)
    and the host's reported free disk keeps its floor; on an older host, while they fit
    diskBudgetMib. A person sets it; a change applies to later admissions only.
    """)
  @visibility(Lifecycle.Read, Lifecycle.Update)
  @minValue(0)
  @maxValue(300)
  diskOversubscriptionPercent: int32;

  @doc("Whether placement may put new boxes on the host, Open by default.")
  @visibility(Lifecycle.Read, Lifecycle.Update)
  placement?: HostPlacement;

  @doc("""
    How strongly placement prefers the host, from -10 to 10, 0 when never set. Placement takes the
    host with the lowest busyness, and each point of weight lowers a host's busyness by 0.4.
    """)
  @visibility(Lifecycle.Read, Lifecycle.Update)
  @minValue(-10)
  @maxValue(10)
  weight?: int32;

  @doc("""
    The supervisor runtime fields a person set on the host through the host patch operation; each
    overrides the host's runtime.json default at runtime. Left out when none were set.
    """)
  @visibility(Lifecycle.Read, Lifecycle.Update)
  runtime?: SupervisorRuntimePatch;

  @doc("The latest supervisor update phase the host reported, kept by its tenant.")
  @visibility(Lifecycle.Read)
  supervisorUpdateStep: SupervisorUpdateLatestStep;

  @doc("The latest supervisor update failure the host reported, kept by its tenant.")
  @visibility(Lifecycle.Read)
  supervisorUpdateFailure: SupervisorUpdateLatestFailure;

  @doc("The channel protocol range the host announced at its latest Hello.")
  @visibility(Lifecycle.Read)
  channelProtocol: HostChannelProtocol;

  @doc("The guest protocol range the host announced at its latest Hello.")
  @visibility(Lifecycle.Read)
  guestProtocol: HostGuestProtocol;

  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

@doc("What an Online or Degraded host speaks and holds, as its tenant projects it.")
model HostProjection {
  @doc("The channel protocol version the host's latest Hello negotiated.")
  @visibility(Lifecycle.Read)
  negotiatedChannelProtocol: int32;

  @doc("What the host holds: each holding is the greater of what the host last reported and what its tenant accounts to it.")
  @visibility(Lifecycle.Read)
  usage: HostUsage;
}

@doc("A host that sent a Hello or Heartbeat within the last 90 seconds and is not revoked.")
model OnlineHost {
  ...HostBase;
  @visibility(Lifecycle.Read) presence: HostPresence.Online;

  @doc("When the host last sent a Hello or Heartbeat.")
  @visibility(Lifecycle.Read)
  heardAt: offsetDateTime;

  ...HostProjection;
}

@doc("A host that sent a Hello once, but nothing in the last 90 seconds.")
model DegradedHost {
  ...HostBase;
  @visibility(Lifecycle.Read) presence: HostPresence.Degraded;

  @doc("When the host last sent a Hello or Heartbeat.")
  @visibility(Lifecycle.Read)
  heardAt: offsetDateTime;

  ...HostProjection;
}

@doc("A host that never sent a Hello, or is revoked.")
model OfflineHost {
  ...HostBase;
  @visibility(Lifecycle.Read) presence: HostPresence.Offline;
}

@doc("A machine the tenant owns, running the supervisor and enrolled to exactly one tenant, with its presence.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "presence" })
union Host {
  Online: OnlineHost,
  Degraded: DegradedHost,
  Offline: OfflineHost,
}

@doc("A one-time, tenant-scoped token that enrols one host before it expires.")
model EnrolmentToken {
  @key @visibility(Lifecycle.Read) enrolmentTokenId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;
  @visibility(Lifecycle.Read) principalId: EntityId;
  @visibility(Lifecycle.Read) state: EnrolmentTokenState;
  @visibility(Lifecycle.Read) expiresAt: offsetDateTime;
  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

@doc("The fields every session carries, whatever its state.")
model SessionBase {
  @key @visibility(Lifecycle.Read) sessionId: EntityId;

  @doc("The session's friendly two-word name, such as wise owl. No two sessions that are not Archived share a name, and a path that takes a name reads that session. An Archived session keeps the name it had, which a later session may take. A session without one shows its sessionId.")
  @visibility(Lifecycle.Read)
  name?: SessionName;

  @visibility(Lifecycle.Read) tenantId: EntityId;
  @visibility(Lifecycle.Read) principalId: EntityId;
  personaId: EntityId;

  @doc("A GitHub repository as owner/name, github.com/owner/name or https://github.com/owner/name, with or without .git. A start refuses any other form and stores it as https://github.com/owner/name.")
  repository: RepositoryUrl;

  @doc("What the session's first prompt came from: a prompt sent with Sessions_start, or the issue of Sessions_startFromIssue.")
  @visibility(Lifecycle.Read)
  origin: SessionOrigin;

  @doc("Who started the session: a person, a turn of another session that called the API with a turn token, a trigger, or a prebuild for its setup session.")
  @visibility(Lifecycle.Read)
  startedBy: SessionStartedBy;

  @doc("The tags the session carries, each once.")
  @visibility(Lifecycle.Read)
  @maxItems(16)
  tags: SessionTag[];

  @visibility(Lifecycle.Read) harness: Harness;
  @visibility(Lifecycle.Read) harnessVersion: ShortText;

  @doc("The model the session runs. Left out, the model in the persona's harness settings applies, then the harness's own default.")
  `model`?: ModelName;

  @doc("The session's latest turn. A start offers the first turn together with the session, so every session has one.")
  @visibility(Lifecycle.Read)
  lastTurnId: EntityId;

  @visibility(Lifecycle.Read) lastTurnState: TurnState;

  @doc("When the latest turn last changed state.")
  @visibility(Lifecycle.Read)
  lastTurnAt: offsetDateTime;

  @doc("The session's latest turn, with why it failed once it is Failed.")
  @visibility(Lifecycle.Read)
  lastTurn: Turn;

  @doc("The image the latest turn's box boots. Present once the control plane offered the latest turn.")
  @visibility(Lifecycle.Read)
  lastTurnImage?: TurnImage;

  @doc("""
    Whether the session's latest fresh box booted a prebuild. On a Hit, the installed dependencies
    match the checkout. On a Miss they differ, and the agent installs the checkout's when its work
    needs them. None says why there was no prebuild. Each fresh box replaces it; a Suspended
    session waking on its own disk keeps it. Absent until the control plane offered the session's
    first turn, and while a box that booted a prebuild has not yet reported its checkout.
    """)
  @visibility(Lifecycle.Read)
  prebuildLayer?: SessionPrebuildLayer;

  @doc("The box mode the session stored at its start, which takes no effect, as BoxRetention defines.")
  @visibility(Lifecycle.Read)
  boxRetention: BoxRetention;

  @doc("The HTTPS URL of the tracker item this session works on. For each turn, the guest sets RECALL_SPINE_ITEM to this value and RECALL_PROVIDER_SESSION_ID to the Tumpel session ID in the harness environment.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  spineItem?: TrackerItemUrl;

  @doc("The memory in MiB of the next box the session boots. A box that is already up keeps the memory it booted with, which its turns show as boxMemory.reservedMib.")
  @visibility(Lifecycle.Read)
  @minValue(512)
  @maxValue(65536)
  boxMemoryMib: int32;

  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

alias SessionPlacement = {
  @visibility(Lifecycle.Read) hostId: EntityId;
  @visibility(Lifecycle.Read) boxId: EntityId;
};

@doc("A started session that waits for room on a host. It has no host or box yet.")
model QueuedSession {
  ...SessionBase;
  @visibility(Lifecycle.Read) state: SessionState.Queued;
}

model StartingSession {
  ...SessionBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Starting;
}

model IdleSession {
  ...SessionBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Idle;
}

model RunningSession {
  ...SessionBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Running;
}

model StoppingSession {
  ...SessionBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Stopping;
}

model StoppedSession {
  ...SessionBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Stopped;
}

model SuspendedSession {
  ...SessionBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Suspended;
}

model ArchivedSession {
  ...SessionBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Archived;
}

model FailedSession {
  ...SessionBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Failed;
}

@doc("A Starting, Running, Idle or Stopping session whose host is Degraded, read in place of its stored state until the host reports again.")
model UnknownSession {
  ...SessionBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Unknown;

  @doc("When the session's host last sent a Hello or Heartbeat.")
  @visibility(Lifecycle.Read)
  heardAt: offsetDateTime;
}

@doc("A repository-scoped conversation with one harness and model. It outlives the boxes that run it. Its harness is its persona's, at the version the current release carries.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union Session {
  Queued: QueuedSession,
  Starting: StartingSession,
  Idle: IdleSession,
  Running: RunningSession,
  Stopping: StoppingSession,
  Stopped: StoppedSession,
  Suspended: SuspendedSession,
  Archived: ArchivedSession,
  Failed: FailedSession,
  Unknown: UnknownSession,
}

@doc("The fields every session summary carries, with a summary of its latest turn.")
model SessionSummaryBase {
  ...OmitProperties<SessionBase, "lastTurn">;

  @doc("A summary of the session's latest turn, without its prompt or goal.")
  @visibility(Lifecycle.Read)
  lastTurn: TurnSummary;
}

@doc("A started session that waits for room on a host. It has no host or box yet.")
model QueuedSessionSummary {
  ...SessionSummaryBase;
  @visibility(Lifecycle.Read) state: SessionState.Queued;
}

model StartingSessionSummary {
  ...SessionSummaryBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Starting;
}

model IdleSessionSummary {
  ...SessionSummaryBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Idle;
}

model RunningSessionSummary {
  ...SessionSummaryBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Running;
}

model StoppingSessionSummary {
  ...SessionSummaryBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Stopping;
}

model StoppedSessionSummary {
  ...SessionSummaryBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Stopped;
}

model SuspendedSessionSummary {
  ...SessionSummaryBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Suspended;
}

model ArchivedSessionSummary {
  ...SessionSummaryBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Archived;
}

model FailedSessionSummary {
  ...SessionSummaryBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Failed;
}

@doc("A Starting, Running, Idle or Stopping session whose host is Degraded, read in place of its stored state until the host reports again.")
model UnknownSessionSummary {
  ...SessionSummaryBase;
  ...SessionPlacement;
  @visibility(Lifecycle.Read) state: SessionState.Unknown;

  @doc("When the session's host last sent a Hello or Heartbeat.")
  @visibility(Lifecycle.Read)
  heardAt: offsetDateTime;
}

@doc("A session summary as a list returns it, with a summary of its latest turn and no turn prompt or goal. Read one session to get the full latest turn.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union SessionSummary {
  Queued: QueuedSessionSummary,
  Starting: StartingSessionSummary,
  Idle: IdleSessionSummary,
  Running: RunningSessionSummary,
  Stopping: StoppingSessionSummary,
  Stopped: StoppedSessionSummary,
  Suspended: SuspendedSessionSummary,
  Archived: ArchivedSessionSummary,
  Failed: FailedSessionSummary,
  Unknown: UnknownSessionSummary,
}

@doc("The GitHub issue of the session's repository that the session was started from, and the branch its first prompt asks for.")
model SessionIssue {
  @key sessionId: EntityId;
  issueNumber: GitHubIssueNumber;
  title: Summary;
  htmlUrl: HttpUrl;
  branch: ShortText;
}

@doc("The session started with a prompt sent with Sessions_start.")
model SessionPromptOrigin {
  kind: "Prompt";
}

@doc("The session started from a GitHub issue with Sessions_startFromIssue, with the branch its first prompt asks for.")
model SessionIssueOrigin {
  kind: "Issue";
  ...OmitProperties<SessionIssue, "sessionId">;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union SessionOrigin {
  Prompt: SessionPromptOrigin,
  Issue: SessionIssueOrigin,
}

@doc("A person started the session, sent the turn or made the request.")
model PersonOrigin {
  kind: "Person";
  principalId: EntityId;
}

@doc("A turn started the session, sent the turn or made the request, calling Tumpel with that turn's token.")
model TurnOrigin {
  kind: "Turn";
  sessionId: EntityId;
  turnId: EntityId;
}

@doc("The person or turn that made a request.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union RequestCaller {
  Person: PersonOrigin,
  Turn: TurnOrigin,
}

@doc("A trigger started the session or sent the turn when one delivery of an event matched it. It runs as the trigger's principalId.")
model TriggerOrigin {
  kind: "Trigger";
  triggerId: EntityId;
  deliveryId: TriggerDeliveryId;
}

@doc("The session is a prebuild's setup session. Who started the prebuild is on Prebuild.startedBy.")
model PrebuildSessionOrigin {
  kind: "Prebuild";
  prebuildId: EntityId;
}

@doc("Who started a session: a person, a turn of another session, a trigger or a prebuild. What the first prompt came from is SessionOrigin.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union SessionStartedBy {
  Person: PersonOrigin,
  Turn: TurnOrigin,
  Trigger: TriggerOrigin,
  Prebuild: PrebuildSessionOrigin,
}

@doc("A subscription sent the turn to deliver the events that reached it.")
model SubscriptionOrigin {
  kind: "Subscription";
  subscriptionId: EntityId;
}

@doc("Who sent a turn: a person, a turn that called the API with its turn token, a trigger or a subscription.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union TurnSender {
  Person: PersonOrigin,
  Turn: TurnOrigin,
  Trigger: TriggerOrigin,
  Subscription: SubscriptionOrigin,
}

@doc("Why a stop returned its session to Idle with its box kept.")
enum StopFailureReason {
  @doc("The host kept the box: it holds a completed turn no snapshot holds yet.")
  BoxDirty: "BoxDirty",

  @doc("The host could not stop the box or delete its files after it stopped; detail names the failure and its fix.")
  BoxNotStopped: "BoxNotStopped",

  @doc("The control plane's own: the host did not answer the teardown within snapshotDeadlineSeconds.")
  NotAnswered: "NotAnswered",
}

@doc("A stop that failed and returned its session to Idle with its box kept.")
model StopFailure {
  @key stopFailureId: EntityId;
  tenantId: EntityId;
  sessionId: EntityId;
  reason: StopFailureReason;

  @doc("What failed and what fixes it.")
  detail: Detail;

  failedAt: offsetDateTime;
  createdAt: int64;
}

@doc("The provider bills the credential the turn ran on, and the harness reported this cost.")
model TurnCostBilled {
  costBasis: CostBasis.Billed;

  @doc("What the turn cost, in micro-US-dollars.")
  @minValue(0)
  costMicroUsd: int64;
}

@doc("The turn ran on a subscription, which bills nothing per turn.")
model TurnCostNotBilled {
  costBasis: CostBasis.NotBilled;

  @doc("What the turn would cost on the provider's API, in micro-US-dollars.")
  @minValue(0)
  costMicroUsd: int64;
}

@doc("What a turn cost, as the sum of what its harness reported in the transcript. Only a turn that has written no line runs again, so one credential, and one cost basis, covers the whole sum.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "costBasis" })
union TurnCost {
  Billed: TurnCostBilled,
  NotBilled: TurnCostNotBilled,
}

@doc("The memory of the box a turn ran in: what the box reserved and what the turn used of it.")
model TurnBoxMemory {
  @doc("The memory in MiB the box reserved on its host from its boot to its end.")
  @minValue(512)
  @maxValue(65536)
  reservedMib: int32;

  @doc("The most memory in MiB that was in use in the box during the turn: programs, files in memory and the kernel, without the file cache the kernel can give back. It reads as the whole box when the box ran out of memory. Absent until the turn's host reported it, and on a turn whose box was lost before it could.")
  @minValue(1)
  usedMib?: int32;
}

@doc("The fields every turn carries, whatever its state.")
model TurnBase {
  @key @visibility(Lifecycle.Read) turnId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;
  @visibility(Lifecycle.Read) sessionId: EntityId;

  @doc("The control plane mints the id of the box that runs the turn.")
  @visibility(Lifecycle.Read)
  boxId: EntityId;

  @doc("Who sent the turn. A turn the control plane sends again keeps its first sender. Absent on a turn the control plane sent of its own accord, and on an older turn whose sender it never recorded.")
  @visibility(Lifecycle.Read)
  sender?: TurnSender;

  prompt: Prompt;

  @doc("A condition the harness keeps working toward until it holds; only a session whose harness has goals in the harness catalog accepts it.")
  goal?: Goal;

  @doc("How many transcript lines this turn has written so far, counting its own lines alone. A line's `lineSeq` numbers the session's lines instead, so the turn's last line is the `lineSeq` the session held before the turn plus `lineCount`.")
  @visibility(Lifecycle.Read)
  lineCount: Sequence;

  @doc("The image the turn's box boots, recorded when the control plane offers the turn. A turn not yet offered has none.")
  @visibility(Lifecycle.Read)
  image?: TurnImage;

  @doc("What the turn cost, recorded when it ends. Absent until then, on a turn whose harness or credential reports no cost, and on an older turn whose cost was never recorded.")
  @visibility(Lifecycle.Read)
  cost?: TurnCost;

  @doc("The memory of the box the turn ran in. Absent until a host claims the turn, and on an older turn whose box memory was never recorded.")
  @visibility(Lifecycle.Read)
  boxMemory?: TurnBoxMemory;

  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

model OfferedTurn {
  ...TurnBase;
  state: TurnState.Offered;
}

model RunningTurn {
  ...TurnBase;
  state: TurnState.Running;
}

model CompletedTurn {
  ...TurnBase;
  state: TurnState.Completed;

  @doc("A condition the turn completed under that the persona should act on, such as a box disk with less than a hundredth of it free, with its size and the boxDiskMib that raises it. Absent when there was none.")
  @minLength(1)
  warning?: Detail;
}

@doc("A turn that ended Failed, with why.")
model FailedTurn {
  ...TurnBase;
  state: TurnState.Failed;
  reason: TurnFailureReason;

  @doc("What failed and what fixes it, with the tail of the harness's standard error when there is one.")
  detail: Detail;

  failedAt: offsetDateTime;
}

@doc("An Offered or Running turn whose host is Degraded, read in place of its stored state until the host reports again.")
model UnknownTurn {
  ...TurnBase;
  state: TurnState.Unknown;

  @doc("When the turn's host last sent a Hello or Heartbeat.")
  heardAt: offsetDateTime;

  @doc("Which host went silent and since when.")
  detail: Detail;
}

@doc("One prompt and the harness's completion of it, run on a session's box.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union Turn {
  Offered: OfferedTurn,
  Running: RunningTurn,
  Completed: CompletedTurn,
  Failed: FailedTurn,
  Unknown: UnknownTurn,
}

@doc("The fields every turn summary carries, without its prompt or goal.")
model TurnSummaryBase is OmitProperties<TurnBase, "prompt" | "goal">;

model OfferedTurnSummary {
  ...TurnSummaryBase;
  state: TurnState.Offered;
}

model RunningTurnSummary {
  ...TurnSummaryBase;
  state: TurnState.Running;
}

model CompletedTurnSummary {
  ...TurnSummaryBase;
  state: TurnState.Completed;

  @doc("A condition the turn completed under that the persona must act on, such as a box disk with less than a hundredth of it free, with its size and the boxDiskMib that raises it. Absent when there was none.")
  @minLength(1)
  warning?: Detail;
}

@doc("A turn summary for a turn that ended Failed, with why.")
model FailedTurnSummary {
  ...TurnSummaryBase;
  state: TurnState.Failed;
  reason: TurnFailureReason;

  @doc("What failed and what fixes it, with the tail of the harness's standard error when there is one.")
  detail: Detail;

  failedAt: offsetDateTime;
}

@doc("An Offered or Running turn whose host is Degraded, read in place of its stored state until the host reports again.")
model UnknownTurnSummary {
  ...TurnSummaryBase;
  state: TurnState.Unknown;

  @doc("When the turn's host last sent a Hello or Heartbeat.")
  heardAt: offsetDateTime;

  @doc("Which host went silent and since when.")
  detail: Detail;
}

@doc("A turn summary as a list returns it, without its prompt or goal. Read one turn to get the prompt and goal.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union TurnSummary {
  Offered: OfferedTurnSummary,
  Running: RunningTurnSummary,
  Completed: CompletedTurnSummary,
  Failed: FailedTurnSummary,
  Unknown: UnknownTurnSummary,
}

enum SteerState {
  @doc("The steer is not confirmed as delivered yet and the turn has not ended, also while the turn reads Unknown.")
  Pending: "Pending",

  @doc("The steer joined the harness's conversation.")
  Delivered: "Delivered",

  @doc("The turn ended before the steer was confirmed as delivered. The TurnCompleted or TurnFailed event counts it in missedSteers.")
  TurnEnded: "TurnEnded",
}

@doc("A prompt sent to a turn while it runs, for the harness to read between its steps, inside the same turn. `state` tells whether it did.")
model Steer {
  @key @visibility(Lifecycle.Read) steerId: EntityId;
  @visibility(Lifecycle.Read) turnId: EntityId;
  prompt: Prompt;
  @visibility(Lifecycle.Read) state: SteerState;
  @visibility(Lifecycle.Read) createdAt: int64;
}

model SteerCreate is Create<Steer>;

@doc("Why a turn ended Failed. Exists only for a turn in state Failed.")
model TurnFailure {
  @key turnId: EntityId;
  tenantId: EntityId;
  sessionId: EntityId;
  reason: TurnFailureReason;

  @doc("What failed and what fixes it, with the tail of the harness's standard error when there is one.")
  detail: Detail;

  failedAt: offsetDateTime;

  @doc("When Tumpel sends the turn again. Absent when no resend is pending.")
  resendAt?: offsetDateTime;

  createdAt: int64;
}

@doc("Why a session's box booted without a prebuild's layer.")
enum PrebuildLayerAbsence {
  @doc("The session builds a prebuild, so its box starts from the base image alone.")
  BuildsPrebuild: "BuildsPrebuild",

  @doc("The session's host is not Amd64, and prebuilds build on Amd64 alone.")
  HostNotAmd64: "HostNotAmd64",

  @doc("The host's supervisor predates the checkout report; update the supervisor.")
  HostOutdated: "HostOutdated",

  @doc("The tenant has no prebuild configuration for the session's repository.")
  NotOnboarded: "NotOnboarded",

  @doc("The repository's configuration is Pending: its first build has not succeeded yet.")
  Pending: "Pending",

  @doc("The repository's configuration is Inactive.")
  Inactive: "Inactive",

  @doc("An existing session's fresh box while its configuration is Failing.")
  Failing: "Failing",

  @doc("An existing session's fresh box while its configuration is Failed.")
  Failed: "Failed",

  @doc("The repository's configuration is Active but has no successful prebuild yet.")
  NoPrebuildYet: "NoPrebuildYet",

  @doc("The session started with noPrebuild, so every box it boots takes the plain base image.")
  NoPrebuildRequested: "NoPrebuildRequested",
}

@doc("The box booted the newest prebuild and the checkout's key matched, so the installed dependencies match the checkout's.")
model SessionPrebuildHit {
  layer: "Hit";
  prebuildId: EntityId;

  @doc("The digest the prebuild's read names for its layer.")
  layerDigest: Sha256Digest;
}

@doc("The box booted the newest prebuild and the checkout's key missed, so the installed dependencies differ from the checkout's. The agent installs the checkout's when its work needs them.")
model SessionPrebuildMiss {
  layer: "Miss";
  prebuildId: EntityId;

  @doc("The digest the prebuild's read names for its layer.")
  layerDigest: Sha256Digest;

  @doc("The input digest of the checkout's key files, which differs from the prebuild's.")
  inputDigest: Sha256Digest;
}

@doc("The session's box booted without a prebuild's layer. `detail` states why and what fixes it.")
model SessionPrebuildLayerAbsent {
  layer: "None";
  reason: PrebuildLayerAbsence;
  detail: Detail;
}

@doc("Whether the session's latest fresh box booted a prebuild, and whether the prebuild's dependencies matched the checkout's at boot.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "layer" })
union SessionPrebuildLayer {
  Hit: SessionPrebuildHit,
  Miss: SessionPrebuildMiss,
  None: SessionPrebuildLayerAbsent,
}

@doc("The turn's box boots a full guest image. `guestImageDigest` names the same image as a prebuild's guestImageDigest.")
model TurnFullImage {
  kind: "Full";
  guestImageDigest: Sha256Digest;
}

@doc("The turn's box boots a base image with the harness layer of the session's harness version.")
model TurnLayeredImage {
  kind: "Layered";
  baseImageDigest: Sha256Digest;
  harnessLayerDigest: Sha256Digest;
}

@doc("The image a turn's box boots.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union TurnImage {
  Full: TurnFullImage,
  Layered: TurnLayeredImage,
}

@doc("""
  One harness-native JSONL line of a turn. `lineSeq` numbers the lines of a session from 1 and
  never restarts, so a cursor stays valid across snapshots, cold boots and host moves.
  """)
model TranscriptLine {
  @key sessionId: EntityId;
  @key lineSeq: Sequence;
  tenantId: EntityId;
  turnId: EntityId;
  text: LongText;
  createdAt: int64;
}

@doc("The host stored the snapshot under its storage key. `uploadedBytes` counts the bytes uploaded for that snapshot.")
model SnapshotStored {
  state: "Stored";
  @minValue(0) uploadedBytes: int64;
}

@doc("The snapshot was not stored. `detail` states what failed and what fixes it.")
model SnapshotFailure {
  state: "Failed";
  reason: Channel.SnapshotFailureReason;
  detail: Detail;
  failedAt: offsetDateTime;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union SnapshotOutcome {
  Stored: SnapshotStored,
  Failed: SnapshotFailure,
}

@doc("""
  The work of a session or the layer of a prebuild, stored under `storageKey`. Legacy snapshots
  store the overlay upper in packs. The snapshot exists once the host answers its request or
  the deadline passes. Its outcome records whether the snapshot was stored or why it failed.
  """)
model Snapshot {
  @key snapshotId: EntityId;
  tenantId: EntityId;
  sessionId: EntityId;
  boxId: EntityId;
  turnId: EntityId;

  @doc("Orders a session's snapshots from 1. A restore reads the latest snapshot.")
  snapshotSeq: Sequence;

  storageKey: StorageKey;
  outcome: SnapshotOutcome;
  createdAt: int64;
  updatedAt: int64;
}

@doc("""
  One offer of a turn's credentials to its box, appended when the control plane sent the turn offer.
  `variableNames` lists the variables handed over; values are never recorded or returned.
  """)
model CredentialHandover {
  @key credentialHandoverId: EntityId;
  tenantId: EntityId;
  sessionId: EntityId;
  turnId: EntityId;
  hostId: EntityId;
  boxId: EntityId;
  @maxItems(1000) variableNames: ShortText[];

  @doc("Where the GITHUB_TOKEN this offer carried came from.")
  repositoryCredentialSource: RepositoryCredentialSource;

  createdAt: int64;
}

@doc("A harness version the control plane can install in a box.")
model HarnessCatalogEntry {
  @key harness: Harness;
  @key harnessVersion: HarnessVersion;
  @doc("""
    The credentials the harness accepts, in order of preference: a `kind` of credential from a
    `provider` that serves a model API the harness speaks. A turn gets the first one the persona's
    sets hold under `variable`, beside its `fixed` variables; the session's model passes through.
    """)
  @minItems(1)
  @maxItems(1000) credentials: HarnessCredential[];

  credentialChoice: CredentialChoice;

  @doc("The paths, relative to the harness home in the box, this harness reads persona files from. A persona file at any other path is refused.")
  @maxItems(1000) personaFilePaths: PersonaFilePath[];

  @doc("How the guest image installs this version.")
  installRecipe: InstallRecipe;

  @doc("Whether a transcript read with compact accepts a session on this harness.")
  compactTranscript: boolean;

  @doc("Whether a turn send with a goal accepts a session on this harness.")
  goals: boolean;
}

@doc("How the guest image installs a harness version.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union InstallRecipe {
  Npm: NpmInstallRecipe,
  Archive: ArchiveInstallRecipe,
  Zip: ZipInstallRecipe,
  UvTool: UvToolInstallRecipe,
}

@doc("The single native npm package the harness ships as; the build installs `<package>-linux-<arch>` at `packageVersion`.")
model NpmInstallRecipe {
  kind: "Npm";
  @minLength(1) package: ShortText;
  @minLength(1) packageVersion: ShortText;
}

@doc("The pinned release tarball the harness ships as, one per architecture; the build refuses an archive whose sha256 differs.")
model ArchiveInstallRecipe {
  kind: "Archive";
  @minItems(1) @maxItems(100) archives: InstallArchive[];

  @doc("How many leading path components the build strips when it unpacks an archive.")
  @minValue(0)
  stripComponents: int32;
}

@doc("The pinned release zip the harness ships as, one per architecture, which may all name the same file; the build refuses an archive whose sha256 differs.")
model ZipInstallRecipe {
  kind: "Zip";
  ...OmitProperties<ArchiveInstallRecipe, "kind">;
}

@doc("""
  The Python package the harness ships as, installed with uv tool install from a pinned wheel per
  architecture under a uv-managed Python; the build refuses a wheel whose sha256 differs and any
  dependency that has no wheel for that Python.
  """)
model UvToolInstallRecipe {
  kind: "UvTool";
  @minLength(1) package: ShortText;
  @minLength(1) packageVersion: ShortText;

  @doc("The Python version uv installs the package under, such as 3.14.")
  @minLength(1)
  python: ShortText;

  @minItems(1) @maxItems(100) wheels: UvToolWheel[];
}

@doc("The wheel of a uv tool harness version for one architecture.")
model UvToolWheel {
  architecture: HostArchitecture;
  @minLength(1) url: UrlText;
  sha256: Sha256Digest;
}

@doc("The release tarball or zip of a harness version for one architecture.")
model InstallArchive {
  architecture: HostArchitecture;
  @minLength(1) url: UrlText;
  sha256: Sha256Digest;

  @doc("""
    The path of the harness binary in the unpacked archive, after stripComponents, such as
    codex-x86_64-unknown-linux-musl; the build moves it to the binary name the guest runs.
    """)
  @minLength(1)
  binaryPath: PathText;

  @doc("""
    The paths of the other executables in the unpacked archive that the harness spawns from beside
    its binary, such as codex-code-mode-host; the build moves each next to the binary under its file name.
    """)
  @maxItems(100) siblingBinaryPaths: ShortText[];
}

@doc("How a turn picks one of the credentials a harness accepts.")
enum CredentialChoice {
  @doc("The first accepted credential the secret set holds.")
  CatalogOrder: "CatalogOrder",

  @doc("The first accepted credential of the provider the session's model names: Anthropic for a model starting `anthropic/`, OpenAi for `openai/`, OpenRouter for any other.")
  ModelProvider: "ModelProvider",
}

@doc("The kinds of provider credential a secret set can hold.")
enum CredentialKind {
  ApiKey: "ApiKey",
  SubscriptionToken: "SubscriptionToken",

  @doc("A harness's whole login file, such as the auth.json Codex writes on sign-in; the guest writes it under the harness home at the credential's path instead of setting a variable.")
  CredentialFile: "CredentialFile",
}

@doc("""
  Whether a turn on a credential reports what it cost and whether that cost is billed. A turn records
  its tokens as turn.tokens and, unless NotReported, its cost as turn.cost in micro-US-dollars, both
  with the basis as their costBasis dimension.
  """)
enum CostBasis {
  @doc("The harness reports the cost the provider bills the credential for.")
  Billed: "Billed",

  @doc("The credential is a subscription: the harness reports what the turn would cost on the provider's API, and nothing is billed per turn.")
  NotBilled: "NotBilled",

  @doc("The harness reports tokens only, or a cost that is not what the provider charges, so the turn records no cost.")
  NotReported: "NotReported",
}

@doc("The kind of tokens a turn.tokens point counts, as its tokenKind dimension.")
enum TokenKind {
  Input: "Input",
  Output: "Output",
  CacheRead: "CacheRead",
  CacheWrite: "CacheWrite",
}

@doc("The kind of lines a change.lines point counts, as its lineKind dimension.")
enum LineKind {
  @doc("Source code files.")
  Code: "Code",

  @doc("Prose, documentation and configuration files.")
  Text: "Text",
}

@doc("""
  The plan limit window a quota.used point reports, as its window dimension.
  Claude Code's `seven_day_opus` maps to `SevenDayOpus`, `seven_day_sonnet` to `SevenDaySonnet`,
  `seven_day_overage_included` to `SevenDayOverageIncluded`, and `overage` to `Overage`.
  """)
enum QuotaWindow {
  FiveHour: "FiveHour",

  @doc("A window that resets daily, such as a Gemini daily request quota.")
  OneDay: "OneDay",

  SevenDay: "SevenDay",
  SevenDayOpus: "SevenDayOpus",
  SevenDaySonnet: "SevenDaySonnet",
  SevenDayOverageIncluded: "SevenDayOverageIncluded",
  Overage: "Overage",
}

@doc("""
  A credential a harness accepts, and what a turn gets from it: the credential under `variable`,
  the `fixed` variables beside it, and the `arguments` the guest adds to the harness command, such
  as the Codex model provider that reads `variable`. The arguments hold no secret.
  """)
model HarnessCredential {
  provider: ModelProvider;
  kind: CredentialKind;
  variable: SecretName;
  @maxItems(100) fixed: FixedVariable[];
  @maxItems(64) arguments: Summary[];
  costBasis: CostBasis;

  @doc("For a CredentialFile, the file under the harness home the guest writes it to, mode 0600, in place of the variable. At turn end the control plane stores a changed file only if the set that supplied it still holds the member at the revision sent with the turn.")
  path?: PersonaFilePath;

  @doc("Which models the harness runs with this credential.")
  modelSupport: ModelSupport;
}

@doc("The harness runs only the listed models with the credential. A session start or turn send naming another model is refused before a box boots.")
model ModelSupportListed {
  kind: "Listed";
  @minItems(1) @maxItems(1000) models: ModelName[];
}

@doc("The provider serves more models than the catalog lists, so any model passes to the provider and the provider checks it.")
model ModelSupportProviderChecked {
  kind: "ProviderChecked";
}

@doc("The models a harness runs with one credential.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union ModelSupport {
  Listed: ModelSupportListed,
  ProviderChecked: ModelSupportProviderChecked,
}

@doc("A variable a turn gets with a fixed value beside a credential, such as the base URL of the provider serving the harness's model API.")
model FixedVariable {
  name: SecretName;
  @minLength(1) value: CredentialText;
}

@doc("A lifecycle timeout in seconds.")
@minValue(1)
@maxValue(2147483647)
scalar LifecycleSeconds extends int32;

@doc("""
  How long a session waits in each state before its next step. A field left out takes the value of
  the layer below: persona, then tenant, then the built-in default. A session resolves its timeout
  when it enters a state, so a changed value applies from the next state a session enters.
  """)
model SessionLifecycleTimeouts {
  @doc("Idle to Suspended: the box leaves memory and its disk stays on the host.")
  idleSeconds?: LifecycleSeconds;

  @doc("Suspended to Stopped: the host deletes the disk and the session keeps its latest snapshot.")
  suspendedSeconds?: LifecycleSeconds;

  @doc("Stopped to Archived: the snapshots are deleted, and the session record and its transcript stay. A later turn wakes an Archived session on a fresh box from its transcript.")
  stoppedSeconds?: LifecycleSeconds;
}

@doc("The timeouts that apply after the defaults, the tenant and the persona resolve.")
model ResolvedSessionLifecycleTimeouts {
  idleSeconds: LifecycleSeconds;
  suspendedSeconds: LifecycleSeconds;
  stoppedSeconds: LifecycleSeconds;
}

@doc("The tenant's own timeouts and what a persona that sets none gets.")
model SessionLifecycleRead {
  timeouts: SessionLifecycleTimeouts;
  resolved: ResolvedSessionLifecycleTimeouts;
}

@doc("A persona's harness, its config files and the secret sets its sessions run on.")
model Persona {
  @key @visibility(Lifecycle.Read) personaId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;
  name: DisplayName;

  @doc("The harness every session of the persona runs, at the version the current release carries. It is fixed when the persona is created.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  harness: Harness;

  @doc("On reads, the first of the persona's secret sets by name. When a write sends both secretSetId and secretSetIds, secretSetId must appear in secretSetIds.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  secretSetId: EntityId;

  @doc("""
    The persona's secret sets, each once. A repeated ID is refused InvalidRequest and another
    tenant's ID is refused NotFound. A change applies from the next offer. A turn receives the union
    of the sets, up to PersonaSecretLimit.UnionMembers members, with each member name and credential
    provider appearing once. All sets have equal precedence. Overlap details name the member and
    both sets.
    """)
  @visibility(Lifecycle.Read)
  @minItems(1) @maxItems(100) secretSetIds: EntityId[];

  @doc("The connectors every session of the persona reaches, each once; a repeated id is refused InvalidRequest and another tenant's NotFound. A session copies the list when it starts; a later edit changes later sessions only.")
  @maxItems(100) connectorIds: EntityId[];

  @doc("The tools in PATH order. A repeated id is refused InvalidRequest and another tenant's NotFound. A session copies the list when it starts.")
  @visibility(Lifecycle.Read) @maxItems(4) toolIds: EntityId[];

  @doc("""
    The memory in MiB of each box the persona's sessions boot, from BoxMemoryLimit.MinMib up to
    BoxMemoryLimit.MaxMib; left out, the boxes get BoxMemoryLimit.DefaultMib. A session takes it at
    its start, unless the start names its own boxMemoryMib. A session is placed only on a host whose
    available memory holds it, and a box already running keeps the memory it booted with.
    """)
  @minValue(512)
  @maxValue(65536)
  boxMemoryMib?: int32;

  @doc("""
    The disk in MiB of each box the persona's sessions boot, from BoxDiskLimit.MinMib up to BoxDiskLimit.MaxMib; left
    out, the boxes get BoxDiskLimit.DefaultMib. A host refuses a box whose disk does not fit its disk
    budget, and a box already running keeps the disk it booted with.
    """)
  @minValue(1024)
  @maxValue(262144)
  boxDiskMib?: int32;

  @doc("""
    An idle limit in seconds that the persona stores and that takes no effect: sessionLifecycle
    decides when a box is suspended, and no offer carries it. Zero means no limit. A create that
    leaves it out stores no limit; an update or patch that leaves it out keeps the stored value, and
    a person clears it by setting zero.
    """)
  @visibility(Lifecycle.Read, Lifecycle.Create, Lifecycle.Update)
  @minValue(0)
  @maxValue(MaxIdleSecondsCeiling)
  maxIdleSeconds?: int32;

  @doc("The box mode the persona stores, which takes no effect, as BoxRetention defines.")
  @visibility(Lifecycle.Read)
  boxRetention: BoxRetention;

  @doc("""
    The persona's own lifecycle timeouts. A field it leaves out takes the tenant's value, else the
    built-in default.
    """)
  @visibility(Lifecycle.Read)
  sessionLifecycle: SessionLifecycleTimeouts;

  @doc("The timeouts the persona's sessions get once the defaults, the tenant and the persona resolve.")
  @visibility(Lifecycle.Read)
  resolvedSessionLifecycle: ResolvedSessionLifecycleTimeouts;

  @doc("Whether every session of the persona reaches the Tumpel MCP server as the built-in connector `tumpel`, calling it with a token of its turn.")
  @visibility(Lifecycle.Read)
  tumpelMcp: boolean;

  @doc("The harness's own config files, written under the harness home in the box before the harness starts.")
  @visibility(Lifecycle.Read)
  @maxItems(100) files: PersonaFile[];

  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

alias PersonaLifecycleFields = "sessionLifecycle" | "resolvedSessionLifecycle";

@doc("A persona as a control plane on tenant API 93 returns it, without the lifecycle timeouts. A client decodes it while the control plane rolls out tenant API 94. It allows no other field, so a read matches exactly one PersonaRead branch.")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model PersonaApi93 is OmitProperties<Persona, PersonaLifecycleFields>;

@doc("""
  A persona read: Persona from a control plane on tenant API 94, else PersonaApi93. OpenAPI lists them as
  oneOf in this order, so a generated client decodes the whole read as Persona first and, when the
  lifecycle fields are missing, decodes it again as PersonaApi93.
  """)
@TypeSpec.OpenAPI.oneOf
union PersonaRead {
  Current: Persona,
  Api93: PersonaApi93,
}

@doc("One persona a crew draws on, on one model, with the line an arbiter reads to choose it.")
model CrewMember {
  personaId: EntityId;

  @doc("The model every session started for this member runs. Left out, the model in the persona's harness settings applies, then the harness's own default.")
  `model`?: ModelName;

  @doc("What work the member is for, in one line, such as: Small UI fixes, themes and padding; cheap and fast.")
  @minLength(1)
  description: Summary;
}

model CrewArbiterPicker {
  kind: "Arbiter";
  arbiterId: EntityId;
}

model CrewForemanPicker {
  kind: "Foreman";
}

@doc("Who picks the member for a task: the crew's arbiter, or the foreman itself.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union CrewPicker {
  Arbiter: CrewArbiterPicker,
  Foreman: CrewForemanPicker,
}

@doc("A named group of personas a foreman hands work to by default. Each persona and model pair appears once.")
model Crew {
  @key @visibility(Lifecycle.Read) crewId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;

  @doc("Unique in the tenant.")
  name: DisplayName;

  @doc("The persona the crew's foreman sessions run.")
  foremanPersonaId: EntityId;

  @doc("In the order a person lists them; a ruling offers them in this order.")
  @minItems(1) @maxItems(100) members: CrewMember[];

  picker: CrewPicker;

  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

model CrewCreate is Create<Crew>;
model CrewUpdate is Update<Crew>;

@doc("A persona's metadata, with file paths, media types, digests, sizes and timestamps and no file content or download URLs.")
model PersonaMetadata {
  ...OmitProperties<Persona, "files">;
  @maxItems(100) files: PersonaFileMetadata[];

  @doc("When a turn on the persona last started or ended. Left out when the persona has no session.")
  lastUsedAt?: int64;
}

@doc("Persona metadata as a control plane on tenant API 93 returns it, without the lifecycle timeouts. It allows no other field, so a read matches exactly one PersonaMetadataRead branch.")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model PersonaMetadataApi93 is OmitProperties<PersonaMetadata, PersonaLifecycleFields | "lastUsedAt">;

@doc("""
  Persona metadata: PersonaMetadata from a control plane on tenant API 94, else PersonaMetadataApi93. OpenAPI lists them as
  oneOf in this order, so a generated client decodes the whole read as PersonaMetadata first and, when the
  lifecycle fields are missing, decodes it again as PersonaMetadataApi93.
  """)
@TypeSpec.OpenAPI.oneOf
union PersonaMetadataRead {
  Current: PersonaMetadata,
  Api93: PersonaMetadataApi93,
}

@doc("A persona file's metadata, without its content or a download URL.")
model PersonaFileMetadata is PickProperties<InlinePersonaFileRead, "path" | "mediaType" | "digest" | "sizeBytes" | "createdAt" | "updatedAt">;

@doc("A persona summary as a list returns it, without file content or download URLs.")
model PersonaSummary {
  ...OmitProperties<Persona, "files">;
  @maxItems(100) files: PersonaFileSummary[];

  @doc("When a turn on the persona last started or ended. Left out when the persona has no session.")
  lastUsedAt?: int64;
}

@doc("A persona summary as a control plane on tenant API 93 returns it, without the lifecycle timeouts. It allows no other field, so a read matches exactly one PersonaSummaryRead branch.")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model PersonaSummaryApi93 is OmitProperties<PersonaSummary, PersonaLifecycleFields | "lastUsedAt">;

@doc("""
  A persona summary: PersonaSummary from a control plane on tenant API 94, else PersonaSummaryApi93. OpenAPI lists them as
  oneOf in this order, so a generated client decodes the whole read as PersonaSummary first and, when the
  lifecycle fields are missing, decodes it again as PersonaSummaryApi93.
  """)
@TypeSpec.OpenAPI.oneOf
union PersonaSummaryRead {
  Current: PersonaSummary,
  Api93: PersonaSummaryApi93,
}

@doc("A persona file's summary as a persona list returns it, without content or a download URL.")
model PersonaFileSummary {
  source: PersonaFileSource;
  ...PersonaFileMetadata;
}

enum PersonaFileSource {
  @doc("The file's content travels in the request, plain UTF-8 for a text media type and base64 for a binary one, up to PersonaFileLimit.InlineFileBytes before encoding.")
  Inline: "Inline",

  @doc("The file names bytes the store already holds by digest: uploaded through a presigned URL, or kept from an earlier write.")
  Stored: "Stored",
}

model InlinePersonaFile {
  source: PersonaFileSource.Inline;
  path: PersonaFilePath;
  mediaType: PersonaFileMediaType;
  content: PersonaFileContent;
}

@doc("""
  A persona file whose bytes the store already holds under `digest`. The write boundary reads those
  bytes and rejects the write when they are not valid UTF-8 and the mediaType selects UTF-8.
  """)
model StoredPersonaFile {
  source: PersonaFileSource.Stored;
  path: PersonaFilePath;
  mediaType: PersonaFileMediaType;
  digest: Sha256Digest;
  sizeBytes: PersonaFileSize;
}

@doc("One file of a persona write: inline bytes, or bytes the store holds under their digest.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "source" })
union PersonaFileWrite {
  Inline: InlinePersonaFile,
  Stored: StoredPersonaFile,
}

@doc("A persona file of at most PersonaFileLimit.InlineFileBytes as a read returns it: the Inline write with the digest and size of its bytes.")
model InlinePersonaFileRead {
  ...InlinePersonaFile;
  digest: Sha256Digest;
  sizeBytes: PersonaFileSize;
  createdAt: int64;
  updatedAt: int64;
}

@doc("A persona file larger than PersonaFileLimit.InlineFileBytes as a read returns it: the Stored write with a presigned GET of its bytes, valid until `downloadExpiresAt`.")
model StoredPersonaFileRead {
  ...StoredPersonaFile;
  downloadUrl: HttpUrl;
  downloadExpiresAt: offsetDateTime;
  createdAt: int64;
  updatedAt: int64;
}

@doc("""
  One config file of a persona, at a path relative to the harness home in the box. Its bytes live
  in the store under their sha256 digest; the box receives the path, digest and media type of each
  file. Each variant is the matching PersonaFileWrite with fields the server adds, so a read without
  them is a valid write.
  """)
@discriminated(#{ envelope: "none", discriminatorPropertyName: "source" })
union PersonaFile {
  Inline: InlinePersonaFileRead,
  Stored: StoredPersonaFileRead,
}

@doc("""
  What a secret set member holds. A Variable reaches the box under its own name. An ApiKey or a
  SubscriptionToken is the set's credential for one provider; a session whose harness reads that
  provider gets it under the variable the harness catalog maps its kind to. A CredentialFile is a
  harness's login file, written into the box at the path the harness catalog names.
  """)
enum SecretKind {
  Variable: "Variable",
  ApiKey: "ApiKey",
  SubscriptionToken: "SubscriptionToken",
  CredentialFile: "CredentialFile",
}

model SecretVariableMember {
  kind: SecretKind.Variable;
  name: SecretName;
}

model ApiKeyMember {
  kind: SecretKind.ApiKey;
  name: SecretName;
  provider: ModelProvider;
}

model SubscriptionTokenMember {
  kind: SecretKind.SubscriptionToken;
  name: SecretName;
  provider: ModelProvider;

  @doc("When the token stops working. A turn offered at or after it fails CredentialExpired.")
  expiresAt: offsetDateTime;
}

model CredentialFileMember {
  kind: SecretKind.CredentialFile;
  name: SecretName;
  provider: ModelProvider;

  @doc("When the access token in the file stops working. Shown only: the harness refreshes the file itself, so a turn is not refused for it.")
  expiresAt: offsetDateTime;
}

model SecretVariableKey {
  ...SecretVariableMember;
  updatedAt: int64;
}

model ApiKeyKey {
  ...ApiKeyMember;
  updatedAt: int64;
}

model SubscriptionTokenKey {
  ...SubscriptionTokenMember;
  updatedAt: int64;
}

model CredentialFileKey {
  ...CredentialFileMember;
  updatedAt: int64;
}

@doc("One member of a secret set, without its value. The value never leaves the control plane in a response.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union SecretKey {
  Variable: SecretVariableKey,
  ApiKey: ApiKeyKey,
  SubscriptionToken: SubscriptionTokenKey,
  CredentialFile: CredentialFileKey,
}

@minLength(1)
@maxLength(10000)
scalar SecretText extends string;

model SecretVariableValue {
  ...SecretVariableMember;
  value: SecretText;
}

model ApiKeyValue {
  ...ApiKeyMember;
  value: SecretText;
}

model SubscriptionTokenValue {
  ...SubscriptionTokenMember;
  value: SecretText;
}

model CredentialFileValue {
  ...CredentialFileMember;
  value: SecretText;
}

@doc("One member of a secret set with its value, written once and never read back.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union SecretValue {
  Variable: SecretVariableValue,
  ApiKey: ApiKeyValue,
  SubscriptionToken: SubscriptionTokenValue,
  CredentialFile: CredentialFileValue,
}

model StoredValueChange {
  @doc("The new value of the member. Left out, the member keeps the value it has stored.")
  value?: SecretText;

  @doc("The name the member had before this update, when the update renames it; its stored value moves with it.")
  previousName?: SecretName;
}

model SecretVariableUpdate {
  ...SecretVariableMember;
  ...StoredValueChange;
}

model ApiKeyUpdate {
  ...ApiKeyMember;
  ...StoredValueChange;
}

model SubscriptionTokenUpdate {
  ...SubscriptionTokenMember;
  ...StoredValueChange;
}

model CredentialFileUpdate {
  ...CredentialFileMember;
  ...StoredValueChange;
}

@doc("One member of a secret set update: a new value, or none to keep the value stored under its name or its previousName.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union SecretMemberUpdate {
  Variable: SecretVariableUpdate,
  ApiKey: ApiKeyUpdate,
  SubscriptionToken: SubscriptionTokenUpdate,
  CredentialFile: CredentialFileUpdate,
}

@doc("A named set of secrets: at most one credential per provider, and any number of variables. Values are write-only.")
model SecretSet {
  @key @visibility(Lifecycle.Read) secretSetId: EntityId;
  @visibility(Lifecycle.Read) tenantId: EntityId;
  name: DisplayName;
  @visibility(Lifecycle.Read) @maxItems(200) keys: SecretKey[];
  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

@doc("""
  The control plane's timing and storage settings: the TUMPEL_SETTINGS variable of the Worker, one
  JSON object. Every turn budget and the snapshot deadline run as a timer of the session and end in
  a named failure.
  """)
model ControlPlaneSettings {
  @doc("How long after a TurnOffer is sent the supervisor still hands its dispatch variables to a box, at least; the expiresAt of its DispatchGrant is the longer of this and turnOfferTtlSeconds plus turnImageFetchBudgetSeconds.")
  @minValue(1)
  dispatchGrantTtlSeconds: int32;

  @doc("How long the host may take to answer a SnapshotRequest before the snapshot fails NotAnswered; its presigned upload expires then too.")
  @minValue(1)
  snapshotDeadlineSeconds: int32;

  @doc("The built-in lifecycle timeouts, which a tenant and a persona override; 300 seconds each in every stage.")
  sessionLifecycleDefaults: ResolvedSessionLifecycleTimeouts;

  @doc("The built-in prebuild limits, which an Owner overrides per tenant: 10, 3 and 100 in every stage.")
  prebuildDefaults: PrebuildSettings;

  @doc("How long the control plane waits for an arbiter's provider to answer a ruling before the ruling fails ArbiterProviderFailed.")
  @minValue(1)
  arbiterCallSeconds: int32;

  @doc("How long the credential, restore URLs and image URLs of each send of a TurnOffer stay valid, plus turnImageFetchBudgetSeconds for the image. It bounds no turn: a turn no host claims stays Offered.")
  @minValue(1)
  turnOfferTtlSeconds: int32;

  @doc("How long the host may take to download a guest image its cache lacks, after it sends TurnImageFetching; the offer's image.fetchSeconds. The image URLs stay valid for turnOfferTtlSeconds plus this. A host that runs past it fails the turn ImageFetchTimedOut.")
  @minValue(1)
  turnImageFetchBudgetSeconds: int32;

  @doc("How long a claimed turn may run before it fails TurnTimedOut, and how long an unclaimed turn stays Offered before it fails Undelivered.")
  @minValue(1)
  turnTotalBudgetSeconds: int32;

  @doc("How many lines of a turn go into one transcript chunk object; the last chunk of a turn holds the rest.")
  @minValue(1)
  @maxValue(1000)
  transcriptChunkLines: int32;

  @doc("How long a Claude setup box may take from its offer to printing the sign-in URL before the setup fails SetupUrlMissing; it covers the guest image fetch, the boot and claude setup-token starting.")
  @minValue(1)
  @maxValue(3600)
  claudeSetupUrlBudgetSeconds: int32;

  @doc("How long a person may take from the sign-in URL to submitting the code before the setup fails SetupTimedOut.")
  @minValue(1)
  @maxValue(3600)
  claudeSetupCodeBudgetSeconds: int32;

  @doc("How long the box may take from the code to storing the minted token before the setup fails SetupTimedOut.")
  @minValue(1)
  @maxValue(3600)
  claudeSetupMintBudgetSeconds: int32;

  @doc("How long past claudeSetupMintBudgetSeconds the control plane waits for the box to report that Claude Code minted no token before it fails the setup SetupTimedOut on its own.")
  @minValue(1)
  @maxValue(60)
  claudeSetupMintGraceSeconds: int32;

  @doc("The heartbeat interval of the channel, 10 in production: the control plane answers a host message with a Heartbeat once it has sent nothing for half of it. It matches heartbeatIntervalSeconds of the hosts' runtime.json.")
  @minValue(1)
  @maxValue(300)
  heartbeatIntervalSeconds: int32;

  @doc("How long a host connection may stay silent before the control plane closes it HeartbeatDeadline and reads the host Offline, 30 in production; a claimed turn whose host stays Offline this long fails HostOffline.")
  @minValue(1)
  @maxValue(900)
  heartbeatDeadlineSeconds: int32;

  @doc("The interval a new device code asks the CLI to poll the token endpoint at, 5 in production; a poll sooner is answered slow_down.")
  @minValue(1)
  @maxValue(60)
  devicePollIntervalSeconds: int32;

  @doc("How much a slow_down answer adds to the polling interval of its device code, 5 in production per RFC 8628.")
  @minValue(1)
  @maxValue(60)
  deviceSlowDownStepSeconds: int32;
}

model Health {
  status: HealthStatus;
}

@doc("A metric name in the OpenTelemetry style: dotted lower-case segments, at most 64 characters.")
@pattern("^[a-z][a-z0-9_]*(\\.[a-z0-9_]+)*$")
@maxLength(64)
scalar MetricName extends string;

enum MetricKind {
  @doc("Each point belongs to a turn and keeps its turn and session for drill-down.")
  Turn: "Turn",

  @doc("Each point samples a host or the control plane and lands in rollups only.")
  Sample: "Sample",
}

@doc("A metric's declaration: its unit as OpenTelemetry writes it (s, MiB, {token}), its kind and what it measures.")
model MetricInstrument {
  metric: MetricName;
  @minLength(1) unit: ShortText;
  kind: MetricKind;
  @minLength(1) description: Detail;
}

@doc("One value of a Sample metric at a moment, with its dimensions.")
model SamplePoint {
  metric: MetricName;
  at: offsetDateTime;
  value: float64;
  @TypeSpec.JsonSchema.maxProperties(32) dimensions: Record<ShortText>;
}

@doc("One value of a Turn metric, with the turn and session it belongs to.")
model TurnPoint {
  ...SamplePoint;
  turnId: EntityId;
  sessionId: EntityId;
}

@doc("""
  The points one call writes into a tenant's metrics store, with the instruments that declare their
  metrics. A point whose metric the batch and the store both lack is refused.
  """)
model MetricBatch {
  @maxItems(1000) instruments: MetricInstrument[];
  @maxItems(500) samples: SamplePoint[];
  @maxItems(500) turns: TurnPoint[];
}

@doc("The size of a metric's buckets. Buckets of every size reach back 90 days.")
enum MetricBucket {
  @doc("Minute buckets.")
  Minute: "Minute",

  @doc("Hour buckets.")
  Hour: "Hour",

  @doc("Day buckets that start at midnight in the offset of `from`.")
  Day: "Day",
}

@doc("Every metric with series seen in the window, each with its dimensions and their values.")
model MetricCatalog {
  @maxItems(10000) metrics: MetricEntry[];
}

@doc("The metric catalog of a window, with the tenant's usage against its limits in the current windows.")
model TenantMetricCatalog {
  ...MetricCatalog;
  usage: TenantUsage;
}

model MetricEntry {
  ...MetricInstrument;
  @maxItems(100) facets: MetricFacet[];
}

@doc("One dimension of a metric's series in the window and the values it takes.")
model MetricFacet {
  dimension: ShortText;
  @maxItems(10000) values: MetricFacetValue[];
}

model MetricFacetValue {
  value: ShortText;
  seriesCount: int32;
}

@doc("""
  A metric's buckets in the window, one series per group. Past 20 groups the rest fold into one
  group whose values read Other. The metrics store keeps a sample of the points, so a count is an
  estimate and a max can miss the highest point. The metric turn.memory.used counts every turn that
  reported it, in the bucket the turn was created in. It shows every group, and it filters and
  groups by personaId, personaName and repository alone; a filter or a group on another dimension is
  refused InvalidRequest.
  """)
model MetricSeriesSet {
  metric: MetricName;
  unit: ShortText;
  bucket: MetricBucket;
  @maxItems(10000) series: MetricSeries[];
}

@doc("The buckets of one group, keyed by the values of its groupBy dimensions; a bucket with no points is left out.")
model MetricSeries {
  @TypeSpec.JsonSchema.maxProperties(32) group: Record<ShortText>;
  @maxItems(10000) points: MetricPoint[];
}

@doc("One bucket of a series, in the offset of `from`; percentiles come from merged rollup histograms, and those of turn.memory.used are values that a turn reported.")
model MetricPoint {
  bucketStart: offsetDateTime;
  count: int64;
  sum: float64;
  min: float64;
  max: float64;
  p50: float64;
  p90: float64;
  p99: float64;
}

@doc("""
  A page of the turn points behind a metric, in the order the query asked for. Pass `cursor` to read
  on; `finished` is true when no point in the window follows it.
  """)
model MetricTurnPage {
  @maxItems(10000) points: MetricTurnPoint[];
  cursor: Summary;
  finished: boolean;
}

model MetricTurnPoint {
  turnId: EntityId;
  sessionId: EntityId;
  at: offsetDateTime;
  value: float64;
  @TypeSpec.JsonSchema.maxProperties(32) dimensions: Record<ShortText>;
}
