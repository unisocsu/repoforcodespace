# Browser Desktop in GitHub Codespaces

This repository configures a lightweight XFCE Linux desktop that you can control
from a browser using noVNC.

> Important: this is **Linux**, not a real Windows installation. It can be styled
> to resemble Windows, but it does not run the Windows kernel or guarantee native
> Windows application compatibility.

## Start it

1. Open this repository in GitHub Codespaces.
2. Create a new Codespace on the `main` branch.
3. Wait for the post-create setup to finish. The first build installs XFCE, Xvfb,
   x11vnc, noVNC and websockify, so it may take a few minutes.
4. The Codespace forwards port **6080**. Open that forwarded port in the Ports tab.
5. In noVNC, click **Connect**. If needed, open `/vnc.html?autoconnect=true&resize=remote`
   on the forwarded port.

The desktop is configured at 1440×900.

## Security

The VNC server listens only on localhost inside the Codespace. noVNC is exposed
through the Codespaces forwarded port; keep that port's visibility **Private**.
Do not make it public. Anyone who can access a public forwarded port may be able
to control the desktop.

## Restarting the desktop

The `.devcontainer/start-desktop.sh` script is run when the Codespace starts.
You can also run it manually in the Codespaces terminal:

```bash
bash .devcontainer/start-desktop.sh
```

## Resource note

This is a graphical Linux desktop, not a full Windows VM. Codespaces CPU, memory,
storage, usage quotas and billing still apply.
