resource "aws_internet_gateway" "igw_us_east_1" {
  vpc_id = aws_vpc.vpc_us_east_1.id

  tags = {
    Name   = "igw-us-east-1"
    Region = "us-east-1"
  }
}