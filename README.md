# Well Completion Commander

An offline Godot 4 educational simulator for the Department of Petroleum Engineering, College of Engineering, University of Kirkuk. Presented to Dr. Faaiz for academic year 2026–2027.

## Run on Windows

1. Extract `WellCompletionCommander_Windows.zip` into a folder.
2. Run `WellCompletionCommander.exe`. Keep `WellCompletionCommander.pck` beside it.
3. Select **Start Simulation** on the welcome screen. Use **Academic Credits** in the main menu to return to the academic information.

The main menu opens **Explore**, **Experiment**, and **Complete the Well**. **F1** opens settings, **F11** switches fullscreen, and **Esc** returns to the menu. **Presentation Mode** runs the five-minute guided route. Use its controls or **P** to pause or resume.

## Edit the academic information

Both academic screens use `config/academic.cfg` in the Godot project. The Windows ZIP includes the same file as `academic.cfg` beside the executable. Restart after edits. The external file can override individual entries while the remaining values come from the packaged configuration.

Edit the title and subtitle, institution and its departments, presenter, academic year, student roster, and the two logo paths there. Add `students_ar` in the `[credits]` section to use a separately supplied Arabic roster. The application keeps the names in source order and places the first half in one column and the second half in the other.

Bundled logo paths start with `res://`. For a Windows installation, place replacement image files near the executable and use paths relative to `academic.cfg`. The source project resolves relative image paths from its `config` directory. The logo frames preserve each image’s aspect ratio.

## Open or export the source

Import `project.godot` in Godot 4.7.2 and press **F5** to run the project. Use the Compatibility renderer. Install the matching Godot export templates through **Editor → Manage Export Templates** before building.

The checked-in **Windows Desktop** preset creates an x86-64 executable and an external data package. The commands below run from the project root:

```sh
mkdir -p exports
godot --headless --editor --import --path . --quit
godot --headless --path . --export-release "Windows Desktop" exports/WellCompletionCommander.exe
cp config/academic.cfg exports/academic.cfg
```

Package the executable, PCK, editable configuration, and applicable Godot and font notices together. The source archive excludes the Godot cache and exports.

## Run verification

Run the headless suite from a fresh test profile in the project root:

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script res://tests/integration_smoke.gd
```

## Engineering and classroom material

- [User guide](docs/USER_GUIDE.md)
- [Engineering model](docs/ENGINEERING_MODEL.md)
- [Lecture source mapping](docs/SOURCE_MAPPING.md)
- [Lecture discrepancies](docs/LECTURE_DISCREPANCIES.md)
- [Technical references](docs/TECHNICAL_REFERENCES.md)
- [Verification report](docs/VERIFICATION_REPORT.md)
- [Team presentation guide](docs/TEAM_PRESENTATION_GUIDE.md)
- [Asset provenance](docs/ASSET_LICENSES.md)
- [Known limitations](docs/KNOWN_LIMITATIONS.md)
- [Implementation report](docs/IMPLEMENTATION_REPORT.md)
