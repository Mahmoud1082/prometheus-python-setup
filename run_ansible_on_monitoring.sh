#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANSIBLE_DIR="${ROOT_DIR}/infra/ansible"
TF_DIR="${ROOT_DIR}/infra/terraform"

# Automatically generate AWS SSH inventory from Terraform outputs
echo "[on-monitoring] Automatically regenerating inventory from Terraform..."
(cd "${ANSIBLE_DIR}" && ./gen_inv.sh)
echo


# Extract key and IP from inventory
SSH_KEY_FILE=$(grep "ansible_ssh_private_key_file=" "${ANSIBLE_DIR}/inventory_aws_ssh.ini" | cut -d'=' -f2)
JUMP_IP=$(grep "ProxyCommand" "${ANSIBLE_DIR}/inventory_aws_ssh.ini" | sed -n 's/.*ubuntu@\([0-9.]*\).*/\1/p')

python_app_ip=$(grep "python-app ansible_host=" "${ANSIBLE_DIR}/inventory_aws_ssh.ini" | sed -n 's/.*ansible_host=\([0-9.]*\).*/\1/p')
node2_ip=$(grep "node2 ansible_host=" "${ANSIBLE_DIR}/inventory_aws_ssh.ini" | sed -n 's/.*ansible_host=\([0-9.]*\).*/\1/p')

if [[ -z "${JUMP_IP}" || -z "${SSH_KEY_FILE}" ]]; then
  echo "ERROR: Could not parse jump IP or private key from inventory_aws_ssh.ini"
  exit 1
fi

echo "Parsed configuration:"
echo "  - Monitoring Public IP: ${JUMP_IP}"
echo "  - Private Key Path: ${SSH_KEY_FILE}"
echo "  - Python App Private IP: ${python_app_ip}"
echo "  - Node2 Private IP: ${node2_ip}"
echo

# 1. Create inventory for running on the monitoring node
ON_MON_INV="${ANSIBLE_DIR}/inventory_on_monitoring.ini"
echo "[on-monitoring] Creating ${ON_MON_INV}..."
cat > "${ON_MON_INV}" <<EOF
[python-app]
python-app ansible_host=${python_app_ip} ansible_user=ubuntu

[node2]
node2 ansible_host=${node2_ip} ansible_user=ubuntu

[monitoring]
monitoring ansible_host=localhost ansible_connection=local

[all:vars]
ansible_ssh_private_key_file=/home/ubuntu/.ssh/id_rsa
workload_path=/home/ubuntu/prometheus-setup/services
env_type=aws
ansible_ssh_common_args='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null'
EOF

# 2. Upload SSH key to monitoring host
echo "[on-monitoring] Uploading SSH private key to monitoring host..."
scp -i "${SSH_KEY_FILE}" -o StrictHostKeyChecking=no "${SSH_KEY_FILE}" "ubuntu@${JUMP_IP}:~/.ssh/id_rsa"
ssh -i "${SSH_KEY_FILE}" -o StrictHostKeyChecking=no "ubuntu@${JUMP_IP}" "chmod 600 ~/.ssh/id_rsa"

# 3. Synchronize ansible and services directories to monitoring host
echo "[on-monitoring] Syncing project files to monitoring host..."
rsync -avz -e "ssh -i ${SSH_KEY_FILE} -o StrictHostKeyChecking=no" \
  --exclude=".*" \
  --exclude="*.pem" \
  --exclude="terraform.tfstate*" \
  --exclude=".terraform/" \
  "${ROOT_DIR}/" "ubuntu@${JUMP_IP}:~/prometheus-setup/"

# 4. SSH into monitoring host, install Ansible, and run playbook
echo "[on-monitoring] Connecting to monitoring host to install Ansible and run playbook..."
ssh -i "${SSH_KEY_FILE}" -o StrictHostKeyChecking=no "ubuntu@${JUMP_IP}" bash -c "'
  set -euo pipefail
  echo \"Updating system and installing Ansible...\"
  sudo apt-get update
  sudo apt-get install -y ansible jq rsync
  
  echo \"Installing Ansible Galaxy requirements...\"
  ansible-galaxy collection install -r ~/prometheus-setup/infra/ansible/requirements.yml
  
  echo \"Running playbook...\"
  cd ~/prometheus-setup/infra/ansible
  ansible-playbook -i inventory_on_monitoring.ini site.yml
'"

echo
echo "[on-monitoring] Deployment from monitoring host completed successfully!"
