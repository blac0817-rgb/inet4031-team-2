# Architecture

Harborlight Support Desk analysis, built on the `statustracker` app.
Components marked **NEW** were added for the capstone; everything else existed before.

## Diagram

```mermaid
flowchart LR
  subgraph VM["Lab VM (RHEL-family, Docker or Podman)"]
    subgraph COMPOSE["Compose stack: week-2/docker-compose.yml"]
      NG["nginx<br/>host port 8092"]
      FL["Flask statustracker<br/>port 5000<br/>GET /incidents: NEW limit, offset,<br/>category, resolved_at"]
      PG[("Postgres 15<br/>incidents table<br/>NEW columns: category, resolved_at")]
      NG --> FL --> PG
    end

    subgraph K8S["Kubernetes cluster"]
      subgraph NSAPP["app namespace"]
        KFL["Flask Deployment and Service<br/>ClusterIP 5000<br/>annotated for Prometheus"]
      end
      subgraph NSMON["monitoring namespace"]
        PROM["Prometheus server<br/>svc port 80"]
      end
      PROM -. "scrapes /metrics" .-> KFL
    end

    GEN["NEW generate.py<br/>seeded synthetic incidents<br/>runs inside the Flask container"]
    PIPE["NEW pipeline.py<br/>pandas, scipy, matplotlib<br/>runs on the host in .venv"]
    OUT["NEW output/<br/>CSVs, PNGs, stats"]
  end

  GEN -->|"INSERT rows"| PG
  PIPE -->|"HTTP, pages of 1000"| NG
  PIPE --> OUT
  OUT --> REP["NEW report.md<br/>staffing recommendation"]
  USER["Engineer"] -. "kubectl port-forward<br/>(inspection only)" .-> PROM
```

## Components

| Component | Where it runs | Status | Role |
|---|---|---|---|
| nginx | Compose stack | Existing | Publishes the API on host port 8092 (`HOST_PORT`) |
| Flask `statustracker` | Compose stack | Existing, **changed** | `GET /incidents` now accepts `limit` (default 100, max 5000) and `offset` and returns `category` and `resolved_at`; schema adds both columns on startup |
| Postgres 15 | Compose stack | Existing, **changed** | `incidents` table gains `category` (TEXT) and `resolved_at` (TIMESTAMPTZ) |
| Kubernetes Flask Deployment and Service | Cluster | Existing | Same app on the cluster path; ClusterIP service, Prometheus scrape annotations |
| Prometheus | Cluster, `monitoring` namespace | Existing | Request metrics for the app; reached with `kubectl port-forward` |
| `generate.py` | Flask container | **NEW** | Seeded generator: 5 categories, lognormal resolution times, planted growth and business-hour pattern. Deletes only its own rows (`category IS NOT NULL`) before reloading |
| `pipeline.py` | Host Python venv | **NEW** | Fetches all pages, cleans, writes data quality, three analysis CSVs, three charts, and statistics |
| `output/` | Repo | **NEW** | `data_quality.csv`, `weekly_volume.csv`, `resolution_by_category.csv`, `category_counts.csv`, `hourly_volume.csv`, `stats.csv`, `stats_summary.txt`, three PNGs |
| `report.md` | Repo | **NEW** | Staffing recommendation for Dana |

## Data flow

1. `generate.py` inserts 10,500 synthetic incidents into Postgres.
2. `pipeline.py` calls `GET /incidents?limit=1000&offset=N` through nginx until an empty page returns.
3. The pipeline writes everything under `output/`; `report.md` uses those figures.

The pipeline reads through the API, not the database directly, so it works against any deployment that serves `/incidents`.

## Ports

| Port | Use |
|---|---|
| 8092 | nginx on the host (from `HOST_PORT`; default 8080 if unset) |
| 5000 | Flask, inside the container network and the cluster service |
| 5432 | Postgres, container network only |
| 80 | Prometheus service in the cluster (forwarded to a local port when inspecting) |

## Design decisions

- **Extend the existing table** rather than add a new one: less plumbing, and old rows without a category are ignored.
- **Pull through the API** to match the Approach B brief and keep the pipeline decoupled from the database.
- **Synthetic data with planted patterns** so the analysis has something to find; see `DATA.md`.
- **`:z` on the nginx config mount** so the same compose file works on SELinux and Podman hosts.

## Limits

- The capstone pipeline uses the Compose stack. The cluster and Prometheus are part of the environment but the pipeline does not read from them; incidents were inserted directly into Postgres, so Prometheus never saw them.
- Timestamps are UTC and relative to when the generator runs, so rebuilds shift p-values slightly.
