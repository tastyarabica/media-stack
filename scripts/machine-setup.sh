#!/usr/bin/env bash
set -euo pipefail

if ! ls /usr/lib/wsl/lib/libcuda.so* >/dev/null 2>&1; then
  echo "No NVIDIA WSL driver found in /usr/lib/wsl/lib - install/update the Windows driver" >&2
  exit 1
fi

if ! command -v nvidia-ctk >/dev/null 2>&1; then
  curl -fsSL https://nvidia.github.io/libnvidia-container/stable/rpm/nvidia-container-toolkit.repo \
    -o /etc/yum.repos.d/nvidia-container-toolkit.repo
  dnf install -y nvidia-container-toolkit
fi

# Regenerate the GPU spec on every VM boot, before containers are restarted
cat > /etc/systemd/system/nvidia-cdi-gen.service <<'EOF'
[Unit]
Description=Regenerate NVIDIA CDI spec
Before=podman-restart.service

[Service]
Type=oneshot
ExecStart=/usr/bin/nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable nvidia-cdi-gen.service
mkdir -p /etc/cdi
nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml
nvidia-ctk cdi list