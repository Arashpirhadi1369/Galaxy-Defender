# Galaxy Defender — Godot source (prototype 0.1)

A playable, asset-free 2D arcade spaceship demo for **Godot 4**.

## Run

1. Install Godot 4.x (standard GDScript editor).
2. Open Godot > **Import** and choose `project.godot`.
3. Press **F6** (current scene) or **F5** (project).

## Controls

- **Desktop:** move the mouse to steer; keyboard arrows/WASD also work.
- **Mobile:** drag a finger; the ship moves a little above your finger.
- **Fire:** automatic.
- **Enter/click/tap:** start or retry.
- **P/Escape:** pause or resume.

## Features

Vector-rendered ship and enemy art, auto shooting, several enemy movement variants, enemy bullets, scoring, saving high scores, three lives, level progression and a boss encounter.

## Exports

- **Web:** install the official Web export templates in Godot, then Project > Export > Web.
- **Android:** install Android SDK/JDK and Android export templates, configure editor export paths and use Project > Export > Android.
- The separate `GalaxyDefender-Web/index.html` in the ZIP is a browser-testable prototype implemented in HTML Canvas so you can play without installing Godot. It is *not* an exported build of the Godot project and the two implementations do not yet share code.

The Android APK is **not** bundled: export tooling is not available in the build environment.

## License / media

All graphic primitives and code are original demo content. No copyrighted Star Defender assets are included. Prototype for evaluation, not a production-ready commercial build.
