# Hover DMG checks

- Verify the downloaded file matches the published SHA-256. Check the bundled
  guide, macOS first-launch warning and per-app approval on a personal Mac.
  Never instruct customers to disable Gatekeeper or remove quarantine.
- Download through the delivery channel on a clean Mac and upgrade an existing
  0.2.0 install separately. Quit Hover, replace it in Applications, eject the
  disk image and run only the installed copy. Verify version and mounted icon.
- After setup, launch Hover from Applications, dismiss the prompt, and open
  Hover again from Finder. Confirm the prompt returns without a second process.
  Eject the installer and check that Spotlight lists only the installed app.
- Drag the prompt header, then select text in the editor. Check the menu bar
  cursor icon. Open Settings from the gear, Command-Comma and the menu.
- Cover macOS 14 and the latest macOS on supported hardware, including Intel
  and Apple silicon. Include the reported macOS 27.2.1 configuration.
- With Accessibility denied, press Command-Shift-X. Type or paste a prompt,
  submit it and copy the response. Confirm automatic paste is disabled.
- With Accessibility still denied, select text in TextEdit and use Services >
  Ask Hover. Repeat via Copy and Hover > Ask with Clipboard. Verify presets
  appear and nothing is submitted until the user chooses an action.
- Check that each granted permission shows a green check in both Setup Guide
  and Settings → Privacy. Verify revoking a permission clears its check.
- Grant Accessibility from Setup Guide. Test selection in TextEdit and a
  browser, triple right-click, no selection, clipboard preservation, copy,
  replacement and paste. Check trust again after restarting.
- In a fresh Chrome textarea, type “Start. Guten Abend! 🌷 Ende.” Select
  only “Guten Abend! 🌷” and press Command-Shift-X. Confirm the chooser
  previews the selection even when the clipboard contains different text.
  Deselect, copy a sample and repeat. Check the Clipboard text label,
  Remove button, empty input, and the typed action path.
- In Settings → Triggers, set Translate into to Dutch and select Translate and
  replace. Repeat the Chrome test. Verify the text on both sides stays intact,
  the old clipboard returns, and no screen context goes to the provider.
  Change the selection or switch apps during a slow response. Confirm no
  replacement occurs. Repeat with a truncated response and clipboard-only input.
- Save an OpenAI key, quit, relaunch, test connection, check provider isolation
  and clear the key. Test a local endpoint without a key.
- Test Check for Updates with unavailable metadata and again after publication.
  A newer version should direct existing buyers to their purchase email.
