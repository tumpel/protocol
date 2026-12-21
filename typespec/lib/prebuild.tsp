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

  @doc("The layer is stored; a session of the repository on the same guest image restores it on its first turn instead of cloning and installing.")
  Done: "Done",

  @doc("The prebuild stopped in one phase; its failure names the phase and the fix.")
  Failed: "Failed",
}

@doc("Where the commands a prebuild runs came from.")
enum PrebuildConfigSource {
  @doc("The repository's .devcontainer/devcontainer.json or .devcontainer.json.")
  RepositoryFile: "RepositoryFile",

  @doc("The repository held neither file, so the build ran the default config: npm ci when the root held package-lock.json or npm-shrinkwrap.json. A start refuses such a repository now, so only a stored prebuild carries Default; pick a template to replace it.")
  Default: "Default",
}

@doc("The phase a Failed prebuild stopped in. A start the control plane refuses stores no prebuild.")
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

@doc("A session's key missed at first placement, and its setup turn built this prebuild.")
model PrebuildSessionMiss {
  kind: "SessionMiss";
  sessionId: EntityId;
  turnId: EntityId;
}

@doc("A push to the default branch of a repository with primeOnPush found its key missing.")
model PrebuildPush {
  kind: "Push";
  deliveryId: TriggerDeliveryId;
}

@doc("Who or what started a prebuild. A prebuild stored before the start was recorded reads as Person.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union PrebuildStartedBy {
  Person: PersonOrigin,
  SessionMiss: PrebuildSessionMiss,
  Push: PrebuildPush,
}

@doc("""
  A glob over tracked file paths from the repository root, case-sensitive. * and ? match within one
  path segment, ** across segments, and a leading ! removes files earlier patterns matched.
  """)
@pattern("^!?[^\\s]+$")
@maxLength(200)
scalar CacheKeyPattern extends string;

@doc("The files whose contents form a prebuild's key, besides the devcontainer config file, which always counts.")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
@TypeSpec.JsonSchema.extension("additionalProperties", false)
model PrebuildCacheKey {
  @minItems(1) @maxItems(50) files: CacheKeyPattern[];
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
  A repository the tenant onboarded as a prebuild repository. A session start, a push to its
  default branch with primeOnPush, and a manual start build its prebuild when the key misses. Its
  id is a UUID v5 of the canonical repository URL.
  """)
model PrebuildRepository {
  @key @visibility(Lifecycle.Read) prebuildRepositoryId: EntityId;

  @doc("The repository as https://github.com/<owner>/<name> in lower case, whatever form the create named it in.")
  @visibility(Lifecycle.Read, Lifecycle.Create)
  repository: RepositoryUrl;

  @doc("The secret sets every setup turn of the repository holds, in the order the turn reads them.")
  secretSetIds: PrebuildSecretSetIds;

  @doc("A push to the default branch builds the prebuild for its commit when its key misses.")
  primeOnPush: boolean;

  @doc("The Owner who onboarded the repository.")
  @visibility(Lifecycle.Read)
  principalId: EntityId;

  @visibility(Lifecycle.Read) onboardedAt: offsetDateTime;
  @visibility(Lifecycle.Read) createdAt: int64;
  @visibility(Lifecycle.Read) updatedAt: int64;
}

@doc("An onboarding's secret sets, named so a patch tells an empty list, which clears them, from a left-out one.")
@maxItems(100)
model PrebuildSecretSetIds is EntityId[];

model PrebuildRepositoryCreate is Create<PrebuildRepository>;

model PrebuildRepositoryPatch is OptionalProperties<Update<PrebuildRepository>>;

model PrebuildRepositoryPath {
  @path prebuildRepositoryId: EntityId;
}

model PrebuildRepositoryListQuery is ListQuery<TimestampListOrder>;

model PrebuildRepositoryPage is ListPage<PrebuildRepository>;

@doc("""
  A repository's dependencies installed once by a setup turn on one of the tenant's online Amd64
  hosts and stored as one layer: the host's capture of the box. The repository, the input digest
  and the base image digest are its key: every commit with the same key files, built on the same
  base image, shares one prebuild. A prebuild exists only once its setup turn is offered to a host.
  """)
model Prebuild {
  @key prebuildId: EntityId;
  tenantId: EntityId;

  @doc("Deprecated, and sent only so released clients, which require it, still read the prebuild. A prebuild stored before setup turns ran on the current release's base image carries its persona, and a newer prebuild carries `none`. A reader ignores it.")
  personaId: EntityId;

  @doc("The repository as https://github.com/<owner>/<name> in lower case, whatever form the start named it in.")
  repository: RepositoryUrl;

  @doc("The commit the key was read at and the setup turn ran on. A service that does not record it yet leaves it out, so a reader treats it as unknown.")
  headSha?: ShortText;

  @doc("""
    The sha256 over the key files at headSha: the chosen devcontainer config file plus the tracked
    blobs that customizations.tumpel.prebuild.cacheKey.files matches. For each key file, in byte
    order of its path, one line `<path>` NUL `<git blob sha of the file>` LF; the digest is the
    sha256 of those lines.
    """)
  inputDigest: Sha256Digest;

  @doc("""
    The digest of the Amd64 base image the layer is built on, from the release that was current when
    the key was read. A layer is a diff against its base image, so a release with a new base image
    gives a new key. Prebuilds build on Amd64 until the release carries Arm64 images.
    """)
  guestImageDigest: Sha256Digest;

  configSource: PrebuildConfigSource;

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

@doc("Starts a prebuild of a repository's default branch.")
model PrebuildStart {
  @doc("A GitHub repository, such as https://github.com/acme/app.git or acme/app.")
  repository: RepositoryUrl;

  @doc("Deprecated and ignored: a build runs on the current release's base image with the onboarding's secret sets. A service that predates this still requires it.")
  personaId?: EntityId;

  @doc("Deprecated. A held key returns its live or building prebuild whatever this says; a missing or failed key builds without it.")
  rebuild?: boolean;
}

model PrebuildListQuery is ListQuery<TimestampListOrder> {
  @doc("A GitHub repository, in any form a start accepts. Leave it out to list every prebuild of the tenant.")
  @query
  repository?: RepositoryUrl;

  @doc("Deprecated. Keep only the prebuilds stored with this persona.")
  @query
  personaId?: EntityId;

  @doc("Keep only the prebuilds in this state.")
  @query
  state?: PrebuildState;
}

model PrebuildLatestListQuery is ListQuery<TimestampListOrder> {
  @doc("Deprecated. Keep only the prebuilds stored with this persona.")
  @query
  personaId?: EntityId;

  @doc("Keep only the prebuilds in this state.")
  @query
  state?: PrebuildState;
}

model PrebuildPage is ListPage<Prebuild>;

@doc("Where the devcontainer.json a preview reads came from.")
enum PrebuildPreviewSource {
  @doc("The repository's .devcontainer/devcontainer.json or .devcontainer.json on its default branch.")
  RepositoryFile: "RepositoryFile",

  @doc("The text the request supplied, read as the repository's .devcontainer/devcontainer.json.")
  Supplied: "Supplied",
}

@doc("Previews the repository's own devcontainer.json.")
model PrebuildPreviewOfRepository {
  source: PrebuildPreviewSource.RepositoryFile;

  @doc("A GitHub repository, such as https://github.com/acme/app.git or acme/app.")
  repository: RepositoryUrl;

  @doc("Deprecated and ignored: a preview compares with the current release's base image. A service that predates this still requires it.")
  personaId?: EntityId;
}

@doc("Previews a supplied devcontainer.json as if the repository held it.")
model PrebuildPreviewOfSupplied {
  source: PrebuildPreviewSource.Supplied;

  @doc("A GitHub repository, such as https://github.com/acme/app.git or acme/app.")
  repository: RepositoryUrl;

  @doc("Deprecated and ignored: a preview compares with the current release's base image. A service that predates this still requires it.")
  personaId?: EntityId;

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

  configSource: PrebuildPreviewSource;

  @doc("Every command in run order: onCreateCommand, updateContentCommand, postCreateCommand, then postStartCommand; the entries of one object-form command run at once.")
  @maxItems(100) commands: PrebuildPreviewCommand[];

  @doc("The containerEnv the commands run with, as the file writes it.")
  @TypeSpec.JsonSchema.maxProperties(256) containerEnv: Record<Detail>;

  @doc("The input digest a start would record now, over the default branch's files; a supplied config counts as .devcontainer/devcontainer.json.")
  inputDigest: Sha256Digest;

  @doc("What a build would refuse or fail on; empty when the config is ready to build.")
  @maxItems(100) findings: PrebuildFinding[];

  @doc("The paths the key covers at the commit, in byte order. A present list is never empty, because the config file is always one. A service that does not list them yet leaves it out, and a reader treats an omitted list as unknown.")
  @minItems(1) @maxItems(10000) keyFiles?: RepositoryPath[];
}
