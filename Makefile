.PHONY: verify help build test pack smoke fixtures
verify: test smoke

help:
	@echo "make verify (fixtures, build, test, pack, smoke) or run individual targets"

fixtures:
	shasum -a 256 -c fixtures.sha256

build:
	dotnet build OhppSdk.sln -c Release

test: fixtures build
	dotnet test OhppSdk.sln -c Release --no-build

pack: build
	dotnet pack OhppSdk.sln -c Release --no-build -o "$(CURDIR)/artifacts/packages" -p:PackageVersion=0.0.0-local

smoke: pack
	@set -eu; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	dotnet new classlib -f net8.0 -o "$$tmp/Consumer" --no-restore; \
	for id in OHPP.Protocol OHPP.Protocol.StrictCrypto OHPP.Sdk OHPP.Sdk.Server; do \
		test -s "artifacts/packages/$$id.0.0.0-local.nupkg"; \
		unzip -p "artifacts/packages/$$id.0.0.0-local.nupkg" "$$id.nuspec" | grep -Fq '<license type="expression">Apache-2.0</license>'; \
		dotnet add "$$tmp/Consumer" package "$$id" --version 0.0.0-local --no-restore; \
	done; \
	dotnet restore "$$tmp/Consumer" --packages "$$tmp/packages" --source "$(CURDIR)/artifacts/packages" --source "$$(dotnet nuget locals global-packages --list | cut -d' ' -f2-)"; \
	dotnet build "$$tmp/Consumer" --no-restore
