terraform {
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.0" }
  }
}

locals {
  sa_sub           = "system:serviceaccount:${var.namespace}:${var.service_account_name}"
  issuer_host_path = replace(var.oidc_provider_url, "https://", "")
}

data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals { 
        type = "Federated"
        identifiers = [var.oidc_provider_arn] 
        }
    condition {
      test     = "StringEquals"
      variable = "${local.issuer_host_path}:sub"
      values   = [local.sa_sub]
    }
    condition {
      test     = "StringEquals"
      variable = "${local.issuer_host_path}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}


resource "aws_iam_role" "this" {
  name               = "${var.cluster_name}-alb-controller"
  assume_role_policy = data.aws_iam_policy_document.trust.json
}

# Política recomendada por AWS (resumen consolidado)
data "aws_iam_policy_document" "alb" {
  statement { 
    actions = ["iam:CreateServiceLinkedRole"] 
    resources = ["*"]
    condition { 
        test = "StringEquals"
        variable = "iam:AWSServiceName"
        values = ["elasticloadbalancing.amazonaws.com"] 
        } 
    }

  statement { 
    actions = ["ec2:Describe*","ec2:GetCoipPoolUsage","ec2:AuthorizeSecurityGroupIngress","ec2:RevokeSecurityGroupIngress","ec2:CreateSecurityGroup","ec2:DeleteSecurityGroup","ec2:CreateTags","ec2:DeleteTags","ec2:ModifyNetworkInterfaceAttribute","ec2:DescribeVpcs","ec2:DescribeSubnets","ec2:DescribeSecurityGroups","ec2:DescribeInstances","ec2:DescribeNetworkInterfaces"]
    resources=["*"] 
    }

  statement { 
    actions = ["elasticloadbalancing:*"]
    resources = ["*"] 
    }

  statement { 
    actions = ["cognito-idp:DescribeUserPoolClient","acm:ListCertificates","acm:DescribeCertificate","iam:GetServerCertificate","iam:ListServerCertificates","waf-regional:GetWebACLForResource","waf-regional:AssociateWebACL","waf-regional:DisassociateWebACL","wafv2:GetWebACLForResource","wafv2:AssociateWebACL","wafv2:DisassociateWebACL","shield:DescribeProtection","shield:GetSubscriptionState","shield:DeleteProtection","shield:CreateProtection","shield:DescribeSubscription","shield:ListProtections"]
    resources = ["*"] 
    }
}

resource "aws_iam_policy" "this" {
  name   = "${var.cluster_name}-alb-controller-policy"
  policy = data.aws_iam_policy_document.alb.json
}

resource "aws_iam_role_policy_attachment" "attach" {
  role       = aws_iam_role.this.name
  policy_arn = aws_iam_policy.this.arn
}

output "role_arn" { value = aws_iam_role.this.arn }
