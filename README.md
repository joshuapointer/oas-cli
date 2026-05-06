# OAS CLI — Open Application Services

The official bootstrap installer for the OAS CLI.

## Install

Run with a single curl command:

```bash
curl -sL https://raw.githubusercontent.com/joshuapointer/oas-cli/main/install-oas.sh | bash
```

Or specify a custom repo:

```bash
curl -sL https://raw.githubusercontent.com/joshuapointer/oas-cli/main/install-oas.sh | bash -s -- --repo https://github.com/your-org/your-repo
```

## Requirements

- **Node.js >= 20**
- **Git**

## What it does

1. Clones the OAS repo (or updates an existing checkout)
2. Installs the `oas` binary to `~/.npm-global/bin/oas`
3. Verifies the installation

## Post-install

Add the binary to your PATH:

```bash
export PATH="$HOME/.npm-global/bin:$PATH"
```

Add this to `~/.bashrc` or `~/.zshrc` to make it permanent.

## Usage

```bash
oas --help       # Show all commands
oas status       # Check service status
oas start        # Start the OAS daemon
```