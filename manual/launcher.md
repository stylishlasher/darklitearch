# Smart launcher

Open the launcher with `Mod+Space` or `Mod+D`. It reads installed XDG desktop
entries and displays them through Fuzzel with the active DarkLiteArch theme.

## Application search

Type an application name and press Enter. The selected desktop entry is
started with its `Terminal=true` state handled automatically.

## Web search

Use either of these forms:

```text
?arch linux
arch linux
```

A query beginning with `?` is sent to DuckDuckGo. Unmatched plain text is
also treated as a web query. The search excludes a built-in list of common
social, pinboard and media domains.

The web search opens the normal Firefox browser.

## Run a command

Prefix a command with `>`:

```text
>footclient --app-id=demo
```

Command mode intentionally executes the selected command. It does not use a
shell, so arguments are parsed without shell expansion.

## Calculator

Enter a supported arithmetic expression:

```text
36 * 41
round(2.6)
sqrt(144)
```

The launcher shows a result row. Press Enter on that row to copy the result
to the Wayland clipboard with `wl-copy`. The calculator accepts numeric
literals, basic arithmetic and an allowlist of mathematical functions; file,
network and Python access are rejected.

## Clipboard history

Press `Mod+V` to open the clipboard history. Clipboard entries are collected
by `cliphist` through the background `wl-paste --watch` service. Choose an
entry to place it back on the clipboard.

## Emoji picker

Press `Mod+Period` to open the emoji picker. Type a symbol name or keyword,
select a result and it is copied to the clipboard.

## Configuration and diagnostics

Every Fuzzel invocation uses an explicit configuration path. To diagnose a
missing launcher configuration:

```bash
dla fuzzel check
```

The launcher can be started directly with:

```bash
dla launch
```
