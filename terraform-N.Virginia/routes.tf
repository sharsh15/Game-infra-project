resource "aws_route_table" "private_us_east_1" {
  vpc_id = aws_vpc.vpc_us_east_1.id

  tags = {
    Name   = "private-rt-us-east-1"
    Region = "us-east-1"
  }
}

resource "aws_route" "private_nat_us_east_1" {
  route_table_id         = aws_route_table.private_us_east_1.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat_us_east_1.id
}

resource "aws_route_table_association" "private_us_east_1a" {
  subnet_id      = aws_subnet.private_us_east_1a.id
  route_table_id = aws_route_table.private_us_east_1.id
}

resource "aws_route_table_association" "private_us_east_1b" {
  subnet_id      = aws_subnet.private_us_east_1b.id
  route_table_id = aws_route_table.private_us_east_1.id
}

resource "aws_route_table" "public_us_east_1" {
  vpc_id = aws_vpc.vpc_us_east_1.id

  tags = {
    Name   = "public-rt-us-east-1"
    Region = "us-east-1"
  }
}

resource "aws_route" "public_igw_us_east_1" {
  route_table_id         = aws_route_table.public_us_east_1.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw_us_east_1.id
}

resource "aws_route_table_association" "public_us_east_1a" {
  subnet_id      = aws_subnet.public_us_east_1a.id
  route_table_id = aws_route_table.public_us_east_1.id
}

resource "aws_route_table_association" "public_us_east_1b" {
  subnet_id      = aws_subnet.public_us_east_1b.id
  route_table_id = aws_route_table.public_us_east_1.id
}
