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

@doc("A session's first box found no Done prebuild of its repository on the current base image.")
model PrebuildSessionMiss {
  kind: "SessionMiss";
  sessionId: EntityId;
}

@doc("A release changed the base image, and a session had started from the repository's newest Done prebuild.")
model PrebuildBaseImageRelease {
  kind: "BaseImageRelease";
  @minLength(1) releaseVersion: ShortText;
  supersededPrebuildId: EntityId;
}

@doc("Who or what started a prebuild.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union PrebuildStartedBy {
  Person: PersonOrigin,
  SessionMiss: PrebuildSessionMiss,
  BaseImageRelease: PrebuildBaseImageRelease,
}

@doc("""
  A repository's dependencies installed once by a turn on one of the tenant's online Amd64 hosts,
  as a turn of a session the session list leaves out, and stored as one layer: the host's snapshot
  of the box. The repository, the input digest and the guest image digest are its key: every commit
  with the same devcontainer files and lockfiles, built on the same guest image, shares one
  prebuild. A prebuild exists only once its turn is offered to a host.
  """)
model Prebuild {
  @key prebuildId: EntityId;
  tenantId: EntityId;

  @doc("The persona whose secret set's GITHUB_TOKEN read the inputs when the tenant has no GitHub App installation for the repository, and whose harness version picks the guest image.")
  personaId: EntityId;

  @doc("The repository as https://github.com/<owner>/<name> in lower case, whatever form the start named it in.")
  repository: RepositoryUrl;

  @doc("""
    The sha256 over the repository's devcontainer files and lockfiles on its default branch: every
    file under .devcontainer/, the file .devcontainer.json, and these lockfiles at the repository
    root: package-lock.json, npm-shrinkwrap.json, yarn.lock, pnpm-lock.yaml, bun.lock, bun.lockb,
    Cargo.lock, go.sum, uv.lock, poetry.lock, Pipfile.lock, Gemfile.lock, composer.lock, mix.lock,
    pubspec.lock and flake.lock, and the manifest the default config reads: package.json. For each
    file present, in byte order of its path, one line
    `<path>` NUL `<git blob sha of the file>` LF; the digest is the sha256 of those lines.
    """)
  inputDigest: Sha256Digest;

  @doc("""
    The digest of the guest image the layer is built on: the current release's image of the
    persona's harness version for Amd64. A layer is a diff against its image, so a new image needs
    a new prebuild. Prebuilds build on Amd64 until the release carries Arm64 images.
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

  @doc("The persona whose secret set's GITHUB_TOKEN reads the repository when the tenant's GitHub App installation does not cover it, and whose harness version picks the guest image.")
  personaId: EntityId;

  @doc("Start a job even when a prebuild with the same key is stored or running; false when left out.")
  rebuild?: boolean;
}

model PrebuildListQuery is ListQuery<TimestampListOrder> {
  @doc("A GitHub repository, in any form a start accepts. Leave it out to list every prebuild of the tenant.")
  @query
  repository?: RepositoryUrl;

  @doc("Keep only the prebuilds of this persona.")
  @query
  personaId?: EntityId;

  @doc("Keep only the prebuilds in this state.")
  @query
  state?: PrebuildState;
}

model PrebuildLatestListQuery is ListQuery<TimestampListOrder> {
  @doc("Keep only the prebuilds of this persona.")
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

  @doc("The persona whose secret set's GITHUB_TOKEN reads the repository when the tenant's GitHub App installation does not cover it, and whose harness version picks the guest image.")
  personaId: EntityId;
}

@doc("Previews a supplied devcontainer.json as if the repository held it.")
model PrebuildPreviewOfSupplied {
  source: PrebuildPreviewSource.Supplied;

  @doc("A GitHub repository, such as https://github.com/acme/app.git or acme/app.")
  repository: RepositoryUrl;

  @doc("The persona whose secret set's GITHUB_TOKEN reads the repository when the tenant's GitHub App installation does not cover it, and whose harness version picks the guest image.")
  personaId: EntityId;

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
}
