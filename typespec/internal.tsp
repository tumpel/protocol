import "@typespec/openapi3";
import "@kattebak/typespec-zod-emitter";
import "./lib/tenant-api.tsp";
import "./lib/internal/clock.tsp";
import "./lib/internal/work.tsp";

namespace TumpelInternal;
