#!/bin/bash
set -e

# pre-commit framework: multi-language package manager for pre-commit hooks.
# Counterpart of macos/setup/brew/pre-commit.sh. Available via pip, but winget
# provides a standalone installer when the package is published.
winget install --source winget --id "Precommit.Precommit" -e --accept-package-agreements --accept-source-agreements