#!/usr/bin/env bash

set -e

script_dir="$(dirname "$0")"
talos_node="${TALOS_NODE:-10.0.1.158}"
talos_config="$script_dir/cluster-config/talosconfig"
kube_config="$script_dir/cluster-config/kubeconfig"

talosctl --talosconfig "$talos_config" --endpoints "$talos_node" --nodes "$talos_node" kubeconfig "$kube_config" --force --merge=false
kubectl --kubeconfig "$kube_config" config set-cluster dgx --server="https://${talos_node}:6443" --tls-server-name=127.0.0.1

helm upgrade --install cilium oci://quay.io/cilium/charts/cilium \
  --version 1.20.5 \
  --namespace kube-system \
  --create-namespace \
  --kubeconfig "$kube_config" \
  --set bpf.masquerade=true \
  --set bpf.hostLegacyRouting=true \
  --set cgroup.autoMount.enabled=false \
  --set-string cgroup.hostRoot=/sys/fs/cgroup \
  --set-string dnsPolicy=ClusterFirstWithHostNet \
  --set envoy.enabled=false \
  --set hubble.enabled=false \
  --set ipam.mode=kubernetes \
  --set-string k8sServiceHost=localhost \
  --set k8sServicePort=7445 \
  --set kubeProxyReplacement=true \
  --set operator.replicas=1 \
  --set-json 'securityContext.capabilities.ciliumAgent=["CHOWN","KILL","NET_ADMIN","NET_RAW","IPC_LOCK","SYS_ADMIN","SYS_RESOURCE","DAC_OVERRIDE","FOWNER","SETGID","SETUID"]' \
  --set-json 'securityContext.capabilities.cleanCiliumState=["NET_ADMIN","SYS_ADMIN","SYS_RESOURCE"]' \
  --wait \
  --timeout 15m

helm upgrade --install flux-operator oci://ghcr.io/controlplaneio-fluxcd/charts/flux-operator \
  --version 0.64.0 \
  --namespace flux-system \
  --create-namespace \
  --kubeconfig "$kube_config" \
  --set resources.limits.cpu=500m \
  --set web.enabled=false \
  --wait \
  --timeout 15m
