import "@typespec/json-schema";
import "./models.tsp";
import "./operations.tsp";
import "./triggers.tsp";
import "./arbiters.tsp";

using TypeSpec.JsonSchema;

namespace Tumpel;

@doc("The name of an environment variable, such as ANTHROPIC_API_KEY.")
@pattern("^[A-Z_][A-Z0-9_]*$")
@maxLength(200)
scalar EnvironmentVariableName extends string;

@doc("Where a secret value comes from when the file is applied. The value itself is never in the file.")
@extension("additionalProperties", false)
model SecretValueSource {
  env: EnvironmentVariableName;
}

@extension("additionalProperties", false)
model ConfigSecretVariable {
  ...SecretVariableMember;
  valueFrom: SecretValueSource;
}

@extension("additionalProperties", false)
model ConfigApiKey {
  ...ApiKeyMember;
  valueFrom: SecretValueSource;
}

@doc("When a subscription token stops working: an offset date-time, or the environment variable that holds one when the file is read.")
union ConfigExpiry {
  offsetDateTime,
  SecretValueSource,
}

@extension("additionalProperties", false)
model ConfigSubscriptionToken {
  ...OmitProperties<SubscriptionTokenMember, "expiresAt">;
  expiresAt: ConfigExpiry;
  valueFrom: SecretValueSource;
}

@doc("One member of a secret set: its kind, name and provider, and the variable its value is read from.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union ConfigSecret {
  Variable: ConfigSecretVariable,
  ApiKey: ConfigApiKey,
  SubscriptionToken: ConfigSubscriptionToken,
}

@extension("additionalProperties", false)
model ConfigSecretSet {
  ...OmitProperties<SecretSetCreate, "secrets">;
  @maxItems(200) secrets: ConfigSecret[];
}

@doc("A path on the machine that applies the file, relative to the tenant config file.")
@minLength(1)
@maxLength(1000)
scalar LocalFilePath extends string;

@doc("""
  One persona file: `path` is where the harness reads it, relative to its home in the box, and
  `from` the local file whose bytes it holds. The config file never holds the bytes; apply reads
  them and uploads the files whose digest changed.
  """)
@extension("additionalProperties", false)
model ConfigPersonaFile {
  path: PersonaFilePath;
  from: LocalFilePath;
}

alias ConfigPersonaFields = {
  ...OmitProperties<PersonaCreate, "secretSetId" | "secretSetIds" | "connectorIds" | "toolIds" | "files" | "maxIdleSeconds">;

  @doc("The idle limit the persona stores, which takes no effect, as Persona defines. Left out, the persona stores no limit.")
  @minValue(1)
  @maxValue(MaxIdleSecondsCeiling)
  maxIdleSeconds?: int32;

  @doc("The connectors of the persona, by name. The tenant creates and connects them; config apply never writes a connector or its credential, and fails the plan on a name the tenant has no connector for.")
  @maxItems(100) connectorNames: DisplayName[];
  @maxItems(100) files: ConfigPersonaFile[];
};

@extension("additionalProperties", false)
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model ConfigPersonaWithSecretSetName {
  ...ConfigPersonaFields;
  secretSetName: DisplayName;
}

@extension("additionalProperties", false)
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model ConfigPersonaWithSecretSetNames {
  ...ConfigPersonaFields;
  @minItems(1) @maxItems(100) secretSetNames: DisplayName[];
}

@doc("A persona of the file. It names its harness, its secret sets by name in the same file, its connectors by the names the tenant gave them, and its files. Export writes secretSetNames. A legacy secretSetName fails the plan for a persona listing several sets.")
union ConfigPersona {
  ConfigPersonaWithSecretSetName,
  ConfigPersonaWithSecretSetNames,
}

@doc("A schedule source declared in a tenant config file. Pause state and last run stay operational on the tenant.")
@extension("additionalProperties", false)
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model ConfigScheduleTriggerSource {
  kind: "Schedule";
  when: ScheduleWhen;

  @doc("The repository every started session runs on.")
  repository: RepositoryUrl;
}

@doc("Where a config trigger's events come from: a GitHub repository event or an untargeted schedule.")
@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union ConfigTriggerSource {
  GitHub: GitHubTriggerSource,
  Schedule: ConfigScheduleTriggerSource,
}

@doc("A trigger of the file. It names its persona by the persona's name in the same file.")
@extension("additionalProperties", false)
model ConfigTrigger {
  ...OmitProperties<TriggerCreate, "personaId" | "sessionId" | "handover" | "source">;

  @doc("Config declares untargeted GitHub and Schedule triggers.")
  source: ConfigTriggerSource;

  personaName: DisplayName;

  @doc("Config never declares a trigger that targets a session, so a config trigger naming one is refused.")
  sessionId?: never;

  @doc("Config never declares a handover, so a config trigger with handover is refused.")
  handover?: never;
}

@doc("An arbiter of the file. It names its secret set by the set's name in the same file.")
@extension("additionalProperties", false)
model ConfigArbiter {
  ...OmitProperties<ArbiterCreate, "secretSetId">;
  secretSetName: DisplayName;
}

@extension("additionalProperties", false)
model ConfigCrewMember {
  ...OmitProperties<CrewMember, "personaId">;
  personaName: DisplayName;
}

@extension("additionalProperties", false)
model ConfigCrewArbiterPicker {
  kind: "Arbiter";
  arbiterName: DisplayName;
}

@discriminated(#{ envelope: "none", discriminatorPropertyName: "kind" })
union ConfigCrewPicker {
  Arbiter: ConfigCrewArbiterPicker,
  Foreman: CrewForemanPicker,
}

@doc("A crew of the file. It names its foreman, its members' personas and its arbiter by their names in the same file.")
@extension("additionalProperties", false)
model ConfigCrew {
  name: DisplayName;
  foremanPersonaName: DisplayName;
  @minItems(1) @maxItems(100) members: ConfigCrewMember[];
  picker: ConfigCrewPicker;
}

@@extension(HarnessPinCreate, "additionalProperties", false);
@@extension(SessionLifecycleTimeouts, "additionalProperties", false);
@@TypeSpec.OpenAPI.extension(SessionLifecycleTimeouts, "additionalProperties", false);

@doc("The labels of one enrolled host, named by the hostId `tumpel host list` prints.")
@extension("additionalProperties", false)
model ConfigHost {
  hostId: EntityId;
  ...HostLabels;
}

@doc("""
  A tenant's whole configuration, kept in one JSON file under version control. `tumpel config
  plan` and `apply` make the tenant match it: a persona or secret set the file leaves out is
  deleted, and an enrolled host the file leaves out loses its labels. Personas and secret sets are
  matched by name and hosts by hostId; a persona names its secret sets by name.
  """)
@jsonSchema
@extension("additionalProperties", false)
model TenantConfig {
  @doc("The address of a copy of this schema, so an editor validates the file.")
  `$schema`?: HttpUrl;

  @maxItems(1000) personas: ConfigPersona[];
  @maxItems(1000) secretSets: ConfigSecretSet[];
  @maxItems(1000) hosts: ConfigHost[];

  @doc("The tenant's harness pins, matched by harness; a pin the list leaves out is deleted. Left out, apply keeps the tenant's pins as they are.")
  @maxItems(1000) harnessPins?: HarnessPinCreate[];

  @doc("""
    The tenant's triggers, matched by name; a trigger the list leaves out is deleted. Left out,
    apply keeps the tenant's triggers as they are. Only an Owner applies a config that creates,
    changes or deletes a trigger.
    """)
  @maxItems(1000) triggers?: ConfigTrigger[];

  @doc("""
    The tenant's arbiters, matched by name; an arbiter the list leaves out is deleted. Left out,
    apply keeps the tenant's arbiters as they are.
    """)
  @maxItems(1000) arbiters?: ConfigArbiter[];

  @doc("The tenant's crews, matched by name; a crew the list leaves out is deleted. Left out, apply keeps the tenant's crews as they are.")
  @maxItems(1000) crews?: ConfigCrew[];

  @doc("The tenant's lifecycle timeouts. Left out, apply keeps the tenant's timeouts. Only an Owner applies a config that changes them.")
  sessionLifecycle?: SessionLifecycleTimeouts;
}

@doc("The value of one environment variable a secret of the config names in valueFrom, entered where the config is applied.")
model ConfigSecretValue {
  env: EnvironmentVariableName;
  value: SecretText;
}

@doc("The value of one environment variable a subscription token's expiresAt names, entered where the config is read.")
model ConfigExpiryValue {
  env: EnvironmentVariableName;
  expiresAt: offsetDateTime;
}

@doc("A persona file of the config named by its `from` path, with the media type, digest and size of its bytes.")
model ConfigFileDigest {
  from: LocalFilePath;
  mediaType: PersonaFileMediaType;
  digest: Sha256Digest;
  sizeBytes: PersonaFileSize;
}

model InlineConfigFile {
  source: PersonaFileSource.Inline;
  from: LocalFilePath;
  mediaType: PersonaFileMediaType;
  content: PersonaFileContent;
}

model StoredConfigFile {
  source: PersonaFileSource.Stored;
  ...ConfigFileDigest;
}

@doc("""
  The bytes of a persona file the config names in `from`: Inline (plain UTF-8 for a text media
  type, base64 for a binary one, up to PersonaFileLimit.InlineFileBytes before encoding), or
  Stored by the media type, digest and size of a file uploaded with Personas_uploadFile.
  """)
@discriminated(#{ envelope: "none", discriminatorPropertyName: "source" })
union ConfigFileWrite {
  Inline: InlineConfigFile,
  Stored: StoredConfigFile,
}

@doc("A tenant config to plan, with the digest of each persona file it names and the value of each expiry variable.")
model TenantConfigPlanRequest {
  config: TenantConfig;
  @maxItems(5000) files: ConfigFileDigest[];
  @maxItems(1000) expiryValues: ConfigExpiryValue[];

  @doc("""
    The environment variables apply will send in secretValues, by name and never with a value. An
    empty list keeps the stored values of every secret set the config keeps; any other list must
    name every variable the config names, and plans a Rewrite of every kept set.
    """)
  @maxItems(1000) secretValues: SecretValueSource[];
}

@doc("""
  A tenant config to apply, with what the file itself never holds: each persona file it names,
  the value of each environment variable its secret sets name, and the value of each expiry
  variable. An empty secretValues keeps the stored values of every secret set the config keeps,
  and refuses a set the plan creates or updates; any other secretValues must cover every variable
  the config names, and every kept set is written again with it.
  """)
model TenantConfigApply {
  config: TenantConfig;
  @maxItems(5000) files: ConfigFileWrite[];
  @maxItems(1000) secretValues: ConfigSecretValue[];
  @maxItems(1000) expiryValues: ConfigExpiryValue[];
}

enum ConfigChangeAction {
  Create: "Create",
  Update: "Update",
  Delete: "Delete",

  @doc("The secret set keeps its member names and gets its values written again, because every value it names was sent.")
  Rewrite: "Rewrite",
}

enum ConfigResource {
  Persona: "Persona",
  SecretSet: "SecretSet",
  HarnessPin: "HarnessPin",
  Host: "Host",
  Trigger: "Trigger",
  Arbiter: "Arbiter",
  Crew: "Crew",

  @doc("The tenant's lifecycle timeouts. A plan holds at most one SessionLifecycle Update.")
  SessionLifecycle: "SessionLifecycle",
}

@doc("One change of a plan: what it does to which persona, secret set, pin, host, trigger, arbiter, crew or the tenant's lifecycle timeouts, and the line tumpel config plan prints for it.")
model ConfigChange {
  action: ConfigChangeAction;
  resource: ConfigResource;

  @doc("The persona, secret set, trigger, arbiter or crew name, the harness of a pin, the hostId of a host, or SessionLifecycle for the tenant's lifecycle timeouts.")
  name: ShortText;

  description: Detail;
}

@doc("The changes that make the tenant match a config, in the order apply makes them.")
model ConfigPlan {
  @maxItems(5000) changes: ConfigChange[];
}
