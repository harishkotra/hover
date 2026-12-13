# Install Hover

## Official DMG

Already purchased Hover? [Download your update](https://hoverformac.com/download)
using your checkout email. Hover 0.2.0 requires this manual update.

Read the [installation and first-launch guide](../release/Install.txt).
Hover uses an ad hoc signature. Apple has not notarized it. Managed devices
may block installation. Only approve a verified purchase download you trust.
See [Apple’s guidance](https://support.apple.com/en-us/102445).

To verify the DMG against a separately published SHA-256 digest, run
`shasum -a 256 ~/Downloads/Hover-0.2.2.dmg` and compare the full value.

Hover 0.2.2 SHA-256

`c03d5ccfaf6ecf9a080d4f6c9123da41f5f1e833098721f45570cfa7e61945bd`

If the values differ, stop and contact support.

For upgrades, quit Hover before replacing the copy in Applications. Eject
the DMG and launch the installed copy. If 0.2.0 could not save your API key,
enter it again and save. Use Setup Guide to grant Accessibility for selection
capture and automatic paste. You can also type or paste directly into Hover
without granting that permission.

### Check permissions

In Hover, click the gear and select Privacy. A green check means macOS
reports access for the running app. You can click the check to manage access.
If System Settings shows an enabled entry but Hover has no check after a
restart, an older ad hoc copy may hold that grant. Check the installed copy
in Applications. You can use Services → Ask Hover or Ask with Clipboard
without granting Accessibility. A missing selection alone does not indicate
a permission problem.

## Build From Source

1. Install Xcode.
2. Open `Hover.xcodeproj`.
3. Build and run the `Hover` scheme.
4. Grant only the permissions for features you want to use.

## First Run

After setup, launching Hover opens the prompt. Drag the header by the Hover
logo or title to move it. Click the gear or press Command-Comma to change
settings. The cursor icon in the menu bar also provides Settings and Setup Guide.

Use the setup guide to:

- Review permissions.
- Choose a provider.
- Test the model connection.
- Try `Command-Shift-X` on selected text.

## Translate a selection in place

Open **Settings → Triggers**. Set **Translate into** to **Dutch** and
**Command-Shift-X** to **Translate and replace**. With Accessibility
enabled, select German text in an editable field and press **⌘⇧X**.
Keep the field and selection unchanged while the model responds. The
shortcut sends only the selection and translation instruction to your
configured provider, without screen text or screenshots.

By default, the shortcut opens **Choose an action**. When selection capture
fails, Hover previews available clipboard text. Click **Remove** to discard
that context. Clipboard text never triggers automatic translation.
Triple right-click also keeps the chooser available. If Hover cannot verify
an editable selection, choose **Translate** and review the result manually.
