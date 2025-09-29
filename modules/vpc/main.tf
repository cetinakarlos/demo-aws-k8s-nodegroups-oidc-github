locals {
  effective_name = coalesce(var.name, var.cluster_name, "vpc")
  effective_cidr = coalesce(var.vpc_cidr, var.cidr_block)

  # Mapas bien formados para for_each (cada item conoce su AZ)
  public_map  = { for idx, cidr in var.public_subnets  : tostring(idx) => { cidr = cidr, az = var.azs[idx] } }
  private_map = { for idx, cidr in var.private_subnets : tostring(idx) => { cidr = cidr, az = var.azs[idx] } }
}

resource "aws_vpc" "this" {
  cidr_block           = local.effective_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = { Name = "${local.effective_name}-vpc" }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = "${local.effective_name}-igw" }
}

# ---------- SUBNETS PUBLICAS ----------
resource "aws_subnet" "public" {
  for_each                = local.public_map
  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = true
  tags = {
    Name                                       = "${local.effective_name}-public-${each.key}"
    "kubernetes.io/cluster/${local.effective_name}" = "shared"
    "kubernetes.io/role/elb"                   = "1"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = "${local.effective_name}-public-rt" }
}

resource "aws_route" "public_igw" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public           # iteramos sobre RECURSOS
  subnet_id      = each.value.id               # .id existe
  route_table_id = aws_route_table.public.id
}

# ---------- NAT en la primera pública ----------
resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = { Name = "${local.effective_name}-nat-eip" }
}

resource "aws_nat_gateway" "this" {
  subnet_id     = values(aws_subnet.public)[0].id
  allocation_id = aws_eip.nat.id
  depends_on    = [aws_internet_gateway.this]
  tags          = { Name = "${local.effective_name}-nat" }
}

# ---------- SUBNETS PRIVADAS ----------
resource "aws_subnet" "private" {
  for_each                = local.private_map
  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = false
  tags = {
    Name                                           = "${local.effective_name}-private-${each.key}"
    "kubernetes.io/cluster/${local.effective_name}" = "shared"
    "kubernetes.io/role/internal-elb"              = "1"
  }
}

resource "aws_route_table" "private" {
  for_each = aws_subnet.private
  vpc_id   = aws_vpc.this.id
  tags     = { Name = "${local.effective_name}-private-rt-${each.key}" }
}

resource "aws_route" "private_to_nat" {
  for_each               = aws_route_table.private
  route_table_id         = each.value.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this.id
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[each.key].id
}
