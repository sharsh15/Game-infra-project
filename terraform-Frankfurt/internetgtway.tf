resource "aws_internet_gateway" "igw_eu_central_1" {
  vpc_id = aws_vpc.vpc_eu_central_1.id

  tags = {
    Name   = "igw-eu-central-1"
    Region = "eu-central-1"
  }
}