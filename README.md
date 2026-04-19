# BetterSearch

macOS menu bar search app to locate and open files in `Desktop`, `Documents`, and `Downloads` without using Finder because it literally never works.

## Run it on your Mac

1. Clone the repo.
   `git clone https://github.com/mkhamisani4/betterSearch.git`
2. Open `fixingsearchbar.xcodeproj` in Xcode.
3. Press `Run` at the top left.
4. Click the magnifying glass in your menu bar.

## Keep It Accessible on Your Mac Persistently

1. Run the app once from Xcode.
2. Click the `Products` dropdown, click `Show Build Folder in Finder`.
3. Enter `Products` folder, then enter `Debug`.
4. Drag the `BetterSearch` application into your `Applications` folder.
5. To make it always open on start-up, go to `System Settings` -> `General` -> `Login Items` and add `BetterSearch`.
