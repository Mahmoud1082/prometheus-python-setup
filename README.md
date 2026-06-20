# Simplified Prometheus & Python Application Setup

This project is a simplified version of the main repository, designed to:
1. Provision 3 nodes:
   - **monitoring**: Setup Prometheus to scrape metrics.
   - **python-app**: Runs the Python Flask workload (with Prometheus instrumentation) directly on the host using a Systemd service, and a Node Exporter.
   - **node2**: A secondary VM running a Node Exporter for machine metrics.
2. Automate deployment using **Terraform** (for AWS) or **Vagrant** (for local VirtualBox VMs).
3. Automate configuration management using **Ansible** (installing Python packages, configuring virtual environments, managing systemd services, and configuring Prometheus & Node Exporters).

---

## Directory Structure

```text
prometheus-python-setup/
├── Vagrantfile                # Local VM definitions (192.168.56.2x subnet)
├── deploy.sh                  # Execution orchestrator script (Local or standard AWS)
├── run_ansible_on_monitoring.sh # AWS deployer script running Ansible on AWS Monitoring Node
├── services/
│   └── python-app/
│       ├── app.py             # Instrumented Flask Python backend
│       └── requirements.txt   # Python client/framework requirements
└── infra/
    ├── terraform/             # Terraform configuration (main.tf, vpc.tf, instances.tf, etc.)
    └── ansible/               # Ansible Playbooks, Roles, inventory & generator
```

---

## Architecture details

- **Prometheus Scrape Configuration**:
  - Automatically scrapes `node_exporter` metrics on port `9100` from all active nodes (`monitoring`, `python-app`, `node2`).
  - Scrapes Flask metrics on port `5000` from the `python-app` node under the `/metrics` path.
- **Python App**:
  - Increments a counter (`app_requests_total`) on every request to `/`.
  - Exposes standard prometheus registry metrics on `/metrics`.
  - Deployed directly on the host under a systemd unit (`python-app.service`) and runs within a dedicated virtual environment (`/opt/python-app/venv`).

---

## How to Run

### Target 1: Local (Vagrant)
1. Ensure Vagrant and VirtualBox are installed.
2. Run the deployment orchestrator:
   ```bash
   ./deploy.sh
   ```
   Select `1` for local deployment.
3. Access Prometheus at: `http://192.168.56.24:9090`
4. Access the Flask App at: `http://192.168.56.21:5000`

### Target 2: AWS (Terraform + Ansible)

To avoid slow file uploads from your local machine, it is highly recommended to run the Ansible deployment **directly from the monitoring instance**.

1. Provision the infrastructure:
   ```bash
   cd infra/terraform
   terraform init
   terraform apply
   ```
2. Run the deployment script to configure and deploy everything:
   ```bash
   cd ../..
   ./run_ansible_on_monitoring.sh
   ```
   This will:
   * Generate a custom local inventory for the monitoring node.
   * Securely upload the SSH private key to the monitoring node.
   * Sync the Ansible playbooks and service code to AWS.
   * Connect to the monitoring host, install Ansible, and deploy Prometheus and Node Exporters using AWS's high-speed datacenter connection.

3. Prometheus will be accessible at: `http://<monitoring-public-ip>:9090`
