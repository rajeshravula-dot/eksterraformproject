provider "aws" {
  access_key = var.access_key
  secret_key = var.secret_key
  region =  var.region
}
resource "aws_vpc" "myvpc" {
  cidr_block =  var.vpc_cidr
  tags = {
    Name= var.vpc_name
  }
}
resource "aws_subnet" "eks-subnet-1" {
  vpc_id =  aws_vpc.myvpc.id
  cidr_block =  var.subnet_cidr
  availability_zone = var.availability_zone1
  map_public_ip_on_launch = true
  tags = {
    Name=var.subnet_name1
  }
}
resource "aws_subnet" "eks-subnet-2" {
  vpc_id =  aws_vpc.myvpc.id
  cidr_block=var.subnet2_cidr
  availability_zone=var.availability_zone2
  map_public_ip_on_launch=true
  tags={
    Name=var.subnet_name2
  }
}
resource "aws_internet_gateway" "mygateway" {
  vpc_id =  aws_vpc.myvpc.id
  tags = {
    Name= var.gateway_name
  }
}
resource "aws_route_table" "eks-route-table" {
  vpc_id = aws_vpc.myvpc.id
  route {
    cidr_block =  var.route_cidr
    gateway_id = aws_internet_gateway.mygateway.id
  }
  tags = {
    Name=var.routetable_name
  }
}
resource "aws_route_table_association" "eks-subnet1-association" {
  route_table_id = aws_route_table.eks-route-table.id
  subnet_id = aws_subnet.eks-subnet-1.id
}
resource "aws_route_table_association" "eks-subnet2-associtaion" {
  route_table_id = aws_route_table.eks-route-table.id
  subnet_id = aws_subnet.eks-subnet-2.id
}
resource "aws_iam_role" "eks-cluster-role" {
  name="eks-cluster-role"
  assume_role_policy = jsonencode({
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": {
                "Service": [
                    "eks.amazonaws.com"
                ]
            },
            "Action": "sts:AssumeRole"
        }
    ]
})
}
resource "aws_iam_role_policy_attachment" "eks-policy"{
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.eks-cluster-role.name
}
resource "aws_eks_cluster" "my-cluster" {
  name     = "my-cluster"
  role_arn = aws_iam_role.eks-cluster-role.arn
  vpc_config {
    subnet_ids = [
    aws_subnet.eks-subnet-1.id,
    aws_subnet.eks-subnet-2.id
    ]
    endpoint_public_access = true
  }
  depends_on = [aws_iam_role_policy_attachment.eks-policy]
}

resource "aws_iam_role" "eks-node" {
  name="eks-node-role"
  assume_role_policy = jsonencode({
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "sts:AssumeRole"
            ],
            "Principal": {
                "Service": [
                    "ec2.amazonaws.com"
                ]
            }
        }
    ]
})
}
resource "aws_iam_role_policy_attachment" "node-policy1" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.eks-node.name
}
resource "aws_iam_role_policy_attachment" "node-policy2" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.eks-node.name
}
resource "aws_iam_role_policy_attachment" "node-policy3" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.eks-node.name
}
resource "aws_eks_node_group" "node-group" {
  cluster_name  =  aws_eks_cluster.my-cluster.name
  node_role_arn = aws_iam_role.eks-node.arn
  instance_types = ["t3.medium"]
  subnet_ids = [
  aws_subnet.eks-subnet-1.id,
  aws_subnet.eks-subnet-2.id]
  scaling_config {
    desired_size = 2
    max_size     = 3
    min_size     = 1
  }
  depends_on = [
  aws_iam_role_policy_attachment.node-policy1,
  aws_iam_role_policy_attachment.node-policy2,
  aws_iam_role_policy_attachment.node-policy3]
}
