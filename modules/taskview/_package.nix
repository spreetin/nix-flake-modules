# TaskView CE monorepo build: one pnpm install, three artifacts.
#   $out/api/       bundled API server (self-contained, run with `node taskview-server.js`)
#   $out/migration/ bundled DB migration runner + taskview/ SQL files (cwd-relative)
#   $out/web/       static SPA (serve with any web server, SPA fallback to index.html)
#
# Update procedure: bump the tag in flake.nix and `version` below, set
# `hash = lib.fakeHash`, build, paste the reported hash. Back up the database
# before switching — upstream applies migrations between releases.
#
# The underscore filename keeps import-tree from loading this as a flake-parts
# module; it is called from ./package.nix via callPackage.
{
  lib,
  stdenv,
  fetchPnpmDeps,
  pnpmConfigHook,
  pnpm_10,
  nodejs_24,
  src,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "taskview-ce";
  version = "1.48.7"; # keep in sync with the flake input tag
  inherit src;

  nativeBuildInputs = [
    nodejs_24 # upstream engines: node >=24 <25
    pnpm_10
    pnpmConfigHook
  ];

  pnpmDeps = fetchPnpmDeps {
    # version is part of the FOD name, so a forgotten re-hash on bump fails
    # loudly instead of silently reusing stale deps.
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_10;
    fetcherVersion = 4;
    hash = "sha256-YnEyUuaoTW4sskgSwtBFcjIKHt3BUoniitZgsv+ovak=";
  };

  buildPhase = ''
    runHook preBuild
    export NODE_OPTIONS="--max-old-space-size=4096"

    pushd api
    pnpm run build:docker
    pnpm run build:migration
    node ./commands/copy-migration-files.js
    popd

    pushd web
    # build-only = vite build without vue-tsc: the typecheck needs Nuxt UI's
    # generated auto-import .d.ts files (gitignored, absent in the sandbox) and
    # fails on every useToast() call. The workspace libs it would also build
    # (taskview-db-schemas, taskview-api) were already built by the api step.
    pnpm run build-only
    popd

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/api $out/migration $out/web
    cp -r api/dist/. $out/api/
    cp -r api/dist-migration/. $out/migration/
    [ -d $out/migration/taskview ] || cp -r api/src/migrations/taskview $out/migration/taskview
    cp -r web/dist/. $out/web/
    runHook postInstall
  '';

  meta = {
    description = "TaskView Community Edition — self-hosted project and task management";
    homepage = "https://github.com/Gimanh/taskview-community";
    # License: TaskView Source-Available License (not OSI). Internal
    # self-hosting and modification allowed; offering it as SaaS is not.
    # Not set as meta.license to avoid requiring allowUnfree fleet-wide.
    platforms = lib.platforms.linux;
  };
})
