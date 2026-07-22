resource "aws_subnet" "private_ap_northeast_2a" {
  vpc_id            = aws_vpc.aws-eks-vpc.id
  cidr_block        = "10.2.0.0/19"
  availability_zone = "ap-northeast-2a"

  tags = {
    "Name"                                             = "private-ap-northeast-2a"
    "kubernetes.io/role/internal-elb"                  = "1"
    "kubernetes.io/cluster/eks_cluster_ap_northeast_2" = "owned"
  }
}

resource "aws_subnet" "private_ap_northeast_2b" {
  vpc_id            = aws_vpc.aws-eks-vpc.id
  cidr_block        = "10.2.32.0/19"
  availability_zone = "ap-northeast-2b"

  tags = {
    "Name"                                             = "private-ap-northeast-2b"
    "kubernetes.io/role/internal-elb"                  = "1"
    "kubernetes.io/cluster/eks_cluster_ap_northeast_2" = "owned"
  }
}

resource "aws_subnet" "public_ap_northeast_2a" {
  vpc_id                  = aws_vpc.aws-eks-vpc.id
  cidr_block              = "10.2.64.0/19"
  availability_zone       = "ap-northeast-2a"
  map_public_ip_on_launch = true

  tags = {
    "Name"                                             = "public-ap-northeast-2a"
    "kubernetes.io/role/elb"                           = "1"
    "kubernetes.io/cluster/eks_cluster_ap_northeast_2" = "shared"
  }
}

resource "aws_subnet" "public_ap_northeast_2b" {
  vpc_id                  = aws_vpc.aws-eks-vpc.id
  cidr_block              = "10.2.96.0/19"
  availability_zone       = "ap-northeast-2b"
  map_public_ip_on_launch = true

  tags = {
    "Name"                                             = "public-ap-northeast-2b"
    "kubernetes.io/role/elb"                           = "1"
    "kubernetes.io/cluster/eks_cluster_ap_northeast_2" = "shared"
  }
}