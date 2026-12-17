#!/usr/bin/env bash
kubectl --kubeconfig bootstrap/dgx/cluster-config/kubeconfig apply -f bootstrap/flux-instance-multi.yaml
