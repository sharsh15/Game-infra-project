# Sample_Architecture_Game_Project

## **1. Global Users & Entry Point**
- **Global Users** (gamers from anywhere in the world) connect to our backend using a single DNS endpoint.
- **AWS Global Accelerator** provides two static IPs and acts as the global entry point, intelligently routing user traffic to the closest healthy AWS region for the lowest latency.
---

## **2. Global**** ****Accelerator**
- **Global Accelerator** is configured with three endpoint groups, each corresponding to a different AWS region:
- **ap-south-1** (Asia Pacific South, e.g., Mumbai)
- **eu-west-1** (Europe West, e.g., Ireland)
- **ap-southeast-2** (Asia Pacific Southeast, e.g., Sydney)
- **Health Check Paths**: Global Accelerator continuously checks the health of each region’s NLB (Network Load Balancer) to ensure only healthy endpoints receive traffic.
- **Traffic Distribution**: Users are routed to the nearest healthy region, with automatic failover if a region becomes unhealthy.
---

## **3****. Regional AWS VPCs**
Each region (ap-south-1, eu-west-1, ap-southeast-2) has its own isolated AWS VPC, containing:

### **A. Subnets**
- **Public Subnets**: For NLBs and NAT Gateways.
- **Private Subnets**: For EKS worker nodes and game pods, ensuring backend workloads are not directly exposed to the internet.
### **B. EKS Cluster**
- **EKS Control Plane**: Managed by AWS.
- **Node Group**: 2-3 t3.medium instances (auto-scaled by HPA).
- **Game Backend Pods**: 2-10 pods per region, running your backend containers.
- **HPA (Horizontal Pod Autoscaler)**: Automatically scales the number of pods based on CPU/memory usage or custom metrics.
### **C. Network Load Balancer (NLB)**
- Each region has its own NLB (e.g., game-backend-nlb-primary), which:
- Receives traffic from Global Accelerator.
- Forwards traffic to the appropriate game pods in the private subnets.
- Is the health check target for Global Accelerator.
---

## **4. MongoDB Atlas**** ****(Global, Multi-Region)**
- **MongoDB Atlas Cluster** is deployed in a multi-region configuration:
- **Primary**: ap-south-1 (M10)
- **Secondary**: eu-west-1 (M10)
- **Tertiary**: ap-southeast-2 (M10)
- **VPC Peering**: Each AWS VPC is peered with the Atlas VPC for secure, low-latency, private connectivity.
- **Global DB User**: Application pods in any region can securely access the database using a single user credential.
- **Data Replication**: Atlas automatically replicates data across all three regions, ensuring high availability and disaster recovery.
---

## **5****. Data**** ****& Traffic**** ****Flow**
### **A. User Request Flow**
1. **User** connects to the Global Accelerator DNS.
2. **Global Accelerator** routes the request to the nearest healthy region’s NLB.
3. **NLB** forwards the request to one of the available game pods in the EKS cluster.
4. **Game Pod** processes the request and, if needed, queries or updates data in MongoDB Atlas via the VPC peering connection.
### **B. Database Flow**
- **Game Pods** in any region connect to the nearest MongoDB Atlas node (primary or secondary) for reads/writes.
- **Atlas** handles replication and failover transparently.
### **C. Health & Scaling**
- **Global Accelerator** health checks ensure only healthy regions receive traffic.
- **HPA** in each region ensures enough pods are running to handle load, scaling up or down as needed.
---

## **6****. High**** ****Availability & Disaster**** ****Recovery**
- **Multi-region deployment** ensures that if one region goes down, traffic is automatically routed to the next closest healthy region.
- **Atlas multi-region cluster** ensures data is always available and consistent, even in the event of a regional outage.
- **NLB and HPA** provide redundancy and scalability within each region.
---

## **7****. Security**
- **Private subnets** for all backend workloads.
- **VPC peering** for secure, private database access (no public internet exposure for DB).
- **Security groups** restrict traffic to only what’s necessary.
---

## **8****. Key**** ****Benefits**
- **Global low-latency access** for users.
- **Automatic failover** and disaster recovery.
- **Seamless scaling** with HPA and multi-region Atlas.
- **Centralized, secure database** with cross-region replication.


