FROM docker.io/library/ruby:4.1.0-slim-trixie AS builder
WORKDIR /root
COPY Gemfile /root/
COPY Gemfile.lock /root/
# hadolint ignore=DL3008
RUN apt-get update \
  && apt-get -y --no-install-recommends install g++ make \
  && rm -rf /var/lib/apt/lists/* \
  && bundle install \
  && rm -rf /root/.bundle/cache \
  && rm -rf /usr/local/bundle/cache/*.gem \
  && find /usr/local/bundle/gems/ -regex ".*\.[cho]" -delete \
  && rm -rf /usr/local/bundle/gems/*/spec /usr/local/bundle/gems/*/test

FROM docker.io/library/ruby:4.1.0-slim-trixie
# Upgrade Debian packages so security fixes land before the base image is rebuilt with them
# Only this stage upgrades: native extensions built in the builder link dynamically to these libraries, and Debian stable keeps their ABI compatible with newer versions
RUN apt-get update \
  && apt-get -y upgrade \
  && rm -rf /var/lib/apt/lists/*
COPY --from=builder /usr/local/bundle /usr/local/bundle
WORKDIR /work
VOLUME /work
# nobody:nogroup
USER 65534:65534
ARG SOURCE_COMMIT
# Only CI passes BUILD_DATE; local builds leave it empty so an unchanged build keeps its image ID
ARG BUILD_DATE
LABEL org.opencontainers.image.revision=$SOURCE_COMMIT \
  org.opencontainers.image.created=$BUILD_DATE
ENTRYPOINT ["rspec"]
CMD ["-O", "/dev/null", "-fd"]
