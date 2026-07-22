# AWS Global Accelerator Deployment Guide

This guide provides step-by-step instructions for deploying an AWS Global Accelerator to distribute traffic across your EKS clusters in India, Frankfurt, N. Virginia, Seoul, Singapore, and California.

## Quick Setup (ALB from Ingress)

Your game-backend Ingress creates ALBs in each region. Global Accelerator supports ALBs as endpoints.

### 1. Deploy game-backend in each region
Ensure the game-backend Ingress is deployed and has an ALB in each region:
```bash
# Switch to each cluster and verify
aws eks update-kubeconfig --region ap-south-1 --name eks_cluster_ap_south_1
kubectl get ingress game-backend-ingress -n game-app
# ADDRESS should show: k8s-gamebackendgroup-xxx.ap-south-1.elb.amazonaws.com
```

### 2. Get Load Balancer ARNs
```bash
cd terraform-Global
chmod +x get-lb-arns.sh
./get-lb-arns.sh
```
This outputs suggested `terraform.tfvars` values. Copy the `lb_arn_*` lines to `terraform.tfvars`.

**Or get ARNs manually per region:**
```bash
# India (ap-south-1)
HOSTNAME=$(kubectl get ingress game-backend-ingress -n game-app -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}')
aws elbv2 describe-load-balancers --region ap-south-1 \
  --query "LoadBalancers[?DNSName=='$HOSTNAME'].LoadBalancerArn" --output text
```

### 3. Create terraform.tfvars
```bash
# Example - fill with your ARNs
cat > terraform.tfvars << 'EOF'
lb_arn_india      = "arn:aws:elasticloadbalancing:ap-south-1:YOUR_AWS_ACCOUNT_ID:loadbalancer/app/..."
lb_arn_n_virginia = "arn:aws:elasticloadbalancing:us-east-1:YOUR_AWS_ACCOUNT_ID:loadbalancer/app/..."
lb_arn_frankfurt  = ""
lb_arn_seoul      = ""
lb_arn_singapore  = ""
lb_arn_california = ""
EOF
```
Use empty string `""` for regions not yet deployed.

### 4. Deploy Global Accelerator
```bash
terraform init
terraform plan
terraform apply
```

### 5. Test
```bash
DNS=$(terraform output -raw global_accelerator_dns_name)
curl http://$DNS/api/health
```

---

## Overview

The Global Accelerator setup provides:
- **Global Traffic Distribution**: Routes traffic to the nearest healthy endpoint
- **Automatic Failover**: If one region becomes unhealthy, traffic is routed to healthy regions
- **Performance Optimization**: Uses AWS's global network infrastructure for optimal routing
- **Health Monitoring**: Continuous health checks on all endpoints
- **Flow Logging**: Detailed traffic logs for monitoring and debugging

## Architecture

```
Internet Users
      ↓
Global Accelerator (us-east-1)
      ↓
Regional Load Balancers
      ↓
EKS Clusters
[Frankfurt] [N.Virginia] [Seoul]
```

## Prerequisites

### 1. Regional EKS Clusters
Ensure your EKS clusters are deployed and running in all three regions:
- **Frankfurt** (`eu-central-1`)
- **N. Virginia** (`us-east-1`) 
- **Seoul** (`ap-northeast-2`)

### 2. LoadBalancer Services
Verify that the `game-backend` LoadBalancer service is deployed in each region:
```bash
# Check each region
kubectl get svc game-backend -n game-app
```

### 3. Health Endpoint
The game backend now includes a health endpoint at `/health` that returns:
```json
{
  "status": "ok",
  "message": "Service is healthy",
  "mongodb": "connected",
  "timestamp": "2024-01-01T00:00:00.000Z"
}
```

### 4. AWS Credentials
Ensure you have AWS credentials configured with appropriate permissions:
```bash
aws sts get-caller-identity
```

## Deployment Steps

### Step 1: Navigate to Global Terraform Directory
```bash
cd terraform-global
```

### Step 2: Check Prerequisites
```bash
./deploy.sh --check-only
```

This will verify:
- Terraform is installed
- AWS CLI is configured
- Regional Terraform state files exist
- EKS clusters are deployed

### Step 3: Plan the Deployment
```bash
./deploy.sh --plan-only
```

Review the plan to ensure it will create:
- Global Accelerator
- HTTP and HTTPS listeners
- Endpoint groups for each region
- S3 bucket for flow logs

### Step 4: Deploy the Global Accelerator
```bash
./deploy.sh
```

This will:
1. Initialize Terraform
2. Plan the deployment
3. Apply the configuration
4. Verify the deployment

### Step 5: Test the Deployment
```bash
./test-global-accelerator.sh
```

This comprehensive test will:
- Verify DNS resolution
- Test health endpoints
- Check regional connectivity
- Measure performance
- Validate failover behavior

## Configuration Details

### Global Accelerator Settings
- **Name**: `game-backend-global-accelerator`
- **IP Type**: IPv4
- **Flow Logs**: Enabled with S3 storage
- **Health Checks**: HTTP on port 80, path `/health`

### Listeners
- **HTTP**: Port 80 (TCP)
- **HTTPS**: Port 443 (TCP) - for future SSL implementation

### Endpoint Groups
Each region has an endpoint group with:
- **Health Check Path**: `/health`
- **Health Check Port**: 80
- **Health Check Interval**: 30 seconds
- **Threshold Count**: 3 consecutive failures
- **Weight**: 100 (equal distribution)

### S3 Flow Logs
- **Bucket**: `game-backend-global-accelerator-logs-<random>`
- **Encryption**: AES256
- **Versioning**: Enabled
- **Public Access**: Blocked

## Testing and Verification

### 1. Basic Connectivity Test
```bash
# Get the Global Accelerator DNS name
DNS_NAME=$(terraform output -raw global_accelerator_dns_name)

# Test health endpoint
curl -I http://$DNS_NAME/health
```

### 2. Regional Endpoint Testing
```bash
# Test each regional LoadBalancer directly
# Frankfurt
curl -I http://<frankfurt-lb-ip>/health

# N. Virginia  
curl -I http://<n-virginia-lb-ip>/health

# Seoul
curl -I http://<seoul-lb-ip>/health
```

### 3. Failover Testing
To test automatic failover:
1. Scale down game backend pods in one region:
   ```bash
   kubectl scale deployment game-backend --replicas=0 -n game-app
   ```
2. Wait for health checks to fail (up to 90 seconds)
3. Verify traffic is routed to healthy regions
4. Scale back up to restore the region

### 4. Performance Testing
```bash
# Test response times
for i in {1..10}; do
  curl -w "%{time_total}s\n" -o /dev/null -s http://$DNS_NAME/health
done
```

## Monitoring and Troubleshooting

### CloudWatch Metrics
Monitor these key metrics:
- `HealthyHostCount`: Number of healthy endpoints
- `UnHealthyHostCount`: Number of unhealthy endpoints  
- `NewFlowCount`: Number of new connections
- `ProcessedBytes`: Amount of data processed

### Flow Logs Analysis
Flow logs are stored in S3 and can be analyzed with:
```bash
# List flow log files
aws s3 ls s3://$(terraform output -raw flow_logs_bucket_name)/flow-logs/

# Download and analyze logs
aws s3 cp s3://$(terraform output -raw flow_logs_bucket_name)/flow-logs/ . --recursive
```

### Common Issues and Solutions

#### 1. Health Check Failures
**Symptoms**: Endpoints showing as unhealthy
**Solutions**:
- Verify `/health` endpoint returns 200 status
- Check security groups allow traffic on port 80
- Ensure LoadBalancer is properly configured
- Verify MongoDB connection in health check

#### 2. DNS Resolution Issues
**Symptoms**: Cannot resolve Global Accelerator DNS
**Solutions**:
- Verify Global Accelerator is enabled
- Check endpoint groups are healthy
- Wait for DNS propagation (can take up to 5 minutes)
- Verify no DNS caching issues

#### 3. Traffic Not Reaching Backend
**Symptoms**: Health checks pass but application traffic fails
**Solutions**:
- Verify LoadBalancer services are running
- Check EKS cluster connectivity
- Review security group configurations
- Ensure application is listening on correct port

### Useful Commands

```bash
# Check Global Accelerator status
aws globalaccelerator describe-accelerator \
  --accelerator-arn $(terraform output -raw global_accelerator_arn)

# List endpoint groups
aws globalaccelerator list-endpoint-groups \
  --listener-arn $(terraform output -raw http_listener_arn)

# Check health status
aws globalaccelerator describe-endpoint-group \
  --endpoint-group-arn $(terraform output -raw frankfurt_endpoint_group_arn)

# Get LoadBalancer details
aws elbv2 describe-load-balancers \
  --load-balancer-arns $(terraform output -raw frankfurt_load_balancer_arn)
```

## Cost Considerations

### Global Accelerator Costs
- **Fixed Monthly Fee**: ~$18/month per accelerator
- **Data Processing**: $0.04 per GB
- **Endpoint Health Checks**: $0.60 per million requests

### S3 Flow Logs Costs
- **Storage**: ~$0.023 per GB per month
- **Requests**: Minimal cost for log writes

### Estimated Monthly Cost
For typical game backend traffic:
- **Global Accelerator**: ~$20-30/month
- **S3 Storage**: ~$5-10/month
- **Total**: ~$25-40/month

## Security Considerations

### Current Security Measures
- S3 bucket encryption enabled
- Public access blocked on flow logs bucket
- Health checks use HTTP (internal network)

### Recommended Security Enhancements
1. **HTTPS Implementation**: Add SSL certificates for production
2. **WAF Integration**: Add AWS WAF for DDoS protection
3. **VPC Endpoints**: Use VPC endpoints for private communication
4. **IAM Roles**: Implement least-privilege access

## Maintenance and Updates

### Regular Maintenance Tasks
1. **Monitor Health Checks**: Daily review of endpoint health
2. **Review Flow Logs**: Weekly analysis of traffic patterns
3. **Update Security Groups**: Monthly review of network access
4. **Cost Optimization**: Monthly review of usage and costs

### Scaling Considerations
- **Add Regions**: Modify Terraform to include additional regions
- **Adjust Weights**: Change endpoint weights for traffic distribution
- **Update Health Checks**: Modify health check parameters as needed

## Cleanup

To destroy the Global Accelerator:
```bash
cd terraform-global
terraform destroy
```

**Warning**: This will remove the Global Accelerator and all associated resources. Ensure you have alternative routing in place before destroying.

## Support and Documentation

### AWS Documentation
- [Global Accelerator User Guide](https://docs.aws.amazon.com/global-accelerator/)
- [Global Accelerator API Reference](https://docs.aws.amazon.com/global-accelerator/latest/api/)
- [Health Check Configuration](https://docs.aws.amazon.com/global-accelerator/latest/dg/about-endpoint-groups-health-checks.html)

### Troubleshooting Resources
- [Global Accelerator Troubleshooting](https://docs.aws.amazon.com/global-accelerator/latest/dg/troubleshooting.html)
- [CloudWatch Metrics](https://docs.aws.amazon.com/global-accelerator/latest/dg/monitoring-cloudwatch.html)
- [Flow Logs](https://docs.aws.amazon.com/global-accelerator/latest/dg/monitoring-global-accelerator.flow-logs.html)

## Next Steps

After successful deployment:
1. **Set up monitoring alerts** for health check failures
2. **Implement HTTPS** with SSL certificates
3. **Add WAF protection** for security
4. **Set up automated testing** for failover scenarios
5. **Document runbooks** for common issues
6. **Plan disaster recovery** procedures 