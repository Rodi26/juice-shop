# GitHub Actions → Artifactory (npm / Xray)

The workflow in `.github/workflows/jfrog-artifactory.yml` builds OWASP Juice Shop with Node.js 24, resolves the lockfile through Artifactory, records npm dependencies as build-info, runs an Xray audit, then builds, scans, and publishes the container image. Its runtime image is assembled from the already-built workspace so the Docker build does not download npm dependencies outside Artifactory or embed npm credentials.

## GitHub environment

Create an Actions environment named `artifactory` in this repository. Add the same Artifactory connection values as the `artifactory` environment in `Rodi26/WebGoat`, using these names:

**Secrets**

- `JF_ACCESS_TOKEN`
- `JF_URL` (for direct access)
- `WORKLOAD_IDENTITY_PROVIDER` and `GCP_WIF_SERVICE_ACCOUNT` (when `IAP_USE_WIF=true`)

**Variables**

- `JF_HOST`, optional `JF_HOST_CLI`
- `IAP_USE_WIF`, `GCP_PROJECT_ID`, `IAP_OAUTH_CLIENT_ID` (for IAP)
- `JFROG_PROJECT`
- `DOCKER_DEV_REPO` (Docker repository key)
- `JF_DOCKER_USERNAME` (optional if the token can read the Artifactory user API)
- `JFROG_URL` (fallback Artifactory URL, if used by the existing environment)
- `NPM_DEV_REPO_RESOLVE` (npm virtual repository key)

The only new Artifactory repository setting compared with the Maven workflow is `NPM_DEV_REPO_RESOLVE`; point it at the npm virtual repository that aggregates the npm remote/local repositories. Juice Shop is an application, so the workflow does not publish an npm package.

The workflow runs on pushes to `master` and can also be started manually from the Actions tab. It does not run on pull requests, so untrusted PR code cannot access the Artifactory environment secrets.
