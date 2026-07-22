# ============================================================================
# Security Group Rule for ALB to Pods Communication
# ============================================================================
# This allows Application Load Balancers (created by AWS Load Balancer Controller)
# to communicate with pods running in the EKS cluster
# ============================================================================

# Security Group Rule: Allow ALB to reach pods on all ports
resource "aws_security_group_rule" "allow_alb_to_pods" {
  type              = "ingress"
  from_port         = 1
  to_port           = 65535
  protocol          = "tcp"
  security_group_id = aws_eks_cluster.eks_cluster.vpc_config[0].cluster_security_group_id
  cidr_blocks       = [aws_vpc.aws-eks-vpc.cidr_block]
  description       = "Allow ALB (from VPC) to reach pods on all ports"

  depends_on = [
    aws_eks_cluster.eks_cluster
  ]
}

# Output the rule for reference
output "alb_to_pods_security_rule_id" {
  description = "Security group rule ID for ALB to pods communication"
  value       = aws_security_group_rule.allow_alb_to_pods.id
}
