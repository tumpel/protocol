import "@typespec/http";
import "@typespec/openapi3";
import "./lib/models.tsp";
import "./lib/operations.tsp";
import "./lib/release.tsp";
import "./lib/tenant-api.tsp";

using TypeSpec.Http;

@service(#{ title: "tumpel supervisor API" })
namespace SupervisorApi;

@doc("The 101 Switching Protocols response that upgrades the connection to the host channel WebSocket.")
model ChannelUpgrade {
  @statusCode statusCode: 101;
}

@route("/v1")
namespace V1 {
  @route("/hosts")
  interface Hosts {
    @doc("Enrols a host with a one-time enrolment token, which this spends.")
    @route("/enrol")
    @useAuth(NoAuth)
    @post
    enrol(@body body: Tumpel.HostEnrol): Tumpel.EnrolledHost | Tumpel.ProblemResponse;

    @doc("Opens the host channel WebSocket for an enrolled host. The host sends Upgrade: websocket and authenticates on the channel with Challenge and Hello.")
    @route("/{hostId}/channel")
    @useAuth(NoAuth)
    @get
    channel(...Tumpel.HostPath): ChannelUpgrade | Tumpel.ProblemResponse;
  }

  @route("/releases")
  interface Releases {
    @doc("Reads the current release: its version, commit, channel protocol version, supervisor binaries, CLI binaries and guest images.")
    @route("/current")
    @useAuth(NoAuth)
    @get
    current(): Tumpel.ReleaseManifest | Tumpel.ProblemResponse;
  }
}
