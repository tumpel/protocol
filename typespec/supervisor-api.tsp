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
  The sign-in of a host. Every signed request carries this header: the base64 Ed25519 signature by
  the host's key over these parts, with one 0x00 byte between them: `tumpel-host-request-v1`, the
  upper-case HTTP method, the request path, the `Tumpel-Signed-At` header as sent, and the
  lower-case hex SHA-256 of the request body bytes.
  The server refuses, in this order, an unknown host with 404 NotFound, a `Tumpel-Signed-At` that
  is missing or more than 5 minutes from the server's clock with 401 ClockSkew, a signature that is
  missing or does not verify with 401 BadSignature, and a revoked host with 403 HostRevoked. A host
  that is revoked while it finishes its work signs in until that work ends or its time is up. Too
  many requests get 429 RateLimited instead.
  Only 403 HostRevoked stops a host: it ends its boxes and deletes its key. After any other refusal
  of its sign-in a host never gives up. It signs again and tries again with a growing, random delay.
  """)
model HostSignature is ApiKeyAuth<ApiKeyLocation.header, "Tumpel-Signature">;

@doc("The header every signed request of a host carries next to its `HostSignature`.")
model SignedByHost {
  @doc("When the host signed this request, by its own clock. It must stay within 5 minutes of the server's clock.")
  @header("Tumpel-Signed-At")
  signedAt: offsetDateTime;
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
      when the report fails validation. On 403 HostRevoked the host stops. On any other refusal,
      including 401 BadSignature and 401 ClockSkew, or on no answer within 30 seconds, the host
      closes its orders connection, waits with a growing, random delay and starts again with a
      report, without end. When the refused report is the first one of a connection, the host also
      looks for a newer release before it waits, or on a 404 tries the host channel instead.
      """)
    @route("/{hostId}/heartbeat")
    @useAuth(HostSignature)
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
      message and logs it. On 403 HostRevoked the host stops. On any other answer, including
      401 BadSignature and 401 ClockSkew, or on none within 30 seconds, the host signs the message
      again and retries with a growing, random delay, 10 tries at most. After the last one it keeps
      the message on disk, closes its orders connection and opens a new one. Once that connection is
      open and a report is answered, it starts again with every message that waits. Only reports and
      the orders connection are tried without end.
      """)
    @route("/{hostId}/messages")
    @useAuth(HostSignature)
    @post
    message(
      ...Tumpel.HostPath,
      ...SignedByHost,
      @body body: Tumpel.Channel.HostMessage,
    ): Tumpel.Channel.MessageStored | Tumpel.Channel.MessageStoredWithReply | HostProblemResponse;

    @doc("""
      Opens the orders-only WebSocket for an enrolled host on channel 65 and later. The host sends
      `Upgrade: websocket` with its sign-in. Only `Order` travels down, and only `OrderTaken`,
      `LineTurns` and `OrderRefused` travel up. On any refusal, including 403 HostRevoked, the host
      looks for a newer release, waits with a growing, random delay and starts again with a report,
      without end. The answer to that report tells a revoked host to stop.
      """)
    @route("/{hostId}/orders")
    @useAuth(HostSignature)
    @get
    orders(...Tumpel.HostPath, ...SignedByHost): ChannelUpgrade | HostProblemResponse;
  }

  @route("/releases")
  interface Releases {
    current is Tumpel.V1.Releases.current;
  }
}
