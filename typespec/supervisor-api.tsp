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
  ...OmitProperties<Tumpel.Problem, "code">;
}

@error
model HostProblemResponse {
  ...OmitProperties<Tumpel.ProblemResponse, "body">;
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
      Stores one host message and answers what the host does next, if anything. The host keeps a
      message on disk until this request answers 200 and sends the next message of the same session
      after that; sessions do not wait for each other. A repeated message stores nothing twice, and
      its answer is what the host does next at that moment, with fresh credentials and links.
      TurnReady states the answer to a repeated question. On 422 InvalidRequest the host drops the
      message and logs it. On 403 HostRevoked or 401 BadSignature the host stops. On any other
      answer, including 401 ClockSkew, or on none within 30 seconds, the host signs the message
      again and retries with a growing, random delay, 10 tries at most. After the last one it keeps
      the message on disk, closes its orders connection and opens a new one. Once that connection is
      open and a report is answered, it starts again with every message that waits. Only reports and
      the orders connection are tried without end.
      """)
    @route("/{hostId}/messages")
    @useAuth(NoAuth)
    @post
    message(
      ...Tumpel.HostPath,
      ...SignedByHost,
      @body body: Tumpel.Channel.HostMessage,
    ): Tumpel.Channel.MessageStored | Tumpel.Channel.MessageStoredWithReply | HostProblemResponse;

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
