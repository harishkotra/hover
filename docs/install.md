# Install Hover

## Official DMG

Read the [installation and first-launch guide](../release/Install.txt).
Hover uses an ad hoc signature. Apple has not notarized it. Managed devices
may block installation. Only approve a verified purchase download you trust.
See [Apple’s guidance](https://support.apple.com/en-us/102445).

To verify the DMG against a separately published SHA-256 digest, run
`shasum -a 256 ~/Downloads/Hover-0.2.1.dmg` and compare the full value.
If the values differ, stop and contact support.

For upgrades, quit Hover before replacing the copy in Applications. Eject
the DMG and launch the installed copy. If 0.2.0 could not save your API key,
enter it again and save. Use Setup Guide to grant Accessibility for selection
capture and automatic paste. You can also type or paste directly into Hover
without granting that permission.

## Build From Source

1. Install Xcode.
2. Open `Hover.xcodeproj`.
3. Build and run the `Hover` scheme.
4. Grant only the permissions for features you want to use.

## First Run

Hover starts as a menu bar app. Use the setup guide to:

- Review permissions.
- Choose a provider.
- Test the model connection.
- Try `Command-Shift-X` on selected text.
