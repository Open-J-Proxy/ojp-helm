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
- **Port 9159**: Prometheus metrics port - for monitoring/observability only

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
| `server.threadPoolSize`  | OJP Server Thread Pool Size                   | `200`                  |
| `server.maxRequestSize`  | OJP Server Max Request Size                   | `4194304`              |
| `server.connectionIdleTimeout` | OJP Server Connection Idle Timeout | `30000`               |
| `server.circuitBreakerTimeout` | OJP Server Circuit Breaker Timeout | `60000`               |
| `server.circuitBreakerThreshold` | OJP Server Circuit Breaker Threshold | `3`               |
| `server.allowedIps`       | OJP Server Allowed IPs                        | `0.0.0.0/0`           |
| `server.prometheusAllowedIps` | OJP Server Prometheus Allowed IPs | `0.0.0.0/0`           |
| `server.opentelemetry.enabled` | OJP Server OpenTelemetry Enabled   | `true`                |
| `server.opentelemetry.endpoint` | OJP Server OpenTelemetry Endpoint | `` |
| `server.slowQuerySegregation.enabled` | OJP Server Slow Query Segregation Enabled | `true` |
| `server.slowQuerySegregation.slowSlotPercentage` | OJP Server Slow Query Segregation Slow Slot Percentage | `20` |
| `server.slowQuerySegregation.idleTimeout` | OJP Server Slow Query Segregation Idle Timeout | `10000` |
| `server.slowQuerySegregation.slowSlotTimeout` | OJP Server Slow Query Segregation Slow Slot Timeout | `120000` |
| `server.slowQuerySegregation.fastSlotTimeout` | OJP Server Slow Query Segregation Fast Slot Timeout | `60000` |
| `server.slowQuerySegregation.updateGlobalAvgInterval` | OJP Server Slow Query Segregation Update Global Average Interval | `300` |
| `server.logLevel`        | OJP Server Log Level                       | `INFO`                |
| `server.driversPath`     | OJP Server External Libraries Directory Path | `./ojp-libs`          |

### Additional server settings

The following values default to `null`: they are omitted from the ConfigMap so
the selected server image supplies its own defaults. Explicit `false` and `0`
are passed through. Available settings depend on the server version: the chart
still defaults to the older `0.1.0-beta` image, so set `image.tag` to a
compatible image to use newer features. See the
[server configuration guide](https://github.com/Open-J-Proxy/ojp/blob/main/documents/configuration/ojp-server-configuration.md)
for defaults, accepted values, and version support.

| Values prefix | Optional fields |
| --- | --- |
| `server` | `virtualThreadsEnabled`, `maxConcurrentRequests` |
| `server.opentelemetry` | `grpcMetricsEnabled`, `poolMetricsEnabled`, `cacheMetricsEnabled`, `circuitBreakerMetricsEnabled` |
| `server.tracing` | `enabled`, `endpoint`, `exporter`, `serviceName`, `sampleRate` |
| `server.slowQuerySegregation` | `classificationMode`, `slowQueryThresholdMs`, `minimumSlowQueryMs`, `slowMultiplier`, `recoveryMultiplier`, `minSamples`, `baselinePercentile`, `baselineRefreshIntervalSeconds` |
| `server.admissionControl` | `maxQueueDepth` |
| `server.sessionCleanup` | `enabled`, `timeoutMinutes`, `intervalMinutes` |
| `server.multinode` | `poolRebalancingEnabled`, `healthVoteWindowMs` |
| `server.lob` | `keepUntilSessionEnd` |
| `server.resultset` | `rowsPerBlock` |
| `server.statementCache`, `server.xaStatementCache` | `enabled`, `maxSize`, `sqlLimit`, `serverPrepare`, `prepareThreshold` |
| `server.sqlEnhancer` | `enabled`, `mode`, `dialect`, `targetDialect`, `logOptimizations`, `rules`, `optimizationTimeout`, `cacheEnabled`, `cacheSize`, `failOnValidationError` |
| `server.sqlEnhancer.schema` | `refreshEnabled`, `refreshIntervalHours`, `loadTimeoutSeconds`, `fallbackEnabled` |
| `server.tls` | `enabled`, `keystorePath`, `keystoreType`, `truststorePath`, `truststoreType`, `clientAuthRequired` |

The chart preserves its existing `server.slowQuerySegregation.enabled: true`
default, even though newer server versions default to `false`.

For TLS passwords, use a Kubernetes Secret instead of chart values or a
ConfigMap. The Secret keys must be `OJP_SERVER_TLS_KEYSTORE_PASSWORD` and,
for mutual TLS, `OJP_SERVER_TLS_TRUSTSTORE_PASSWORD`. Mount the keystore and
truststore separately. Current server code can log configuration values,
including passwords, at DEBUG level; avoid enabling DEBUG when using secrets.
For example:

```yaml
server:
  tls:
    enabled: true
    keystorePath: /etc/ojp-tls/server.p12
    keystoreType: PKCS12
envFrom:
  - secretRef:
      name: ojp-tls-passwords
extraVolumes:
  - name: tls
    secret:
      secretName: ojp-tls-files
extraVolumeMounts:
  - name: tls
    mountPath: /etc/ojp-tls
    readOnly: true
```

Database connection budgets use `ojp.properties` or JVM properties rather than
environment variables. Mount an `ojp.properties` file in the server image's
working directory with `extraVolumes` and `extraVolumeMounts`, as described in
the server configuration guide.

Changes to a ConfigMap or Secret do not automatically restart running pods.
Restart the StatefulSet after changing these settings. The readiness probe uses
the Prometheus HTTP endpoint; disabling telemetry or restricting Prometheus
access can prevent pods from becoming ready.

## Local

Validate Chart from local Values
```console
helm install -f charts/ojp-server/values.yaml ojp-server ./charts/ojp-server/ \
    --namespace=ojp --create-namespace
```