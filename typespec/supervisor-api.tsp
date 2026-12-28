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
    enrol is Tumpel.V1.Hosts.enrol;

    @doc("Opens the host channel WebSocket for an enrolled host. The host sends Upgrade: websocket and authenticates on the channel with Challenge and Hello.")
    @route("/{hostId}/channel")
    @useAuth(NoAuth)
    @get
    channel(...Tumpel.HostPath): ChannelUpgrade | Tumpel.ProblemResponse;
  }

  @route("/releases")
  interface Releases {
    current is Tumpel.V1.Releases.current;
  }
}
