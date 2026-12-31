# Build heroku-26 ourselves and release through test tags

herokuish, which our images are built on, does not support heroku-26 yet ([gliderlabs/herokuish#1892](https://github.com/gliderlabs/herokuish/pull/1892) was open on 31 December 2026), so one Dockerfile builds both heroku-24 and heroku-26, with the stack version as a build argument, and for heroku-26 it starts from `heroku/heroku:26-build` and adds herokuish and its buildpacks itself. A merge to `main` publishes only `heroku-24-rc` and `heroku-26-rc`. A manual step moves a tested image to the live tag and also gives it a dated tag, so there is something to roll back to.

## Considered options

- **Wait for herokuish to support heroku-26.** Less to maintain, but with no known date.
- **Publish straight to the live tag on merge**, as the workflow did before. Morph pulls that tag, so an untested image reaches scrapers.

## Consequences

- Move heroku-26 to the official herokuish image once there is one.
- A platform is released once a sample scraper in every supported language (Ruby, Python, PHP, Perl and Node.js) builds, runs and writes to SQLite on it. Each platform releases on its own.
- cedar-14 and heroku-18 are frozen: the published images keep running scrapers and are not rebuilt.
- The images only need to run on a current Docker Engine, not the Docker 20.10.7 on the old morph.io server.
- heroku-24 and heroku-26 do not include the expired mitmproxy certificate or `pip.conf`. If the proxy returns, it needs a new certificate.

_Drafted with Claude Code (claude-sonnet-5-6)._
