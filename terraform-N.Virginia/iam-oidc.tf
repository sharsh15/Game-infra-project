data "tls_certificate" "eks" {
  url = aws_eks_cluster.eks_cluster_us_east_1.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "eks" {
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks.certificates[0].sha1_fingerprint]
  url             = aws_eks_cluster.eks_cluster_us_east_1.identity[0].oidc[0].issuer

  tags = {
    Name   = "eks-oidc-provider-us-east-1"
    Region = "us-east-1"
  }
}
