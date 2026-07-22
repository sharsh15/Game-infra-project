output "ecr_repository_url" {
  description = "ECR repository URL — use this in Jenkinsfile and K8s deployment manifests"
  value       = aws_ecr_repository.game_backend.repository_url
}

output "ecr_registry_id" {
  description = "ECR registry ID (AWS account ID)"
  value       = aws_ecr_repository.game_backend.registry_id
}

output "ecr_repository_name" {
  description = "ECR repository name"
  value       = aws_ecr_repository.game_backend.name
}
