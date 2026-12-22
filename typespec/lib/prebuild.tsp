import "@typespec/json-schema";
import "@typespec/http";
import "./models.tsp";

using TypeSpec.Http;

namespace Tumpel;

enum PrebuildState {
  @doc("The prebuild's turn is offered to a host.")
  Dispatched: "Dispatched",

  @doc("The host claimed the turn and runs the setup step, then stores the box's snapshot as the layer.")
  Building: "Building",

  @doc("The host stored the box's snapshot as the layer and the control plane cuts it into chunks.")
  Converting: "Converting",

  @doc("The layer is stored; while the configuration is Active, a fresh box of a session on the repository boots it on the base image it was built on.")
  Done: "Done",

  @doc("The prebuild stopped in one phase; its failure names the phase and the fix.")
  Failed: "Failed",
}

@doc("The phase a Failed prebuild stopped in.")
enum PrebuildFailurePhase {
  @doc("The turn ended before its host claimed it: it failed Undelivered, or no installation token could be minted for the clone.")
  Dispatch: "Dispatch",

  @doc("The turn failed: the clone or the setup step failed, or it ran past its budget.")
  Build: "Build",

  @doc("The host did not store the box's snapshot.")
  Upload: "Upload",

  @doc("The uploaded layer could not be cut into chunks.")
  Conversion: "Conversion",
}

model PrebuildDispatched {
  state: PrebuildState.Dispatched;
}

model PrebuildBuilding {
  state: PrebuildState.Building;
}

model PrebuildConverting {
  state: PrebuildState.Converting;

  @doc("The sha256 of the compressed OCI layer the host stored.")
  layerDigest: Sha256Digest;

  @minValue(1) layerSizeBytes: int64;
  uploadedAt: offsetDateTime;
}

model PrebuildDone {
  state: PrebuildState.Done;

  @doc("The sha256 of the OCI layer the host stored.")
  layerDigest: Sha256Digest;

  @minValue(0) layerSizeBytes: int64;
  finishedAt: offsetDateTime;
}

model PrebuildFailed {
  state: PrebuildState.Failed;
  phase: PrebuildFailurePhase;
  finishedAt: offsetDateTime;
}

@doc("Where a prebuild is, with the facts of its state: the layer once Done, the failed phase once Failed.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union PrebuildStatus {
  Dispatched: PrebuildDispatched,
  Building: PrebuildBuilding,
  Converting: PrebuildConverting,
  Done: PrebuildDone,
  Failed: PrebuildFailed,
}

@doc("Onboarding the repository started the configuration's first build.")
model PrebuildOnboarding {
  kind: "Onboarding";

  @doc("The Owner who onboarded the repository.")
  principalId: EntityId;
}

@doc("A merge into the build branch changed the key files, with automatic builds on.")
model PrebuildMerge {
  kind: "Merge";
  deliveryId: TriggerDeliveryId;
}

@doc("A release brought a new base image, with the rebuild setting on.")
model PrebuildBaseImageRelease {
  kind: "BaseImageRelease";
  @minLength(1) releaseVersion: ShortText;
}

@doc("Who or what started a prebuild. Person is an Owner who set the configuration Active.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union PrebuildStartedBy {
  Onboarding: PrebuildOnboarding,
  Person: PersonOrigin,
  Merge: PrebuildMerge,
  BaseImageRelease: PrebuildBaseImageRelease,
}

@doc("""
  A repository's key: the input digest of the files cacheKey.files matches and the base image
  digest. A session compares only the input digest of its checkout, because it boots the prebuild
  on the base image the prebuild was built on.
  """)
model PrebuildKey {
  @doc("""
    The sha256 over the key files, the tracked blobs that customizations.tumpel.prebuild.cacheKey.files
    matches; the devcontainer config file does not count. For each key file, in byte order of its
    path, one line `<path>` NUL `<git blob sha of the file>` LF; the digest is the sha256 of those
    lines.
    """)
  inputDigest: Sha256Digest;

  @doc("""
    The digest of the Amd64 base image the layer is built on, from the release that was current when
    the key was read. Prebuilds build on Amd64 until the release carries Arm64 images.
    """)
  guestImageDigest: Sha256Digest;
}

@doc("""
  A glob over tracked file paths from the repository root, case-sensitive. * and ? match within one
  path segment, ** across segments, and a leading ! removes files earlier patterns matched.
  """)
@pattern("^!?[^\\s]+$")
@maxLength(200)
scalar CacheKeyPattern extends string;

@doc("The cache key files, matched by cacheKey.files alone. The config file does not count.")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
@TypeSpec.JsonSchema.extension("additionalProperties", false)
model PrebuildCacheKey {
  @minItems(1) files: CacheKeyPattern[];
}

@doc("customizations.tumpel.prebuild of a repository's devcontainer.json. Without it, the repository builds no prebuild.")
@TypeSpec.JsonSchema.jsonSchema
@TypeSpec.JsonSchema.id("PrebuildCustomization.v1.json")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
@TypeSpec.JsonSchema.extension("additionalProperties", false)
model PrebuildCustomization {
  cacheKey: PrebuildCacheKey;
}

@doc("A file path in a repository, from its root, as git tracks it.")
@minLength(1)
@maxLength(4096)
scalar RepositoryPath extends string;

@doc("""
  A repository's prebuild configuration: the identity of its prebuilds. A repository has one
  configuration or none, and its id is a UUID v5 of the canonical repository URL, so a client finds
  it from the URL alone.
  """)
model PrebuildConfiguration {
  @key @visibility(Lifecycle.Read) prebuildConfigurationId: EntityId;

  @doc("The repository as https://github.com/<owner>/<name> in lower case.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  repository: RepositoryUrl;

  @doc("The branch every build reads. The branch a session checks out never picks its prebuild.")
  branch: ShortText;

  @doc("Secret sets attached to the configuration and supplied to its setup turns, in the order the turn reads them.")
  secretSetIds: PrebuildSecretSetIds;

  @doc("A merge into the build branch that changes the key files starts a build.")
  automaticBuilds: boolean;

  @doc("A release that brings a new base image starts a build.")
  rebuildOnBaseImageChange: boolean;

  @visibility(Lifecycle.Read) status: PrebuildConfigurationStatus;

  @doc("The Owner who onboarded the repository.")
  @visibility(Lifecycle.Read)
  principalId: EntityId;

  @visibility(Lifecycle.Read) onboardedAt: offsetDateTime;
  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

@doc("A configuration's secret sets, bounded by the tenant's maxSecretSets setting. Named so a patch tells an empty list, which clears them, from a left-out one.")
model PrebuildSecretSetIds is EntityId[];

@doc("Onboards a repository.")
model PrebuildConfigurationCreate {
  @doc("A GitHub repository, such as https://github.com/acme/app.git or acme/app.")
  repository: RepositoryUrl;

  @doc("The branch builds read. Left out, the repository's default branch at onboarding.")
  branch?: ShortText;

  secretSetIds: PrebuildSecretSetIds;
  automaticBuilds: boolean;
  rebuildOnBaseImageChange: boolean;
}

@doc("Changes a configuration; every field it leaves out stays.")
model PrebuildConfigurationPatch {
  branch?: ShortText;
  secretSetIds?: PrebuildSecretSetIds;
  automaticBuilds?: boolean;
  rebuildOnBaseImageChange?: boolean;
}

model PrebuildConfigurationPath {
  @path prebuildConfigurationId: EntityId;
}

model PrebuildConfigurationListQuery is ListQuery<TimestampListOrder> {
  @doc("Keep only the configuration of this repository: an empty page or one item. A GitHub repository, such as https://github.com/acme/app.git or acme/app.")
  @query
  repository?: RepositoryUrl;
}

model PrebuildConfigurationPage is ListPage<PrebuildConfiguration>;

enum PrebuildConfigurationState {
  @doc("The first build has not succeeded yet. Sessions boot the plain base image.")
  Pending: "Pending",

  @doc("Tumpel builds, and sessions boot the newest prebuild.")
  Active: "Active",

  @doc("Tumpel neither builds nor boots a prebuild. It keeps the newest one.")
  Inactive: "Inactive",

  @doc("A build failed, the config broke or was removed, the cache key went missing, or a boot found the base image gone. A new session is refused PrebuildFailing.")
  Failing: "Failing",

  @doc("The failed builds in a row reached the tenant's failure limit. Automatic builds stop, and a new session is refused PrebuildFailed.")
  Failed: "Failed",
}

model PrebuildConfigurationPending {
  state: PrebuildConfigurationState.Pending;

  @doc("The first build, once the alarm started it.")
  prebuildId: EntityId | null;
}

model PrebuildConfigurationActive {
  state: PrebuildConfigurationState.Active;

  @doc("The newest successful prebuild, when one exists.")
  prebuildId: EntityId | null;
}

model PrebuildConfigurationInactive {
  state: PrebuildConfigurationState.Inactive;

  @doc("The kept prebuild, when one exists.")
  prebuildId: EntityId | null;
}

@doc("Why a configuration is Failing.")
enum PrebuildFailingReason {
  @doc("The newest build failed; its failure names the phase and the fix.")
  BuildFailed: "BuildFailed",

  @doc("A build would refuse the devcontainer config on the build branch; the detail names each blocker.")
  ConfigInvalid: "ConfigInvalid",

  @doc("The build branch holds no devcontainer config.")
  ConfigRemoved: "ConfigRemoved",

  @doc("The devcontainer config on the build branch sets no customizations.tumpel.prebuild.cacheKey.")
  CacheKeyMissing: "CacheKeyMissing",

  @doc("A box would boot the newest prebuild on a base image the tenant no longer keeps; the detail names the image.")
  BaseImageGone: "BaseImageGone",
}

model PrebuildConfigurationFailing {
  state: PrebuildConfigurationState.Failing;
  reason: PrebuildFailingReason;
  detail: Detail;

  @doc("The key of the failed build, when a key is available.")
  failedKey: PrebuildKey | null;

  @doc("Failed builds in a row, below the tenant's failure limit.")
  @minValue(0)
  failedBuilds: int32;
}

model PrebuildConfigurationFailed {
  state: PrebuildConfigurationState.Failed;
  detail: Detail;
  failedKey: PrebuildKey;

  @doc("Failed builds in a row: the tenant's failure limit when the run reached it.")
  @minValue(1)
  failedBuilds: int32;
}

@doc("A configuration's status, with the facts of its state. Anyone in the tenant reads it.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "state" })
union PrebuildConfigurationStatus {
  Pending: PrebuildConfigurationPending,
  Active: PrebuildConfigurationActive,
  Inactive: PrebuildConfigurationInactive,
  Failing: PrebuildConfigurationFailing,
  Failed: PrebuildConfigurationFailed,
}

@doc("The statuses an Owner sets.")
enum PrebuildConfigurationStatusChoice {
  @doc("Resets the failure run and builds the branch head, even when the key files have not changed.")
  Active: "Active",

  @doc("Stops the running build and starts no new ones. The newest prebuild stays.")
  Inactive: "Inactive",
}

model PrebuildConfigurationStatusSet {
  status: PrebuildConfigurationStatusChoice;
}

@doc("A tenant's prebuild limits. Each one reads the built-in default until an Owner changes it.")
model PrebuildSettings {
  @doc("Failed builds in a row that move a configuration to Failed.")
  @minValue(1)
  failureLimit: int32;

  @doc("Newest base images Tumpel keeps for the tenant's prebuilds. A lower value takes effect at the next release.")
  @minValue(1)
  keptBaseImages: int32;

  @doc("Secret sets one configuration can attach.")
  @minValue(0)
  maxSecretSets: int32;
}

@doc("Changes a tenant's prebuild limits; every limit it leaves out stays.")
model PrebuildSettingsPatch {
  @minValue(1) failureLimit?: int32;
  @minValue(1) keptBaseImages?: int32;
  @minValue(0) maxSecretSets?: int32;
}

@doc("""
  A repository's dependencies installed once by a setup turn on one of the tenant's online Amd64
  hosts and stored as one layer: the host's capture of the box. Its configuration owns it, and a
  newer successful prebuild of the configuration deletes it. A prebuild exists only once the tenant
  alarm starts its setup turn.
  """)
model Prebuild {
  @key prebuildId: EntityId;
  tenantId: EntityId;
  prebuildConfigurationId: EntityId;

  @doc("The repository as https://github.com/<owner>/<name> in lower case.")
  repository: RepositoryUrl;

  @doc("The build branch the key was read on.")
  branch: ShortText;

  @doc("The commit the key was read at and the setup turn ran on.")
  headSha: ShortText;

  key: PrebuildKey;
  status: PrebuildStatus;
  startedBy: PrebuildStartedBy;
  startedAt: offsetDateTime;

  @doc("The transcript of the prebuild's turn: the output of the repository's setup step.")
  logUrl: HttpUrl;

  createdAt: int64;
  updatedAt: int64;
}

@doc("Why a prebuild ended Failed. Exists only for a prebuild in state Failed; the prebuild's status holds when.")
model PrebuildFailure {
  @key prebuildId: EntityId;
  tenantId: EntityId;
  phase: PrebuildFailurePhase;

  @doc("What failed, with what the turn reported.")
  detail: Detail;

  @doc("What fixes it.")
  fix: Detail;

  createdAt: int64;
}

model PrebuildPath {
  @path prebuildId: EntityId;
}

model PrebuildListQuery is ListQuery<TimestampListOrder> {
  @doc("A GitHub repository, such as https://github.com/acme/app.git or acme/app. Leave it out to list every prebuild of the tenant.")
  @query
  repository?: RepositoryUrl;

  @doc("Keep only the prebuilds in this state.")
  @query
  state?: PrebuildState;
}

model PrebuildPage is ListPage<Prebuild>;

@doc("Where the devcontainer.json a preview reads came from.")
enum PrebuildPreviewSource {
  @doc("The repository's .devcontainer/devcontainer.json or .devcontainer.json on the previewed branch.")
  RepositoryFile: "RepositoryFile",

  @doc("The text the request supplied, read as the repository's .devcontainer/devcontainer.json.")
  Supplied: "Supplied",
}

@doc("Previews the repository's own devcontainer.json.")
model PrebuildPreviewOfRepository {
  source: PrebuildPreviewSource.RepositoryFile;

  @doc("A GitHub repository, such as https://github.com/acme/app.git or acme/app.")
  repository: RepositoryUrl;

  @doc("The branch the preview reads. Left out, the repository's default branch.")
  branch?: ShortText;
}

@doc("Previews a supplied devcontainer.json as if the repository held it.")
model PrebuildPreviewOfSupplied {
  source: PrebuildPreviewSource.Supplied;

  @doc("A GitHub repository, such as https://github.com/acme/app.git or acme/app.")
  repository: RepositoryUrl;

  @doc("The branch whose files the key reads. Left out, the repository's default branch.")
  branch?: ShortText;

  @doc("The devcontainer.json text, JSON with comments.")
  @maxLength(65536)
  devcontainer: string;
}

@doc("What a preview reads: the repository's devcontainer.json, or a supplied one.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "source" })
union PrebuildPreviewRequest {
  RepositoryFile: PrebuildPreviewOfRepository,
  Supplied: PrebuildPreviewOfSupplied,
}

@doc("A devcontainer.json lifecycle command a prebuild runs.")
enum PrebuildLifecycleCommand {
  @doc("onCreateCommand, run by the build.")
  OnCreateCommand: "OnCreateCommand",

  @doc("updateContentCommand, run by the build.")
  UpdateContentCommand: "UpdateContentCommand",

  @doc("postCreateCommand, run by the build.")
  PostCreateCommand: "PostCreateCommand",

  @doc("postStartCommand, run on a session's first turn in a box restored from the prebuild.")
  PostStartCommand: "PostStartCommand",
}

@doc("One command a prebuild runs.")
model PrebuildPreviewCommand {
  lifecycle: PrebuildLifecycleCommand;

  @doc("The command's name in the file: the lifecycle field, or <field>.<key> for an entry of an object-form command.")
  label: ShortText;

  @doc("The program and its arguments; a string command runs as /bin/sh -c <command>.")
  @maxItems(256) argv: Detail[];
}

@doc("What a preview finds wrong with a config.")
enum PrebuildFindingCode {
  @doc("The file is not JSON with comments, not an object, or a field holds the wrong type.")
  DevcontainerInvalid: "DevcontainerInvalid",

  @doc("The file names image, build, dockerFile or dockerComposeFile; a prebuild builds on the tumpel guest image.")
  PrebuildImageUnsupported: "PrebuildImageUnsupported",

  @doc("The file names features.")
  PrebuildFeaturesUnsupported: "PrebuildFeaturesUnsupported",

  @doc("rust-toolchain.toml, .nvmrc or .python-version pins another version than the guest image carries.")
  ToolchainMismatch: "ToolchainMismatch",
}

@doc("One problem a build would hit, worded as the build words it.")
model PrebuildFinding {
  code: PrebuildFindingCode;

  @doc("The field or file the finding is about.")
  field: ShortText;

  detail: Detail;
  fix: Detail;
}

@doc("What a prebuild of the repository would run, read without starting one.")
model PrebuildPreview {
  @doc("The repository as https://github.com/<owner>/<name> in lower case.")
  repository: RepositoryUrl;

  @doc("The branch the preview read: the requested one, or the repository's default branch, which onboarding proposes as the build branch.")
  branch: ShortText;

  configSource: PrebuildPreviewSource;

  @doc("Every command in run order: onCreateCommand, updateContentCommand, postCreateCommand, then postStartCommand; the entries of one object-form command run at once.")
  @maxItems(100) commands: PrebuildPreviewCommand[];

  @doc("The containerEnv the commands run with, as the file writes it.")
  @TypeSpec.JsonSchema.maxProperties(256) containerEnv: Record<Detail>;

  @doc("The input digest a prebuild would record now, over the key files at the branch head; a supplied config's cacheKey picks them.")
  inputDigest: Sha256Digest;

  @doc("What a build would refuse or fail on; empty when the config is ready to build.")
  @maxItems(100) findings: PrebuildFinding[];

  @doc("The paths cacheKey.files matches at the branch head, in byte order. Empty when the config sets no cacheKey or no tracked file matches.")
  @maxItems(10000) keyFiles: RepositoryPath[];
}
