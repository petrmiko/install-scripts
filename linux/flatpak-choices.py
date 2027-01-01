import os
import sys

from snack import (
    FLAG_DISABLED, FLAGS_SET, ButtonBar, Checkbox, GridForm, Label, SnackScreen,
)


def choose_apps(desktop, arch):
    gnome_default = desktop == "--gnome"
    vesktop_default = {"aarch64": True, "x86_64": False}.get(arch)
    groups = (
        ("GNOME", (
            ("com.mattjakeman.ExtensionManager", "Extension Manager", gnome_default),
            ("com.github.tchx84.Flatseal", "Flatseal", gnome_default),
            ("io.missioncenter.MissionCenter", "Mission Center", gnome_default),
        )),
        ("Shared apps", (
            ("it.mijorus.gearlever", "Gear Lever", True),
            ("io.beekeeperstudio.Studio", "Beekeeper Studio", True),
            ("io.podman_desktop.PodmanDesktop", "Podman Desktop", True),
            ("md.obsidian.Obsidian", "Obsidian", True),
            ("org.onlyoffice.desktopeditors", "ONLYOFFICE", True),
            ("com.prusa3d.PrusaSlicer", "PrusaSlicer", True),
            ("org.localsend.localsend_app", "LocalSend", True),
            ("com.cassidyjames.butler", "Butler", True),
            ("io.music_assistant.Companion", "Music Assistant (GitHub)", True),
        )),
        ("Discord", (
            ("com.discordapp.Discord", "Discord", False if arch == "x86_64" else None),
            ("dev.vencord.Vesktop", "Vesktop", vesktop_default),
        )),
    )

    screen = SnackScreen()
    try:
        if screen.width < 48 or screen.height < 24:
            raise RuntimeError("The Flatpak checklist needs a terminal of at least 48×24")
        rows = [Label("Space: toggle   Tab: move   F12: install")]
        choices = []
        for title, apps in groups:
            rows.append(Label(title))
            for app_id, name, checked in apps:
                if checked is None:
                    box = Checkbox(f"{name} (unavailable on {arch})")
                    box.setFlags(FLAG_DISABLED, FLAGS_SET)
                else:
                    box = Checkbox(name, checked)
                    choices.append((app_id, box))
                rows.append(box)

        buttons = ButtonBar(screen, [("Install", "install", "F12"), ("Cancel", "cancel", "ESC")], compact=1)
        form = GridForm(screen, "Select Flatpaks", 1, len(rows) + 1)
        for row, widget in enumerate(rows):
            form.add(widget, 0, row, anchorLeft=1)
        form.add(buttons, 0, len(rows), padding=(0, 1, 0, 0))
        action = buttons.buttonPressed(form.runOnce())
        if action == "install":
            return [app_id for app_id, box in choices if box.selected()]
        if action == "cancel":
            return []
        raise RuntimeError("Unexpected result from the Flatpak checklist")
    finally:
        screen.finish()


if __name__ == "__main__":
    selected = choose_apps(*sys.argv[1:])
    # The shell sends Newt's display to the terminal and captures selections on fd 3.
    with os.fdopen(3, "w") as output:
        output.writelines(f"{app_id}\n" for app_id in selected)
