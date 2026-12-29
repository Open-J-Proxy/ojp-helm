# OJP Server Helm Chart

Deploy OJP Server using `ojp/ojp-server` Helm Charts.

## Architecture

The OJP Server Helm chart uses a **StatefulSet** deployment model with individual per-pod services, allowing each OJP instance to be individually addressable. By default, the chart creates:
- 3 replicas (configurable via `replicaCount`)
- A headless service for StatefulSet pod discovery
- Individual LoadBalancer services for each pod (e.g., `ojp-server-0`, `ojp-server-1`, `ojp-server-2`)

This architecture ensures stable network identities and allows direct access to specific OJP instances.

### Why Per-Pod Services?

Each OJP instance gets its own LoadBalancer service to enable:
- **Direct addressability**: Clients can connect to a specific OJP instance by its unique DNS name or external IP
- **Stable network identity**: Each pod has a predictable, persistent DNS name (e.g., `ojp-server-0.ojp-server.namespace.svc.cluster.local`)
- **Independent external access**: Each instance receives its own external IP address via LoadBalancer
- **Connection affinity**: Clients requiring persistent connections to the same instance can do so reliably

### DNS Names and Connectivity

**Internal (within cluster):**
- Pods accessible via StatefulSet DNS: `ojp-server-0.ojp-server.namespace.svc.cluster.local`
- Individual pods: `ojp-server-{0,1,2}.ojp-server.namespace.svc.cluster.local`

**External (outside cluster):**
- LoadBalancer services: `ojp-server-0`, `ojp-server-1`, `ojp-server-2` (each gets an external IP)
- Access via: `<external-ip>:1059`

**Ports:**
- **Port 1059**: Main OJP server port - clients connect here for OJP functionality
- **Port 9090**: Prometheus metrics port - for monitoring/observability only

**Note:** LoadBalancer is the default service type for cloud environments (AWS, GCP, Azure). For on-premise deployments, use `NodePort` instead by setting `service.perPodService.type: NodePort`.

## Usage
Install OJP Server
```console
# Add the OJP Helm repository
helm repo add ojp https://Open-J-Proxy.github.io/ojp-helm

# Update the Helm repository
helm repo update

# Install the OJP Server chart
helm install ojp-server ojp/ojp-server \
    --namespace=ojp --create-namespace
```

Uninstall OJP Server
```console
helm uninstall ojp-server --namespace ojp
```

## Configuration

### Deployment Parameters
| Name                       | Description                                    | Value                  |
| -------------------------- | ---------------------------------------------- | ---------------------- |
| `replicaCount`           | Number of OJP Server replicas                 | `3`                    |
| `autoscaling.enabled`    | Enable autoscaling (overrides replicaCount, disables per-pod services) | `false` |

### Service Parameters
| Name                       | Description                                    | Value                  |
| -------------------------- | ---------------------------------------------- | ---------------------- |
| `service.type`           | Service type (always ClusterIP for headless service) | `ClusterIP`    |
| `service.port`           | OJP Server service port (main application port for client connections) | `1059`     |
| `service.perPodService.enabled` | Enable individual per-pod services (disabled when autoscaling is enabled) | `true` |
| `service.perPodService.type` | Type for per-pod services - LoadBalancer (cloud) or NodePort (on-premise) | `LoadBalancer` |

### App parameters
| Name                       | Description                                    | Value                  |
| -------------------------- | ---------------------------------------------- | ---------------------- |
| `server.port`            | OJP Server Port (main application port for client connections) | `1059`     |
| `server.prometheusPort`  | OJP Server Prometheus Port (metrics only, not for client connections) | `9159` |
| `server.virtualThreads.enabled` | Enable Java virtual threads for request handling | `false` |
| `server.threadPoolSize`  | OJP Server Thread Pool Size                   | `200`                  |
| `server.maxRequestSize`  | OJP Server Max Request Size                   | `4194304`              |
| `server.connectionIdleTimeout` | OJP Server Connection Idle Timeout | `30000`               |
| `server.maxConcurrentRequests` | Global hard cap on concurrent in-flight requests (`0` disables cap) | `200` |
| `server.circuitBreakerTimeout` | OJP Server Circuit Breaker Timeout | `60000`               |
| `server.circuitBreakerThreshold` | OJP Server Circuit Breaker Threshold | `3`               |
| `server.allowedIps`       | OJP Server Allowed IPs                        | `0.0.0.0/0`           |
| `server.prometheusAllowedIps` | OJP Server Prometheus Allowed IPs | `0.0.0.0/0`           |
| `server.multinode.poolRebalancing.enabled` | Enable multinode pool rebalancing | `true` |
| `server.multinode.healthVoteWindowMs` | DOWN-vote window before pool resize (ms) | `10000` |
| `server.opentelemetry.enabled` | OJP Server telemetry master switch   | `true`                |
| `server.opentelemetry.endpoint` | OJP Server OpenTelemetry Endpoint | `` |
| `server.opentelemetry.circuitBreaker.enabled` | OJP Server Circuit Breaker metrics enabled | `true` |
| `server.opentelemetry.tracing.enabled` | OJP Server distributed tracing enabled | `false` |
| `server.opentelemetry.tracing.exporter` | OJP Server tracing exporter (`zipkin` or `otlp`) | `zipkin` |
| `server.opentelemetry.tracing.endpoint` | OJP Server tracing exporter endpoint | `http://localhost:9411/api/v2/spans` |
| `server.opentelemetry.tracing.serviceName` | OJP Server tracing service name | `ojp-server` |
| `server.opentelemetry.tracing.sampleRate` | OJP Server tracing sample rate | `1.0` |
| `server.slowQuerySegregation.enabled` | OJP Server Slow Query Segregation Enabled | `true` |
| `server.slowQuerySegregation.slowSlotPercentage` | OJP Server Slow Query Segregation Slow Slot Percentage | `20` |
| `server.slowQuerySegregation.idleTimeout` | OJP Server Slow Query Segregation Idle Timeout | `10000` |
| `server.slowQuerySegregation.slowSlotTimeout` | OJP Server Slow Query Segregation Slow Slot Timeout | `120000` |
| `server.slowQuerySegregation.fastSlotTimeout` | OJP Server Slow Query Segregation Fast Slot Timeout | `60000` |
| `server.slowQuerySegregation.updateGlobalAvgInterval` | OJP Server Slow Query Segregation Update Global Average Interval | `300` |
| `server.slowQuerySegregation.classificationMode` | Slow query classification mode (`RELATIVE_FAST_BASELINE` or `ABSOLUTE_THRESHOLD`) | `RELATIVE_FAST_BASELINE` |
| `server.slowQuerySegregation.slowQueryThresholdMs` | Deterministic threshold for `ABSOLUTE_THRESHOLD` mode (ms) | `1000` |
| `server.slowQuerySegregation.minimumSlowQueryMs` | Minimum average latency required before relative-mode slow classification (ms) | `100` |
| `server.slowQuerySegregation.slowMultiplier` | Relative-mode multiplier to classify as slow | `5.0` |
| `server.slowQuerySegregation.recoveryMultiplier` | Relative-mode multiplier to recover from slow to fast | `3.0` |
| `server.slowQuerySegregation.minSamples` | Minimum samples before classification | `20` |
| `server.slowQuerySegregation.baselinePercentile` | Percentile used to compute fast baseline (1-99) | `50` |
| `server.slowQuerySegregation.baselineRefreshIntervalSeconds` | Baseline refresh interval in seconds (`0` = recompute each check) | `10` |
| `server.admissionControl.maxQueueDepth` | Max admission waiters before fail-fast overload (`0` = auto) | `0` |
| `server.resultSet.rowsPerBlock` | Number of rows packed in each streaming block | `100` |
| `server.lob.keepUntilSessionEnd` | Keep LOB references until session end | `true` |
| `server.connection.pool.leakDetectionThreshold` | HikariCP leak detection threshold in ms (`0` = disabled) | `0` |
| `server.logLevel`        | OJP Server Log Level                       | `INFO`                |
| `server.log.file`        | Log file location                       | `logs/ojp-server.log` |
| `server.log.fileNamePattern` | Rolling log file pattern            | `logs/ojp-server.%d{yyyy-MM-dd}.log` |
| `server.log.maxHistory`  | Number of days to keep log files       | `30` |
| `server.log.totalSizeCap`| Total size cap for all log files       | `1GB` |
| `server.log.pattern`     | Log message pattern                     | `%d{yyyy-MM-dd HH:mm:ss.SSS} [%thread] %-5level %logger{36} - %msg%n` |
| `server.sqlEnhancer.enabled` | Enable SQL enhancer (not recommended) | `false` |
| `server.sqlEnhancer.schema.refresh.enabled` | Enable automatic schema metadata refresh | `true` |
| `server.sqlEnhancer.schema.refresh.intervalHours` | Hours between automatic schema refreshes | `24` |
| `server.sqlEnhancer.schema.loadTimeoutSeconds` | Timeout for schema loading (seconds) | `30` |
| `server.sqlEnhancer.schema.fallbackEnabled` | Enable fallback to generic schema on load failure | `true` |
| `server.driversPath`     | OJP Server External Libraries Directory Path | `./ojp-libs`          |


## Local

Validate Chart from local Values
```console
helm install -f charts/ojp-server/values.yaml ojp-server ./charts/ojp-server/ \
    --namespace=ojp --create-namespace
```