# Prometheus Monitoring Stack with Python Flask Application

## Overview

This project provides an automated infrastructure and monitoring setup using **Prometheus**, **Node Exporter**, **Python Flask**, **Terraform**, **Ansible**, and **Vagrant**.

The environment consists of three nodes:

* **Monitoring Node**

  * Hosts Prometheus for metrics collection and monitoring.

* **Python Application Node**

  * Runs a Flask application instrumented with Prometheus metrics.
  * Runs Node Exporter to expose system-level metrics.

* **Secondary Node**

  * Runs Node Exporter for infrastructure monitoring.

The solution supports deployment in both:

* **Local environments** using Vagrant and VirtualBox.
* **AWS environments** using Terraform and Ansible.

---

## Features

* Automated infrastructure provisioning.
* Automated configuration management with Ansible.
* Prometheus monitoring and metrics collection.
* Python Flask application with native Prometheus instrumentation.
* Node Exporter deployment on all monitored nodes.
* Systemd-managed application service.
* Support for both local and cloud deployments.

---

## Project Structure

```text
prometheus-python-setup/
├── Vagrantfile
├── deploy.sh
├── run_ansible_on_monitoring.sh
├── services/
│   └── python-app/
│       ├── app.py
│       └── requirements.txt
└── infra/
    ├── terraform/
    └── ansible/
```

### Key Components

| Component                      | Description                                                     |
| ------------------------------ | --------------------------------------------------------------- |
| `Vagrantfile`                  | Defines local virtual machines for development and testing      |
| `deploy.sh`                    | Deployment orchestrator for local and standard AWS deployments  |
| `run_ansible_on_monitoring.sh` | Executes Ansible deployment from the monitoring instance in AWS |
| `services/python-app`          | Flask application source code and dependencies                  |
| `infra/terraform`              | Infrastructure provisioning configuration                       |
| `infra/ansible`                | Configuration management, roles, inventories, and playbooks     |

---

## Architecture

### Monitoring Flow

Prometheus automatically collects metrics from:

* All Node Exporter instances on port **9100**
* The Flask application metrics endpoint on port **5000**

### Python Application

The Flask service:

* Exposes an HTTP endpoint (`/`)
* Increments the custom metric `app_requests_total` for every request
* Exposes Prometheus metrics through the `/metrics` endpoint

The application runs:

* As a Systemd service (`python-app.service`)
* Inside a dedicated Python virtual environment:

```bash
/opt/python-app/venv
```

### Metrics Endpoints

| Service           | Endpoint                        |
| ----------------- | ------------------------------- |
| Node Exporter     | `http://<host>:9100/metrics`    |
| Flask Application | `http://<host>:5000/metrics`    |
| Prometheus        | `http://<monitoring-host>:9090` |

---

# Local Deployment (Vagrant)

## Prerequisites

* Vagrant
* VirtualBox

## Deploy

```bash
./deploy.sh
```

Choose:

```text
1 - Local Deployment
```

## Access Services

### Prometheus

```text
http://192.168.56.24:9090
```

### Flask Application

```text
http://192.168.56.21:5000
```

---

# AWS Deployment (Terraform + Ansible)

For improved deployment speed, Ansible is executed directly from the monitoring instance rather than from the local machine.

## Step 1: Provision Infrastructure

```bash
cd infra/terraform

terraform init
terraform apply
```

## Step 2: Deploy Services

```bash
cd ../..

./run_ansible_on_monitoring.sh
```

This process will:

1. Generate a dynamic inventory for the monitoring node.
2. Securely upload the SSH private key.
3. Synchronize Ansible playbooks and application code.
4. Install Ansible on the monitoring server.
5. Configure Prometheus, Node Exporters, and the Flask application.
6. Execute deployments using AWS internal networking for faster provisioning.

## Access Prometheus

```text
http://<monitoring-public-ip>:9090
* AWS EC2
