import "@typespec/http";
import "@typespec/openapi3";
import "@kattebak/typespec-zod-emitter";
import "./lib/auth.tsp";
import "./lib/models.tsp";
import "./lib/operations.tsp";
import "./lib/channel.tsp";
import "./lib/cli.tsp";
import "./lib/supervisor.tsp";
import "./lib/config.tsp";
import "./lib/github.tsp";
import "./lib/release.tsp";
import "./lib/prebuild.tsp";
import "./lib/prebuild-template.tsp";
import "./lib/connection.tsp";
import "./lib/claude-setup.tsp";
import "./lib/openrouter.tsp";
import "./lib/connector.tsp";
import "./lib/events.tsp";
import "./lib/notifications.tsp";
import "./lib/subscriptions.tsp";
import "./lib/triggers.tsp";
import "./lib/tool.tsp";
import "./lib/arbiters.tsp";
import "./lib/tenant-api.tsp";

using TypeSpec.Http;

@service(#{ title: "tumpel" })
@useAuth(BearerAuth)
namespace Tumpel;
