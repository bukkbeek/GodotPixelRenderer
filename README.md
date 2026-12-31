# Godot Pixel Renderer
### (Known as: Godot Pixel Studio)

> [!NOTE]
> **This project is built with AI assistance, mostly Claude.** If you'd rather not use AI-assisted software, that's completely fine: you're welcome to use an [earlier version](https://github.com/bukkbeek/GodotPixelRenderer/commits/main) (those had some AI help too), or to use or make a de-AI'ed fork. See [AI development assistance](#ai-development-assistance) for details.

<div align="center">
  <img src="Sample/PixelRendererGif.gif" alt="Pixel Renderer" width="256" height="256">
</div>

A powerful **3D to Pixel Art Renderer** built with Godot that exports 3D models and animations into retro-style pixel art with customizable effects and frame by frame animation export capabilities.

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

*Note: Arch Linux version is independently maintained*



## Features

### Pixel Art Rendering
- **Real-time 3D to pixel art conversion** with customizable pixelation (8-800 pixels)
- **Color quantization** with adjustable steps (2-32 colors) and 8-color palette support
- **Advanced shader effects**: edge detection, sharpening, dithering, and outlines
- **Post-processing controls**: HSV adjustments, contrast, gamma, and brightness
- **Specular and Normal map** export 

### Animation & Export
- **Frame-by-frame animation export** to PNG sequences with progress tracking
- **Flexible export settings**: custom frame ranges, variable FPS (1-120), resolution scaling
- **GLB/GLTF model support** with animation playback controls and auto-refresh detection


### User Experience
- **Intuitive interface** with organized control panels and real-time preview
- **Preset configurations** and console logging for detailed feedback
- **Export management** with custom paths, filename prefixes, and batch capabilities

<!-- Example Output GIFs -->
<div align="center" style="display: flex; gap: 16px; justify-content: center;">
  <img src="Sample/minion_albedo.gif" alt="Minion Albedo" style="width: 40%; object-fit: contain;"/>
  <img src="Sample/minion_normals.gif" alt="Minion Normals" style="width: 40%; object-fit: contain;"/>
</div>

## Quick Start

### Installation

1. **Clone and open:**
   ```bash
   git clone https://github.com/bukkbeek/GodotPixelRenderer.git
   cd GodotPixelRenderer
   ```

2. **Launch in Godot:**
   - Import `project.godot`
   - Press `F5` to run
   - Select `PixelRenderer/PixelRenderer.tscn` if prompted


### Basic Workflow
1. **Load Model**: Click `Load Model` and select GLB/GLTF file
2. **Configure Effects**: Adjust pixelation, colors, and shader parameters
3. **Set Camera**: Position and frame your model using camera controls
4. **Export**: Choose output directory, set frame range/FPS, and export PNG sequence

### Key Controls
- **Animation**: Play/pause/stop buttons with loop toggle and frame range selection
- **Camera**: XYZ positioning, rotation presets, and zoom controls
- **Effects**: Pixelation slider, color steps, palette mode, and post-processing
- **Export**: Directory selection, resolution scaling, and filename customization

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
- **`view_materials.gd`**: Albedo, Normal and Specular modes
- **`pixel_material.gd`**: Effect settings, presets and palettes. The comment at the top explains how to add a setting
- **`builtin_presets.gd`**, **`builtin_color_presets.gd`**: The presets that come with the app
- **`lighting.gd`**: Key, fill and rim lights
- **`console_controller.gd`**: Log panel
- **`PixelArt.gdshader`**: Custom pixel art rendering with Sobel edge detection and Bayer dithering

Settings are saved in Godot's user data folder (`user://`), and builds go to `Build/`, which git ignores.

### Export System
Captures animation frames using SubViewport rendering with real-time pixel art effects, nearest-neighbor scaling, and PNG output with transparency support.

## Contributing & Support

### Get Involved
- ★ *Star* this repository
- Report issues on [GitHub Issues](https://github.com/bukkbeek/GodotPixelRenderer/issues)
- Submit PRs and feature suggestions


## License

This project is licensed under the MIT License.

## Changelog

### v1.4.1 - December 31, 2026
- Bug fix: normal maps now keep their exact values, the color effects no longer change them
- Bug fix: export FPS is now accurate. Rates such as 12 or 20 exported too many images, and rates above 30 too few
- Bug fix: Normal and Specular modes cover models with several materials, and stay on when a new model is loaded
- Bug fix: a normal export no longer clears the file name prefix or continues an aborted 360 export
- Bug fix: 360 export supports half-degree angles such as 22.5, keeps the pose with STILL, and can be canceled at the folder dialog
- Bug fix: the last frame of a trimmed animation was exported with the wrong pose
- Bug fix: effect settings and light rotation are restored on the next launch
- Bug fix: built-in presets use their own resolution
- Models without an animation export one image instead of many identical ones
- Project files sorted into folders, scripts simplified

### v1.4 - December 31, 2026
- `Main` updated to Godot 4.8
- Bug fix: edge pixels lost on non-square export resolutions ([#24](https://github.com/bukkbeek/GodotPixelRenderer/issues/24))
- Bug fix: changing the export resolution now updates the pixelation right away
- Bug fix: normal maps are now camera-relative with exact values, for side view and top-down ([#25](https://github.com/bukkbeek/GodotPixelRenderer/issues/25))

### v1.3 - April 29, 2026
- `Main` updated to Godot 4.6
- Static frame export by (by [Ignas](https://github.com/ignoxx))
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

Thanks to the amzing **Godot** community, **Lospec** pixel art community, and **KayKit** for the default skeleton asset.



### AI Development assistance
This project was developed with the assistance of **Claude Sonnet** through **Cursor** as a coding assistant. Since v1.4, it is maintained with the help of **Claude Code**.
