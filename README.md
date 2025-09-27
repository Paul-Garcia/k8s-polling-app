# Kubernetes Polling Application

Voting app with Redis queue, PostgreSQL database, and Traefik load balancer.

## Architecture
```
Poll (Flask) → Redis → Worker (Java) → PostgreSQL → Result (Node.js)
```

## Quick Start

```bash
# Deploy everything
./deploy.sh

# Create database table
echo "CREATE TABLE votes (id text PRIMARY KEY, vote text NOT NULL);" | kubectl exec -i <postgres-pod> -- psql -U poll_user -d poll_db

# Setup DNS
echo "127.0.0.1 poll.dop.io result.dop.io" | sudo tee -a /etc/hosts
```

## Access URLs
- **Vote**: http://poll.dop.io:31621
- **Results**: http://result.dop.io:31621

## Components
- **Poll**: Voting interface (2 replicas)
- **Redis**: Message queue
- **Worker**: Vote processing
- **PostgreSQL**: Database
- **Result**: Results display (2 replicas)
- **Traefik**: Load balancer

## Commands
```bash
kubectl get pods -A
kubectl logs -f deployment/poll-deployment
kubectl exec -it <postgres-pod> -- psql -U poll_user -d poll_db -c "SELECT * FROM votes;"
```