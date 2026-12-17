#!/usr/bin/env bash

talos_version="$(talosctl version --client --short | awk '$1 == "Talos" { print $2 }')"
schematic_id="$(curl --fail --silent --show-error --request POST \
  --data-binary @schematic.yaml \
  https://factory.talos.dev/schematics | \
  jq --exit-status --raw-output '.id | strings | select(test("^[0-9a-f]{64}$"))')"
install_image="factory.talos.dev/metal-installer-secureboot/${schematic_id}:${talos_version}"

mkdir -p "cluster-config"

if [[ ! -s "cluster-config/secrets.yaml" ]]; then
  talosctl gen secrets --output-file "cluster-config/secrets.yaml"
fi

talosctl gen config dgx https://127.0.0.1:6443 \
  --talos-version "$talos_version" \
  --install-image "$install_image" \
  --with-secrets "cluster-config/secrets.yaml" \
  --output "cluster-config" \
  --output-types controlplane,talosconfig \
  --with-docs=false \
  --with-examples=false \
  --force \
  --config-patch-control-plane "./patches/install-storage.yaml" \
  --config-patch-control-plane "./patches/kubernetes.yaml" \
  --config-patch-control-plane "./patches/discovery.yaml" \
  --config-patch-control-plane "./patches/audit.yaml" \
  --config-patch-control-plane "./patches/encryption.yaml"
