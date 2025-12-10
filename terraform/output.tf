output "nginx_ingress_ip" {
  description = "Kubernetes Ingress IP"
  depends_on = [ data.kubernetes_service.nginx_ingress ]
  value = try(
    data.kubernetes_service.nginx_ingress.status[0].load_balancer[0].ingress[0].ip,
    "warten..."
  )
}