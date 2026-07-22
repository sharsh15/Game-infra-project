# AWS Global Accelerator for Game Backend

This Terraform configuration sets up an AWS Global Accelerator to distribute traffic across your EKS clusters in Frankfurt, N. Virginia, and Seoul regions.

## Prerequisites

1. **Regional EKS Clusters**: Ensure that your EKS clusters in Frankfurt, N. Virginia, and Seoul are successfully deployed and running.
2. **LoadBalancer Services**: Make sure the `game-backend` LoadBalancer service is deployed in each region and has a valid external IP.
3. **Health Check Endpoint**: Ensure your game backend has a `/health` endpoint that returns a 200 status code.

## Architecture

```
Internet → Global Accelerator → Regional Load Balancers → EKS Clusters
                ↓
        [Frankfurt, N.Virginia, Seoul]
```

## Components

- **Global Accelerator**: Routes traffic to the nearest healthy endpoint
- **Listeners**: Handle HTTP (port 80) and HTTPS (port 443) traffic
- **Endpoint Groups**: One for each region with health checks
- **S3 Bucket**: Stores flow logs for monitoring and debugging

## Deployment Steps

### 1. Initialize Terraform

```bash
cd terraform-global
terraform init
```

### 2. Plan the Deployment

```bash
terraform plan
```

This will show you what resources will be created:
- Global Accelerator
- HTTP and HTTPS listeners
- Endpoint groups for each region
- S3 bucket for flow logs

### 3. Apply the Configuration

```bash
terraform apply
```

### 4. Verify Deployment

After deployment, you can verify the setup:

```bash
# Get the Global Accelerator DNS name
terraform output global_accelerator_dns_name

# Get the IP addresses
terraform output global_accelerator_ip_addresses

# Test connectivity
curl -I http://$(terraform output -raw global_accelerator_dns_name)/health
```

## Configuration

### Health Checks

The Global Accelerator performs health checks on each endpoint:
- **Path**: `/health`
- **Port**: 80
- **Interval**: 30 seconds
- **Threshold**: 3 consecutive failures before marking unhealthy

### Traffic Distribution

By default, traffic is distributed equally across all regions (weight = 100 for each). You can adjust this by modifying the `endpoint_weights` variable.

### Flow Logs

Flow logs are enabled by default and stored in an S3 bucket. This helps with:
- Traffic monitoring
- Debugging connectivity issues
- Performance analysis

## Testing

### 1. Test Global Accelerator DNS

```bash
# Get the DNS name
DNS_NAME=$(terraform output -raw global_accelerator_dns_name)

# Test DNS resolution
nslookup $DNS_NAME

# Test HTTP connectivity
curl -I http://$DNS_NAME/health
```

### 2. Test Regional Endpoints

You can also test each regional endpoint directly:

```bash
# Frankfurt
curl -I http://<frankfurt-lb-ip>/health

# N. Virginia
curl -I http://<n-virginia-lb-ip>/health

# Seoul
curl -I http://<seoul-lb-ip>/health
```

### 3. Test Failover

To test failover behavior:
1. Scale down the game backend pods in one region
2. Wait for health checks to fail (up to 90 seconds)
3. Verify traffic is routed to healthy regions

## Monitoring

### CloudWatch Metrics

The Global Accelerator provides metrics in CloudWatch:
- `HealthyHostCount`: Number of healthy endpoints
- `UnHealthyHostCount`: Number of unhealthy endpoints
- `NewFlowCount`: Number of new connections
- `ProcessedBytes`: Amount of data processed

### Flow Logs

Flow logs are stored in the S3 bucket and can be analyzed with:
- AWS Athena
- CloudWatch Logs Insights
- Third-party log analysis tools

## Troubleshooting

### Common Issues

1. **Health Check Failures**
   - Verify the `/health` endpoint exists and returns 200
   - Check security groups allow traffic on port 80
   - Ensure the LoadBalancer is properly configured

2. **DNS Resolution Issues**
   - Verify the Global Accelerator is enabled
   - Check that endpoint groups are healthy
   - Ensure DNS propagation has completed

3. **Traffic Not Reaching Backend**
   - Verify LoadBalancer services are running
   - Check EKS cluster connectivity
   - Review security group configurations

### Useful Commands

```bash
# Check Global Accelerator status
aws globalaccelerator describe-accelerator --accelerator-arn $(terraform output -raw global_accelerator_arn)

# List endpoint groups
aws globalaccelerator list-endpoint-groups --listener-arn $(terraform output -raw http_listener_arn)

# Check health status
aws globalaccelerator describe-endpoint-group --endpoint-group-arn $(terraform output -raw frankfurt_endpoint_group_arn)
```

## Cleanup

To destroy the Global Accelerator:

```bash
terraform destroy
```

**Note**: This will remove the Global Accelerator and all associated resources. Make sure you have alternative routing in place before destroying.

## Cost Considerations

- **Global Accelerator**: Fixed monthly fee + data processing charges
- **S3 Storage**: Cost for flow logs storage
- **Data Transfer**: Charges for data transfer between regions

## Security

- All S3 buckets have encryption enabled
- Public access is blocked on the flow logs bucket
- Health checks use HTTP (consider HTTPS for production)
- Consider implementing WAF for additional security 