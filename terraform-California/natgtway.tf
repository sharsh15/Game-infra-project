resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "nat"
  }
}

resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public-us-west-1a.id

  tags = {
    Name   = "nat-gateway-us-west-1"
    Region = "us-west-1"
  }

  depends_on = [aws_internet_gateway.igw]
}