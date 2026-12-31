# Buildstep

`Dockerfile` creates the base docker images for running scrapers in [morph](https://github.com/openaustralia/morph), one for each platform: `heroku-24` and `heroku-26`. Build one with `make heroku-26`, and check it with `test/smoke.sh openaustralia/buildstep:heroku-26 python` (or `ruby`, `php`, `perl`, `nodejs`, `chrome`).

`Dockerfile.cedar-14` and `Dockerfile.heroku-18` are frozen. Their published images keep running scrapers and are not rebuilt.

It's basically something very similar to the cedar platform on Heroku, with a script with a few extra libraries
installed that we want to use.

So, if you need an extra system library installed in Morph.io for the scraper to use this is the likely repo that you will need
to modify.

After updating this repo (the steps below use `heroku-24`, `heroku-26` works the same way and is released on its own):

1. Merge to `main`. GitHub Actions builds the image and pushes each platform to Docker Hub as a release candidate, such as `openaustralia/buildstep:heroku-24-rc`. This does not change what morph.io runs.
2. Wait until the build is complete (see https://github.com/openaustralia/buildstep/actions) and try the release candidate. `docker pull openaustralia/buildstep:heroku-24-rc` prints its `Digest: sha256:...`; keep that.
3. Make it live: in Actions, run the `promote` workflow from `main` with the platform and that digest. It stops if `heroku-24-rc` has changed since. Otherwise it points `heroku-24` at the release candidate, adds a dated tag, and keeps the image it replaced as `heroku-24-replaced-<time>`.
4. Either deploy morph.io to force latest images to be downloaded or ssh to morph.io and `docker pull openaustralia/buildstep:heroku-24`

To roll back, point the live tag at the replaced image:

    docker buildx imagetools create --prefer-index=false -t openaustralia/buildstep:heroku-24 openaustralia/buildstep:heroku-24-replaced-<time>

## Updating the mitmproxy CA certificate

Only the frozen `cedar-14` and `heroku-18` images use this certificate. `heroku-24` and `heroku-26` do not include it.

This repository also contains the CA certificate that gets installed into morph.io containers so that the transparent mitmproxy works. It expires every few years and needs to be updated, to do this:

1. Before you start you probably want to disable mitmproxy on the server. Run `iptables-morph-remove` on the server to do this
2. Install and run `mitmproxy` on your machine, this will create a set of certificates in `~/.mitmproxy`
3. Check the expiry on `mitmproxy-ca-cert.pem` in that directory (Use `openssl x509 -in mitmproxy-ca-cert.pem -text -noout`)- it should be a few years off
4. Overwrite the `mitmproxy-ca-cert.pem` file in this repository with the one from your machine
5. Carry out the steps above "After updating this repository"
6. Replace the certificates in the main [morph.io repository](https://github.com/openaustralia/morph) by copying all 5 from `~/.mitmproxy` to that repository. Push your changes to GitHub and deploy morph.io
7. Re-enable the mitmproxy on the server by running `iptables-morph-add`

Annoyingly we can't just use a certificate that expires a long time in the future (say 10 years). See https://github.com/mitmproxy/mitmproxy/issues/815
