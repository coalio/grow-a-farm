# Project setup artifacts

## Repository rulesets (not yet applied)

The following files are prepared for the GitHub REST API. They are not yet active, so the branch policy is not remotely enforced.

- `protected-branches-ruleset.json`: requires a pull request, the two successful CI checks, resolution of review threads, and no force pushes or deletion on master/develop. No mandatory approval count, so the owner can work independently.
- `commit-message-ruleset.json`: rejects messages outside the interim Conventional Commits header policy on all branches. Availability of commit metadata rules depends on the GitHub plan. Review this pattern against the email-digester reference standard once available.

From an authorized local checkout, with the GitHub CLI signed in as the repository owner:

```sh
gh repo edit coalio/grow-a-farm --default-branch develop
gh api --method POST repos/coalio/grow-a-farm/rulesets --input .dev/project-setup/artifacts/protected-branches-ruleset.json
# Optional, only if commit-metadata restrictions are supported:
gh api --method POST repos/coalio/grow-a-farm/rulesets --input .dev/project-setup/artifacts/commit-message-ruleset.json
```

Do not rerun POST commands if the rulesets already exist; inspect existing rules first. Verify both rules and status check contexts in GitHub Settings. Once the default branch is changed and main has no unique commits, the redundant main branch can be deleted.

A GitHub Actions job runs after a push. Only server-side metadata restrictions can block nonconforming feature-branch pushes in advance; required checks prevent such commits from integrating into protected branches. The local hooks remain a useful earlier safeguard.

The permanent project tooling lives in the repository's `scripts/` directory. The captured dependency locks are committed at the root.
