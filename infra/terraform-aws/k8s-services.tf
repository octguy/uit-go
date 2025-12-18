# k8s-services.tf - Application services (API Gateway, User, Trip, Driver)

# ============================================
# User Service
# ============================================
resource "kubernetes_deployment" "user_service" {
  metadata {
    name      = "user-service"
    namespace = kubernetes_namespace.uit_go.metadata[0].name
  }

  wait_for_rollout = false

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "user-service"
      }
    }

    template {
      metadata {
        labels = {
          app = "user-service"
        }
      }

      spec {
        init_container {
          name  = "wait-for-db"
          image = "busybox:1.28"
          command = ["sh", "-c", "until nc -z user-service-db 5432; do echo waiting for db; sleep 2; done"]
        }

        container {
          name  = "user-service"
          image = "${aws_ecr_repository.services["user-service"].repository_url}:latest"
          image_pull_policy = "Always"

          port {
            container_port = 8081
          }

          env {
            name  = "SPRING_PROFILES_ACTIVE"
            value = "default"
          }

          env {
            name  = "DB_HOST"
            value = "user-service-db"
          }

          env {
            name  = "DB_PORT"
            value = "5432"
          }

          env {
            name  = "DB_NAME"
            value = "user_service_db"
          }

          env {
            name  = "DB_USER"
            value = "user_service_user"
          }

          env {
            name  = "DB_PASSWORD"
            value = "user_service_pass"
          }

          resources {
            requests = {
              memory = "512Mi"
              cpu    = "250m"
            }
            limits = {
              memory = "1Gi"
              cpu    = "500m"
            }
          }

          liveness_probe {
            http_get {
              path = "/actuator/health"
              port = 8081
            }
            initial_delay_seconds = 120
            period_seconds        = 10
            failure_threshold     = 3
          }

          readiness_probe {
            http_get {
              path = "/actuator/health"
              port = 8081
            }
            initial_delay_seconds = 60
            period_seconds        = 5
            failure_threshold     = 3
          }
        }
      }
    }
  }

  timeouts {
    create = "10m"
    update = "10m"
  }

  depends_on = [
    kubernetes_deployment.user_db,
    aws_ecr_repository.services
  ]
}

resource "kubernetes_service" "user_service" {
  metadata {
    name      = "user-service"
    namespace = kubernetes_namespace.uit_go.metadata[0].name
  }

  spec {
    selector = {
      app = "user-service"
    }

    port {
      port        = 8081
      target_port = 8081
    }
  }
}

# ============================================
# Trip Service
# ============================================
resource "kubernetes_deployment" "trip_service" {
  metadata {
    name      = "trip-service"
    namespace = kubernetes_namespace.uit_go.metadata[0].name
  }

  wait_for_rollout = false

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "trip-service"
      }
    }

    template {
      metadata {
        labels = {
          app = "trip-service"
        }
      }

      spec {
        termination_grace_period_seconds = 10

        init_container {
          name  = "wait-for-db-vn"
          image = "busybox:1.28"
          command = ["sh", "-c", "until nc -z trip-service-db-vn 5432; do echo waiting for db; sleep 2; done"]
        }

        init_container {
          name  = "wait-for-rabbitmq"
          image = "busybox:1.28"
          command = ["sh", "-c", "until nc -z rabbitmq 5672; do echo waiting for rabbitmq; sleep 2; done"]
        }

        container {
          name  = "trip-service"
          image = "${aws_ecr_repository.services["trip-service"].repository_url}:latest"
          image_pull_policy = "Always"

          port {
            container_port = 8082
          }

          env {
            name  = "SPRING_PROFILES_ACTIVE"
            value = "default"
          }

          env {
            name  = "DB_VN_HOST"
            value = "trip-service-db-vn"
          }

          env {
            name  = "DB_TH_HOST"
            value = "trip-service-db-th"
          }

          env {
            name  = "DB_PORT"
            value = "5432"
          }

          env {
            name  = "DB_NAME"
            value = "trip_service_db"
          }

          env {
            name  = "DB_USER"
            value = "trip_service_user"
          }

          env {
            name  = "DB_PASSWORD"
            value = "trip_service_pass"
          }

          env {
            name  = "RABBITMQ_HOST"
            value = "rabbitmq"
          }

          resources {
            requests = {
              memory = "512Mi"
              cpu    = "250m"
            }
            limits = {
              memory = "1Gi"
              cpu    = "500m"
            }
          }

          liveness_probe {
            http_get {
              path = "/actuator/health"
              port = 8082
            }
            initial_delay_seconds = 120
            period_seconds        = 10
            failure_threshold     = 3
          }

          readiness_probe {
            http_get {
              path = "/actuator/health"
              port = 8082
            }
            initial_delay_seconds = 60
            period_seconds        = 5
            failure_threshold     = 3
          }
        }
      }
    }
  }

  timeouts {
    create = "10m"
    update = "10m"
  }

  depends_on = [
    kubernetes_deployment.trip_db_vn,
    kubernetes_deployment.trip_db_th,
    kubernetes_deployment.rabbitmq,
    aws_ecr_repository.services
  ]
}

resource "kubernetes_service" "trip_service" {
  metadata {
    name      = "trip-service"
    namespace = kubernetes_namespace.uit_go.metadata[0].name
  }

  spec {
    selector = {
      app = "trip-service"
    }

    port {
      port        = 8082
      target_port = 8082
    }
  }
}

# ============================================
# Driver Service
# ============================================
resource "kubernetes_deployment" "driver_service" {
  metadata {
    name      = "driver-service"
    namespace = kubernetes_namespace.uit_go.metadata[0].name
  }

  wait_for_rollout = false

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "driver-service"
      }
    }

    template {
      metadata {
        labels = {
          app = "driver-service"
        }
      }

      spec {
        termination_grace_period_seconds = 10

        init_container {
          name  = "wait-for-redis"
          image = "busybox:1.28"
          command = ["sh", "-c", "until nc -z redis-master 6379; do echo waiting for redis; sleep 2; done"]
        }

        init_container {
          name  = "wait-for-rabbitmq"
          image = "busybox:1.28"
          command = ["sh", "-c", "until nc -z rabbitmq 5672; do echo waiting for rabbitmq; sleep 2; done"]
        }

        container {
          name  = "driver-service"
          image = "${aws_ecr_repository.services["driver-service"].repository_url}:latest"
          image_pull_policy = "Always"

          port {
            container_port = 8083
          }

          env {
            name  = "SPRING_PROFILES_ACTIVE"
            value = "default"
          }

          env {
            name  = "SPRING_REDIS_HOST"
            value = "redis-master"
          }

          env {
            name  = "SPRING_REDIS_PORT"
            value = "6379"
          }

          env {
            name  = "RABBITMQ_HOST"
            value = "rabbitmq"
          }

          env {
            name  = "MANAGEMENT_HEALTH_REDIS_ENABLED"
            value = "false"
          }

          resources {
            requests = {
              memory = "256Mi"
              cpu    = "100m"
            }
            limits = {
              memory = "512Mi"
              cpu    = "250m"
            }
          }

          startup_probe {
            http_get {
              path = "/actuator/health"
              port = 8083
            }
            initial_delay_seconds = 10
            period_seconds        = 5
            failure_threshold     = 30
          }

          liveness_probe {
            http_get {
              path = "/actuator/health"
              port = 8083
            }
            initial_delay_seconds = 180
            period_seconds        = 10
            failure_threshold     = 3
          }

          readiness_probe {
            http_get {
              path = "/actuator/health"
              port = 8083
            }
            initial_delay_seconds = 150
            period_seconds        = 5
            failure_threshold     = 3
          }
        }
      }
    }
  }

  timeouts {
    create = "10m"
    update = "10m"
  }

  depends_on = [
    kubernetes_deployment.redis,
    kubernetes_deployment.rabbitmq,
    aws_ecr_repository.services
  ]
}

resource "kubernetes_service" "driver_service" {
  metadata {
    name      = "driver-service"
    namespace = kubernetes_namespace.uit_go.metadata[0].name
  }

  spec {
    selector = {
      app = "driver-service"
    }

    port {
      port        = 8083
      target_port = 8083
    }
  }
}

# ============================================
# API Gateway
# ============================================
resource "kubernetes_deployment" "api_gateway" {
  metadata {
    name      = "api-gateway"
    namespace = kubernetes_namespace.uit_go.metadata[0].name
  }

  wait_for_rollout = false

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "api-gateway"
      }
    }

    template {
      metadata {
        labels = {
          app = "api-gateway"
        }
      }

      spec {
        container {
          name  = "api-gateway"
          image = "${aws_ecr_repository.services["api-gateway"].repository_url}:latest"
          image_pull_policy = "Always"

          port {
            container_port = 8080
          }

          env {
            name  = "SPRING_PROFILES_ACTIVE"
            value = "default"
          }

          env {
            name  = "USER_SERVICE_URL"
            value = "http://user-service:8081"
          }

          env {
            name  = "TRIP_SERVICE_URL"
            value = "http://trip-service:8082"
          }

          env {
            name  = "DRIVER_SERVICE_URL"
            value = "http://driver-service:8083"
          }

          resources {
            requests = {
              memory = "512Mi"
              cpu    = "250m"
            }
            limits = {
              memory = "1Gi"
              cpu    = "500m"
            }
          }

          liveness_probe {
            http_get {
              path = "/actuator/health/liveness"
              port = 8080
            }
            initial_delay_seconds = 120
            period_seconds        = 10
            failure_threshold     = 3
          }

          readiness_probe {
            http_get {
              path = "/actuator/health/readiness"
              port = 8080
            }
            initial_delay_seconds = 60
            period_seconds        = 5
            failure_threshold     = 3
          }
        }
      }
    }
  }

  timeouts {
    create = "10m"
    update = "10m"
  }

  depends_on = [
    kubernetes_deployment.user_service,
    kubernetes_deployment.trip_service,
    kubernetes_deployment.driver_service,
    aws_ecr_repository.services
  ]
}

# ============================================
# API Gateway - NodePort Service
# ============================================
resource "kubernetes_service" "api_gateway" {
  metadata {
    name      = "api-gateway"
    namespace = kubernetes_namespace.uit_go.metadata[0].name
  }

  spec {
    type = "NodePort"
    
    selector = {
      app = "api-gateway"
    }

    port {
      port        = 8080
      target_port = 8080
      node_port   = 30080
    }
  }
}

output "api_gateway_access_instructions" {
  value = <<-EOT
    API Gateway NodePort Service Created on port 30080
    
    To access API Gateway:
    
    1. Get Node External IP:
       kubectl get nodes -o wide
    
    2. Access via NodePort:
       http://<NODE-EXTERNAL-IP>:30080
    
    3. Or use kubectl port-forward (recommended):
       kubectl port-forward -n uit-go svc/api-gateway 8080:8080
       Then access: http://localhost:8080
    
    3. Test Health:
       curl http://localhost:8080/actuator/health
  EOT
  description = "Instructions to access API Gateway"
}

output "api_gateway_nodeport" {
  value       = 30080
  description = "NodePort number for API Gateway"
}

output "get_node_ip_command" {
  value       = "kubectl get nodes -o wide | grep -i external-ip"
  description = "Command to get node external IP"
}
