#!/bin/bash

# Kubernetes Polling Application Deployment Script
# This script deploys the complete polling application stack

echo "Starting Kubernetes Polling Application Deployment..."

# Deploy cAdvisor monitoring
echo "Deploying cAdvisor monitoring..."
kubectl apply -f cadvisor.daemonset.yaml

# Deploy PostgreSQL with persistent storage
echo "Deploying PostgreSQL database..."
kubectl apply -f postgres.secret.yaml \
-f postgres.configmap.yaml \
-f postgres.volume.yaml \
-f postgres.deployment.yaml \
-f postgres.service.yaml

# Deploy Redis
echo "Deploying Redis queue..."
kubectl apply -f redis.configmap.yaml \
-f redis.deployment.yaml \
-f redis.service.yaml

# Deploy applications
echo "Deploying applications..."
kubectl apply -f poll.deployment.yaml \
-f worker.deployment.yaml \
-f result.deployment.yaml \
-f poll.service.yaml \
-f result.service.yaml \
-f poll.ingress.yaml \
-f result.ingress.yaml

# Deploy Traefik load balancer
echo "Deploying Traefik load balancer..."
kubectl apply -f traefik.rbac.yaml \
-f traefik.deployment.yaml \
-f traefik.service.yaml

echo "Waiting for deployments to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/postgres-deployment -n default
kubectl wait --for=condition=available --timeout=300s deployment/redis-deployment -n default
kubectl wait --for=condition=available --timeout=300s deployment/poll-deployment -n default
kubectl wait --for=condition=available --timeout=300s deployment/worker-deployment -n default
kubectl wait --for=condition=available --timeout=300s deployment/result-deployment -n default
kubectl wait --for=condition=available --timeout=300s deployment/traefik-deployment -n kube-public

echo "Creating database table..."
# Get the PostgreSQL pod name
POSTGRES_POD=$(kubectl get pods -n default -l app=postgres -o jsonpath='{.items[0].metadata.name}')
echo "CREATE TABLE votes (id text PRIMARY KEY, vote text NOT NULL);" | kubectl exec -i $POSTGRES_POD -n default -- psql -U poll_user -d poll_db

echo "Setting up DNS entries..."
# Get external IPs of nodes
EXTERNAL_IPS=$(kubectl get nodes -o jsonpath='{.items[*].status.addresses[?(@.type=="ExternalIP")].address}')
if [ -z "$EXTERNAL_IPS" ]; then
    # Fallback to internal IPs if no external IPs
    EXTERNAL_IPS=$(kubectl get nodes -o jsonpath='{.items[*].status.addresses[?(@.type=="InternalIP")].address}')
fi

# Add DNS entries to /etc/hosts
echo "$EXTERNAL_IPS poll.dop.io result.dop.io" | sudo tee -a /etc/hosts

echo "Deployment completed!"
echo ""
echo "Access URLs:"
echo "   Poll Application:    http://poll.dop.io:31621"
echo "   Result Application:  http://result.dop.io:31621"
echo ""
echo "Monitoring:"
echo "   cAdvisor: Available on all nodes at port 8080"
echo ""
echo "Useful commands:"
echo "   kubectl get pods -A"
echo "   kubectl get services -A"
echo "   kubectl logs -f deployment/poll-deployment -n default"
echo "   kubectl logs -f deployment/worker-deployment -n default"