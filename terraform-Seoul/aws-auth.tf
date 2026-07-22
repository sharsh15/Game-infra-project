# aws-auth ConfigMap - Applied via kubectl (no Kubernetes provider)
# Avoids "connection refused" during terraform destroy when cluster is unreachable.

resource "local_file" "aws_auth_yaml" {
  content              = <<-YAML
    apiVersion: v1
    kind: ConfigMap
    metadata:
      name: aws-auth
      namespace: kube-system
    data:
      mapRoles: |
        - rolearn: ${aws_iam_role.nodes_ap_northeast_2.arn}
          username: system:node:{{EC2PrivateDNSName}}
          groups:
            - system:bootstrappers
            - system:nodes
      mapUsers: |
        - userarn: arn:aws:iam::YOUR_AWS_ACCOUNT_ID:user/devops-user
          username: devops-user
          groups:
            - system:masters
        - userarn: arn:aws:iam::YOUR_AWS_ACCOUNT_ID:user/jenkins-ci-user
          username: jenkins-ci-user
          groups:
            - system:masters
  YAML
  filename             = "${path.module}/.aws-auth.yaml"
  file_permission      = "0644"
  directory_permission = "0755"
}

resource "null_resource" "aws_auth" {
  triggers = {
    config_hash   = md5(local_file.aws_auth_yaml.content)
    node_role_arn = aws_iam_role.nodes_ap_northeast_2.arn
    cluster_name  = aws_eks_cluster.eks_cluster_ap_northeast_2.name
  }

  provisioner "local-exec" {
    command = <<-EOT
      aws eks update-kubeconfig --region ${var.region} --name ${aws_eks_cluster.eks_cluster_ap_northeast_2.name}
      for i in $(seq 1 30); do
        STATUS=$(aws eks describe-cluster --region ${var.region} --name ${aws_eks_cluster.eks_cluster_ap_northeast_2.name} --query 'cluster.status' --output text 2>/dev/null)
        [ "$STATUS" = "ACTIVE" ] && break
        echo "Cluster status: $STATUS, waiting... ($i/30)"
        sleep 15
      done
      kubectl apply -f ${abspath(local_file.aws_auth_yaml.filename)}
    EOT
  }

  provisioner "local-exec" {
    when    = destroy
    command = "true"
  }

  depends_on = [
    aws_eks_cluster.eks_cluster_ap_northeast_2,
    aws_eks_node_group.private_nodes_ap_northeast_2,
    local_file.aws_auth_yaml
  ]
}
