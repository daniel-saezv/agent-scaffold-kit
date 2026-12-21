# Security Policy

## Supported versions

Only the latest release of agent-scaffold-kit is supported. Security fixes are published in a new release; earlier releases are not patched. The [releases page](https://github.com/daniel-saezv/agent-scaffold-kit/releases) shows the latest release.

## Reporting a vulnerability

Report vulnerabilities privately through GitHub's "Report a vulnerability" form, which you find on the [Security tab](https://github.com/daniel-saezv/agent-scaffold-kit/security) of this repository.

Do not report vulnerabilities in public issues, pull requests, or discussions.

Please include:

- the kit version (the content of `.agents/rpi/VERSION`);
- the script, hook, or workflow file involved;
- the steps to reproduce the problem and what an attacker could gain.

## What to expect

A maintainer will acknowledge your report, tell you whether it is accepted, and keep you informed while a fix is prepared. This is a small project maintained in spare time, so a reply can take several days. Once a fix is released, the report is disclosed and you are credited unless you ask not to be.

## Scope

The kit installs shell scripts, a git `pre-push` hook, and instruction files that coding agents read. Reports about those files changing or exposing more than they document, or about the installer and upgrader writing outside the target directory, are in scope. Problems in the coding agent or the git host you use are not.
