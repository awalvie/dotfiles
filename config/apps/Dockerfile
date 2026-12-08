# syntax=docker/dockerfile:1
# Builds any app's flake (packages.default) into a busybox image (ADR 0004).
FROM nixos/nix:2.36.0 AS build
RUN echo "experimental-features = nix-command flakes" >>/etc/nix/nix.conf
WORKDIR /src
COPY . .
# path: includes uncommitted files.
RUN nix build "path:/src#default" --out-link /result \
 && mkdir /closure \
 && cp -a $(nix-store -qR /result) /closure/ \
 && readlink -f /result >/app-path \
 && cp -L /etc/ssl/certs/ca-bundle.crt /ca.crt

FROM busybox:1.37
COPY --from=build /closure /nix/store
COPY --from=build /app-path /app-path
COPY --from=build /ca.crt /etc/ssl/certs/ca-certificates.crt
RUN ln -s "$(cat /app-path)" /app && rm /app-path
