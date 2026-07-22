#!/bin/bash
Regions=("Frankfurt" "N.Virginia" "Seoul")
RegionsCode=("eu-central-1" "us-east-1" "ap-northeast-2")

# Color formatting for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Set dry run mode (default: true)
DRY_RUN=true

# Functions for logging
log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_dryrun() { echo -e "${YELLOW}[DRY RUN]${NC} $1"; }

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if aws CLI is installed
    if ! command -v aws &> /dev/null; then
        log_error "AWS CLI is not installed. Please install AWS CLI first."
        exit 1
    fi
    
    # Check if kubectl is installed
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl is not installed. Please install kubectl first."
        exit 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        log_error "AWS credentials are not configured. Please run 'aws configure' first."
        exit 1
    fi
    
    log_success "Prerequisites check completed."
}

# Deploy Kubernetes to all regions
deploy_all_k8s() {
    log_info "Deploying Kubernetes resources to all regions..."
    
 for i in "${!Regions[@]}"; do
        local region="${Regions[$i]}"
        local region_code="${RegionsCode[$i]}"
        local cluster_name="game-backend-cluster"
        
        log_info "Configuring kubectl for $region..."
        
        if [ "$DRY_RUN" = true ]; then
            log_dryrun "Would run: aws eks update-kubeconfig --name $cluster_name --region $region_code --alias $region"
        else
            aws eks update-kubeconfig --name "$cluster_name" --region "$region_code" --alias "$region" || {
                log_error "Failed to configure kubectl for $region"
                exit 1
            }
        fi
        
        # Apply k8s manifests
        log_info "Deploying Kubernetes resources to $region..."
        
        if [ "$DRY_RUN" = true ]; then
            log_dryrun "Would run: kubectl config use-context $region"
            log_dryrun "Would apply Kubernetes manifests to $region:"
            log_dryrun "  - namespace.yml"
            log_dryrun "  - configmap.yaml"
            log_dryrun "  - backend-secret.yaml"
            log_dryrun "  - uploads-pvc.yaml"
            log_dryrun "  - mongodb-service.yaml"
            log_dryrun "  - mongodb-statefulset.yaml"
            log_dryrun "  - game-backend-deployment.yaml (Upstash via Secrets Manager)"
            log_dryrun "  - game-backend-service.yaml"
        else
            kubectl config use-context "$region" || {
                log_error "Failed to switch kubectl context to $region"
                exit 1
            }
            
            # Apply k8s resources
            kubectl apply -f k8s/namespace.yml || exit 1
            kubectl apply -f k8s/configmap.yaml || exit 1
            kubectl apply -f k8s/backend-secret.yaml || exit 1
            kubectl apply -f k8s/uploads-pvc.yaml || exit 1
            kubectl apply -f k8s/mongodb-service.yaml || exit 1
            kubectl apply -f k8s/mongodb-statefulset.yaml || exit 1
            kubectl apply -f k8s/game-backend-deployment.yaml || exit 1
            kubectl apply -f k8s/game-backend-service.yaml || exit 1
        fi
        
        log_success "Kubernetes resources deployment planned for $region"
    done
    
    log_success "Kubernetes deployment planned for all regions"
}

# Main function
main() {
    log_info "Starting Kubernetes deployment to all regions..."
    
    if [ "$DRY_RUN" = true ]; then
        log_warning "This is a DRY RUN. No changes will be applied."
    fi
    
    # Check prerequisites
    check_prerequisites
    
    # Deploy Kubernetes resources
    deploy_all_k8s
    
    if [ "$DRY_RUN" = true ]; then
        log_success "DRY RUN completed. To apply changes, set DRY_RUN=false"
    else
        log_success "Kubernetes deployment to all regions completed successfully!"
        log_info "Note: Infrastructure and Global Accelerator must be deployed manually."
    fi
}

# Execute main function
main "$@"