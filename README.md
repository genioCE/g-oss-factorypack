# g-oss-factorypack — Factory overlays for OEE • Trace • PdM • Vision

FactoryPack adds **manufacturing‑specific packs** to our OSS platform using a **mirror‑first** approach: we read data from PLCs/RTUs via OPC UA/Modbus into MQTT/Kafka and **never** write back to control. It includes a **pilot stack** for a single line, dbt models for OEE/Trace/PdM/Vision, Grafana dashboards, and Helm/CNAB skeletons to graduate to Kubernetes and marketplace distribution.

> Safety: aligns to **Purdue** and **IEC 62443**. **Read‑only** from Levels 0–2. All UIs behind **SSO (Keycloak)**; secrets via **Vault**.

---

## Contents (what’s here)

- **compose/docker-compose.pilot.yml** — EMQX (MQTT), VictoriaMetrics (TSDB), Grafana, Node‑RED, Telegraf (OPC UA sample).  
- **dbt/** — packs: `oee/`, `trace/`, `pdm/`, `vision/` with staging → facts + tests.  
- **grafana/** — provisioning + starter dashboards (OEE overview, downtime Pareto, PdM, Vision).  
- **telegraf/** — `telegraf.opcua.sample.conf` to publish JSON to MQTT and ingest to TSDB.  
- **scripts/sim_mqtt_line.py** — synthetic line publisher (RUN/IDLE/STOP, speed, good/reject).  
- **helm/factorypack** — chart skeleton to deploy overlays.  
- **cnab/porter.yaml** — CNAB skeleton to package as an AKS cluster extension.  
- **.github/workflows/ci.yml** — `dbt parse` + compose lint in CI.

## Quick start (pilot POC)

```bash
unzip g-oss-factorypack.zip && cd g-oss-factorypack
cp env/.env.example .env
docker compose -f compose/docker-compose.pilot.yml up -d

# (optional) no PLC? publish synthetic line data:
python3 -m pip install paho-mqtt
python3 scripts/sim_mqtt_line.py  # uses localhost:1883, topic factory/line1/opcua

# UIs
# EMQX dashboard:      http://localhost:18083
# VictoriaMetrics UI:  http://localhost:8428
# Grafana:             http://localhost:3000  (admin/admin)
```
> Next: connect Telegraf to your real OPC UA server by editing `telegraf/telegraf.opcua.sample.conf` and redeploying Telegraf.

---

## Architecture (Purdue‑aligned)

```
L4-5  ERP/MRP/BI
      |
      v
L3    OT DMZ → MQTT (EMQX), TSDB (VictoriaMetrics/QuestDB), Iceberg + Trino,
                Airflow/dbt/GE, OpenLineage, Observability (Prom/Grafana/Loki)
      ^
      |
L2    Edge IPC/Jetson → OPC UA/Modbus taps, Node‑RED/NiFi/Telegraf, buffering
      ^
      |
L1/L0 PLC/Drives/HMIs — **no write paths**
```

**Why this shape?** It isolates control systems, keeps a clean OT DMZ, and delivers fast analytics without endangering safety.

---

## Data model (dbt packs)

### OEE
- **Inputs:** `iceberg.raw.opcua_events` (JSON with `ts`, `name`, `state`, `speed`, `good_count`, `reject_count`).  
- **Models:**  
  - `stg_opcua_events` → type/shape the JSON.  
  - `fct_machine_states` → minute‑bucket state (RUN/IDLE/STOP).  
  - `fct_oee_5m` → 5‑minute OEE with **A** (%RUN), **P** (avg speed / ideal), **Q** (good / total).
- **Outputs:** OEE by 5‑min and by shift/day (extend with `dim_shift` to your calendar).

### Traceability
- **Inputs:** `iceberg.raw.scanner_events` (`ts`, `station_id`, `serial`, `lot_id`, `event`).  
- **Models:** `stg_scanner_events` → `fct_lot_flow` and `fct_serial_flow` (first/last seen, scans).  
- **Queries:** find all lots/serials passing specific stations or intervals; gap analysis per station.

### PdM
- **Inputs:** `iceberg.raw.vibration` (`ts`, `machine_id`, `accel_rms`, `temp_c`).  
- **Models:** features per minute + z‑score anomalies (demo baseline). Replace with your ML model later.  
- **Actions:** route `is_anomaly=true` into tickets (hn‑support) and work orders (GLPI/ERP).

### Vision
- **Inputs:** `iceberg.raw.inspections` (`ts`, `station_id`, `sku`, `result`, `defect_code`, `image_uri`).  
- **Models:** `fct_inspections_agg` with good vs defect per minute; defect Pareto by SKU/station.  
- **Storage:** images stay in object storage; store only secure `image_uri` references in tables.

---

## Dashboards (Grafana)

Starter JSONs are provided; wire them to your TSDB and dbt outputs. Typical panels:
- **OEE Overview:** OEE and A/P/Q by line; **top downtime reasons** table; shift selector.  
- **Downtime Pareto:** bar chart of the last N hours with drill‑down to station.  
- **PdM Overview:** z‑score traces per asset; anomaly markers; alarm table.  
- **Vision Pareto:** defect codes per SKU/station; recent failures with image links (open in secure viewer).

> Prefer Grafana for time series; use Superset/Metabase for ad‑hoc SQL on Iceberg via Trino.

---

## Integration & safety

- **Broker:** EMQX (MQTT). Optionally bridge to Kafka/Redpanda if you want durable bus semantics.  
- **TSDB:** VictoriaMetrics for hot analytics; keep **Iceberg** for cold history & joins.  
- **Security:** Keycloak SSO (OIDC) at the edge proxy; Vault for secrets; OPA for policy.  
- **Safety:** **No writes** to control paths. All PLC access uses read‑only users with limited browse scopes.  
- **Time sync:** NTP/PTP alignment improves OEE and trace accuracy.

---

## SLOs & ops

| Metric | Phase 1 | Phase 2 | Measurement |
|---|---:|---:|---|
| TSDB freshness | ≤ 10 s | ≤ 3 s | Broker → TSDB lag |
| Shift calc time | ≤ 5 m | ≤ 2 m | dbt job duration |
| Pipeline success | ≥ 99.5% | ≥ 99.9% | Airflow/Argo stats |
| MTTR | < 30 m | < 15 m | On‑call runbooks |
| Trace gap | ≤ 5% | ≤ 2% | Coverage dashboards |

**On‑call basics:** one SRE for platform + one data engineer for models; alert on freshness, failures, anomalies.

---

## Production hardening checklist

- [ ] TLS at edge; mutual‑TLS for broker clients where feasible.  
- [ ] **SSO** on every UI; service accounts via Keycloak/OPA.  
- [ ] Secrets in **Vault**; **no** production creds in `.env`.  
- [ ] Observability: Prometheus exporters on broker/TSDB; logs → Loki/OpenSearch.  
- [ ] Backups: TSDB snapshots (as needed), Iceberg in object storage with lifecycle policies.  
- [ ] Network: Purdue zones, OT DMZ firewall rules, read‑only users to PLCs.  
- [ ] Change control: dbt tests, OpenLineage, signed releases, SBOMs scans.

---

## Deploying beyond the pilot

- **Kubernetes:** vendor subcharts into `helm/factorypack`, pin images by digest, publish to GHCR (OCI).  
- **Azure Marketplace:** package with `cnab/porter.yaml` as a **Kubernetes app (AKS extension)**.  
- **Versioning:** tag releases (`v0.x.y`), publish image digests and chart versions in GitHub Releases.

---

## Roadmap (suggested)

- Shift‑aware OEE dashboard + reason‑code UI.  
- OPC UA browse + self‑service tag picker.  
- PdM model plug‑in interface (Edge/Cloud).  
- Vision QC recipe manager; image review UI.  
- ERP/MES bridges (job/recipe staging); trace attestations.

**Contact:** brian@hewesguyen.com
