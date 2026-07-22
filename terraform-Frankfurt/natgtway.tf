resource "aws_eip" "nat_eu_central_1" {
  domain = "vpc"

  tags = {
    Name   = "nat-eu-central-1"
    Region = "eu-central-1"
  }
}

resource "aws_nat_gateway" "nat_eu_central_1" {
  allocation_id = aws_eip.nat_eu_central_1.id
  subnet_id     = aws_subnet.public_eu_central_1a.id

  tags = {
    Name   = "nat-gateway-eu-central-1"
    Region = "eu-central-1"
  }

  depends_on = [aws_internet_gateway.igw_eu_central_1]
}
