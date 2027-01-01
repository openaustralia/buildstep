# syntax=docker/dockerfile:1
# Builds both platforms: docker build --build-arg STACK_VERSION=26 .
ARG STACK_VERSION=24
ARG HEROKUISH_VERSION=0.11.30

FROM gliderlabs/herokuish:v${HEROKUISH_VERSION}-24 AS platform-24

# herokuish publishes no heroku-26 image yet (gliderlabs/herokuish#1892), so
# this stage repeats the steps of its Dockerfile on the heroku-26 base.
# Use their image once there is one.
FROM heroku/heroku:26-build AS platform-26
USER root
ENV STACK=heroku-26 DEBIAN_FRONTEND=noninteractive BASH_BIN=/usr/bin/bash
COPY --from=platform-24 /bin/herokuish /bin/herokuish
# daemontools provides setuidgid
RUN apt-get update && \
			apt-get -y install --no-install-recommends daemontools rng-tools5 && \
			herokuish buildpack install && \
			ln -s /bin/herokuish /build && \
			ln -s /bin/herokuish /start && \
			ln -s /bin/herokuish /exec && \
			cd /tmp/buildpacks && \
			rm -rf */.git */.github */changelogs */spec */builds */test */tmp
# The user herokuish runs scrapers as
RUN addgroup --quiet --gid 32767 herokuishuser && \
			adduser --quiet --uid 32767 --gid 32767 --shell /bin/bash --disabled-password \
				--no-create-home --home /app --gecos '' --allow-bad-names herokuishuser

FROM platform-${STACK_VERSION}

# Add perl buildpack for morph
RUN /bin/herokuish buildpack install https://github.com/miyagawa/heroku-buildpack-perl.git 1f7fafa95a00ee39df9d5a035c6a253d1d79fe56

# Add prerun script which will disable output buffering for ruby
ADD prerun.rb /usr/local/lib/prerun.rb

# poppler-utils has a more recent pdftohtml than the pdftohtml package
# pdftohtml is needed by the python scraperwiki library
# libffi-dev needed by python cffi
# time is needed directly by morph.io for scraper run measurements
RUN apt-get update && apt-get install -y time libblas-dev liblapack-dev gfortran swig protobuf-compiler libprotobuf-dev libsqlite3-dev poppler-utils libffi-dev

# PhantomJS has been deprecated
# RUN apt-get install -y phantomjs

# Chrome and chromedriver come from the same Chrome for Testing release, so they
# always match. Update the version here:
# https://googlechromelabs.github.io/chrome-for-testing/
ENV CHROME_VERSION=159.0.8154.112
RUN cd /tmp && \
			for name in chrome chromedriver; do \
				curl -fsSLO "https://storage.googleapis.com/chrome-for-testing-public/${CHROME_VERSION}/linux64/${name}-linux64.zip" && \
				unzip -q "${name}-linux64.zip" -d /opt && \
				rm "${name}-linux64.zip" || exit 1; \
			done && \
			apt-get update && \
			apt-get satisfy -y --no-install-recommends "$(paste -sd, /opt/chrome-linux64/deb.deps)" && \
			ln -s /opt/chrome-linux64/chrome /usr/local/bin/google-chrome && \
			ln -s /opt/chrome-linux64/chrome /usr/bin/google-chrome && \
			ln -s /opt/chrome-linux64/chrome /usr/bin/google-chrome-stable && \
			ln -s /opt/chromedriver-linux64/chromedriver /usr/local/bin/chromedriver
