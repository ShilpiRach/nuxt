# Contributing to App Service Builder: Nuxt sample

This project welcomes contributions and suggestions.

## Code of Conduct

This project follows the
[Microsoft Open Source Code of Conduct](.github/CODE_OF_CONDUCT.md).

## Issues and feature requests

Search [existing issues](https://github.com/ShilpiRach/nuxt/issues)
before opening a new one. Include reproduction steps, expected and actual
behavior, Node.js/npm versions, operating system, and sanitized logs.
For larger changes, open an issue to discuss the proposal first.

Do not include credentials, private environment values, or other sensitive
information. For security concerns, follow [the security policy](SECURITY.md)
instead of opening a public issue.

## Development and pull requests

1. Fork the repository and create a branch for your change.
2. Install locked dependencies with `npm ci`.
3. Keep the sample standalone, small, and free of external service dependencies.
4. Every feature listed in the README must stay covered by `scripts/verify.ps1`.
5. Add or update tests for behavior changes and update relevant documentation.
6. Run the checks below and describe the changes and results in your pull request.

```sh
npm audit --omit=dev
npm run build
npm test
```

For startup or routing changes, also run the built server and the endpoint checks
(PowerShell 7):

```powershell
$env:NITRO_PORT = '3000'; node .output/server/index.mjs
pwsh -NoProfile -File .\scripts\verify.ps1 -BaseUrl http://localhost:3000
```

Preserve the `/api/health` response and the startup contract in `builder.yaml`.
Local tests do not replace deployment verification when the manifest changes.
Do not commit `node_modules/`, `.nuxt/`, `.output/`, environment files, credentials, or logs.
