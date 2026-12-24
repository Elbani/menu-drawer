# Menu Drawer

Hide chosen apps' menu bar icons on macOS 27, and show them by clicking one icon.

    ./build.sh install

In Settings, drag apps from Shown to Hidden (or click them). Click the chevron in the menu bar to show the
hidden icons, and again to hide them. Right-click it for Settings and Quit. `open menudrawer://toggle` does the same as a click.

- Must run from /Applications, or macOS hides this app's own icon too.
- Other apps can be affected the same way: Nits, run from its build folder, was hidden whenever anything was,
  even when not chosen. Installing such apps in /Applications should fix it.
- Quitting (or a crash) brings every icon back.
- Hiding is per app. Apple's own controls (Wi-Fi, battery, …) are managed in System Settings › Menu Bar.
- Accessibility permission is optional; it narrows the list to apps that really have an icon.
  Rebuilding changes the app's signature, so the permission has to be granted again.
- It relies on an undocumented macOS 27 interface (see `MenuBarConcealment.h`), which an update could break.
  While icons are hidden, others report that macOS also hides Now Playing and Focus, and that clicking the clock
  doesn't open Notification Center.
