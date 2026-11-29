# Migration and startup notes

- Source projects and their Git repositories remain untouched.
- Git imports include the ancestry of each current HEAD, not all other branches/tags.
- Tracked and nonignored working files are captured. Ignored files in Git repos are not copied.
- Standalone directories are copied except common cache directories and OS metadata.
- Existing project licenses are retained; no new umbrella license is assumed.
- Master Runner is unchanged and still scans its original configured path.
- Keep this new repo outside that scan path until a deliberate cutover.
- Do not leave duplicate live script copies or a backup under the scanned tree.
- Keep `---safe boot script---`, `Reference`, and other excluded names intact.
- Safe Boot kills AutoHotkey processes and deletes Startup shortcuts. Do not run it as part of migration.
- The existing recursive runner may also discover library files (for example VA.ahk).
- Before switching to the monorepo, inspect Startup shortcuts, absolute paths, relative includes and working directories; update affected paths as needed. Do not blindly run scripts from the new repo.
- Review current files and imported history for personal paths, credentials and licensing before publishing. No remote is configured and nothing is pushed.
