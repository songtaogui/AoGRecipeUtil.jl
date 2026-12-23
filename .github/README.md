# Repository automation

- **CI** runs the package tests on Julia 1.12 and the current stable Julia release.
  The current-stable job processes coverage and uploads it to Codecov.
- **Documentation** builds DocumenterVitepress documentation for pull requests,
  the `main` branch, and version tags. Pull requests build only; main/tag builds
  publish to `gh-pages`. Built sites are also available as workflow artifacts.
- **TagBot** responds to JuliaTagBot registry notifications and manual dispatches.
  It does not register the package or automatically increment its version.

## Repository settings

1. Enable GitHub Actions for the repository.
2. Connect the repository to Codecov and add its upload token as the
   `CODECOV_TOKEN` Actions secret. The coverage badge will populate after a
   successful report; upload failures do not fail the package tests.
3. For SSH-based documentation deployment and TagBot-triggered workflows, add a
   write-enabled deploy key and its base64-encoded private key as the
   `DOCUMENTER_KEY` Actions secret. Without it, documentation deployment uses
   `GITHUB_TOKEN`; GitHub may not trigger a Pages build for that token's pushes.
4. In **Settings > Pages**, select **Deploy from a branch**, `gh-pages`, and
   `/ (root)` after the first documentation deployment creates the branch.

The documentation source and package configuration use `main` as the development
branch. No credentials belong in tracked files.
