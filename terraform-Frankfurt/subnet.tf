resource "aws_subnet" "private_eu_central_1a" {
  vpc_id            = aws_vpc.vpc_eu_central_1.id
  cidr_block        = "10.3.0.0/19"
  availability_zone = "eu-central-1a"

  tags = {
    "Name"                                           = "private_eu_central_1a"
    "kubernetes.io/role/internal-elb"                = "1"
    "kubernetes.io/cluster/eks_cluster_eu_central_1" = "owned"
  }
}

resource "aws_subnet" "private_eu_central_1b" {
  vpc_id            = aws_vpc.vpc_eu_central_1.id
  cidr_block        = "10.3.32.0/19"
  availability_zone = "eu-central-1b"

  tags = {
    "Name"                                           = "private_eu_central_1b"
    "kubernetes.io/role/internal-elb"                = "1"
    "kubernetes.io/cluster/eks_cluster_eu_central_1" = "owned"
  }
}

resource "aws_subnet" "public_eu_central_1a" {
  vpc_id                  = aws_vpc.vpc_eu_central_1.id
  cidr_block              = "10.3.64.0/19"
  availability_zone       = "eu-central-1a"
  map_public_ip_on_launch = true

  tags = {
    "Name"                                           = "public_eu_central_1a"
    "kubernetes.io/role/elb"                         = "1"
    "kubernetes.io/cluster/eks_cluster_eu_central_1" = "shared"
  }
}

resource "aws_subnet" "public_eu_central_1b" {
  vpc_id                  = aws_vpc.vpc_eu_central_1.id
  cidr_block              = "10.3.96.0/19"
  availability_zone       = "eu-central-1b"
  map_public_ip_on_launch = true

  tags = {
    "Name"                                           = "public_eu_central_1b"
    "kubernetes.io/role/elb"                         = "1"
    "kubernetes.io/cluster/eks_cluster_eu_central_1" = "shared"
  }
}