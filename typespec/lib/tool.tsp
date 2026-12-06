import "@typespec/http";
import "./models.tsp";
import "./operations.tsp";

using TypeSpec.Http;

namespace Tumpel;

@doc("The tenant's tool, version, zip and persona limits.")
@TypeSpec.OpenAPI.extension("enum", #[
  ToolLimit.VersionBytes,
  ToolLimit.ToolsPerPersona,
  ToolLimit.UnpackedBytes,
  ToolLimit.EntriesPerVersion,
  ToolLimit.ToolsPerTenant,
  ToolLimit.VersionsPerTool,
])
enum ToolLimit {
  VersionBytes: 262144,
  ToolsPerPersona: 4,
  UnpackedBytes: 8388608,
  EntriesPerVersion: 1000,
  ToolsPerTenant: 100,
  VersionsPerTool: 100,
}

const ToolsPerPersona = 4;

@doc("A tool's name, unique in the tenant.")
@pattern("^[a-z0-9]+(-[a-z0-9]+)*$")
@maxLength(32)
scalar ToolName extends string;

@maxLength(200)
scalar ToolSummary extends string;

@minValue(1)
scalar ToolVersionNumber extends int32;

@doc("The zip size in bytes, at most ToolLimit.VersionBytes.")
@minValue(1)
@maxValue(262144)
scalar ToolVersionSize extends int64;

model ToolFields {
  @key @visibility(Lifecycle.Read) toolId: EntityId;
  @visibility(Lifecycle.Read, Lifecycle.Create) name: ToolName;
  summary: ToolSummary;
  @maxItems(20) labels: HostLabel[];
  @maxItems(20) tags: SessionTag[];

  @doc("Names the variables the tool requires. The tool inherits the harness environment.")
  @maxItems(20) variableNames: SecretName[];

  @visibility(Lifecycle.Read) updatedAt: int64;
}

model ToolNoActiveVersion {
  kind: "NoActiveVersion";
  ...ToolFields;
}

model ToolActiveVersion {
  kind: "ActiveVersion";
  ...ToolFields;
  toolVersion: ToolVersionNumber;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union Tool {
  NoActiveVersion: ToolNoActiveVersion,
  ActiveVersion: ToolActiveVersion,
}

@doc("The tenant's tools, up to ToolLimit.ToolsPerTenant.")
@maxItems(100)
model ToolList is Tool[];

model ToolVersionPending {
  kind: "Pending";
  toolVersion: ToolVersionNumber;
  uploadExpiresAt: offsetDateTime;
}

model ToolVersionReady {
  kind: "Ready";
  toolVersion: ToolVersionNumber;
  digest: Sha256Digest;
  sizeBytes: ToolVersionSize;
  downloadUrl: HttpUrl;
  downloadExpiresAt: offsetDateTime;
}

model ToolVersionRefused {
  kind: "Refused";
  toolVersion: ToolVersionNumber;
  @doc("The zip rule the version broke.")
  detail: Detail;
}

@doc("A pending version whose upload deadline has passed.")
model ToolVersionExpired {
  kind: "Expired";
  toolVersion: ToolVersionNumber;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union ToolVersion {
  Pending: ToolVersionPending,
  Ready: ToolVersionReady,
  Refused: ToolVersionRefused,
  Expired: ToolVersionExpired,
}

@doc("A tool's versions, up to ToolLimit.VersionsPerTool.")
@maxItems(100)
model ToolVersionList is ToolVersion[];

model ToolVersionCreate is PickProperties<ToolVersionReady, "digest" | "sizeBytes">;

model ToolCreate is Create<ToolFields> {
  ...ToolVersionCreate;
}

model ToolPatch is OptionalProperties<Update<ToolFields>> {
  toolVersion?: ToolVersionNumber;
}

@doc("The pending version and its presigned PUT, valid for 900 seconds. Send the declared content-length and the base64 SHA-256 digest as x-amz-checksum-sha256.")
model ToolVersionUpload {
  toolId: EntityId;
  ...ToolVersionPending;
  uploadUrl: HttpUrl;
}

model ToolPath {
  @path toolId: EntityId;
}

model ToolWritePath {
  ...ToolPath;
  @query updatedAt: int64;
}

model ToolListQuery {
  @doc("Keep only tools with every named label.")
  @query(#{ explode: true })
  @maxItems(20) label?: HostLabel[];

  @doc("Keep only tools with every named tag.")
  @query(#{ explode: true })
  @maxItems(20) tag?: SessionTag[];
}

namespace V1 {
  @route("/tools")
  interface Tools {
    @doc("Creates a tool and presigns the PUT of its first version. Refused Conflict when the tenant already has the name and LimitReached when it has reached ToolLimit.ToolsPerTenant.")
    @post
    create(@body body: ToolCreate): ToolVersionUpload | ProblemResponse;

    @doc("Lists the tenant's tools, filtered by label and tag.")
    @get
    list(...ToolListQuery): ToolList | ProblemResponse;

    @doc("Reads one tool.")
    @route("/{toolId}")
    @get
    get(...ToolPath): Tool | ProblemResponse;

    @doc("""
      Changes only the fields the patch names. Refused Conflict (409) when updatedAt differs from
      the stored value. Only a tenant Owner, including one calling with a turn token, can activate
      a version. Refused OwnerRequired (403) for a Member, NotFound (404) when the tool lacks that
      version and Conflict (409) when the version is Pending, Refused or Expired.
      """)
    @route("/{toolId}")
    @patch(#{ implicitOptionality: false })
    patch(...ToolWritePath, @body body: ToolPatch): Tool | ProblemResponse;

    @doc("Presigns the PUT of the next version. The first Ready version becomes active. Later Ready versions are activated through a tool patch. Refused LimitReached at ToolLimit.VersionsPerTool.")
    @route("/{toolId}/versions")
    @post
    createVersion(...ToolPath, @body body: ToolVersionCreate): ToolVersionUpload | ProblemResponse;

    @doc("Lists one tool's versions, newest first.")
    @route("/{toolId}/versions")
    @get
    listVersions(...ToolPath): ToolVersionList | ProblemResponse;
  }
}
