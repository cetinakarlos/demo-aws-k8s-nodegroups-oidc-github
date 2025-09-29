# Role para CodeBuild
resource "aws_iam_role" "codebuild" {
name = "${var.project_name}-codebuild-role"
assume_role_policy = data.aws_iam_policy_document.cb_assume.json
}


data "aws_iam_policy_document" "cb_assume" {
statement {
actions = ["sts:AssumeRole"]
principals { 
    type = "Service" 
    identifiers = ["codebuild.amazonaws.com"] 
    }
}
}


resource "aws_iam_role_policy" "codebuild_inline" {
name = "${var.project_name}-codebuild-inline"
role = aws_iam_role.codebuild.id
policy = jsonencode({
Version = "2012-10-17",
Statement = [
{ Effect = "Allow", Action = ["logs:CreateLogGroup","logs:CreateLogStream","logs:PutLogEvents"], Resource = "*" },
{ Effect = "Allow", Action = ["s3:PutObject","s3:GetObject","s3:ListBucket"], Resource = [var.helm_bucket_arn, "${var.helm_bucket_arn}/*"] },
{ Effect = "Allow", Action = ["eks:DescribeCluster"], Resource = "*" },
{ Effect = "Allow", Action = ["sts:AssumeRole"], Resource = "*" },
{ Effect = "Allow", Action = ["codecommit:GitPull"], Resource = "*" },
{ Effect = "Allow", Action = ["codedeploy:CreateDeployment","codedeploy:RegisterApplicationRevision"], Resource = "*" }
]
})
}


# Role para CodeDeploy
resource "aws_iam_role" "codedeploy" {
name = "${var.project_name}-codedeploy-role"
assume_role_policy = data.aws_iam_policy_document.cd_assume.json
}


data "aws_iam_policy_document" "cd_assume" {
statement {
actions = ["sts:AssumeRole"]
principals { 
    type = "Service" 
    identifiers = ["codedeploy.amazonaws.com"] 
    }
}
}


resource "aws_iam_role_policy" "codedeploy_inline" {
name = "${var.project_name}-codedeploy-inline"
role = aws_iam_role.codedeploy.id
policy = jsonencode({
Version = "2012-10-17",
Statement = [
{ Effect = "Allow", Action = ["logs:CreateLogGroup","logs:CreateLogStream","logs:PutLogEvents"], Resource = "*" },
{ Effect = "Allow", Action = ["s3:GetObject","s3:ListBucket"], Resource = [var.helm_bucket_arn, "${var.helm_bucket_arn}/*"] },
{ Effect = "Allow", Action = ["eks:DescribeCluster"], Resource = "*" },
{ Effect = "Allow", Action = ["sts:AssumeRole"], Resource = "*" }
]
})
}


############################################################
# IAM ROLE PARA EKS NODE GROUP (workers)
############################################################

# Trust policy: EC2 asume el rol
data "aws_iam_policy_document" "eks_node_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eks_node" {
  name               = "${var.project_name}-eks-node-role"
  assume_role_policy = data.aws_iam_policy_document.eks_node_assume.json
  tags = {
    Project = var.project_name
    Managed = "terraform"
  }
}

# Adjuntar policies requeridas para nodos EKS
resource "aws_iam_role_policy_attachment" "node_worker" {
  role       = aws_iam_role.eks_node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "node_cni" {
  role       = aws_iam_role.eks_node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "node_ecr_ro" {
  role       = aws_iam_role.eks_node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}
