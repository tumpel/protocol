import "./models.tsp";

namespace Tumpel;

@doc("""
  The CLI's sign-in, kept in an env file of TUMPEL_ENDPOINT and
  TUMPEL_TOKEN lines, readable by the user alone. An environment variable of the same name overrides
  its line. The token answers only the endpoint it was issued by.

  In a box with the built-in tumpel connector, TUMPEL_ENDPOINT names the session's API and
  TUMPEL_TOKEN_URL names the guest forwarder's loopback token route. Both stay fixed for the
  session. The CLI fetches the current turn's bearer from that route for each command. The route
  refuses when no turn runs. The bearer acts in its tenant and session and expires when the turn
  ends. The CLI refuses when both TUMPEL_TOKEN_URL and TUMPEL_TOKEN are set.
  Use tumpel secret-set set-member --stdin to write a value from the box.
  """)
model CliCredentials {
  endpoint: HttpUrl;
  @minLength(1) token: Token;
}

@doc("""
  A non-interactive client credential for the identity-aware proxy, read from the environment.
  Neither value is printed or stored.
  """)
model CliProofCredentials {
  @minLength(1) clientId: ShortText;
  @minLength(1) clientSecret: Token;
}
