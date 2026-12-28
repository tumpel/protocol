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
      sends one at start and every 10 seconds after that. The control plane records each host's
      latest `sentAt` and treats a report whose `sentAt` is at or before it as duplicate or stale:
      it drops its telemetry, leaves the two-report BoxLost and HostDropped checks unchanged, and
      returns the host's current HostStanding without changing state. The server answers 422
      InvalidRequest when the report fails validation, 401 BadSignature on a bad signature, 401
      ClockSkew when `Tumpel-Signed-At` is more than 5 minutes off, and 403 HostRevoked for a
      revoked host.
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
      session after that; sessions do not wait for each other. Repeating an already stored message
      does not reapply its stored effect. A repeated TurnReady follows the TurnReady rule: while
      the first turn still reads Running, `reply` carries its TurnGo with the same `joinedTurnIds`
      and fresh credentials and links, and once the turn has ended or is unknown, `reply` carries
      TurnNotWanted. Other repeated messages return the current follow-up `reply`, with fresh
      download or upload links where applicable. On 422 InvalidRequest the host drops the message
      and logs it. On 403 HostRevoked or 401 BadSignature the host stops. On any other failure,
      including 401 ClockSkew or a transport error, the host retries with a growing, random delay
      up to 10 tries in a row; when the 10 tries run out, the host keeps the unstored message on
      disk and resumes sending it after the next successful heartbeat.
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
      `OrderTaken`, `LineTurns` and `OrderRefused` travel up. The host's orders object records the
      latest accepted `signedAt` and refuses an upgrade whose `signedAt` is at or before it with
      401 ClockSkew, so a replayed upgrade request cannot replace a live orders connection. The
      server refuses a bad signature with 401 BadSignature, a timestamp more than 5 minutes off
      with 401 ClockSkew, and a revoked host with 403 HostRevoked.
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
