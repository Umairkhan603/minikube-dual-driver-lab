# Minikube on Docker and KVM

[![CI](https://github.com/Umairkhan603/minikube-docker-vs-kvm/actions/workflows/lab.yml/badge.svg?branch=main)](https://github.com/Umairkhan603/minikube-docker-vs-kvm/actions/workflows/lab.yml)

[Compare the two drivers](#run-both-profiles) · [Source](app.yaml) · [Tests](verify.sh)

I ran the same two NGINX replicas on a Docker node and a KVM virtual machine. Both used containerd. The most useful difference showed up during startup, when Kubernetes reported two ready Pods but the first DNS lookup still failed.

> **Test result**  Both drivers returned HTTP 200. The in-cluster request also reached NGINX by its Service name. [View the run](https://github.com/Umairkhan603/minikube-docker-vs-kvm/actions/runs/50402505652)

## Why check two network paths?

A port-forward selects a Pod and opens a tunnel. That can work even when Service discovery is broken. The second check runs inside the cluster and asks DNS for `web.default.svc.cluster.local`. Comparing the two answers narrows the search when a rollout looks healthy but the site is unreachable.

| Profile | Node | Runtime | Ready Pods | Forwarded HTTP |
| --- | --- | --- | ---: | ---: |
| docker-lab | Docker container | containerd | 2 | 200 |
| vm-lab | KVM guest | containerd | 2 | 200 |

The comparison covers portability. Neither job measures throughput or node-level availability.

## Run both profiles

On Linux with Minikube, kubectl, Docker, KVM/libvirt and curl, run separately with port 8080 free:

```bash
git clone https://github.com/Umairkhan603/minikube-docker-vs-kvm.git
cd minikube-docker-vs-kvm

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

## Run on GitHub Actions

Choose **Actions → Dual driver verification → Run workflow** on main. No cloud credentials are needed. The KVM job requires nested virtualization and installs libvirt on its temporary Linux runner. For local use, check [KVM prerequisites](https://minikube.sigs.k8s.io/docs/drivers/kvm2/) and [Docker prerequisites](https://minikube.sigs.k8s.io/docs/drivers/docker/). Use fresh profiles, the default Minikube home, and 2 CPUs and 3072 MiB per profile. Minikube may change your active context. The script targets its named context explicitly.

## Why the first VM run failed

In the [first VM run](https://github.com/Umairkhan603/minikube-docker-vs-kvm/actions/runs/50402072261), both web Pods were ready while CoreDNS reported a readiness error. The first lookup failed with `wget: bad address`. The script now waits for CoreDNS and retries the application request up to 12 times before failing. If it persists, inspect the DNS logs and EndpointSlices:

```bash
kubectl --context vm-lab -n kube-system logs deployment/coredns --tail=30
kubectl --context vm-lab -n default get endpointslices -l kubernetes.io/service-name=web
kubectl --context vm-lab -n default get pods --show-labels
```

## Verified results

[Run 50402505652](https://github.com/Umairkhan603/minikube-docker-vs-kvm/actions/runs/50402505652) passed on both drivers. Each node reached Ready, both replicas ran, the Service returned NGINX content, and both forwarded requests returned HTTP 200. Selected lines from the two jobs are reproduced below.

![Selected Minikube profile and request results](evidence.png)

## More projects

[Stockroom · Docker Releases and Rollbacks](https://github.com/Umairkhan603/stockroom-docker-releases) · [Stockroom · NGINX Outage Recovery](https://github.com/Umairkhan603/stockroom-nginx-recovery) · [ECS Fargate · Load Balancing and Failover](https://github.com/Umairkhan603/ecs-fargate-load-balancing) · [AWS VPC Routing with Terraform](https://github.com/Umairkhan603/terraform-aws-vpc-routing) · [Stockroom · Serverless Inventory API](https://github.com/Umairkhan603/stockroom-inventory-api)
