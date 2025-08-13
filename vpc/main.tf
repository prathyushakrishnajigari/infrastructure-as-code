
##create vpc 

resource "aws_vpc" "prod-vpc" {
  cidr_block = var.vpc_cidr

  tags = {
    name = "prod-vpc"
  }
}
variable "vpc_cidr" {
description = "CIDR block for the VPC"
  
}
##create igw

resource "aws_internet_gateway" "prod-igw" {
  count  = length(var.public_subnet_cidrs) > 0 ? 1 : 0
  vpc_id = aws_vpc.prod-vpc.id

  tags = {
    Name = "prod-igw"
  }
}


##create public rt  
  
resource "aws_route_table" "public_rt" {
  count  = length(var.public_subnet_cidrs)
  vpc_id = aws_vpc.prod-vpc.id

  dynamic "route" {
    for_each = length(var.public_subnet_cidrs) > 0 ? [1] : []
    content {
      cidr_block = "0.0.0.0/0"
      gateway_id = aws_internet_gateway.prod-igw[0].id     
    }     
  }


  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.prod-igw[0].id
    
  }
}
 ###create private rt
  
resource "aws_route_table" "private_rt" {
  count = length(var.private_subnet_cidrs)
  vpc_id = aws_vpc.prod-vpc.id

  dynamic "route" { 
    for_each = length(var.public_subnet_cidrs) > 0 ? [1] : []
    content {
      cidr_block     = "0.0.0.0/0"
      nat_gateway_id = aws_nat_gateway.prod-natgateway[count.index].id
    }
  }
}




 ### create public subnets
 resource "aws_subnet" "public_subnet" {
  count                   = length(var.public_subnet_cidrs)
  vpc_id                  = aws_vpc.prod-vpc.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zone[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet-${count.index + 1}"
  }
}

variable "public_subnet_cidrs" {
  type    = list(string)
  description = "List of CIDRs for public subnets"
}
#data "aws_availability_zones" "available" {
 # state = "available"
#}
variable "availability_zone" {
  type = list(string)

  
}
### create multiple private subnets
resource "aws_subnet" "private_subnet" {
  count                   = length(var.private_subnet_cidrs)
  vpc_id                  = aws_vpc.prod-vpc.id
  cidr_block              = var.private_subnet_cidrs[count.index]
  availability_zone       = var.availabilityzone[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name = "private-subnet-${count.index + 1}"
  }
}

variable "private_subnet_cidrs" {
    type = list(string)
    description = "List of CIDRs for private subnets"
    
  
}
#data "aws_availability_zones" "available-1" {
 # state = ""
#}
variable "availabilityzone" {
  type = list(string)
  description = "List of availability zones for subnets"
  
}



### create nat-gateway  
resource "aws_nat_gateway" "prod-natgateway" {
  count         = length(aws_subnet.public_subnet)  
  subnet_id = aws_subnet.public_subnet[count.index].id
  allocation_id = aws_eip.nat_eip[count.index].id
  

  tags = {
    Name = "prod-natgateway"
  }
}


resource "aws_eip" "nat_eip" {
  count = length(aws_subnet.public_subnet)
  domain = "vpc"

  tags = {
    Name = "nat-eip-${count.index + 1}"
  }
}





  ### public rt association
  resource "aws_route_table_association" "public_rtassoc" {
  count          = length(aws_subnet.public_subnet)
  subnet_id      = aws_subnet.public_subnet[count.index].id
  route_table_id = aws_route_table.public_rt[count.index].id
}
  
## private rt association

 resource "aws_route_table_association" "private_rtassoc" {
  count          = length(aws_subnet.private_subnet)
  subnet_id      = aws_subnet.private_subnet[count.index].id
  route_table_id = aws_route_table.private_rt[count.index].id
}
  
  
  #for addtional routes for different users based on route table ids, using for each(for loop)

  
  
  
  
  