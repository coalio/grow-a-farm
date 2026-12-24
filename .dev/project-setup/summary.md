# Task: project-setup

## Objective

Initialize the Grow a Farm repository and establish the development, task-record, Git, dependency, build, and release conventions requested by the owner.

## Decisions and implementation

- Use the game (DataModel) project layout, with strict TypeScript and a dedicated server, client, and shared source tree.
- Manage Roblox packages with Wally, CLI tools with Rokit, synchronization/builds with Rojo, and roblox-ts plus typings with npm.
- Set up a conventional-commit validator, local commit-msg and pre-push hooks, independent GitHub Actions commit and build workflows, and a tag-driven release workflow.
- Build an entire game place to `dist/grow-a-farm.rbxl`; the Roblox place extension is `.rbxl`, not `.rblx`. No gameplay feature or model is included in this scaffold.
- Use `master` for releases and `develop` as the integration branch. Topic branches start from develop.
- Keep dependency and compiled output directories out of Git. Retain generated lockfiles once dependency installation is run.
- Task-specific development artifacts, if any, belong in this folder's `artifacts/` directory; persistent project tooling belongs in `scripts/`.

## Validation and outstanding work

- The public destination repository was confirmed empty before initialization.
- The requested reference repository, GreysteelCompany/email-digester, returned GitHub API 404 in the current connection. The committed validator is an interim Conventional Commits implementation, not a verified copy of the reference standard. Replace or reconcile it once authorized access or reference files are available.
- WSL was inaccessible in the current execution session, so the repository was initialized through the GitHub connector. Local toolchain installation/build, generation of `package-lock.json` and `wally.lock`, and Studio synchronization remain to be verified.
- Required repository checks must be configured on master and develop (PR required, commit-validation and build checks required, no force pushes); enable a commit-message metadata restriction on all branches if the account's plan supports it. GitHub Actions reports violations after a feature-branch push, while the installed local hooks reject invalid commits and pushes before sending.
- Do not tag a release until the first build is verified on GitHub Actions or locally.
