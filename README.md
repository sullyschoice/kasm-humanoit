# Humanoit for Kasm Workspaces

A Kasm workspace for designing 3D characters with [Humanoit](https://github.com/azakhary/humanoit), a browser-based editor for bodies, faces, hair, clothing and animation. It runs next to [Claude Code](https://claude.com/product/claude-code), with Humanoit's MCP server and skills already set up.

## What's included

- Humanoit 1.4.0, running locally in the workspace, with its Companion service
- Humanoit's MCP server and its 13 skills for Claude Code
- The cloth solvers for both garment types ([NeDO](https://github.com/Ni-zav/nedo-blender), GPL-3.0), which use an NVIDIA GPU for pattern garments if there is one
- [humanoit-ardy](https://github.com/koblavi/humanoit-ardy) for motion from text, with five saved clips and an optional installer for the full model
- Google Chrome, GIMP and nomacs

## Using it

1. Start the workspace and accept the terms for Humanoit's character and content files. Installed from the registry, Kasm asks in a form before the session starts; otherwise the workspace asks. It then downloads them (about 150 MB), once if you use a persistent profile. They aren't in this image because their licenses don't allow it.
2. Choose **New Project** in the editor, on the left.
3. Sign in to Claude Code, on the right, with your own Claude account or API key.
4. Connect the two. In the editor, open **Settings → Integrations → AI assistant (MCP)** and choose **Enable MCP**. Click **Connect** and **Allow connection** if asked. Turn on the permissions you want, choose **Copy instructions**, close Settings and paste into Claude Code.

You only need to connect once if the workspace has a persistent profile. Projects are saved in `~/Humanoit/Projects`.

## What works

| Feature | State |
|---|---|
| Body, face, hair, clothing, posing, export | Works |
| Cloth simulation | Works on the processor or an NVIDIA GPU |
| Motion from text | Five saved clips. The **Set up text to motion** icon installs [NVIDIA ARDY](https://github.com/nv-tlabs/ardy): about 25 GB of disk, 16 GB of memory, and a Hugging Face account approved for Llama 3 |
| Nano Banana, Meshy and Tripo | Works with your own API key; these are paid online services |
| 3D hair from a photo | Not available. Humanoit's installer for it supports only Mac and Windows, and its models are for noncommercial research |
| Voice to face animation | Not available. It needs a MetaHuman mapping file that Humanoit doesn't publish |

If the 3D view is slow or blank, tick **Safe graphics** in Humanoit's launcher.

## Settings

| Variable | Default | Purpose |
|---|---|---|
| `HUMANOIT_ACCEPT_TERMS` | not set | Set to `1` if you have read and accept the terms, to skip the question |
| `DISABLE_CUSTOM_STARTUP` | not set | Set to any value to start with an empty desktop |

Give the workspace 4 CPU cores and 8 GB of memory. A GPU is recommended for a smooth 3D view.

## Image tags

| Tag | Kasm version |
|---|---|
| `1.20.0-rolling` | 1.20 and newer |
| `1.19.0-rolling`, `latest` | 1.19 and older |

Images are rebuilt monthly. Humanoit's code is MIT licensed; [its content and the character have separate terms](https://github.com/azakhary/humanoit/blob/dev/LICENSES.md). This is an unofficial image, not made or supported by Humanoit's author or Epic Games.
