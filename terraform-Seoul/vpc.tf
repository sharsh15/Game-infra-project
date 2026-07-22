resource "aws_vpc" "aws-eks-vpc" {
  cidr_block = "10.2.0.0/16" # Change from 10.0.0.0/16

  tags = {
    Name = "aws-eks-vpc-seoul" # Add region identifier
  }
}