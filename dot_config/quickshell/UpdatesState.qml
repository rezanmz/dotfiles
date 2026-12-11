pragma Singleton

// Pending package upgrades, from the two sources that answer differently.
//
// The repository count is `checkupdates` (pacman-contrib). It copies the sync
// databases into a temporary dbpath and runs the query against that copy, so it
// needs no root and leaves the system databases that pacman -Syu will use
// untouched. Its status is part of the answer: 0 means there are upgrade lines
// to count, 2 means there are none, and anything else is a failure (no network,
// no pacman-contrib). A failure keeps the previous count -- a network blip must
// not draw "up to date" on a machine that is not.
//
// The AUR count is `paru -Qua`: foreign packages whose AUR version is newer.
// pacman has no AUR database, so this is the AUR helper's own query. It exits 1
// both when nothing is pending (no output, no error) and when the AUR RPC could
// not be reached (an error on stderr), so the exit status alone cannot tell the
// two apart; only the empty-stderr case clears the count.
//
// Both queries cost a network round trip, which is why they run on their own
// slow timer instead of the bar's 2s tick, and why the counts are plain
// properties: widgets read them directly and update when a poll lands.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // The pending upgrades themselves, one { name, version } per line: the
    // counts below derive from them so the bar and the hover list cannot
    // disagree about what is pending.
    property var repoUpdates: []
    property var aurUpdates: []

    readonly property int repoCount: repoUpdates.length
    readonly property int aurCount: aurUpdates.length
    readonly property int total: repoCount + aurCount

    // Upgrade lines are "core/pkg 1.0-1 -> 1.1-1" and, for the AUR,
    // "pkg 1.0-1 -> 1.1-1". The repository prefix is dropped (the source is
    // already the section heading) and the new version is what the reader needs.
    function parse(text: string): var {
        const out = [];
        for (const line of text.split("\n")) {
            const trimmed = line.trim();
            if (trimmed === "")
                continue;
            const arrow = trimmed.indexOf(" -> ");
            const left = arrow >= 0 ? trimmed.slice(0, arrow).trim() : trimmed;
            const version = arrow >= 0 ? trimmed.slice(arrow + 4).trim() : "";
            const space = left.indexOf(" ");
            const full = space >= 0 ? left.slice(0, space) : left;
            const slash = full.lastIndexOf("/");
            out.push({
                "name": slash >= 0 ? full.slice(slash + 1) : full,
                "version": version
            });
        }
        return out;
    }

    function applyRepo(exitCode: int, out: string): void {
        if (exitCode === 0)
            root.repoUpdates = root.parse(out);
        else if (exitCode === 2)
            root.repoUpdates = [];
    }

    function applyAur(exitCode: int, out: string, err: string): void {
        if (exitCode === 0)
            root.aurUpdates = root.parse(out);
        else if (exitCode === 1 && err.trim() === "")
            root.aurUpdates = [];
    }

    Process {
        id: repoProc

        command: ["checkupdates"]
        stdout: StdioCollector {
            id: repoOut

            waitForEnd: true
        }
        onExited: (exitCode, exitStatus) => root.applyRepo(exitCode, repoOut.text)
    }

    Process {
        id: aurProc

        command: ["paru", "-Qua"]
        stdout: StdioCollector {
            id: aurOut

            waitForEnd: true
        }
        stderr: StdioCollector {
            id: aurErr

            waitForEnd: true
        }
        onExited: (exitCode, exitStatus) => root.applyAur(exitCode, aurOut.text, aurErr.text)
    }

    Timer {
        // checkupdates downloads the sync databases on every run, so the period
        // is a trade between noticing a release and repeating that download:
        // an hour is often enough for a bar counter and rare enough that the
        // traffic is not worth thinking about.
        interval: 3600000
        running: true
        repeat: true
        triggeredOnStart: true

        onTriggered: {
            repoProc.running = true;
            aurProc.running = true;
        }
    }
}
