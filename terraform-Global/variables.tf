variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "game-backend"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "production"
}

variable "health_check_path" {
  description = "Path for health checks"
  type        = string
  default     = "/health"
}

variable "health_check_port" {
  description = "Port for health checks"
  type        = number
  default     = 80
}

variable "health_check_interval" {
  description = "Health check interval in seconds"
  type        = number
  default     = 30
}

variable "health_check_threshold" {
  description = "Number of consecutive health checks required"
  type        = number
  default     = 3
}

variable "enable_flow_logs" {
  description = "Enable flow logs for the Global Accelerator"
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "Number of days to retain flow logs"
  type        = number
  default     = 30
}

variable "enable_https_listener" {
  description = "Enable HTTPS listener (port 443)"
  type        = bool
  default     = true
}

variable "endpoint_weights" {
  description = "Weights for each endpoint group (higher weight = more traffic)"
  type        = map(number)
  default = {
    india      = 100
    frankfurt  = 100
    n_virginia = 100
    seoul      = 100
    singapore  = 100
    california = 100
  }
}

# Load balancer ARNs (ALB or NLB) per region - run get-lb-arns.sh to discover these
# Use empty string to skip a region (e.g. if not yet deployed)
variable "lb_arn_india" {
  description = "Load balancer ARN for India (ap-south-1) - ALB or NLB from game-backend Ingress"
  type        = string
  default     = ""
}

variable "lb_arn_n_virginia" {
  description = "Load balancer ARN for N. Virginia (us-east-1)"
  type        = string
  default     = ""
}

variable "lb_arn_frankfurt" {
  description = "Load balancer ARN for Frankfurt (eu-central-1)"
  type        = string
  default     = ""
}

variable "lb_arn_seoul" {
  description = "Load balancer ARN for Seoul (ap-northeast-2)"
  type        = string
  default     = ""
}

variable "lb_arn_singapore" {
  description = "Load balancer ARN for Singapore (ap-southeast-1)"
  type        = string
  default     = ""
}

variable "lb_arn_california" {
  description = "Load balancer ARN for California (us-west-1)"
  type        = string
  default     = ""
} 