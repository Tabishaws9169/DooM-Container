#vpc
resource "aws_vpc" "doom-vpc" {
  cidr_block = "10.0.0.0/16"
}
#IGW
resource "aws_internet_gateway" "doom-igw" {
  vpc_id = aws_vpc.doom-vpc.id
}
#route table
resource "aws_route_table" "doom-rt" {
  vpc_id = aws_vpc.doom-vpc.id
  route {
    gateway_id = aws_internet_gateway.doom-igw.id
    cidr_block = "0.0.0.0/0"
  }
}
#subnet

resource "aws_subnet" "freedoom_public" {
  vpc_id                  = aws_vpc.doom-vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true
  tags = {
    Name = "Freedoom-Public-Subnet"
  }
}
resource "aws_subnet" "freedoom_public-2" {
  vpc_id                  = aws_vpc.doom-vpc.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true
  tags = {
    Name = "Freedoom-Public-Subnet2"
  }
}
#route table association
resource "aws_route_table_association" "doom-rta" {
  route_table_id = aws_route_table.doom-rt.id
  subnet_id      = aws_subnet.freedoom_public.id
}
resource "aws_route_table_association" "doom-rta2" {
  route_table_id = aws_route_table.doom-rt.id
  subnet_id      = aws_subnet.freedoom_public-2.id
}



