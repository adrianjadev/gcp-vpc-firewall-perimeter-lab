# GCP VPC Perimeter Protection & Firewall Logging (Terraform IaC)

A declarative, modular Terraform implementation of the **Google Cloud Cybersecurity Certificate** lab (**"Access a firewall and create a rule"**). It provisions a custom-mode VPC (`vpc-net`), a VPC Flow Logs–enabled subnetwork (`vpc-subnet`), an Apache HTTP Compute Engine VM (`web-server`), and stateful ingress firewall rules (`allow-http-ssh` and `deny-http`) with Firewall Rules Logging enabled for end-to-end packet and policy verification in Cloud Logging.

---

## Architecture & Traffic Evaluation

```mermaid
flowchart LR
    Client["External Client<br/>(Browser / curl)"]

    subgraph VPC["VPC: vpc-net (Custom Mode)"]
        subgraph FW["VPC Firewall Evaluation (Tag: http-server)"]
            AllowRule["allow-http-ssh<br/>Priority: 1000 | ALLOW<br/>TCP: 80, 22 | Logs: ON"]
            DenyRule["deny-http<br/>Priority: 1000 | DENY<br/>TCP: 80 | Logs: ON"]
            Eval{"Equal Priority Tie-Breaker<br/>TCP/80: DENY overrides ALLOW<br/>TCP/22: ALLOW applies"}
        end

        subgraph Subnet["Subnet: vpc-subnet (us-east4 | Flow Logs: ON)"]
            VM["Compute VM: web-server<br/>Zone: us-east4-c | IP: 10.1.3.2<br/>Apache HTTP (:80) | Tag: http-server"]
        end
    end

    subgraph Logging["Cloud Logging (Logs Explorer)"]
        FlowLogs["compute.googleapis.com/vpc_flows<br/>(Allowed Packet Sampling)"]
        FWLogs["compute.googleapis.com/firewall<br/>(Rule Hits & DENIED Dispositions)"]
    end

    Client -->|"TCP/80 (HTTP) & TCP/22 (SSH)"| FW
    AllowRule --> Eval
    DenyRule --> Eval
    Eval -->|"Phase 1 (allow-http-ssh only): HTTP Allowed"| VM
    Eval -.->|"Phase 2 (deny-http active): TCP/80 Dropped"| Dropped(["Connection Blocked / Timeout"])
    VM -.->|"Subnet Flow Logs"| FlowLogs
    FW -.->|"Firewall Rule Logs"| FWLogs

    classDef client fill:#e8f0fe,stroke:#1a73e8,stroke-width:2px,color:#174ea6
    classDef allow fill:#e6f4ea,stroke:#1e8e3e,stroke-width:2px,color:#137333
    classDef deny fill:#fce8e6,stroke:#d93025,stroke-width:2px,color:#a50e0e
    classDef vm fill:#fef7e0,stroke:#f9ab00,stroke-width:2px,color:#b06000
    classDef logs fill:#f3e8fd,stroke:#8430ce,stroke-width:2px,color:#681da8

    class Client client
    class AllowRule allow
    class DenyRule,Dropped deny
    class VM vm
    class FlowLogs,FWLogs logs
```

---

## Execution & Verification Lifecycle

```mermaid
sequenceDiagram
    autonumber
    actor Engineer as Security Analyst
    participant TF as Terraform / GCP Console
    participant FW as VPC Firewall (vpc-net)
    participant VM as web-server (10.1.3.2)
    participant Logs as Cloud Logging

    Note over Engineer,Logs: Phase 1: Baseline Exposure & Flow Log Inspection (Tasks 1-3)
    Engineer->>TF: Deploy allow-http-ssh (TCP 80, 22 | Tag: http-server | Logs: ON)
    TF->>FW: Activate Ingress ALLOW rule (Priority 1000)
    Engineer->>VM: Send HTTP GET http://EXTERNAL_IP/
    FW->>VM: Permit TCP/80 packet
    VM-->>Engineer: Return Apache Default Page (200 OK)
    VM->>Logs: Emit sample to compute.googleapis.com/vpc_flows
    Engineer->>Logs: Query src_ip=YOUR_IP (Inspect dest_ip 10.1.3.2, protocol 6)

    Note over Engineer,Logs: Phase 2: Mitigation & Enforcement Verification (Tasks 4-5)
    Engineer->>TF: Deploy deny-http (TCP 80 | Tag: http-server | Logs: ON)
    TF->>FW: Activate Ingress DENY rule (Priority 1000)
    Engineer->>VM: Retry HTTP GET http://EXTERNAL_IP/
    FW--xEngineer: Drop TCP/80 (DENY overrides ALLOW at equal priority)
    FW->>Logs: Emit DENIED event to compute.googleapis.com/firewall
    Engineer->>Logs: Query src_ip=YOUR_IP DENIED (Verify disposition & rule_details)
```

---

## What Really Happens Under the Hood

1. **Implicit Default-Deny Meets Explicit Target Tags**
   - Every Google Cloud VPC enforces an implied `deny all ingress` rule at the lowest priority (`65535`). Until `allow-http-ssh` is created, all external inbound traffic to `web-server` is silently dropped.
   - Scoping rules with `target_tags = ["http-server"]` ensures the rule only attaches to VMs carrying that network tag rather than exposing every workload inside `vpc-net`.

2. **Equal-Priority Firewall Tie-Breaking (`1000` vs `1000`)**
   - Both `allow-http-ssh` and `deny-http` use the default priority **`1000`**.
   - In GCP VPC firewall evaluation, lower integers represent higher precedence—and **when an `ALLOW` and `DENY` rule share the exact same priority, `DENY` wins**.
   - Because `deny-http` only matches `TCP/80`, HTTP traffic is blocked while `TCP/22` (SSH) remains permitted by `allow-http-ssh`.

3. **Stateful Connection Tracking**
   - GCP VPC firewalls are **stateful**. Once inbound `TCP/80` passes `allow-http-ssh`, the return HTTP response packets from `10.1.3.2` back to the client's ephemeral source port (`49152–65535`) are automatically allowed without requiring a separate egress rule.

4. **Why Two Different Log Streams Are Required (`vpc_flows` vs `firewall`)**
   - **VPC Flow Logs (`compute.googleapis.com/vpc_flows`)** operate at the VM NIC/subnetwork level and sample **established network flows**. Dropped ingress packets never reach the VM's network interface, so **blocked traffic does not appear in VPC Flow Logs**.
   - **Firewall Rules Logging (`compute.googleapis.com/firewall`)** operates at the virtual switch/firewall enforcement point and logs connection attempts hitting any rule with `log_config` enabled—recording both `ALLOWED` and `DENIED` `disposition` values along with `rule_details` (`action`, `direction`, `ip_port_info`, `source_range`, and `target_tag`).

---

## Core Challenges & Operational Gotchas

| Challenge | Root Cause | Mitigation / Fix |
| :--- | :--- | :--- |
| **Browser hangs instead of loading Apache** | Modern browsers auto-upgrade URLs to `https://` (port `443`), which is blocked when only `TCP 80, 22` are open. | Explicitly request `http://<EXTERNAL_IP>/` or test via `curl -i http://<EXTERNAL_IP>/`. |
| **`src_ip=YOUR_IP` returns 0 log entries** | `whatismyip.com` may display an IPv6 address, or a VPN/corporate proxy may rewrite the client IPv4 seen by GCP. | Ensure an **IPv4** address is used (`curl -4 https://api.ipify.org`), or query `jsonPayload.connection.dest_port=80` first to inspect the actual observed `src_ip`. |
| **Empty VPC Flow Logs / premature check failure** | VPC Flow Logs aggregate and sample packets asynchronously (`INTERVAL_5_SEC` + Cloud Logging ingestion lag of 1–3 minutes). | Generate multiple HTTP requests (`3–5` refreshes) and wait 1–2 minutes before querying Logs Explorer or verifying progress. |
| **Console UI navigation drift** | Searching `"Observability Logging"` in the GCP Console title bar no longer matches older lab screenshots across Console UI updates. | Search directly for **`Logs Explorer`** or navigate via **Navigation menu (☰) > Logging > Logs Explorer**. |
| **Over-permissive `0.0.0.0/0` on SSH (`TCP/22`)** | Opening SSH to the entire internet invites brute-force scans in real environments. | In production, remove `22` from `0.0.0.0/0` rules and route SSH exclusively through **Identity-Aware Proxy (IAP)** (`35.235.240.0/20`) with IAM + OS Login. |

---

## Deployment Guide

### Prerequisites
- [Terraform](https://developer.hashicorp.com/terraform/install) `>= 1.5.0`
- [Google Cloud CLI (`gcloud`)](https://cloud.google.com/sdk/docs/install) authenticated (`gcloud auth application-default login`)
- A GCP project with the **Compute Engine API** (`compute.googleapis.com`) enabled

### Phase 1: Deploy Infrastructure & Allowed HTTP Rule (Tasks 1–3)

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars: set project_id and keep enable_deny_http = false

terraform init
terraform plan
terraform apply
```

Test HTTP connectivity (use explicit `http://`):
```bash
curl -i "$(terraform output -raw web_server_http_url)"
```

Wait 1–2 minutes, then inspect `compute.googleapis.com/vpc_flows` using the generated query:
```bash
terraform output -raw logs_explorer_vpc_flows_query
```

### Phase 2: Enforce `deny-http` & Verify Firewall Logs (Tasks 4–5)

Update `terraform.tfvars` to set `enable_deny_http = true` (or pass `-var="enable_deny_http=true"`):
```bash
terraform apply -var="enable_deny_http=true"
```

Verify HTTP is now blocked (request times out):
```bash
curl -m 5 -i "$(terraform output -raw web_server_http_url)"
```

Inspect `DENIED` firewall events in `compute.googleapis.com/firewall`:
```bash
terraform output -raw logs_explorer_firewall_denied_query
```

### Cleanup

```bash
terraform destroy
```
