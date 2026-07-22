#!/bin/bash

# Test script for Global Accelerator
# This script tests the Global Accelerator endpoints and regional failover

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to test endpoint
test_endpoint() {
    local url=$1
    local description=$2
    
    print_status "Testing $description: $url"
    
    # Test HTTP response
    response=$(curl -s -o /dev/null -w "%{http_code}" "$url/health" 2>/dev/null || echo "000")
    
    if [ "$response" = "200" ]; then
        print_success "$description is healthy (HTTP $response)"
        return 0
    else
        print_error "$description is unhealthy (HTTP $response)"
        return 1
    fi
}

# Function to test DNS resolution
test_dns() {
    local dns_name=$1
    local description=$2
    
    print_status "Testing DNS resolution for $description: $dns_name"
    
    if nslookup "$dns_name" &> /dev/null; then
        print_success "DNS resolution successful for $description"
        return 0
    else
        print_error "DNS resolution failed for $description"
        return 1
    fi
}

# Function to get LoadBalancer IPs from kubectl
get_lb_ips() {
    local region=$1
    local context=$2
    
    print_status "Getting LoadBalancer IPs for $region..."
    
    # Set kubectl context
    kubectl config use-context "$context" &> /dev/null || {
        print_warning "Could not set kubectl context for $region"
        return 1
    }
    
    # Get LoadBalancer external IP
    lb_ip=$(kubectl get svc game-backend -n game-app -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
    
    if [ -n "$lb_ip" ]; then
        print_success "LoadBalancer IP for $region: $lb_ip"
        echo "$lb_ip"
    else
        print_warning "Could not get LoadBalancer IP for $region"
        echo ""
    fi
}

# Main test function
main() {
    echo "=========================================="
    echo "  Global Accelerator Test Script"
    echo "=========================================="
    echo ""
    
    # Check if we're in the terraform-global directory
    if [ ! -f "global-accelerator.tf" ]; then
        print_error "Please run this script from the terraform-global directory"
        exit 1
    fi
    
    # Check if terraform state exists
    if [ ! -f "terraform.tfstate" ]; then
        print_error "Terraform state not found. Please deploy the Global Accelerator first."
        exit 1
    fi
    
    # Get Global Accelerator DNS name
    DNS_NAME=$(terraform output -raw global_accelerator_dns_name 2>/dev/null || echo "")
    
    if [ -z "$DNS_NAME" ]; then
        print_error "Could not retrieve Global Accelerator DNS name from Terraform state"
        exit 1
    fi
    
    print_success "Global Accelerator DNS: $DNS_NAME"
    
    # Test DNS resolution
    echo ""
    print_status "=== DNS Resolution Tests ==="
    test_dns "$DNS_NAME" "Global Accelerator"
    
    # Test Global Accelerator endpoint
    echo ""
    print_status "=== Global Accelerator Endpoint Tests ==="
    test_endpoint "http://$DNS_NAME" "Global Accelerator"
    
    # Test regional endpoints if kubectl is available
    if command -v kubectl &> /dev/null; then
        echo ""
        print_status "=== Regional Endpoint Tests ==="
        
        # Test Frankfurt
        frankfurt_ip=$(get_lb_ips "Frankfurt" "arn:aws:eks:eu-central-1:$(aws sts get-caller-identity --query Account --output text):cluster/$(terraform output -raw frankfurt_cluster_name 2>/dev/null || echo '')")
        if [ -n "$frankfurt_ip" ]; then
            test_endpoint "http://$frankfurt_ip" "Frankfurt Region"
        fi
        
        # Test N. Virginia
        n_virginia_ip=$(get_lb_ips "N. Virginia" "arn:aws:eks:us-east-1:$(aws sts get-caller-identity --query Account --output text):cluster/$(terraform output -raw n_virginia_cluster_name 2>/dev/null || echo '')")
        if [ -n "$n_virginia_ip" ]; then
            test_endpoint "http://$n_virginia_ip" "N. Virginia Region"
        fi
        
        # Test Seoul
        seoul_ip=$(get_lb_ips "Seoul" "arn:aws:eks:ap-northeast-2:$(aws sts get-caller-identity --query Account --output text):cluster/$(terraform output -raw seoul_cluster_name 2>/dev/null || echo '')")
        if [ -n "$seoul_ip" ]; then
            test_endpoint "http://$seoul_ip" "Seoul Region"
        fi
    else
        print_warning "kubectl not available. Skipping regional endpoint tests."
    fi
    
    # Test health endpoint details
    echo ""
    print_status "=== Health Endpoint Details ==="
    health_response=$(curl -s "http://$DNS_NAME/health" 2>/dev/null || echo "{}")
    
    if [ "$health_response" != "{}" ]; then
        print_success "Health endpoint response:"
        echo "$health_response" | jq . 2>/dev/null || echo "$health_response"
    else
        print_error "Could not retrieve health endpoint response"
    fi
    
    # Performance test
    echo ""
    print_status "=== Performance Test ==="
    print_status "Testing response time for 10 requests..."
    
    total_time=0
    success_count=0
    
    for i in {1..10}; do
        start_time=$(date +%s%N)
        response=$(curl -s -o /dev/null -w "%{http_code}" "http://$DNS_NAME/health" 2>/dev/null || echo "000")
        end_time=$(date +%s%N)
        
        if [ "$response" = "200" ]; then
            duration=$(( (end_time - start_time) / 1000000 ))  # Convert to milliseconds
            total_time=$((total_time + duration))
            success_count=$((success_count + 1))
            print_status "Request $i: ${duration}ms"
        else
            print_error "Request $i: Failed (HTTP $response)"
        fi
    done
    
    if [ $success_count -gt 0 ]; then
        avg_time=$((total_time / success_count))
        print_success "Average response time: ${avg_time}ms"
        print_success "Success rate: ${success_count}/10"
    else
        print_error "All requests failed"
    fi
    
    echo ""
    print_success "Global Accelerator testing completed!"
    
    # Summary
    echo ""
    print_status "=== Summary ==="
    echo "Global Accelerator DNS: $DNS_NAME"
    echo "Health Check Endpoint: http://$DNS_NAME/health"
    echo "HTTP Port: 80"
    echo "HTTPS Port: 443"
    
    # Get IP addresses if available
    IP_ADDRESSES=$(terraform output -raw global_accelerator_ip_addresses 2>/dev/null || echo "")
    if [ -n "$IP_ADDRESSES" ]; then
        echo "IP Addresses: $IP_ADDRESSES"
    fi
}

# Run main function
main "$@" 