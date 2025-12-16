terraform {
  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.0"
    }
  }
}

# DigitalOcean

provider "digitalocean" {
  token = var.do_token
}

resource "digitalocean_kubernetes_cluster" "cluster" {
  name    = "hs-cluster"
  region  = "fra1"
  version = "1.34.1-do.1"

  node_pool {
    name       = "workers"
    size       = "s-2vcpu-4gb"
    node_count = 3
  }
}

data "digitalocean_kubernetes_cluster" "cluster" {
  name       = digitalocean_kubernetes_cluster.cluster.name
  depends_on = [digitalocean_kubernetes_cluster.cluster]
}

resource "digitalocean_project" "Hauptseminar" {
  name        = "Cloud-Plattformen und Big Data"
  description = "CS1025 Hauptseminar \"Cloud-Plattformen und Big Data\" (Rupp)"
  purpose     = "Kubernetes Cluster Bereitstellung"
  environment = "Development"
  resources = [
    digitalocean_kubernetes_cluster.cluster.urn
  ]
  depends_on = [
    digitalocean_kubernetes_cluster.cluster
  ]
}

resource "digitalocean_container_registry" "registry" {
  name                   = "hauptseminar"
  subscription_tier_slug = "basic"
}

resource "digitalocean_container_registry_docker_credentials" "credentials" {
  registry_name = digitalocean_container_registry.registry.name
}

# Kubernetes

provider "kubernetes" {
  host  = data.digitalocean_kubernetes_cluster.cluster.endpoint
  token = data.digitalocean_kubernetes_cluster.cluster.kube_config[0].token
  cluster_ca_certificate = base64decode(
    data.digitalocean_kubernetes_cluster.cluster.kube_config[0].cluster_ca_certificate
  )
}

resource "kubernetes_secret" "secret" {
  metadata {
    name = "docker-cfg"
  }
  data = {
    ".dockerconfigjson" = digitalocean_container_registry_docker_credentials.credentials.docker_credentials
  }
  type = "kubernetes.io/dockerconfigjson"
}

# Helm
provider "helm" {
  kubernetes {
    host  = data.digitalocean_kubernetes_cluster.cluster.endpoint
    token = data.digitalocean_kubernetes_cluster.cluster.kube_config[0].token
    cluster_ca_certificate = base64decode(
      data.digitalocean_kubernetes_cluster.cluster.kube_config[0].cluster_ca_certificate
    )
  }
}

resource "helm_release" "nginx_ingress" {
  name       = "nginx-ingress"
  repository = "https://kubernetes.github.io/ingress-nginx"
  chart      = "ingress-nginx"
  version    = "4.14.1"
  namespace  = "kube-system"

  values = [
    <<EOF
controller:
  service:
    type: LoadBalancer
EOF
  ]
}

data "kubernetes_service" "nginx_ingress" {
  metadata {
    name      = "nginx-ingress-controller"
    namespace = "kube-system"
  }

  depends_on = [helm_release.nginx_ingress]
}

resource "helm_release" "metrics_server" {
  name       = "metrics-server"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  version    = "3.13.0"
  namespace  = "kube-system"

  values = [
    <<EOF
args:
  - --kubelet-insecure-tls
  - --kubelet-preferred-address-types=InternalIP
EOF
  ]
}
