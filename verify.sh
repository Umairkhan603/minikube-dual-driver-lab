#!/usr/bin/env bash
set -euo pipefail
profile=${1:?Supply a new Minikube profile}
driver=${2:?Supply docker or kvm2}
cd "$(dirname "$0")"
if [[ -e "${MINIKUBE_HOME:-$HOME/.minikube}/profiles/$profile" ]] || kubectl config get-contexts -o name | grep -Fxq "$profile"; then
  echo "Choose a fresh profile name"; exit 1
fi
k() { kubectl --context "$profile" --namespace default "$@"; }
minikube start -p "$profile" --driver="$driver" --cpus=2 --memory=3072 --container-runtime=containerd
minikube profile list
k wait --for=condition=Ready nodes --all --timeout=180s
k get nodes -o wide
sha256sum app.yaml
k apply -f app.yaml
k rollout status deployment/web --timeout=180s
k get pods -o wide
k get svc web
k get endpointslices -l kubernetes.io/service-name=web
# A second path tests cluster DNS and the actual Service, independently of the tunnel.
kubectl --context "$profile" -n kube-system rollout status deployment/coredns --timeout=180s
for attempt in {1..12}; do
  if k exec deployment/web -- wget -T 5 -qO- http://web.default.svc.cluster.local/ | grep -i 'Welcome to nginx'; then
    break
  fi
  if (( attempt == 12 )); then echo "Service check failed"; exit 1; fi
  sleep 3
done
body=$(mktemp)
k port-forward --address 127.0.0.1 svc/web 8080:80 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; rm -f "$body"' EXIT
sleep 2
kill -0 "$pid"
status=$(curl --retry 6 --retry-connrefused --max-time 10 -sS -o "$body" -w '%{http_code}' http://127.0.0.1:8080/)
echo "$profile HTTP $status"
test "$status" = 200
grep -i 'Welcome to nginx' "$body"
