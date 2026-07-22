# Game Backend Infrastructure Overview

## 🌍 Multi-Region Architecture

We've built a multi-region game backend to serve players worldwide with low latency:

- **Mumbai (India)** - ap-south-1: Serves players in South Asia
- **North Virginia (USA)** - us-east-1: Serves players in North America
- **Seoul (South Korea)** - ap-northeast-2: Serves players in East Asia
- **Frankfurt (Germany)** - eu-central-1: Serves players in Europe

**Benefits:**
- Lower latency for players worldwide
- Redundancy if one region has issues
- Better user experience globally

## 🏢 AWS Services Overview

### Amazon EKS (Elastic Kubernetes Service)
- **What it is:** Managed Kubernetes service for container orchestration
- **What it does:** Runs your game backend code in containers across multiple servers
- **Benefits:** Auto-scales based on player load, handles server failures, manages application lifecycle

### Amazon VPC (Virtual Private Cloud)
- **What it is:** Private network in the cloud
- **What it does:** Creates secure, isolated environment for your game servers
- **Benefits:** Keeps your game data secure and organized

### Subnets
- **Public Subnets:** For internet-accessible components (load balancers)
- **Private Subnets:** For game servers hidden from direct internet access
- **Why both:** Enhanced security - only necessary components exposed to internet

### Gateways
- **Internet Gateway:** Allows public servers to connect to the internet
- **NAT Gateway:** Enables private servers to access internet without being exposed

### Route Tables
- **What they do:** Direct network traffic (like traffic signs for data)
- **Types:**
  - Public routes: Send traffic to the internet gateway
  - Private routes: Send traffic through the NAT gateway

### IAM (Identity and Access Management)
- **What it is:** AWS's security system controlling access permissions
- **Key roles:**
  - EKS Cluster Role: Manages cluster operations
  - Node Group Role: Allows game servers to access AWS services
  - EBS CSI Driver Role: Manages storage volumes
  - Test Role: For testing AWS service access

### EBS CSI Driver
- **What it is:** Enables persistent storage for your game
- **What it does:** Ensures player data persists even if servers restart

## 🎮 Game-Specific Components

### MongoDB Atlas
- **What it is:** Cloud database service
- **Stores:** Player accounts, game progress, leaderboards
- **Benefits:** Managed service with automatic backups and global distribution

### Redis
- **What it is:** Fast in-memory cache
- **Stores:** Active sessions, leaderboard cache, temporary game state
- **Benefits:** Much faster than database queries for frequently accessed data

### AWS GameLift
- **What it is:** Game server hosting service
- **What it does:** Handles real-time multiplayer game sessions
- **Benefits:** Optimized for low-latency multiplayer gaming

## 🔧 Infrastructure Management

### Terraform
- **What it is:** Infrastructure as Code tool
- **Benefits:**
  - Reproducible deployments
  - Version control for infrastructure
  - Easy multi-region deployment
  - Simple infrastructure recreation

### Kubernetes (via EKS)
- **What it is:** Container orchestration platform
- **Benefits:**
  - Automatic scaling based on load
  - Self-healing (restarts failed servers)
  - Load balancing across servers
  - Zero-downtime updates

## 🔄 How It All Works Together

### Player Experience Flow
1. Player connects → Request goes to nearest region
2. Load balancer → Routes to available game server
3. Game server → Processes game logic
4. Database → Stores/retrieves player data
5. Cache → Speeds up frequent requests
6. Response → Sent back to player

### Scaling Flow
1. More players join → Kubernetes automatically adds more servers
2. Load decreases → Kubernetes removes unnecessary servers
3. Server fails → Kubernetes automatically replaces it
4. Updates → Kubernetes rolls out new versions without downtime

## 🛡️ Security Features
- Private subnets: Game servers not directly accessible from internet
- IAM roles: Each component has minimal required permissions
- VPC isolation: Each region has its own private network
- Encrypted storage: All data encrypted at rest and in transit

## 💰 Cost Optimization
- Auto-scaling: Only pay for servers you actually use
- Multi-region: Better performance reduces player churn
- Managed services: Less operational overhead
- Spot instances: Can use cheaper instances for non-critical workloads

## 🔄 Deployment Process
1. Terraform creates all AWS infrastructure
2. Kubernetes deploys game backend containers
3. Load balancers start routing traffic
4. Monitoring begins tracking performance
5. Auto-scaling adjusts based on player load

## 📚 Terraform Components Explained

### addons.tf
- **CoreDNS:** Internal DNS service for cluster communication
- **kube-proxy:** Handles network traffic inside the cluster
- **VPC CNI:** Gives each pod an IP address from your VPC
- **EBS CSI Driver:** Enables persistent storage with EBS volumes

### aws-auth.tf
- Maps AWS IAM identities to Kubernetes RBAC permissions
- Configures which roles can join the cluster as nodes
- Defines which users can access the cluster as admins

### eks.tf
- Creates the EKS cluster and required IAM roles
- Sets up the control plane in specified VPC subnets
- Attaches necessary policies for cluster operation

### iam-ebs-irsa.tf
- Enables pods to securely use EBS volumes
- Creates IAM policy for EBS operations
- Establishes trust relationship between Kubernetes and AWS IAM

### iam-oidc.tf
- Sets up OpenID Connect for secure pod authentication
- Enables IAM Roles for Service Accounts (IRSA)
- Secures communication between EKS and AWS services

### iam-test.tf
- Creates test role for S3 bucket access
- Demonstrates secure AWS service access from pods
- Shows how to limit permissions to specific service accounts

### internetgateway.tf
- Creates and attaches Internet Gateway to VPC
- Enables public internet access for public subnets

### natgateway.tf
- Sets up NAT Gateway for private subnet internet access
- Creates Elastic IP for stable outbound connectivity
- Allows private instances to access internet securely

### nodes.tf
- Creates worker node IAM roles and policies
- Configures EKS node group with t3.medium instances
- Sets up auto-scaling from 2-5 nodes based on demand

### provider.tf
- Configures Terraform providers (AWS, Kubernetes, Helm)
- Sets up authentication to EKS cluster
- Defines required provider versions

### routes.tf
- Creates public and private route tables
- Configures private routes through NAT Gateway
- Sets public routes through Internet Gateway

### subnet.tf
- Creates 2 private subnets for EKS nodes
- Creates 2 public subnets for load balancers
- Spans multiple availability zones for high availability

### vpc.tf
- Creates VPC with CIDR block 10.0.0.0/16
- Tags VPC for EKS cluster integration
- Provides network foundation for all components 