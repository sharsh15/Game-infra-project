resource "aws_eip" "nat_us_east_1" {
  domain = "vpc"

  tags = {
    Name   = "nat-eip-us-east-1"
    Region = "us-east-1"
  }
}

resource "aws_nat_gateway" "nat_us_east_1" {
  allocation_id = aws_eip.nat_us_east_1.id
  subnet_id     = aws_subnet.public_us_east_1a.id

  tags = {
    Name   = "nat-gateway-us-east-1"
    Region = "us-east-1"
  }

  depends_on = [aws_internet_gateway.igw_us_east_1]
}
