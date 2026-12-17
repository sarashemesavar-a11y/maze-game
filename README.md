# Maze Runner 

A 2D procedural maze game built in **Godot 4**, featuring customizable accessibility options, and a clean, focused interface.

## Features 
- **Procedural Maze Generation:** Generates a solvable 25x25 maze using a recursive backtracker algorithm on every run. 
- **High Contrast Mode:** Sharpens maze walls, paths, and player visibility against a darkened background.
- **Declutter Mode:** Hides decorative elements and pauses background grid motion and intro animations for reduced visual distraction.
- **Auto-Walk Assistance:** Allows hands-free continuous movement in the last chosen direction, toggleable mid-run.
- **Adjustable Game Speed:** Scales simulation speed directly from the main menu.

## Setup & Running the Game

### Option 1: Play the Prebuilt Executable (Windows)
1. Go to the [**Releases**](../../releases) page on the right side of this repository.
2. Download the latest release `.zip` archive or `.exe` build.
3. Extract all files into the same folder and double-click on the `.exe` to play.

### Option 2: Clone & Run from Source (Godot 4)
1. Clone this repository.
2. Open **Godot 4**, click **Import** and select the `project.godot` file in the root folder. 
Press **F5** or click the **Play** button in the top-right corner to run the project. 

## Controls 
- **Move:** Arrow Keys
- **Pause / Resume Auto-Walk (when enabled):** Space
- **Menu & Popup Navigation:** Mouse
- **Quit Game (Fullscreen):** `Alt + F4` (or via the Main Menu)

## Credits
- **Developer:** Sara Taghypour/sarashemesavar-a11y
- **Game Engine:** Godot Engine 4 (https://godotengine.org/)
- **Player Sprite:** Godot Engine logo (`.icong.svg`) by Andrea Calabró, licensed under CC BY 4.0
- **Fonts: (via Google Fonts):**
	- *Megrim* - designed by Daniel Johnson (SIL Open Font License 1.1)
	- *Nova Square* - designed by Wojciech Kalinowski (SIL Open Font License 1.1)
	- *Turret Road* - designed by Dale Sattler & Owen Earl (SIL Open Font License 1.1)
- **Tiles:** Generated using a Python script with AI assistance and customized for the maze grid
- **Shaders:** Customized for this project (colors, scroll behavior, and accessibility states)
