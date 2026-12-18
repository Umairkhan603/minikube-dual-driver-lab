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
