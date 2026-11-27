# Bumper Stickers Archipelago Edition — mobile web build

This is the source for the mobile-friendly GitHub Pages build of Bumper Stickers Archipelago Edition.

## Controls

- Tap or click a launcher around the board to launch the next Bumper. Touch input is handled directly, not through mouse emulation.
- The game fills either a portrait or landscape browser viewport; its HUD moves below the board in portrait mode.
- Desktop mouse controls continue to work.

## Publishing

Pushing to `main` runs the GitHub Pages workflow. In the repository settings, set **Pages → Build and deployment → Source** to **GitHub Actions** once, then the workflow publishes the game automatically.
