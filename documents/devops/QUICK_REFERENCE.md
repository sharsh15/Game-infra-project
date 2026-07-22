# DevOps Interview - Quick Reference Card

## 🎯 **30-Second Elevator Pitch**

"I design and maintain production infrastructure for a game backend on AWS. I use Terraform for Infrastructure as Code, Kubernetes for orchestration, Jenkins for CI/CD, and Prometheus/Grafana for monitoring. The system auto-scales from 5-15 pods across 4 regions, handles traffic spikes automatically, and maintains 99.9% uptime."

---

## 📋 **Main Points (2-3 minutes)**

### **1. Infrastructure as Code**
- Terraform for multi-region EKS clusters (5 regions)
- VPC with private/public subnets, multi-AZ
- AWS Global Accelerator for global traffic routing
- Auto-scaling node groups (2-10 nodes)

### **2. Kubernetes & Auto-Scaling**
- HPA: 5-15 pods based on CPU (60%) and memory (70%)
- Cluster Autoscaler for node scaling
- Health probes (startup, readiness, liveness)
- Resource limits and requests

### **3. CI/CD Pipeline**
- Jenkins pipeline: SonarQube → Build → Push → Deploy
- Multi-region deployments (parameterized)
- Automated email notifications
- Quality gates and error handling

### **4. Monitoring & Observability**
- Prometheus + Grafana stack
- Custom dashboards (backend metrics, HPA, cluster health)
- 30-day data retention
- Real-time alerting capabilities

### **5. Security**
- AWS Secrets Manager (no hardcoded secrets)
- External Secrets Operator for Kubernetes
- IRSA (IAM Roles for Service Accounts)
- RBAC and network security

### **6. Multi-Region & HA**
- 4 regions with Global Accelerator
- Automatic failover and health checks
- Low-latency routing to nearest region

---

## 💡 **Key Numbers to Remember**

- **Pods**: 5-15 (auto-scaling)
- **Regions**: 4 (India, N.Virginia, Frankfurt, Seoul)
- **Nodes**: 2-10 per region
- **CPU Threshold**: 60%
- **Memory Threshold**: 70%
- **Scale-up Time**: 60 seconds
- **Monitoring Retention**: 30 days
- **Uptime Target**: 99.9%

---

## 🔧 **Tech Stack**

**Cloud**: AWS (EKS, VPC, Global Accelerator, Secrets Manager, IAM)  
**Containers**: Docker, Kubernetes  
**CI/CD**: Jenkins, Git, Docker Hub  
**Monitoring**: Prometheus, Grafana, AlertManager  
**IaC**: Terraform  
**Scripting**: Bash, YAML  

---

## ❓ **Common Questions**

**Q: How do you handle failures?**  
A: Health probes, auto-restart, HPA scaling, cluster autoscaler, Global Accelerator failover

**Q: How do you ensure security?**  
A: AWS Secrets Manager, IRSA, RBAC, no hardcoded secrets, security groups

**Q: How do you optimize costs?**  
A: Auto-scaling, right-sized instances, monitoring for underutilized resources

**Q: How do you handle deployments?**  
A: Jenkins pipeline → SonarQube → Docker build → Rolling updates → Health checks → Auto-rollback

---

## 🎤 **Delivery Tips**

1. Start with the elevator pitch
2. Go deeper on 2-3 areas they ask about
3. Use specific numbers and metrics
4. Mention challenges and solutions
5. Connect technical work to business impact

---

**Practice saying this out loud 3-5 times before the interview!**
