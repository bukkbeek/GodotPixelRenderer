# Godot Pixel Renderer
### (Known as: Godot Pixel Studio)

> [!NOTE]
> **This project is built with AI assistance, mostly Claude.** If you'd rather not use AI-assisted software, that's completely fine: you're welcome to use an [earlier version](https://github.com/bukkbeek/GodotPixelRenderer/commits/main) (those had some AI help too), or to use or make a de-AI'ed fork. See [AI development assistance](#ai-development-assistance) for details.

<div align="center">
  <img src="Sample/PixelRendererGif.gif" alt="Pixel Renderer" width="256" height="256">
</div>

A powerful **3D to Pixel Art Renderer** built with Godot that turns 3D models and animations into retro-style pixel art, with customizable effects and frame-by-frame PNG export.

![Godot Badge](https://img.shields.io/badge/Godot-4.8+-blue.svg)
![License](https://img.shields.io/badge/License-MIT-green.svg)
![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Linux%20%7C%20macOS-lightgrey)

<div align="center">
  <img src="PixelRenderer_screenshot.png" alt="Pixel Renderer Interface Screenshot" width="800">
</div>

---

**Watch GFS (Games From Scratch) review video on Youtube**

[![Watch on YouTube](https://img.shields.io/badge/YouTube-GFS%20Review-red?style=for-the-badge&logo=youtube&logoColor=white)](https://youtu.be/uRmB3MXzR_Q?si=s-mqPHxdC0RcUgZr)

## Developer

Created by **[bukkbeek](https://bukkbeek.github.io/)**. Visit [bukkbeek.github.io](https://bukkbeek.github.io/) for more details.

[![Portfolio](https://img.shields.io/badge/Portfolio-000000?style=for-the-badge&logo=github&logoColor=white)](https://bukkbeek.github.io/)
[![Itch.io](https://img.shields.io/badge/Itch.io-FA5C5C?style=for-the-badge&logo=itchdotio&logoColor=white)](https://bukkbeek.itch.io/)

## Downloads
### Get Pixel Renderer
[![GitHub](https://img.shields.io/badge/GitHub-Free%20%26%20Open%20Source-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/bukkbeek/GodotPixelRenderer)
[![Itch.io](https://img.shields.io/badge/Itch.io-Compiled%20Version-FA5C5C?style=for-the-badge&logo=itchdotio&logoColor=white)](https://bukkbeek.itch.io/pixel-renderer)

[![AUR](https://img.shields.io/aur/version/godot-pixel-renderer-git?style=for-the-badge&logo=archlinux&logoColor=white)](https://aur.archlinux.org/packages/godot-pixel-renderer-git)

- **GitHub**: the latest version, free. Open it in the Godot editor, see [Quick Start](#quick-start).
- **Itch.io**: a ready-to-run app for Windows and Linux. It can be older than the version on GitHub.
- **macOS**: there is no ready-made app, so run the project from the Godot editor.
- **Arch Linux (AUR)**: independently maintained.

## Features

### Pixel Art Rendering
- **Real-time 3D to pixel art conversion** at the resolution you export, square or not, set in pixels for width and height
- **Color reduction** with adjustable color steps
- **Palette remapping** to 8 colors: 16 built-in palettes, your own colors, or colors sampled from the model
- **Shader effects**: sharpening, dithering and outlines
- **Color adjustments**: hue, saturation, value, contrast, gamma and brightness
- **Lighting**: key, fill and rim lights with their own strength, color and rotation

### Animation & Export
- **GLB/GLTF models** with animation playback, looping and frame range selection
- **PNG sequences** at 1-120 FPS, with a transparent or colored background
- **Sprite sheets**: the whole animation in one PNG, with a row for each angle in a 360° export
- **360° export**: renders the model from every angle, in steps as small as 0.5°, animated or as a still
- **Normal maps** for 2D lighting, relative to the camera, so they work for side view and top-down
- **Specular pass**
- **Toon mode**: flat light and shadow with a hard edge, in the model's own colors
- **Command-line export** for scripts and batch jobs

### User Experience
- **Presets**: 7 built-in ones, and you can save your own
- **Settings are remembered** between launches: effects, lights, and the model's position, rotation and scale
- **Guides** for the axes, origin and floor, plus a log of what the app is doing

<!-- Example Output GIFs -->
<div align="center" style="display: flex; gap: 16px; justify-content: center;">
  <img src="Sample/minion_albedo.gif" alt="Minion Albedo" style="width: 40%; object-fit: contain;"/>
  <img src="Sample/minion_normals.gif" alt="Minion Normals" style="width: 40%; object-fit: contain;"/>
</div>

## Quick Start

### Installation

You need [Godot 4.8](https://godotengine.org/download) or newer (the standard version, .NET is not needed).

1. **Get the project:** clone it, or use `Code > Download ZIP` on GitHub.
   ```bash
   git clone https://github.com/bukkbeek/GodotPixelRenderer.git
   ```

2. **Launch in Godot:**
   - Import `project.godot`
   - Press `F5` to run

### Basic Workflow
1. **Load a model**: click `LOAD` and select a GLB or GLTF file. Its colors are sampled into the palette, and `REMAP` is turned on.
2. **Frame it**: set the position, rotation and scale under `PREVIEW ADJUSTMENTS`.
3. **Style it**: pick a preset, or adjust the colors, dithering and lighting. Turn `REMAP` off to keep the model's own colors.
4. **Choose what to export**: select the animation, its `START` and `END` frames, the `FPS` and the resolution.
5. **Export**: choose a folder with `EXPORT DIR`, add a file name prefix if you like, and click `EXPORT`.

### Export Options
- **`MODE`**: `Albedo` (the pixel art), `Normal`, `Specular` or `Toon` (the pixel art with flat, cartoon-like lighting). Export each mode with the same settings to get matching images. Color effects do not apply to normal maps.
- **`STILL`**: export only the current pose instead of the animation.
- **`360`**: set `STEP` to the angle between images, for example 45 for 8 directions, then click `360`. The button next to it stops the export.
- **`SHEET`**: export one sprite sheet, such as `run_sheet.png`, instead of separate images. Each animation gets one row, and `360` adds a row for each angle. To wrap the rows, set the number of images per row in the box that appears next to it. The log shows the columns and rows, for `Hframes` and `Vframes` in a Godot `Sprite2D`.
- **`PREVIEW`**: export at the larger canvas size instead of the export resolution.
- **`BG`**: fill the background with a color. It is transparent when off.

Start and end frames count at 30 FPS, and files are numbered by those frames, such as `run_0005.png`. Lower export rates skip numbers. Above 30 FPS, files are numbered at the export rate. For a smooth loop, leave out the last frame.

### Command Line
Scripts can export without using the interface. For example, this makes a sprite sheet of a walk cycle in 8 directions:
```bash
godot --path path/to/GodotPixelRenderer -- --export --output=C:/sprites --model=C:/models/knight.glb --animation=Walk --size=64 --fps=12 --step=45 --sheet --prefix=knight
```
- The `--` before `--export` is needed. Use `--help` instead of `--export` to list all options.
- Anything you leave out uses the settings from your last session in the app, so you can set the look there once and use it for many models. An export from the command line does not change those settings.
- Use full paths. Others start from the project folder.
- The exit code is 0 when the export worked and 1 when it failed.
- A window opens during the export, because rendering needs one. `--headless` does not work.
- Open the project in the Godot editor once before the first export, so that its files are imported.

## Technical Details

### Project structure
```
PixelRenderer/
  PixelRenderer.tscn          Main scene (the whole interface)
  data/
    scripts/                  Code, see below
    shaders/                  Pixel art effect, normal map and specular passes
    materials/                Materials that use the shaders
    theme/, icons/            Interface look
Sample/                       Default skeleton model and README images
```

- **`pixel_renderer.gd`**: Main controller and export system
- **`models_spawner.gd`**: Model loading and animation playback
- **`models_handler.gd`**: Model position, rotation, zoom and 360 export
- **`view_materials.gd`**: Albedo, Normal, Specular and Toon modes
- **`command_line.gd`**: Command-line export. The comment at the top explains how to add an option
- **`pixel_material.gd`**: Effect settings, presets and palettes. The comment at the top explains how to add a setting
- **`builtin_presets.gd`**, **`builtin_color_presets.gd`**: The presets that come with the app
- **`lighting.gd`**: Key, fill and rim lights
- **`console_controller.gd`**: Log panel
- **`PixelArt.gdshader`**: Custom pixel art rendering with Sobel edge detection and Bayer dithering

Settings are saved in Godot's user data folder (`user://`), and builds go to `Build/`, which git ignores.

### Export System
The model is rendered in a SubViewport at a whole multiple of the export resolution. The pixel art shader runs on that image, which is then scaled down with nearest-neighbor sampling and saved as a PNG with transparency, or placed in the sprite sheet.

## Contributing & Support

### Get Involved
- ★ *Star* this repository
- Report issues on [GitHub Issues](https://github.com/bukkbeek/GodotPixelRenderer/issues)
- Submit PRs and feature suggestions

## License

This project is licensed under the [MIT License](LICENSE).

## Changelog

### v1.5 - December 31, 2026
- Sprite sheet export with `SHEET`, also for 360 exports ([#18](https://github.com/bukkbeek/GodotPixelRenderer/issues/18))
- Command-line export ([#19](https://github.com/bukkbeek/GodotPixelRenderer/issues/19))
- `Toon` mode ([#21](https://github.com/bukkbeek/GodotPixelRenderer/issues/21))

### v1.4.1 - December 31, 2026
- Bug fix: normal maps now keep their exact values, the color effects no longer change them
- Bug fix: export FPS is now accurate. Rates such as 12 or 20 exported too many images, and rates above 30 too few
- Bug fix: Normal and Specular modes cover models with several materials, and stay on when a new model is loaded
- Bug fix: a normal export no longer clears the file name prefix or continues an aborted 360 export
- Bug fix: 360 export supports half-degree angles such as 22.5, keeps the pose with STILL, and can be canceled at the folder dialog
- Bug fix: the last frame of a trimmed animation was exported with the wrong pose
- Bug fix: effect settings and light rotation are restored on the next launch
- Bug fix: built-in presets use their own resolution
- Bug fix: the dark canvas background no longer shifts sideways when the export resolution changes
- Models without an animation export one image instead of many identical ones
- Project files sorted into folders, scripts simplified

### v1.4 - December 31, 2026
- `Main` updated to Godot 4.8
- Bug fix: edge pixels lost on non-square export resolutions ([#24](https://github.com/bukkbeek/GodotPixelRenderer/issues/24))
- Bug fix: changing the export resolution now updates the pixelation right away
- Bug fix: normal maps are now camera-relative with exact values, for side view and top-down ([#25](https://github.com/bukkbeek/GodotPixelRenderer/issues/25))

### v1.3 - April 29, 2026
- `Main` updated to Godot 4.6
- Static frame export (by [Ignas](https://github.com/ignoxx))
- Minor updates to UI & tooltips

### v1.2 - August 15, 2025
- 360 rendering and variable resolution support (by [Slavaitis](https://github.com/Slavaitis))
- Gizmo location changed
- Link to GitHub repo added

### v1.1.1 - July 25, 2025
  - Normal maps rendering support (by [Viktor Edén](https://github.com/HolyAcorn))
  - Specular maps rendering support (by [Viktor Edén](https://github.com/HolyAcorn))
  - mode selection will automatically trigger color remap toggle

### v1.1 - July 23, 2025
  - Bug fix: animation rendering and export issues
  - Bug fix: background rendering problems
  - Bug fix: transparent background rendering

### v1.0 - July 22, 2025
- **Initial Release**
- *Note: This initial release contained several bugs that were addressed in subsequent updates*

## Acknowledgments

Thanks to the amazing **Godot** community, the **Lospec** pixel art community, [KayKit](https://kaylousberg.itch.io/kaykit-skeletons) for the default skeleton asset, and everyone who contributed code or reported issues.

### AI Development assistance
This project was developed with the assistance of **Claude Sonnet** through **Cursor** as a coding assistant. Since v1.4, it is maintained with the help of **Claude Code**.
