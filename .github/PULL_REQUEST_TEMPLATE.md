## Purpose

Describe the change and link any related issue.

## Type of change

- [ ] Bug fix
- [ ] Feature
- [ ] Documentation
- [ ] Tests or maintenance

## Validation

- [ ] `npm ci --ignore-scripts`
- [ ] `npm run build`
- [ ] `npm test`
- [ ] `scripts/verify.ps1` against the built server (and through a proxy, if routing changed)
- [ ] Relevant documentation and tests updated
- [ ] No secrets, environment files, build output, or installed dependencies included

For startup or routing changes, describe the endpoint checks performed.
For deployment changes, distinguish local validation from live App Service Builder results.

## Breaking changes

Describe any changed endpoints, environment variables, or deployment behavior.
