# EXECUTIVE SUMMARY — FactoryPack (OSS data + OEE/Trace/PdM/Vision)

**Audience:** Plant managers, manufacturing CIO/CTO, OT leadership  
**Goal:** Deliver measurable production wins (OEE, traceability, quality, PdM) using a **read‑only** data mirror and an **open** data plane. Keep safety systems and control-paths untouched.

---

## Business case (grounded)

- **Faster visibility without rip‑and‑replace:** Mirror tag data via OPC UA/Modbus into MQTT/TSDB/Lakehouse. No PLC program changes required for the first wins.
- **Open data standards:** Kafka/MQTT + Iceberg tables mean you can query years of production history with any engine. No vendor lock‑in.
- **Operational outcomes in weeks:** OEE by shift, top downtime causes (Pareto), basic traceability, and PdM alerts that actually reduce unplanned downtime.
- **Security and compliance built‑in:** Aligns to Purdue and IEC 62443: segmented networks, SSO (Keycloak), secrets (Vault), auditability (OpenLineage), and no write paths to control.

## What FactoryPack is

- **Meta-repo overlays** on top of our OSS platform:
  - **OEE pack:** dbt models + Grafana dashboards for Availability, Performance, Quality.
  - **Trace pack:** lot/serial flow across stations; “find all units impacted” queries.
  - **PdM pack:** vibration/temperature features + simple z-score anomalies (extensible).
  - **Vision pack:** inspection result aggregation + defect Pareto, with image links.
- **Pilot stack** (Compose): EMQX (MQTT), VictoriaMetrics (TSDB), Grafana, Node‑RED, Telegraf.
- **Helm + CNAB** skeletons to graduate to AKS/EKS and Marketplace packaging.

## Where it fits (Purdue-aligned)

```
L4-5 (Business IT)  → ERP/MRP, BI
                      |
                      v
L3  (OT DMZ)      →  MQTT (EMQX), Kafka (optional), TSDB (VictoriaMetrics/QuestDB),
                      Lakehouse (Iceberg + Trino), Airflow/dbt/GE, OpenLineage, Observability
                      ^
                      |
L2  (Cell/Area)   →  Edge IPC/Jetson: OPC UA/Modbus taps, Node‑RED/NiFi/Telegraf, buffering
                      ^
                      |
L1/L0 (Control)  →  PLC/Drives/HMIs — **no write paths**
```

## Typical use cases & targets

- **OEE by shift** with **top 5 downtime reasons** per line/cell (Pareto).  
  *Target:* dashboard ready ≤ 5 minutes after shift close; OEE within ±2% vs. manual logs.
- **Traceability** (lots/serials) across stations and time windows.  
  *Target:* end‑to‑end trace coverage ≥ 98% once scanners are aligned.
- **PdM** on selected assets (fans/pumps/gearboxes) with vibration/temperature.  
  *Target:* reduce unplanned downtime; track true/false positive rate.
- **Vision QC** aggregation + defect Pareto per SKU/station.  
  *Target:* improve first‑pass yield; tie to rework tickets and KB.

## Service levels (default)

| Metric | Phase 1 | Phase 2 | Notes |
|---|---:|---:|---|
| **Data freshness (TSDB)** | ≤ 10 s | ≤ 3 s | OPC UA → MQTT → TSDB path |
| **OEE availability (shift)** | ≤ 5 m | ≤ 2 m | After shift close |
| **Pipeline success** | ≥ 99.5% | ≥ 99.9% | Excl. planned maintenance |
| **MTTR** | < 30 m | < 15 m | With on‑call runbooks |
| **Trace coverage** | ≥ 95% | ≥ 98% | Depends on scanners/process |
| **Security** | SSO/Vault | SSO/Vault + OPA | All UIs behind SSO; secrets rotated |

## Security & compliance

- **Read‑only** mirrors from Levels 0–2. Strict network segmentation; OT DMZ boundary.  
- **SSO via Keycloak**, **secrets in Vault**, **policy‑as‑code via OPA**.  
- **Auditability:** OpenLineage, dbt tests, Nessie table commits → reproducible data states.  
- **Regulatory options:** add e‑sig and trace attestations in app layer (OpenProject/KB).

## Rollout plan (risk‑controlled)

1) **0–90 days (one line/cell)** — deploy edge IPC + broker + TSDB; wire OEE (Availability first). Acceptance: freshness <10 s, no impact to control.  
2) **3–9 months (area)** — add Performance/Quality, trace for 1–2 SKUs, PdM for 1–2 asset types. Acceptance: OEE within ±2%, trace gap <1%.  
3) **12–18 months (plant)** — scale packs, optional vision, ERP/MES bridges. Formalize SLOs and security posture (IEC 62443 checklist).

## KPIs for leadership

- OEE by shift (A/P/Q), downtime Pareto; trace coverage; PdM hit rate; rework/scrap rate; pipeline success/MTTR; data freshness.

## Costs & ROI framing (24–36 months)

- Retire proprietary data movement/analytics SKUs (historian add‑ons, edge ETL, telemetry brokers) and reuse savings to fund the open data plane + FactoryPack.  
- One‑time: edge IPCs, network segmentation, dbt/visualization setup.  
- Run‑rate: broker/TSDB/lakehouse compute + 0.5–2 FTE for platform + data engineering.

**Bottom line:** FactoryPack turns **safe mirrors** into **line‑of‑business outcomes** with open building blocks—fast, measurable, and compliant with control‑system safety.
