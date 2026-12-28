import "@typespec/http";
import "@typespec/openapi3";
import "./lib/channel.tsp";
import "./lib/models.tsp";
import "./lib/operations.tsp";
import "./lib/release.tsp";
import "./lib/tenant-api.tsp";

using TypeSpec.Http;

@service(#{ title: "tumpel supervisor API" })
namespace SupervisorApi;

@doc("The 101 Switching Protocols response that upgrades the connection to a host WebSocket.")
model ChannelUpgrade {
  @statusCode statusCode: 101;
}

@doc("Refusal codes of signed host requests on the supervisor API.")
enum HostProblemCode {
  ...Tumpel.ProblemCode,

  @doc("The host request's Ed25519 signature does not verify against the host's stored public key. Status 401.")
  BadSignature: "BadSignature",

  @doc("The host request's Tumpel-Signed-At header is more than 5 minutes from the server's clock. Sync the host's clock and retry. Status 401.")
  ClockSkew: "ClockSkew",
}

@doc("Every refusal of a signed host request: what failed and what fixes it.")
model HostProblem {
  code: HostProblemCode;
  title: Tumpel.Summary;
  detail: Tumpel.Detail;
  fix: Tumpel.Detail;
}

@error
model HostProblemResponse {
  @statusCode statusCode: 400 | 401 | 403 | 404 | 409 | 410 | 413 | 422 | 429 | 500 | 502 | 503;
  @body body: HostProblem;
}

@doc("""
  Every signed request of a host carries both headers. `signature` is the base64 Ed25519 signature
  by the host's key over these parts, with one 0x00 byte between them: `tumpel-host-request-v1`,
  the upper-case HTTP method, the request path, `signedAt` as sent, and the lower-case hex SHA-256
  of the request body bytes. `signedAt` must stay within 5 minutes of the server's clock. The
  server refuses a bad signature with 401 BadSignature, a timestamp outside the 5-minute window
  with 401 ClockSkew, and a revoked host with 403 HostRevoked.
  """)
model SignedByHost {
  @header("Tumpel-Signed-At")
  signedAt: offsetDateTime;

  @header("Tumpel-Signature")
  @minLength(1)
  signature: Tumpel.Token;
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

    @doc("""
      Reports the host's state and returns what the control plane expects of the host. The host
      sends one at start and every 10 seconds after that. The server answers 422 InvalidRequest
      when the report fails validation, 401 BadSignature on a bad signature, 401 ClockSkew when
      `Tumpel-Signed-At` is more than 5 minutes off, and 403 HostRevoked for a revoked host.
      """)
    @route("/{hostId}/heartbeat")
    @useAuth(NoAuth)
    @post
    heartbeat(
      ...Tumpel.HostPath,
      ...SignedByHost,
      @body body: Tumpel.Channel.HostReport,
    ): Tumpel.Channel.HostStanding | HostProblemResponse;

    @doc("""
      Stores one host message and returns any follow-up control message in `reply`. The host keeps
      a message on disk until this request answers 200 and sends the next message of the same
      session after that; sessions do not wait for each other. Repeating a message changes nothing
      and returns the same answer. On 422 InvalidRequest the host drops the message and logs it. On
      403 HostRevoked or 401 BadSignature the host stops. On any other failure, including 401
      ClockSkew, the host retries with a growing, random delay.
      """)
    @route("/{hostId}/messages")
    @useAuth(NoAuth)
    @post
    message(
      ...Tumpel.HostPath,
      ...SignedByHost,
      @body body: Tumpel.Channel.HostMessage,
    ): Tumpel.Channel.MessageStored | HostProblemResponse;

    @doc("""
      Opens the orders-only WebSocket for an enrolled host on channel 65 and later. The host sends
      `Upgrade: websocket` with `SignedByHost` headers. Only `Order` travels down, and only
      `OrderTaken`, `LineTurns` and `OrderRefused` travel up. The server refuses a bad signature
      with 401 BadSignature, a timestamp more than 5 minutes off with 401 ClockSkew, and a revoked
      host with 403 HostRevoked.
      """)
    @route("/{hostId}/orders")
    @useAuth(NoAuth)
    @get
    orders(...Tumpel.HostPath, ...SignedByHost): ChannelUpgrade | HostProblemResponse;
  }

  @route("/releases")
  interface Releases {
    current is Tumpel.V1.Releases.current;
  }
}
