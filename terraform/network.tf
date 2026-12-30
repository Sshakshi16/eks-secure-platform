# This project runs in the account's default VPC. Its subnets are all public, so we add
# three private subnets and one NAT gateway inside the same VPC. Worker nodes live in the
# private subnets and reach the internet only through the NAT gateway.
data "aws_vpc" "default" {
  default = true
}

# Default public subnet used to host the NAT gateway.
data "aws_subnet" "nat_host" {
  vpc_id               = data.aws_vpc.default.id
  availability_zone_id = var.private_subnet_az_ids[0]
  default_for_az       = true
}

resource "aws_subnet" "private" {
  count                   = length(var.private_subnet_cidrs)
  vpc_id                  = data.aws_vpc.default.id
  cidr_block              = var.private_subnet_cidrs[count.index]
  availability_zone_id    = var.private_subnet_az_ids[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name                              = "${var.cluster_name}-private-${count.index}"
    "kubernetes.io/role/internal-elb" = "1"
  }
}

resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = { Name = "${var.cluster_name}-nat" }
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = data.aws_subnet.nat_host.id
  tags          = { Name = "${var.cluster_name}-nat" }
}

resource "aws_route_table" "private" {
  vpc_id = data.aws_vpc.default.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }

  tags = { Name = "${var.cluster_name}-private" }
}

resource "aws_route_table_association" "private" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}
