resource "aws_vpc" "vpc_us_east_1" {
  cidr_block = "10.0.0.0/16"

  tags = {
    Name                                          = "vpc-us-east-1"
    Region                                        = "us-east-1"
    "kubernetes.io/cluster/eks_cluster_us_east_1" = "shared"
  }
}