resource "github_workflow_repository_permissions" "this" {
  repository                       = "Irodori-TTS"
  default_workflow_permissions     = "read"
  can_approve_pull_request_reviews = false

  depends_on = [module.this]
}

import {
  to = github_workflow_repository_permissions.this
  id = "Irodori-TTS"
}
