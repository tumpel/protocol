import "@typespec/http";

using TypeSpec.Http;

namespace Tumpel;

@doc("""
  A signed assertion of the browser user's identity, set by the identity-aware proxy in front of
  the control plane (Cloudflare Access in the first backend). It names an email, never a device.
  """)
model IdentityAssertion is ApiKeyAuth<ApiKeyLocation.header, "Cf-Access-Jwt-Assertion">;
