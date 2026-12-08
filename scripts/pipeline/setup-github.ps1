param(
  [Parameter(Mandatory = $true)]
  [string]$Repo
)

$ErrorActionPreference = "Stop"

Write-Host "==> Configuring AI pipeline labels on $Repo"
$labels = @(
  @{ name = "ai:inbox";       color = "d4c5f9"; description = "Rough ideas awaiting triage" },
  @{ name = "ai:waiting";     color = "fbca04"; description = "Waiting on prerequisite PR or fixtures" },
  @{ name = "ai:ready";       color = "0e8a16"; description = "Approved work order ready for dev session" },
  @{ name = "ai:in-progress"; color = "1d76db"; description = "Active dev session running" },
  @{ name = "ai:in-review";   color = "5319e7"; description = "PR passed acceptance, awaiting human merge" },
  @{ name = "ai:rework";      color = "e99695"; description = "Acceptance failed or changes requested" },
  @{ name = "ai:blocked";     color = "b60205"; description = "Hit failure budget or scope block" },
  @{ name = "ai:retro";       color = "006b75"; description = "Flagged for periodic retro and rule evolution" }
)

foreach ($l in $labels) {
  gh label create $l.name -R $Repo --color $l.color --description $l.description --force | Out-Null
}
Write-Host "    8 ai:* labels ready."

Write-Host "==> Creating environment 'acceptance-signer' on $Repo"
gh api -X PUT "repos/$Repo/environments/acceptance-signer" | Out-Null
Write-Host "    Environment 'acceptance-signer' ready."

Write-Host "==> Configuring public-repo main branch Ruleset on $Repo"
$existing = gh api "repos/$Repo/rulesets" | ConvertFrom-Json
$targetName = "protect-main-pr-only"
$found = $existing | Where-Object { $_.name -eq $targetName } | Select-Object -First 1

$payload = @{
  name = $targetName
  target = "branch"
  enforcement = "active"
  conditions = @{
    ref_name = @{
      include = @("~DEFAULT_BRANCH")
      exclude = @()
    }
  }
  rules = @(
    @{ type = "deletion" },
    @{ type = "non_fast_forward" },
    @{
      type = "pull_request"
      parameters = @{
        dismiss_stale_reviews_on_push = $false
        require_code_owner_review = $false
        require_last_push_approval = $false
        required_approving_review_count = 0
        required_review_thread_resolution = $false
      }
    }
  )
} | ConvertTo-Json -Depth 10

$tmpFile = [System.IO.Path]::GetTempFileName()
try {
  [System.IO.File]::WriteAllText($tmpFile, $payload, [System.Text.UTF8Encoding]::new($false))
  if ($found) {
    gh api -X PUT "repos/$Repo/rulesets/$($found.id)" --input $tmpFile | Out-Null
    Write-Host "    Updated existing Ruleset '$targetName' (id=$($found.id))."
  } else {
    gh api -X POST "repos/$Repo/rulesets" --input $tmpFile | Out-Null
    Write-Host "    Created Ruleset '$targetName'."
  }
} finally {
  Remove-Item -LiteralPath $tmpFile -ErrorAction SilentlyContinue
}

Write-Host "==> Done! Remember to add VERIFICATION_APP_ID and VERIFICATION_APP_PRIVATE_KEY to environment 'acceptance-signer'."
