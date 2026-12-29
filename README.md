# Standoff Menu — iOS UI demo

Standalone SwiftUI interface concept inspired by a HvH-style game menu. It includes local visual toggles, a crosshair preview, theme controls and simple profiles.

## Build
1. Open the **Actions** tab.
2. Select **Build standalone iOS UI demo**.
3. Press **Run workflow** (or push a commit to `main`).
4. Download the `StandoffMenu-unsigned-IPA` artifact from the completed run.

The workflow creates an **unsigned IPA**. It is not ready for ordinary installation until signed with a compatible certificate and provisioning profile.

## Scope and limitations
This is a standalone UI demonstration only. It does not connect to, inject into, or modify Standoff 2; it has no anti-cheat bypass or gameplay manipulation. iOS does not allow ordinary third-party apps to draw an unrestricted overlay over another app.
