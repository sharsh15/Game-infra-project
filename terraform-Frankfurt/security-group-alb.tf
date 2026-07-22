# Allow ALB (from VPC CIDR) to reach pods on all ports.
resource "aws_security_group_rule" "allow_alb_to_pods_eu_central_1" {
  type              = "ingress"
  from_port         = 1
  to_port           = 65535
  protocol          = "tcp"
  security_group_id = aws_eks_cluster.eks_cluster_eu_central_1.vpc_config[0].cluster_security_group_id
  cidr_blocks       = [aws_vpc.vpc_eu_central_1.cidr_block]
  description       = "Allow ALB (from VPC) to reach pods on all ports"

  depends_on = [
    aws_eks_cluster.eks_cluster_eu_central_1
  ]
}

output "alb_to_pods_security_rule_id" {
  description = "Security group rule ID for ALB to pods communication"
  value       = aws_security_group_rule.allow_alb_to_pods_eu_central_1.id
}

