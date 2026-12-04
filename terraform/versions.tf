terraform {
  required_version = ">= 1.6.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.30"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Uncomment after creating your remote state bucket:
  # backend "gcs" {
  #   bucket = "your-tf-state-bucket"
  #   prefix = "gcp-legacy-migration/prod"
  # }
}

provider "google" {
  project = var.project_id
  region  = var.region
}
