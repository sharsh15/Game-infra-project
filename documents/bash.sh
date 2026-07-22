#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

# Terraform-specific tasks with realistic operations
TERRAFORM_TASKS=(
  "terraform init - Initializing provider plugins"
  "terraform validate - Validating configuration syntax"
  "terraform plan - Creating execution plan"
  "terraform apply - Creating AWS VPC resources"
  "terraform apply - Provisioning EKS cluster"
  "terraform apply - Setting up node groups"
  "terraform apply - Configuring security groups"
  "terraform apply - Creating IAM roles and policies"
  "terraform apply - Deploying load balancers"
  "terraform refresh - Refreshing state from AWS"
  "terraform output - Generating cluster endpoints"
  "terraform state list - Listing managed resources"
)

# AWS regions for variety
REGIONS=("us-east-1" "eu-central-1" "ap-south-1" "ap-northeast-2")

# Terraform-style progress bar with realistic timing
function terraform_progress_bar() {
  local task_name="$1"
  local steps=40
  local delay=0.6  # Slower for terraform operations
  
  echo "🔄 $task_name"
  
  for ((i = 0; i <= steps; i++)); do
    percent=$((i * 100 / steps))
    bar=$(printf "%0.s█" $(seq 1 $i))
    space=$(printf "%0.s░" $(seq 1 $((steps - i))))
    
    # Add terraform-style status messages
    if [ $percent -eq 25 ]; then
      status_msg=" - Downloading providers..."
    elif [ $percent -eq 50 ]; then
      status_msg=" - Configuring resources..."
    elif [ $percent -eq 75 ]; then
      status_msg=" - Applying changes..."
    elif [ $percent -eq 100 ]; then
      status_msg=" - Complete!"
    else
      status_msg=""
    fi
    
    printf "\r  [%-${steps}s] %3d%%%s" "$bar$space" "$percent" "$status_msg"
    sleep "$delay"
  done
  echo
  echo
}

# Generate realistic terraform resource messages
function terraform_resource_log() {
  local action="$1"
  local region="$2"
  
  case $action in
    "init")
      echo "  - Downloading hashicorp/aws v5.31.0..."
      echo "  - Downloading hashicorp/kubernetes v2.24.0..."
      ;;
    "plan")
      echo "  - aws_vpc.main: Plan to create"
      echo "  - aws_subnet.private[0]: Plan to create"
      echo "  - aws_subnet.private[1]: Plan to create"
      echo "  - aws_eks_cluster.main: Plan to create"
      echo "  - Plan: 37 to add, 0 to change, 0 to destroy"
      ;;
    "apply")
      echo "  - aws_vpc.main: Creating... [id=vpc-0abc123def456]"
      echo "  - aws_internet_gateway.main: Creating... [id=igw-0xyz789]"
      echo "  - aws_eks_cluster.main: Still creating... [2m30s elapsed]"
      echo "  - aws_eks_cluster.main: Creation complete [id=eks_cluster_${region}]"
      ;;
    "refresh")
      echo "  - aws_vpc.main: Refreshing state... [id=vpc-0abc123def456]"
      echo "  - aws_eks_cluster.main: Refreshing state... [id=eks_cluster_${region}]"
      ;;
  esac
}

echo "🚀 [TERRAFORM] Starting Terraform operations loop at $(date)"
echo "📍 Multi-region AWS EKS deployment simulation"
echo "═══════════════════════════════════════════════════════════════"
echo

cycle_count=1

while true; do
  # Select random region for this cycle
  region=${REGIONS[$((RANDOM % ${#REGIONS[@]}))]}
  
  echo "🔥 [CYCLE $cycle_count] Terraform operations in region: $region"
  echo "───────────────────────────────────────────────────────────────"
  
  for task in "${TERRAFORM_TASKS[@]}"; do
    timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    
    # Extract operation type for resource logging
    operation=$(echo "$task" | cut -d' ' -f2)
    
    echo "[$timestamp] [INFO] 🔧 $task"
    
    # Add realistic terraform resource logs
    terraform_resource_log "$operation" "$region"
    
    # Show progress bar
    terraform_progress_bar "$task"
    
    echo "[$timestamp] [SUCCESS] ✅ Completed: $task"
    echo
    
    # Random delay between operations (1-3 seconds)
    sleep $((1 + RANDOM % 3))
  done
  
  echo "🎉 [CYCLE $cycle_count] All Terraform operations completed for $region"
  echo "💤 Waiting 10 seconds before next cycle..."
  echo "═══════════════════════════════════════════════════════════════"
  echo
  
  ((cycle_count++))
  sleep 10
done
