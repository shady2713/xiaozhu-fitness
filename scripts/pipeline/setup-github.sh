#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <owner/repo>" >&2
  exit 1
fi

REPO="$1"

echo "==> Configuring AI pipeline labels on $REPO"
gh label create "ai:inbox"       -R "$REPO" --color d4c5f9 --description "Rough ideas awaiting triage" --force >/dev/null
gh label create "ai:waiting"     -R "$REPO" --color fbca04 --description "Waiting on prerequisite PR or fixtures" --force >/dev/null
gh label create "ai:ready"       -R "$REPO" --color 0e8a16 --description "Approved work order ready for dev session" --force >/dev/null
gh label create "ai:in-progress" -R "$REPO" --color 1d76db --description "Active dev session running" --force >/dev/null
gh label create "ai:in-review"   -R "$REPO" --color 5319e7 --description "PR passed acceptance, awaiting human merge" --force >/dev/null
gh label create "ai:rework"      -R "$REPO" --color e99695 --description "Acceptance failed or changes requested" --force >/dev/null
gh label create "ai:blocked"     -R "$REPO" --color b60205 --description "Hit failure budget or scope block" --force >/dev/null
gh label create "ai:retro"       -R "$REPO" --color 006b75 --description "Flagged for periodic retro and rule evolution" --force >/dev/null

echo "==> Creating environment 'acceptance-signer' on $REPO"
gh api -X PUT "repos/$REPO/environments/acceptance-signer" >/dev/null

echo "==> Configuring public-repo main branch Ruleset on $REPO"
payload=$(cat <<'EOF'
{
  "name": "protect-main-pr-only",
  "target": "branch",
  "enforcement": "active",
  "conditions": {
    "ref_name": {
      "include": ["~DEFAULT_BRANCH"],
      "exclude": []
    }
  },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    {
      "type": "pull_request",
      "parameters": {
        "dismiss_stale_reviews_on_push": false,
        "require_code_owner_review": false,
        "require_last_push_approval": false,
        "required_approving_review_count": 0,
        "required_review_thread_resolution": false
      }
    }
  ]
}
EOF
)

existing_id=$(gh api "repos/$REPO/rulesets" --jq '.[] | select(.name == "protect-main-pr-only") | .id' | head -n 1 || true)
if [[ -n "$existing_id" ]]; then
  printf '%s' "$payload" | gh api -X PUT "repos/$REPO/rulesets/$existing_id" --input - >/dev/null
else
  printf '%s' "$payload" | gh api -X POST "repos/$REPO/rulesets" --input - >/dev/null
fi

echo "==> Done! Remember to add VERIFICATION_APP_ID and VERIFICATION_APP_PRIVATE_KEY to environment 'acceptance-signer'."
