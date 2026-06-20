#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANSIBLE_DIR="${ROOT_DIR}/infra/ansible"
TF_DIR="${ROOT_DIR}/infra/terraform"

print_header() {
  echo "=================================================="
  echo " Prometheus + Python App + Node Exporter deployer"
  echo "=================================================="
}

run_local() {
  echo
  echo "[local] Starting Vagrant machines..."
  cd "${ROOT_DIR}"
  vagrant up

  echo
  echo "[local] Running Ansible playbook with local inventory..."
  cd "${ANSIBLE_DIR}"
  ansible-playbook -i inventory.ini site.yml

  echo
  echo "[local] Done."
  echo "Tip: Re-run specific role with tags, e.g.:"
  echo "  ansible-playbook -i inventory.ini site.yml --tags python_app"
}

run_aws() {
  echo
  echo "[aws] This will:"
  echo "  1) terraform apply"
  echo "  2) generate AWS SSH inventory"
  echo "  3) run ansible-playbook against AWS hosts"
  echo

  read -r -p "AWS EC2 key pair name [kofta-eu]: " SSH_KEY_NAME
  SSH_KEY_NAME="${SSH_KEY_NAME:-kofta-eu}"

  DEFAULT_KEY_FILE="/home/${USER}/Downloads/${SSH_KEY_NAME}.pem"
  if [[ "${SSH_KEY_NAME}" == "kofta-eu" && -f "/home/${USER}/Downloads/kofta-eu1.pem" ]]; then
    DEFAULT_KEY_FILE="/home/${USER}/Downloads/kofta-eu1.pem"
  fi

  read -r -p "Path to local private key PEM [${DEFAULT_KEY_FILE}]: " SSH_KEY_FILE
  SSH_KEY_FILE="${SSH_KEY_FILE:-${DEFAULT_KEY_FILE}}"

  if [[ ! -f "${SSH_KEY_FILE}" ]]; then
    echo "ERROR: SSH key file not found: ${SSH_KEY_FILE}"
    exit 1
  fi

  chmod 400 "${SSH_KEY_FILE}" || true

  echo
  echo "[aws] Running terraform init/apply..."
  cd "${TF_DIR}"
  terraform init
  terraform apply -var="ssh_key_name=${SSH_KEY_NAME}"

  echo
  echo "[aws] Generating Ansible inventory from terraform outputs..."
  cd "${ANSIBLE_DIR}"
  chmod +x ./gen_inv.sh
  SSH_KEY_FILE="${SSH_KEY_FILE}" ./gen_inv.sh

  echo
  echo "[aws] Preview generated inventory:"
  ansible-inventory -i inventory_aws_ssh.ini --graph

  echo
  read -r -p "Proceed with ansible-playbook on AWS? [y/N]: " CONFIRM
  CONFIRM="${CONFIRM:-N}"
  if [[ "${CONFIRM}" =~ ^[Yy]$ ]]; then
    ansible-playbook -i inventory_aws_ssh.ini site.yml
    echo
    echo "[aws] Done."
  else
    echo "[aws] Skipped playbook run."
  fi
}

main() {
  print_header
  echo
  echo "Choose deployment target:"
  echo "  1) local (Vagrant + inventory.ini)"
  echo "  2) aws   (Terraform + generated inventory_aws_ssh.ini)"
  echo
  read -r -p "Enter choice [1 or 2]: " CHOICE
  if [[ "${CHOICE}" == "1" ]]; then
    run_local
  elif [[ "${CHOICE}" == "2" ]]; then
    run_aws
  else
    echo "Invalid choice"
    exit 1
  fi
}

main
