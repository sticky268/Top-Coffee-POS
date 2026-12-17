# Top Coffee POS on a Windows 11 home PC

This private package contains backend source and synthetic tests. Keep the folder private. Extract it to C:\CoffeeCheck on the home PC.

## First visit

Open Windows PowerShell in the extracted folder. Review Check-PC.ps1, then run the read-only check.

    .\Check-PC.ps1

If Windows blocks a downloaded script, verify the ZIP hash against the original and review the script before using the file's Properties → Unblock option. Share the resulting JSON with the person setting up the server. It lists Windows, CPU, memory, free space, virtualization and installed distribution names.

## Optional Linux test environment

For a new Ubuntu installation, check free space and virtualization first. In administrator PowerShell in the same directory, run the following command. It installs WSL and Ubuntu and may require a restart.

    .\Check-PC.ps1 -InstallUbuntu

Complete Ubuntu's first launch with a new Linux user. Check the version using `wsl.exe -l -v` and confirm Ubuntu-24.04 uses version 2. Use a fresh test distribution with systemd. In its Ubuntu terminal run the following commands.

    cd /mnt/c/CoffeeCheck
    bash check-linux.sh --install-tools

This installs test dependencies, copies source into a new private Linux folder, downloads Composer dependencies and runs the SQLite and deployment tests. Each run creates another folder. Save the test summary. For later checks use `bash check-linux.sh`.

## Before enabling shop access

Use the included deploy/PILOT.md and deploy/README.md as reference. Verify MySQL 8 concurrency, migrations and restores in a disposable environment. Configure private access for approved devices, trusted HTTPS and a separate database with new credentials. Keep router ports closed. Test recovery after Windows restarts, sleep and power loss, including a restart without a user signing in. Verify the backup timer and an encrypted off-site restore before moving any shop data.

Microsoft provides the [WSL installation guide](https://learn.microsoft.com/en-us/windows/wsl/install) and [systemd instructions](https://learn.microsoft.com/en-us/windows/wsl/systemd).
