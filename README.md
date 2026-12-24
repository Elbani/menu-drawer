# Menu Drawer

Tidy up a crowded Mac menu bar. Choose which apps' icons to hide, and click the chevron when you need them.

![Menu Drawer: the menu bar with icons hidden, with them shown, and the Settings window](docs/screenshot.png)

*Illustration with example apps.*

## Features

- **Pick icons by app.** Drag them between Shown and Hidden, or click one to move it.
- **One click to show or hide.** The chevron sits in the menu bar next to your other icons.
- **Hides again by itself**, if you want, after 5 to 60 seconds.
- **Nothing gets stuck.** Quit the app, or if it crashes, every icon comes back.
- **Scriptable.** `open menudrawer://toggle` does the same as clicking the chevron.

## Install

You need macOS 27.

1. Download the `.dmg` from the [latest release](https://github.com/Elbani/menu-drawer/releases/latest).
2. Open it and drag Menu Drawer to **Applications**.
3. Open Menu Drawer from Applications.

The app is signed and notarized by Apple.

### Build it yourself

With Xcode installed:

```sh
git clone https://github.com/Elbani/menu-drawer.git
cd menu-drawer
./build.sh install
```

This builds the app, copies it to `/Applications` and opens it. It has to run from there: macOS hides
the chevron too if the app runs from another folder.

## Use

1. Click the chevron. Settings opens the first time.
2. Move the apps you want out of sight to **Hidden**.
3. Click the chevron to show them, and again to hide them.

Right-click the chevron for Settings and Quit. **Open at login** and automatic hiding are in the General tab.

Settings lists every running app until you allow Accessibility access, which is optional. With it, the list
shows only apps that have a menu bar icon. If you build the app yourself, each
rebuild means granting access again.

## Good to know

- **Apps outside an Applications folder** are hidden whenever anything else is. Settings warns you about them;
  move the app to `/Applications` and reopen it.
- **Apple's own controls**, such as Wi-Fi and battery, can't be hidden here. Use System Settings › Menu Bar.
- **Side effects of hiding:** other apps that use the same method report that macOS also hides Now Playing and
  Focus, and that clicking the clock doesn't open Notification Center, until the icons are shown again.
- **It could break.** macOS 27 has no public way to do this, so the app relies on an undocumented system
  interface (see [`MenuBarConcealment.h`](Sources/MenuBarConcealment.h)). That also rules out the App Store.

## Uninstall

Quit Menu Drawer from its right-click menu, then move it from `/Applications` to the Trash.
