resource "aws_vpc" "vpc_eu_central_1" {
  cidr_block = "10.3.0.0/16"

  tags = {
    Name                                             = "vpc_eu_central_1"
    "kubernetes.io/cluster/eks_cluster_eu_central_1" = "shared"
  }
}