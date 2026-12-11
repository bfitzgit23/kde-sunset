kde-sunset (2026 Updated Fork)

An updated fork of the Gentoo kde-sunset overlay (git://anongit.gentoo.org/proj/kde-sunset.git), maintained and repaired to work on modern Gentoo systems.
This overlay preserves legacy KDE 3, KDE SC 4, Qt 4, and retired KDE-related ebuilds while updating ebuilds, patchsets, and repository metadata for current Portage environments.

Features & Updates

• 2026 Overlay Repairs: Ebuilds, eclasses, and patchsets updated for modern Gentoo toolchains and Portage compatibility (see REPAIR-NOTES-2026.md for details).
• Validation & Diagnostic Tooling: Includes built-in scripts (check-overlay.py, verify-patchsets.py, verify-on-gentoo.sh, and diagnose-emerge.sh) to audit ebuild health and troubleshoot dependency or build issues.
• Legacy KDE & Qt4 Ecosystem: Covers kde-base, kde-apps, kde-plasma, kde-frameworks, dev-qt, and associated third-party KDE/Qt applications.

Installation


Option 1: Using eselect-repository (Recommended)

1. Ensure app-eselect/eselect-repository and dev-vcs/git are installed:bash
emerge --ask app-eselect/eselect-repository dev-vcs/git
Use code with caution.
2. Add the overlay and sync:bash
eselect repository add kde-sunset git https://github.com/bfitzgit23/kde-sunset.git
emaint sync -r kde-sunset
Use code with caution.

Option 2: Manual repos.conf Configuration

1. Create /etc/portage/repos.conf/kde-sunset.conf:ini
[kde-sunset]
location = /var/db/repos/kde-sunset
sync-type = git
sync-uri = https://github.com/bfitzgit23/kde-sunset.git
auto-sync = yes
Use code with caution.
2. Sync the repository:bash
emaint sync -r kde-sunset
Use code with caution.

Included Repository Utilities

This fork includes helper scripts in the root directory for validation and troubleshooting:
• REPAIR-NOTES-2026.md — Changelog and technical notes covering fixes applied in the 2026 update.
• check-overlay.py — Checks overlay structure, metadata, and ebuild consistency.
• verify-patchsets.py — Verifies referenced patchsets and source patches across the overlay.
• verify-on-gentoo.sh — Runs verification checks against a live Gentoo environment.
• diagnose-emerge.sh — Collects Portage/emerge diagnostics to help debug package resolution or build failures.

Usage Notes & Caveats

• Accepting Keywords & Masks: Many legacy KDE 3 / KDE 4 / Qt 4 packages may require entries in /etc/portage/package.accept_keywords or /etc/portage/package.unmask depending on your active Gentoo profile.
• Coexistence with Modern Plasma: Installing legacy kde-base or kde-apps slots alongside modern KDE Plasma (kde-plasma/plasma-meta) may require careful slot and USE-flag management.
• Reporting Issues: If you encounter broken ebuilds or build failures on a current Gentoo profile, please open an issue with the output from diagnose-emerge.sh.

Credits & Upstream

• Upstream Gentoo kde-sunset project: git://anongit.gentoo.org/proj/kde-sunset.git
• Forked from metatoaster/kde-sunset and updated in bfitzgit23/kde-sunset.
