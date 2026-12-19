terraform {
  required_version = "1.17.3"
  required_providers {
    github = {
      source  = "integrations/github"
      version = "6.13.0"
    }
  }
  # roadmap.tfstate は旧リポジトリ（roadmap-legacy）の古い state なので、再利用しない。
  backend "s3" {
    bucket  = "terraform-tfstate-tqer39-072693953877-ap-northeast-1"
    key     = "terraform-github/repositories/roadmap-public.tfstate"
    region  = "ap-northeast-1"
    encrypt = true
  }
}
