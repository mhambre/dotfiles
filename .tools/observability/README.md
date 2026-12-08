# observability

Personal observability tooling, organized by target. Each approach lives in its
own self-contained folder so they can be added or removed independently.

## Layout

| Path | Target | Notes |
|------|--------|-------|
| `kubernetes/` | In-cluster Prometheus + Grafana | See the Kubernetes section below. |
| `docker-compose.yaml`, `prometheus.yml` | Local host / Docker Compose | Local Prometheus collects metrics from processes on `host.docker.internal`. Local Grafana can query both Prometheus servers. |

Add new targets as sibling folders (e.g. `docker/`, `systemd/`, `baremetal/`)
and give each its own section in this README.

---

## Kubernetes

Layered, in-cluster Prometheus + Grafana in namespace `telemetry`. The layers
are removable so you can mix and match per project.

### Layers

| File (`kubernetes/`) | What it is | Depends on |
|------|-----------|------------|
| `cluster-monitoring.yaml` | Core: Prometheus + Grafana. Generic annotation-based pod scraping, core k8s scrapes (cadvisor/kubelet/apiserver/etcd), a Grafana dashboard sidecar, and a Prometheus datasource. Project agnostic. | nothing |
| `exporters.yaml` | Generic node + object metrics: node-exporter (DaemonSet) + kube-state-metrics. Reusable for any workload. | core |
| `grafana-external.yaml` | Optional extra external expose for Grafana. | core |
| `grafana-manifest.yaml` | Standalone Grafana in its own namespace (legacy, unrelated). | - |

Deploy what you need, in any order:

```
kubectl apply -f kubernetes/cluster-monitoring.yaml   # always
kubectl apply -f kubernetes/exporters.yaml            # node + object metrics
kubectl apply -f kubernetes/grafana-external.yaml     # optional external expose
```

Grafana: `http://<node-ip>:32000` (admin / admin). Prometheus: `http://<node-ip>:32090`.
NodePort Services show `EXTERNAL-IP: <none>`; reach them on any node's IP.

### How the plug-in model works

Adding monitoring for a project needs **no edits to the core files**:

- **Scraping** happens through the generic `kubernetes-pods` job. Annotate a pod
  and Prometheus scrapes it:

  ```yaml
  metadata:
    annotations:
      prometheus.io/scrape: "true"
      prometheus.io/port: "8000"
      prometheus.io/path: "/metrics"   # default /metrics
  ```

  The scrape attaches `namespace`, `pod`, `node`, and `app` labels to every
  series. CamberFS pods already carry these annotations (set by its Helm chart).

### Reapplying after a change

Prometheus runs with `--web.enable-lifecycle`, so a config change reloads
without losing data:

```
kubectl -n telemetry port-forward svc/prometheus 9090:9090 &
curl -X POST http://127.0.0.1:9090/-/reload
```

The Grafana sidecar reloads dashboards live; a full restart is rarely needed:

```
kubectl -n telemetry rollout restart deploy/grafana
```

---

## Local Grafana

For a new installation, start Docker Compose from this directory.

```
docker compose up -d
```

For an existing installation, recreate the Prometheus and Grafana containers
from this directory.

```sh
docker compose up -d --force-recreate prometheus grafana
```

For cluster dashboards, forward the cluster Prometheus port to the Docker host
gateway. The gateway is the host address that the Grafana container can reach.
On a Linux Docker host, start the port-forward from a separate terminal in this
directory.

```sh
grafana_gateway=$(docker compose exec -T grafana awk '$2 == "host.docker.internal" {print $1; exit}' /etc/hosts)
kubectl -n telemetry port-forward --address "$grafana_gateway" svc/prometheus 31224:9090
```

Open Grafana at `http://localhost:3000`. Import the JSON dashboards from
[`../dashboards`](../dashboards/).
If you already imported CamberFS Local Monitoring, import it again to use the
`local-prometheus` datasource UID.

| Dashboard | Datasource |
|-----------|------------|
| CamberFS Local Monitoring | Local Prometheus (`http://local-prometheus:9090`) |
| Control Plane Sizing | Cluster Prometheus (`http://host.docker.internal:31224`) |
| CamberFS + CamberFS-CSI on Kubernetes | Cluster Prometheus (`http://host.docker.internal:31224`) |
