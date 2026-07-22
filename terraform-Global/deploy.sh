#!/bin/bash

# Global Accelerator Deployment Script
# This script deploys the AWS Global Accelerator for the game backend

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

# Function to check prerequisites
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    # Check if terraform is installed
    if ! command -v terraform &> /dev/null; then
        print_error "Terraform is not installed. Please install Terraform first."
        exit 1
    fi
    
    # Check if aws CLI is installed
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI is not installed. Please install AWS CLI first."
        exit 1
    fi
    
    # Check if kubectl is installed
    if ! command -v kubectl &> /dev/null; then
        print_warning "kubectl is not installed. You may need it for testing."
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials are not configured. Please run 'aws configure' first."
        exit 1
    fi
    
    print_success "Prerequisites check completed."
}

# Function to check regional deployments
check_regional_deployments() {
    print_status "Checking regional deployments..."
    
    # Check if regional Terraform state files exist
    regions=("Frankfurt" "N.Virginia" "Seoul")
    
    for region in "${regions[@]}"; do
        state_file="../terraform-${region}/terraform.tfstate"
        if [ ! -f "$state_file" ]; then
            print_error "Terraform state file not found for ${region}: $state_file"
            print_error "Please ensure the ${region} region is deployed first."
            exit 1
        fi
        
        # Check if EKS cluster exists in the state
        if ! grep -q "eks_cluster" "$state_file"; then
            print_error "EKS cluster not found in ${region} state file."
            exit 1
        fi
    done
    
    print_success "Regional deployments check completed."
}

# Function to initialize Terraform
init_terraform() {
    print_status "Initializing Terraform..."
    
    if [ ! -d ".terraform" ]; then
        terraform init
        print_success "Terraform initialized."
    else
        print_status "Terraform already initialized."
    fi
}

# Function to plan deployment
plan_deployment() {
    print_status "Planning deployment..."
    
    terraform plan -out=tfplan
    
    if [ $? -eq 0 ]; then
        print_success "Deployment plan created successfully."
    else
        print_error "Deployment planning failed."
        exit 1
    fi
}

# Function to apply deployment
apply_deployment() {
    print_status "Applying deployment..."
    
    terraform apply tfplan
    
    if [ $? -eq 0 ]; then
        print_success "Deployment applied successfully."
    else
        print_error "Deployment failed."
        exit 1
    fi
}

# Function to verify deployment
verify_deployment() {
    print_status "Verifying deployment..."
    
    # Get Global Accelerator DNS name
    DNS_NAME=$(terraform output -raw global_accelerator_dns_name 2>/dev/null || echo "")
    
    if [ -z "$DNS_NAME" ]; then
        print_error "Could not retrieve Global Accelerator DNS name."
        return 1
    fi
    
    print_success "Global Accelerator DNS name: $DNS_NAME"
    
    # Test DNS resolution
    print_status "Testing DNS resolution..."
    if nslookup "$DNS_NAME" &> /dev/null; then
        print_success "DNS resolution successful."
    else
        print_warning "DNS resolution failed. This might be normal during initial deployment."
    fi
    
    # Display connection information
    print_status "Deployment Summary:"
    echo "  Global Accelerator DNS: $DNS_NAME"
    echo "  HTTP Port: 80"
    echo "  HTTPS Port: 443"
    echo "  Health Check Path: /health"
    
    # Get IP addresses
    IP_ADDRESSES=$(terraform output -raw global_accelerator_ip_addresses 2>/dev/null || echo "")
    if [ -n "$IP_ADDRESSES" ]; then
        echo "  IP Addresses: $IP_ADDRESSES"
    fi
}

# Function to display usage
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --check-only    Only check prerequisites and regional deployments"
    echo "  --plan-only     Only plan the deployment without applying"
    echo "  --apply-only    Apply existing plan (requires tfplan file)"
    echo "  --verify-only   Only verify the deployment"
    echo "  --help          Display this help message"
    echo ""
    echo "Examples:"
    echo "  $0                    # Full deployment"
    echo "  $0 --check-only       # Check prerequisites only"
    echo "  $0 --plan-only        # Plan deployment only"
    echo "  $0 --verify-only      # Verify deployment only"
}

# Main script
main() {
    echo "=========================================="
    echo "  Global Accelerator Deployment Script"
    echo "=========================================="
    echo ""
    
    # Parse command line arguments
    CHECK_ONLY=false
    PLAN_ONLY=false
    APPLY_ONLY=false
    VERIFY_ONLY=false
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --check-only)
                CHECK_ONLY=true
                shift
                ;;
            --plan-only)
                PLAN_ONLY=true
                shift
                ;;
            --apply-only)
                APPLY_ONLY=true
                shift
                ;;
            --verify-only)
                VERIFY_ONLY=true
                shift
                ;;
            --help)
                usage
                exit 0
                ;;
            *)
                print_error "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
    done
    
    # Check prerequisites
    check_prerequisites
    
    # Check regional deployments
    check_regional_deployments
    
    if [ "$CHECK_ONLY" = true ]; then
        print_success "Check completed successfully."
        exit 0
    fi
    
    # Initialize Terraform
    init_terraform
    
    if [ "$PLAN_ONLY" = true ]; then
        plan_deployment
        print_success "Planning completed. Run '$0 --apply-only' to apply the changes."
        exit 0
    fi
    
    if [ "$APPLY_ONLY" = true ]; then
        if [ ! -f "tfplan" ]; then
            print_error "No tfplan file found. Run '$0 --plan-only' first."
            exit 1
        fi
        apply_deployment
        verify_deployment
        exit 0
    fi
    
    if [ "$VERIFY_ONLY" = true ]; then
        verify_deployment
        exit 0
    fi
    
    # Full deployment
    plan_deployment
    apply_deployment
    verify_deployment
    
    print_success "Global Accelerator deployment completed successfully!"
    echo ""
    print_status "Next steps:"
    echo "  1. Test the Global Accelerator endpoint"
    echo "  2. Monitor health checks in the AWS console"
    echo "  3. Set up monitoring and alerting"
    echo "  4. Consider implementing HTTPS with SSL certificates"
}

# Run main function
main "$@" 