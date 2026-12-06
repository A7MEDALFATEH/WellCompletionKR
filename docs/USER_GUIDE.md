# User guide

## Start and academic credits

Launch `WellCompletionCommander.exe` after extracting the Windows ZIP, or open `project.godot` in Godot 4 and press **F5**. Choose **Start Simulation** on the welcome screen. Use **Academic Credits** in the main menu to see the institution, presenter names, supervisor and academic year.

Choose **العربية** or **English** to switch the language. Press **Tab** to move through keyboard-focusable controls and **Enter** to activate the focused button.

## Edit academic details

In the Godot source, open `config/academic.cfg`. In the extracted Windows build, edit `academic.cfg` beside the executable. The `[project]` section holds the title, subtitle and year. The `[institution]` section holds names and both logo paths. The `[credits]` section holds the presenter and ordered roster. The `_ar` keys supply the Arabic values where applicable. Use quotes around each replacement name inside `PackedStringArray(...)`. A Windows logo override can point to a PNG or JPG next to the configuration file. Restart the application to load your edits.

## Learning sequence

1. In **Explore**, identify the casing, production tubing, isolation equipment and reservoir. Inspect individual tools and compare how alternative completions connect the reservoir to the well.
2. In **Experiment**, predict an effect, then change its input. Compare pressure difference and force, inspect valve states, alter near-well permeability, change the contributing interval or compare ideal and altered production. Enter a sourced chart value manually where requested.
3. In **Complete the Well**, review each situation before choosing an action. Read the outcome and carry the earlier decisions into the final production evaluation.

## Reading the experiments

Turn on **Engineer Mode** to inspect equations, assumptions and units when shown. Begin with the supplied baseline and change one input at a time. Use the lab reset control to return to the baseline. An entered chart value represents your own reference input. The displayed flow arrows are a schematic aid, and the numeric results use the assumptions in the model guide. [Engineering model](ENGINEERING_MODEL.md)

Return to the main menu with **Home** to access the other modules, credits and presentation controls.

## Present in class

Open **Presentation Mode** in the main menu for a five-minute guided tour. The six stops cover well anatomy, packer setting, the flow path, formation damage, completion efficiency and production evaluation. Use **Previous**, **Next**, **Pause** or **End presentation** to control the tour. **P** pauses or resumes and **F11** changes fullscreen. The simulator plays its built-in English or Arabic narration with matching subtitles. Use **F1** to adjust narration, effects and ambient sound independently.

In **Explore**, drag to orbit, use the pan control to move the camera and scroll to zoom. Use **Reset view** to restore the initial framing. **X-Ray**, **Operate** and **Failure** appear when the selected lesson supports those comparisons.
