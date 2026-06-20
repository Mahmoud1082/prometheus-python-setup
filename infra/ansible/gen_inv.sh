#!/usr/bin/env sh
set -eu

TF_DIR="../terraform"
OUT_FILE="./inventory_aws_ssh.ini"

# Default SSH key name matches the one in variables
SSH_KEY_FILE="${SSH_KEY_FILE:-/home/kofta/Downloads/kofta-eu1.pem}"

# Requires jq
if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required. Install jq first."
  exit 1
fi

# Requires terraform outputs to exist
tf_json="$(terraform -chdir="${TF_DIR}" output -json)"
private_ips="$(printf '%s' "${tf_json}" | jq -r '.instance_private_ips_by_role.value')"
monitoring_public_ip="$(printf '%s' "${tf_json}" | jq -r '.monitoring_public_ip.value // empty')"

python_app_ip="$(printf '%s' "${private_ips}" | jq -r '.["python-app"]["python-app"] // empty')"
node2_ip="$(printf '%s' "${private_ips}" | jq -r '.node2.node2 // empty')"
monitoring_ip="$(printf '%s' "${private_ips}" | jq -r '.monitoring.monitoring // empty')"

# Jump host: use monitoring public IP (stable admin entrypoint)
if [ -n "${monitoring_public_ip}" ] && [ "${monitoring_public_ip}" != "null" ]; then
  jump_ip="${monitoring_public_ip}"
else
  echo "No monitoring public IP found. Cannot build jump-host inventory."
  exit 1
fi

# Basic sanity checks
for value in "${python_app_ip}" "${node2_ip}" "${monitoring_ip}" "${jump_ip}"; do
  if [ -z "${value}" ] || [ "${value}" = "null" ]; then
    echo "Missing required IP(s) in Terraform outputs. Run terraform apply first."
    exit 1
  fi
done

cat > "${OUT_FILE}" <<EOF
[python-app]
python-app ansible_host=${python_app_ip} ansible_user=ubuntu

[node2]
node2 ansible_host=${node2_ip} ansible_user=ubuntu

[monitoring]
monitoring ansible_host=${monitoring_ip} ansible_user=ubuntu

[all:vars]
ansible_ssh_private_key_file=${SSH_KEY_FILE}
workload_path=../../../services
env_type=aws
# We use ProxyCommand instead of ProxyJump to force the identity file into the jump hop
ansible_ssh_common_args='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ProxyCommand="ssh -i ${SSH_KEY_FILE} -W %h:%p -q ubuntu@${jump_ip} -o StrictHostKeyChecking=no"'
EOF

echo "Generated ${OUT_FILE} using monitoring/bastion jump host ${jump_ip}"
