terraform {
  required_version = ">= 1.9.0"

  required_providers {
    ztc = {
      source  = "zscaler/ztc"
      version = ">= 0.3.0"
    }
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = ">= 5.0"
    }
  }
}
