# 01 · Minikube on two drivers

Run the same two-replica NGINX Deployment and ClusterIP Service in a Docker node and a KVM virtual machine. Both use containerd. See Actions for live checks.

On Linux with Minikube, kubectl, Docker, KVM/libvirt and curl, run separately with port 8080 free:

```bash
bash verify.sh docker-lab docker
minikube stop -p docker-lab
bash verify.sh vm-lab kvm2
minikube stop -p vm-lab
```

Delete only these newly created lab profiles after review with `minikube delete -p docker-lab` and `minikube delete -p vm-lab`. CI runners are disposable.

## How it works

```mermaid
flowchart LR
  A[Docker node] --> C[containerd]
  B[KVM guest] --> D[containerd]
  C --> E[Two NGINX pods]
  D --> F[Two NGINX pods]
```

The driver provisions the node. The runtime launches containers inside that node. Each job gets an isolated Ubuntu runner and the same `app.yaml`. The Service selector follows the Pod template label `app: lab01-web` across replacements. Readiness gates normal Service traffic. Two replicas on one node do not provide node-level redundancy.

| Check | What it demonstrates |
| --- | --- |
| Node Ready and Deployment rollout | The node accepts workloads and both replicas became available |
| SHA-256 of app.yaml | The compared manifest bytes match |
| wget from a Pod to web.default.svc.cluster.local | Cluster DNS and the Service path return the NGINX page |
| curl through 127.0.0.1:8080 | The forwarded request returns HTTP 200 and the expected page |

## Reproduce in Actions

Choose **Actions → Dual driver verification → Run workflow** on main. No cloud credentials are needed. The KVM job requires nested virtualization and installs libvirt on its temporary Linux runner. For local use, check [KVM prerequisites](https://minikube.sigs.k8s.io/docs/drivers/kvm2/) and [Docker prerequisites](https://minikube.sigs.k8s.io/docs/drivers/docker/). Use fresh profiles, the default Minikube home, and 2 CPUs and 3072 MiB per profile. Minikube may change your active context. The script targets its named context explicitly.

## Debugging a real failure

In the [first VM run](https://github.com/Umairkhan603/minikube-dual-driver-lab/actions/runs/50402072261), both web Pods were ready while CoreDNS reported a readiness error. The first lookup failed with `wget: bad address`. The script now waits for CoreDNS and retries the application request up to 12 times before failing. If it persists, inspect the DNS logs and EndpointSlices:

```bash
kubectl --context vm-lab -n kube-system logs deployment/coredns --tail=30
kubectl --context vm-lab -n default get endpointslices -l kubernetes.io/service-name=web
kubectl --context vm-lab -n default get pods --show-labels
```

## Verified results

[Run 50402505652](https://github.com/Umairkhan603/minikube-dual-driver-lab/actions/runs/50402505652) passed on both drivers. Each node reached Ready, both replicas ran, the Service returned NGINX content, and both forwarded requests returned HTTP 200. Selected lines from the two jobs are reproduced below.

![Selected Minikube profile and request results](evidence.png)
