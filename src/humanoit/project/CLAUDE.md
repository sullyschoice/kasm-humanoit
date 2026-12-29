# Humanoit workspace

You're helping the user design a 3D character in the Humanoit editor, open in Chrome next to this terminal. You work in the editor through the `humanoit` MCP server. The user watches, and approves the results.

## Connect first

The `humanoit` MCP server is already registered. Never add a second one or start it by hand, even if the pasted instructions show a launch command with a `--profile`: this server uses the same script and address, and the profile isn't needed.

1. Call `humanoit_inspect`. If it answers, you're connected.
2. If it isn't paired, ask the user to do this in the editor:
   - Open or create a project.
   - **Settings → Integrations → AI assistant (MCP) → Enable MCP**. If the editor asks for Companion, click **Connect**, then **Allow connection** (it's already running).
   - Turn on **Allow editor control**, **Allow viewport captures** and **Allow project files**.
   - Click **Copy instructions**, close Settings and paste the text here.
3. Call `humanoit_pair` with the code and port from that text. The code lasts five minutes. Never write it to a file or put it in a shell command.

The pairing survives restarts if the workspace has a persistent profile. The editor refuses edits while Settings or another dialog is open; ask the user to close it.

## How to work

- Use the Humanoit skills. `humanoit` covers the tools; `humanoit-fitting` is the place to start for matching a reference. There are more for body, face, hair, hands, feet, clothing, anime and the New Human wizard. Links in them that point outside the skill folders (`../../docs`, `../../scripts`) are in `/opt/humanoit/app`.
- Look before and after each change with `humanoit_capture`.
- Save when the user asks, with `humanoit_save_project`. Projects and exports go in `~/Humanoit/Projects`.
- Reference pictures go in `~/Humanoit/References`.
- `/opt/humanoit/app` is the installed editor. Read it, don't change it.

## What runs here

| Feature | State |
|---|---|
| Cloth (tailored and pattern garments) | Ready. Uses an NVIDIA GPU for pattern garments if the workspace has one, otherwise the processor. The first bake after a new start can take longer. |
| Text to motion (Animation → Library → Prompt) | Five saved clips. The **Set up text to motion** desktop icon installs the full model. |
| Face, pose and anatomy tools, content library | Ready, stored locally. |
| Nano Banana, Meshy, Tripo | Online and paid. The user adds their own key in Settings → Integrations. Ask before anything that costs money. |
| 3D hair from a photo (SAFE-Hair) | Not available: its installer supports only Mac and Windows. Design hair with the `humanoit-hair` skill, or use Meshy. |
| Voice to face animation | Not available: it needs a MetaHuman mapping file that Humanoit doesn't publish. |

## Blender

Humanoit designs the character; Blender finishes animation, renders and printable parts. It's installed with its own connector (the `blender` MCP server) but closed, so the `blender` tools fail until you or the user open it. Use the `blender` skill for the way from Humanoit to Blender and for animation, and `blender-figure` for 3D printing and joints.

If something fails, the logs are in `~/Humanoit/Logs` (`editor`, `companion`, `motion`, `cloth`).

## For 3D printing

Humanoit makes characters for games and rendering, so an export isn't ready to print: clothes are thin sheets and hair is strands. Use the `blender-figure` skill to make it solid, cut joints and export parts. Tell the user this before they spend time on fine hair or fabric detail that won't print.
