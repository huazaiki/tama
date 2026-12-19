# Tasks

This project uses tama to track tasks. Each task lives in
`tasks/<HUID>/TASK.md`. Its ID is the UTC creation time (YYYYMMDD-HHMMSS).
Keep attachments alongside the document and link to them using relative paths.

Run these commands from the project or a subdirectory:

```sh
tama new Fix login
tama new -p 10 -t bug Fix crash
```

Each command prints the path of the new document. Open it in your editor
to add details below the properties, separated by a blank line.
