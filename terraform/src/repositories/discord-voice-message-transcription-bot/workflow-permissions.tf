resource "github_workflow_repository_permissions" "this" {
  repository                       = "discord-voice-message-transcription-bot"
  default_workflow_permissions     = "read"
  can_approve_pull_request_reviews = false

  depends_on = [module.this]
}

import {
  to = github_workflow_repository_permissions.this
  id = "discord-voice-message-transcription-bot"
}
