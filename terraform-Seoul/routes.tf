resource "aws_route_table" "private_ap_northeast_2" {
  vpc_id = aws_vpc.aws-eks-vpc.id

  tags = {
    Name   = "private-rt-ap-northeast-2"
    Region = "ap-northeast-2"
  }
}

resource "aws_route" "private_nat_ap_northeast_2" {
  route_table_id         = aws_route_table.private_ap_northeast_2.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat.id
}

resource "aws_route_table_association" "private_ap_northeast_2a" {
  subnet_id      = aws_subnet.private_ap_northeast_2a.id
  route_table_id = aws_route_table.private_ap_northeast_2.id
}

resource "aws_route_table_association" "private_ap_northeast_2b" {
  subnet_id      = aws_subnet.private_ap_northeast_2b.id
  route_table_id = aws_route_table.private_ap_northeast_2.id
}

resource "aws_route_table" "public_ap_northeast_2" {
  vpc_id = aws_vpc.aws-eks-vpc.id

  tags = {
    Name   = "public-rt-ap-northeast-2"
    Region = "ap-northeast-2"
  }
}

resource "aws_route" "public_igw_ap_northeast_2" {
  route_table_id         = aws_route_table.public_ap_northeast_2.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

resource "aws_route_table_association" "public_ap_northeast_2a" {
  subnet_id      = aws_subnet.public_ap_northeast_2a.id
  route_table_id = aws_route_table.public_ap_northeast_2.id
}

resource "aws_route_table_association" "public_ap_northeast_2b" {
  subnet_id      = aws_subnet.public_ap_northeast_2b.id
  route_table_id = aws_route_table.public_ap_northeast_2.id
}
