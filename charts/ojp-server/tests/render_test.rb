require "json"
require "open3"
require "tempfile"
require "yaml"

chart = File.expand_path("..", __dir__)

def render(chart, values = nil)
  args = ["helm", "template", "test", chart]
  args += ["--values", values] if values
  output, status = Open3.capture2e(*args)
  raise "helm template failed:\n#{output}" unless status.success?

  output.split(/^---[ \t]*\r?$/).filter_map { |document| YAML.safe_load(document) }
end

def resource(resources, kind)
  resources.find { |item| item["kind"] == kind } || raise("Missing #{kind}")
end

defaults = render(chart)
data = resource(defaults, "ConfigMap").fetch("data")
raise "Telemetry compatibility variables differ" unless
  data["OJP_TELEMETRY_ENABLED"] == "true" && data["OJP_OPENTELEMETRY_ENABLED"] == "true"
raise "Unset optional setting was rendered" if data.key?("OJP_TRACING_ENABLED")

values = {
  "server" => {
    "virtualThreadsEnabled" => false, "maxConcurrentRequests" => 0,
    "opentelemetry" => { "enabled" => false, "grpcMetricsEnabled" => false },
    "tracing" => { "enabled" => false, "sampleRate" => 0 },
    "slowQuerySegregation" => { "classificationMode" => "ABSOLUTE_THRESHOLD", "slowQueryThresholdMs" => 0 },
    "admissionControl" => { "maxQueueDepth" => 0 },
    "sessionCleanup" => { "enabled" => false },
    "multinode" => { "poolRebalancingEnabled" => false },
    "lob" => { "keepUntilSessionEnd" => false },
    "resultset" => { "rowsPerBlock" => 42 },
    "statementCache" => { "maxSize" => 0 },
    "xaStatementCache" => { "enabled" => false },
    "sqlEnhancer" => { "enabled" => false, "schema" => { "refreshEnabled" => false } },
    "tls" => { "enabled" => true, "keystorePath" => "/etc/tls/server.p12" }
  },
  "envFrom" => [{ "secretRef" => { "name" => "passwords" } }],
  "extraVolumes" => [{ "name" => "tls", "secret" => { "secretName" => "files" } }],
  "extraVolumeMounts" => [{ "name" => "tls", "mountPath" => "/etc/tls", "readOnly" => true }]
}

Tempfile.create(["ojp-values", ".json"]) do |file|
  file.write(JSON.generate(values))
  file.flush
  resources = render(chart, file.path)
  data = resource(resources, "ConfigMap").fetch("data")
  expected = {
    "OJP_SERVER_VIRTUALTHREADS_ENABLED" => "false",
    "OJP_SERVER_MAXCONCURRENTREQUESTS" => "0",
    "OJP_TELEMETRY_ENABLED" => "false",
    "OJP_OPENTELEMETRY_ENABLED" => "false",
    "OJP_TELEMETRY_GRPC_METRICS_ENABLED" => "false",
    "OJP_TRACING_ENABLED" => "false",
    "OJP_TRACING_SAMPLERATE" => "0",
    "OJP_SERVER_SLOWQUERYSEGREGATION_CLASSIFICATIONMODE" => "ABSOLUTE_THRESHOLD",
    "OJP_SERVER_SLOWQUERYSEGREGATION_SLOWQUERYTHRESHOLDMS" => "0",
    "OJP_SERVER_ADMISSIONCONTROL_MAXQUEUEDEPTH" => "0",
    "OJP_SERVER_SESSIONCLEANUP_ENABLED" => "false",
    "OJP_SERVER_MULTINODE_POOLREBALANCING_ENABLED" => "false",
    "OJP_SERVER_LOB_KEEPUNTILSESSIONEND" => "false",
    "OJP_RESULTSET_ROWSPERBLOCK" => "42",
    "OJP_CONNECTION_POOL_STATEMENTCACHE_MAXSIZE" => "0",
    "OJP_XA_CONNECTION_POOL_STATEMENTCACHE_ENABLED" => "false",
    "OJP_SQL_ENHANCER_ENABLED" => "false",
    "OJP_SQL_ENHANCER_SCHEMA_REFRESH_ENABLED" => "false",
    "OJP_SERVER_TLS_ENABLED" => "true",
    "OJP_SERVER_TLS_KEYSTORE_PATH" => "/etc/tls/server.p12"
  }
  expected.each do |name, value|
    raise "#{name}: expected #{value.inspect}, got #{data[name].inspect}" unless data[name] == value
  end
  raise "TLS passwords must not be in the ConfigMap" if data.keys.any? { |key| key.match?(/TLS_.*PASSWORD/) }

  pod = resource(resources, "StatefulSet").fetch("spec").fetch("template").fetch("spec")
  container = pod.fetch("containers").first
  raise "Secret envFrom missing" unless container.fetch("envFrom").include?({ "secretRef" => { "name" => "passwords" } })
  raise "TLS mount missing" unless container.fetch("volumeMounts").include?(values["extraVolumeMounts"].first)
  raise "TLS volume missing" unless pod.fetch("volumes").include?(values["extraVolumes"].first)
end

puts "Helm rendering checks passed"
