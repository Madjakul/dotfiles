# Setting up a new machine

This is the one page to follow when a laptop is new. It is written first for the MacBook (macOS 27 Golden Gate, French AZERTY keyboard), then for Ubuntu. It goes from an empty machine to the point where you press a key, a terminal drops down, `ssh tiny` answers, and every app is waiting on its own desktop. The last part is a primer on macOS for someone arriving from Linux, with every shortcut on one page.

**This file is public.** Wherever you read `<domain>`, use your own domain; your addresses and username live in `~/.config/homelab/env` and in section 2 ("Your values") of the homelab guide. Nothing private is ever written in this repository.

---

## The idea in three layers

A working laptop is three things stacked on top of each other, and keeping them apart is what makes a new machine take an hour instead of a week.

1. **Programs.** Neovim, tmux, Ghostty, Zotero, conda. These come from a package manager (Homebrew on macOS, apt and Homebrew on Ubuntu) and are listed in files in this repository (`Brewfile`, the install scripts), so they can be reinstalled in one command.
2. **Configuration.** How those programs behave: your `.zshrc`, `tmux.conf`, the Neovim setup, the window manager's keys. These live in this repository. The installer does not *copy* them into your home folder; it creates *links* (with a tool called GNU Stow), so `~/.zshrc` is a signpost pointing at `~/dotfiles/zsh/.zshrc`. Edit either one and you edit the same file, and `git diff` shows the change. Four exceptions are *copied* instead, because the program writes them itself: Claude Code's and OpenCode's settings, Firefox's `user.js` and the SSH config (sections 6, 7 and 11).
3. **Secrets and values.** SSH keys, API keys, passwords, your server addresses. These are never in the repository. They live in a few known files:

| File | What is in it | Where it comes from |
| --- | --- | --- |
| `~/.ssh/pi_ed25519`, `tiny_ed25519`, `tools_ed25519`, `agents_ed25519` | This laptop's own keys to the Pi, the Tiny, the toolbox, the research agents' tools | Created on this laptop (section 6) |
| `~/.ssh/id_rsa` and the other cluster keys | Your keys to the compute clusters | Your password manager, or the old laptop |
| `~/.ssh/config` | The cluster hosts (`Host <cluster>`, jump hosts) | The old laptop |
| `~/.local/bin/private_aliases` | `ANTHROPIC_API_KEY`, the VPN alias, `OBSIDIAN_VAULT` | The old laptop |
| `~/.config/homelab/env` | Username, addresses, domain: the one place they are written | Copied from the old laptop, or filled in again (the guide's section 2 says where to find each) |
| Passwords | WebDAV (Zotero), Obsidian's Setup URI and passphrase, Forgejo token | Your password manager |

**Before you wipe or leave the old laptop,** check that each row above exists somewhere other than that laptop. One gap on the current Ubuntu laptop: `~/.ssh/config` names a key `jz_rsa` for two of its hosts, but that file is not in `~/.ssh`. Find it, or plan to generate and register a new one.

**Homelab keys are per laptop, cluster keys travel.** The homelab servers are yours, so each laptop gets its own keys there: losing a laptop then means deleting its lines, and nothing else changes. The clusters register keys through their own procedures, so those keys move from laptop to laptop.

---

## macOS, step by step

### 0. Before the terminal (System Settings)

Open System Settings (<kbd>Cmd</kbd>+<kbd>Space</kbd>, type `settings`, <kbd>Return</kbd>). Its search field finds every item below by name.

| Where | Set it to | Why |
| --- | --- | --- |
| General › Software Update › Automatic updates (the **i**) | Everything on, including *Security Responses and system files* | Fixes arrive without you |
| Privacy & Security › FileVault | **On** | The disk is encrypted: a stolen laptop gives nothing, your keys included |
| General › Sharing › Local hostname | a short name of your choice, written `<mac-name>` below | It appears in Tailscale and in AdGuard's client list |
| *Your name* › iCloud › Drive › *Desktop & Documents Folders* | **Off** (with Drive off, as on the free 5 GB plan, the option is hidden and already off) | Otherwise `~/Documents` is uploaded continuously and fights with git, conda and the vault |
| *Your name* › iCloud › Private Relay | **Off** (only iCloud+ has it: on the free plan it appears as an advert under *Get More with iCloud+*, and nothing runs) | It answers DNS for your apps itself, around Tailscale and AdGuard, so `latex.<domain>` stops resolving. Tailscale and the AdGuards already keep your DNS private |
| Privacy & Security › Analytics & Improvements | All off | Nothing leaves the Mac to "improve" anything |
| Privacy & Security › Apple Advertising | Personalized Ads off | |
| Spotlight › *Help Apple Improve Search* | Off | |
| General › AirDrop & Handoff › AirDrop | Contacts Only | |
| Lock Screen › *Require password after screen saver begins or display is turned off* | Immediately | |
| Network › Firewall | On (the installer also sets stealth mode) | |

### 1. Keyboard: Caps Lock and Control, the Mac way

**How the Mac splits the work between modifier keys.** This answers your question about Command and Control.

- <kbd>Cmd</kbd> (⌘) does what <kbd>Ctrl</kbd> does on Linux *in apps*: copy, paste, new tab, close, quit, and <kbd>Cmd</kbd>+<kbd>Tab</kbd> to switch apps.
- <kbd>Ctrl</kbd> (⌃) stays free for the terminal: tmux's <kbd>Ctrl</kbd>+<kbd>a</kbd>, Neovim, zsh, and the Emacs keys that work in every Mac text field (<kbd>Ctrl</kbd>+<kbd>a</kbd>/<kbd>e</kbd>/<kbd>k</kbd>).
- <kbd>Option</kbd> (⌥) is Alt. On a French AZERTY Mac it also types symbols: <kbd>Option</kbd>+<kbd>(</kbd> is `{`, <kbd>Option</kbd>+<kbd>Shift</kbd>+<kbd>(</kbd> is `[`, <kbd>Option</kbd>+<kbd>Shift</kbd>+<kbd>L</kbd> is `|`.

So swapping Caps Lock and Control touches the terminal keys only. <kbd>Cmd</kbd>+<kbd>Tab</kbd>, copy and paste are untouched.

1. System Settings › Keyboard › **Keyboard Shortcuts…** › **Modifier Keys**.
2. At the top, *Select keyboard*: the MacBook's own keyboard.
3. **Caps Lock key** → *Control*. **Control key** → *Caps Lock*. Done.
4. Do it again for each external **Apple** keyboard: macOS stores it per keyboard. For PC keyboards, see *An external PC keyboard* below.

*You should see:* pressing Caps Lock + <kbd>a</kbd> in Terminal moves the cursor to the start of the line.

Everywhere in this page, **<kbd>Ctrl</kbd> means the key labelled Caps Lock.**

**In the same window,** under **Mission Control**, change *Move left a space* to <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>←</kbd> and *Move right a space* to <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>→</kbd> (double-click the shortcut, press the new keys). That is your Ubuntu habit for switching desktops, and it frees <kbd>Ctrl</kbd>+<kbd>←</kbd>/<kbd>→</kbd>, which jump by word in zsh. Section 5 adds the shortcuts for desktops 1 to 5 once they exist.

**Input source.** Keep *French*: it matches what is printed on the keys. If your fingers know the Linux AZERTY placement of `{ } [ ] | \ ~` (with AltGr), add *French – PC* (Keyboard › Text Input › Edit… › **+**): the right <kbd>Option</kbd> key then behaves as AltGr, at the cost of a few symbols no longer matching the keycaps. Switch between the two from the input menu in the menu bar, or set Keyboard › *Press 🌐 key to* › *Change Input Source*.

**Typing what is not printed.** Accents are *dead keys*: they wait for the next letter (`^` then `e` gives `ê`). For the accent alone, press it and then <kbd>Space</kbd>.

| Character | French (Mac keyboard) | French – PC (PC keyboard, AltGr) |
| --- | --- | --- |
| `~` | <kbd>Option</kbd>+<kbd>N</kbd>, then <kbd>Space</kbd> | AltGr+<kbd>é 2</kbd>, then <kbd>Space</kbd> |
| `@` | the key left of <kbd>&amp; 1</kbd> (printed `@ #`) | AltGr+<kbd>à 0</kbd> |
| `^` `¨` `` ` `` | the `^` key (<kbd>Shift</kbd> for `¨`), the `` ` `` key left of Return; then <kbd>Space</kbd> | AltGr+<kbd>è 7</kbd> for `` ` ``, then <kbd>Space</kbd> |

**In Ghostty, use the right <kbd>Option</kbd> (or AltGr) for characters.** The left one is Alt for the shell (`macos-option-as-alt = left`, section 4), so left <kbd>Option</kbd>+<kbd>N</kbd> sends Alt+N, not `~`. If a tilde is ever out of reach, `$HOME` works wherever `~` means your home folder.

**An external PC keyboard** (Ctrl, Windows, Alt on the left of the space bar, AltGr on the right). Don't use System Settings' *Option key* and *Command key* settings for it: they change **both** Alt keys, so AltGr becomes <kbd>Cmd</kbd> and stops typing `~` and `@`. A script does it per side instead, for every non-Apple keyboard you plug in: Caps Lock ⇄ left Control, left Alt ⇄ Windows (so <kbd>Cmd</kbd> sits next to the space bar, as on a Mac), and AltGr untouched.

1. In Modifier Keys, select the PC keyboard and click **Restore Defaults**, so the script is the only thing changing its keys.
2. Add the *French – PC* input source (above) and use it with that keyboard.
3. In Ghostty:

   ```sh
   bash ~/dotfiles/scripts/setup-keyboard-remap.sh
   bash ~/dotfiles/scripts/keyboard-remap.sh -n
   ```

*You should see:* `Installed: …/org.dotfiles.keyboard-remap.plist`, then `ok … already mapped` for the keyboard. On it, Caps Lock + <kbd>a</kbd> goes to the start of the line, the Alt key next to the space bar does <kbd>Cmd</kbd>+<kbd>Tab</kbd>, and AltGr+<kbd>é 2</kbd> then <kbd>Space</kbd> types `~`, AltGr+<kbd>à 0</kbd> types `@`.

The mapping lives in the keyboard's driver and disappears when you unplug it, so a login agent re-applies it every 5 seconds: after plugging the keyboard in, its keys are right within 5 seconds. To undo everything: `bash ~/dotfiles/scripts/setup-keyboard-remap.sh --remove`, then unplug and replug the keyboard.

### 2. Run the installer

Open the built-in Terminal (<kbd>Cmd</kbd>+<kbd>Space</kbd>, type `terminal`, <kbd>Return</kbd>) and paste:

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/Madjakul/dotfiles/main/install.macos.sh)
```

It takes 30 to 50 minutes and asks for attention four times: the Xcode tools dialog, your password for Homebrew, your password for FUSE-T's installer, and your password once more for the firewall and Touch ID. In order:

1. **Xcode Command Line Tools.** A dialog asks to install them: click *Install*. Apple's compilers plus `git` and `make`.
2. **Your dotfiles** are cloned to `~/dotfiles`.
3. **Homebrew,** then three explicit trusts: Homebrew 6 refuses code from third-party taps until you trust it, and the script trusts exactly two items by name (FUSE-T's two packages), not their whole taps.
4. **`brew bundle`** installs everything in `~/dotfiles/Brewfile`: Ghostty, Amethyst, AltTab, Firefox, Helium, Zotero, Obsidian, Spotify, Cryptomator, Proton Pass, Tailscale, the fonts, and the command-line tools. Each line has a comment.
5. **Miniforge** (conda) into `~/miniforge3`: your Python (section 10).
6. **Rust and Oh My Zsh** through their official installers.
7. **Links.** `scripts/stow-all.sh` links every configuration. Anything already in the way is moved to `~/.dotfiles-backup/<date>/`, never deleted.
8. **mise** installs Node (LTS, which Neovim's Copilot and Mason need) and Ruby.
9. **Claude Code** through Anthropic's installer, which keeps it up to date; `scripts/setup-claude.sh` writes its settings, `scripts/setup-agents.sh` links the instructions and skills every agent shares, and `scripts/setup-rtk.sh` sets up rtk (section 11).
10. **Neovim** installs its plugins and parsers headless.
11. **macOS settings:** `scripts/macos-defaults.sh` applies about thirty settings, one commented line each: key repeat, Finder, Dock, screenshots, Save dialogs always open full size, the firewall in stealth mode, and Touch ID for `sudo`. Run it with `-n` to read them first.

If a step fails (a network hiccup during `brew bundle`, say), run the same command again: every step skips what is already done.

**If `~/dotfiles` already exists** (you cloned it to apply a patch before pushing it), run the local copy instead: `bash ~/dotfiles/install.macos.sh`. The installer then uses that folder exactly as it is, whereas the `curl` line above always fetches the installer from GitHub.

### 3. First launch: permissions, then log out

1. **Log out and back in** (Apple menu › Log Out). The Spaces setting only applies after it.
2. Open **Amethyst** (<kbd>Cmd</kbd>+<kbd>Space</kbd>, `amethyst`). macOS asks for Accessibility access: System Settings › Privacy & Security › **Accessibility**, turn Amethyst on. If macOS says the app "cannot be opened", go to Privacy & Security and click *Open Anyway* just below the message.
3. Open **Ghostty** the same way, and give it Accessibility too: that is what lets its drop-down terminal answer <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>T</kbd> from any app. Do the same for **AltTab** (section 5 sets it up).
4. Quit Amethyst from its menu-bar icon and open it again, so it starts with its permission.

*You should see:* Amethyst's icon in the menu bar, and two open windows sharing the screen side by side with a gap (section 5).

### 4. The terminal: Ghostty

**Why Ghostty here, and kitty still on Ubuntu.** Both are fast GPU terminals that speak the same modern protocols (kitty's keyboard and image protocols included), so Neovim, tmux and image previews behave the same. On a Mac, Ghostty is a native app: real macOS windows that Amethyst can tile, Secure Keyboard Entry, system fullscreen, and a built-in drop-down terminal. It also carries the Nerd Font icons itself, so the blank-box problem kitty needed `symbol_map` for cannot happen. Its configuration is `ghostty/.config/ghostty/config.ghostty`, commented line by line, with the same Gruvbox Material palette as kitty and Neovim.

- **The drop-down terminal:** <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>T</kbd> anywhere, like <kbd>Ctrl</kbd>+<kbd>Alt</kbd>+<kbd>T</kbd> on Ubuntu. Press it again to hide it; its shell keeps running. It answers only while Ghostty is running, which is why Ghostty opens at login (section 5, step 4).
- **Tabs:** <kbd>Cmd</kbd>+<kbd>T</kbd> opens one, <kbd>Cmd</kbd>+<kbd>W</kbd> closes it, <kbd>Cmd</kbd>+<kbd>1</kbd>…<kbd>8</kbd> go to it, <kbd>Ctrl</kbd>+<kbd>Tab</kbd> or <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>→</kbd> goes to the next. They are native macOS tabs, so they need the title bar (`macos-titlebar-style = tabs`). <kbd>Cmd</kbd>+<kbd>Q</kbd> closes this window and its tabs, not every Ghostty window. tmux stays the tool for sessions that survive closing the window, and over SSH.
- **AZERTY:** the **left** <kbd>Option</kbd> is Alt inside the terminal (zsh <kbd>Alt</kbd>+<kbd>.</kbd>, fzf <kbd>Alt</kbd>+<kbd>c</kbd>); the **right** <kbd>Option</kbd> still types `{ } [ ] | ~`.
- **Reload the config:** <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>,</kbd>.

Check the icons: `nvim ~/dotfiles/Brewfile`, then open the file tree (<kbd>Space</kbd> <kbd>e</kbd> <kbd>e</kbd>). Every file should have an icon.

**Ghostty on your servers.** A terminal tells programs what it can do through a name (`xterm-ghostty`) that the server must know, as with kitty's `kitty-terminfo`. Without it, `nano` or `htop` on the Pi say *unknown terminal type*, and bash turns off *bracketed paste* (the terminal marking a paste as one piece): a pasted block stops after its first command, and long lines arrive cut. `scripts/setup-homelab.sh` (section 6) sends the description of each terminal installed on this laptop to the Pi and the Tiny when they lack it. It goes into your home folder there; the script ends with the one `sudo` line that also covers programs run with `sudo`. Log out and in again afterwards.

On a cluster, by hand, from Ghostty: `infocmp -x xterm-ghostty | ssh CLUSTER -- tic -x -`. In a hurry anywhere: `TERM=xterm-256color ssh HOST`.

Ghostty's own SSH integration (which would do this automatically) stays **off** on purpose: it wraps the `ssh` command, and the toolbox's key must never go through a wrapper. The toolbox shortcuts call `command ssh` for the same reason.

### 5. Windows and desktops: Amethyst

**What it is.** Amethyst arranges the windows of each screen by itself, on macOS's own desktops (Spaces). In its *Tall* layout, one window fills the screen; two sit side by side; from three on, the first stays on the left and the others stack on the right, with a 10-point gap between them. Its *Fullscreen* layout shows every window full size, one in front. Each screen, and each desktop, keeps its own layout. Its whole behaviour is one commented file in this repository, `amethyst/.config/amethyst/amethyst.yml`, and Amethyst updates itself.

**Your five desktops,** all on the MacBook's screen:

| Keys | Desktop | What lives there |
| --- | --- | --- |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>&amp; 1</kbd> | 1 Home | Mail, Calendar, Reminders, Messages, the Proton Mail web app |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>é 2</kbd> | 2 Music | Spotify, Helium (YouTube) |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>" 3</kbd> | 3 Write | Obsidian, Zotero, Skim, the Overleaf web app (section 12) |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>' 4</kbd> | 4 Code | Ghostty (tmux inside), Firefox beside it for searching |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>( 5</kbd> | 5 Accounts | Safari, your default browser, signed in everywhere |

The digits are the keys of the top row, pressed without <kbd>Shift</kbd>.

#### Set the desktops up once (about ten minutes)

1. **Create them.** Open Mission Control (<kbd>F3</kbd>, or three fingers up on the trackpad), move the pointer to the top of the screen, and click **+** until the bar shows *Desktop 1* to *Desktop 5*. Click *Desktop 1* to leave.
2. **Their shortcuts.** System Settings › Keyboard › Keyboard Shortcuts… › **Mission Control**, open the *Mission Control* line's arrow: *Switch to Desktop 1* to *5* now exist. Tick each and set it to <kbd>Ctrl</kbd>+<kbd>Option</kbd> + the top-row key 1 to 5 (double-click, press the keys). Amethyst uses these same shortcuts to send windows, so they must be on.
3. **Give each app its desktop.** Go to the desktop (<kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>&amp; 1</kbd>…), open the app, then right-click its icon in the Dock (move the pointer to the bottom edge: the Dock is hidden) › **Options** › *Keep in Dock*, then again › Options › **Assign To: This Desktop**. Do it for every app of the table. From then on the app opens on its desktop, whatever desktop you are on.
4. **Open them at login.** System Settings › General › **Login Items & Extensions** › *Open at Login* › **+**: Amethyst, AltTab, Mail, Calendar, Safari, Spotify, Obsidian, Zotero, Firefox and Ghostty. When you log out or restart, keep *Reopen windows when logging back in* ticked: browsers come back with their tabs and accounts.

*You should see,* after a log out and back in: each app on its desktop, Mail and Calendar side by side on desktop 1, Safari alone and full size on desktop 5.

#### <kbd>Cmd</kbd>+<kbd>Tab</kbd>: only this desktop's windows (AltTab)

macOS's own <kbd>Cmd</kbd>+<kbd>Tab</kbd> lists every running app. AltTab replaces it with a switcher that lists **windows**, and only those of the desktop you are on.

1. Open AltTab's settings (its menu-bar icon › Settings) › **Controls** › *Shortcut 1*: set *Hold* to <kbd>Cmd</kbd> and *Select next window* to <kbd>Tab</kbd> (click each field, press the key). Set *Show windows from* to **Visible Spaces**. Leave *Shortcut 2* as it is or clear it.
2. **Quit AltTab from its menu-bar icon and open it again.** AltTab turns macOS's own switcher off when it starts with a <kbd>Cmd</kbd>+<kbd>Tab</kbd> shortcut; until then, the Apple switcher flashes for a moment before AltTab's. If it still flashes after a restart, update AltTab (`brew upgrade --cask alt-tab`: a recent version fixed a case where the Apple switcher stayed on for a whole session), then log out and back in.
3. Window previews need *Screen & System Audio Recording* (Privacy & Security). Without it, AltTab shows app icons and titles, which is enough.

*You should see:* <kbd>Cmd</kbd>+<kbd>Tab</kbd> on desktop 4 lists only Ghostty and Firefox, and the Apple switcher never appears.

#### Mouse side buttons (optional)

Firefox and Helium understand a mouse's back/forward side buttons; Safari, Finder and Mail don't. **LinearMouse** (in `Brewfile.extras`) turns them into the trackpad's swipe, which every app understands.

1. `brew install --cask linearmouse`, open it, allow it under Privacy & Security › **Accessibility**.
2. In LinearMouse, select the mouse › **Buttons** › **Universal back and forward**: on. Under **Scrolling**, check that it kept macOS's scrolling if you prefer it.
3. Add it to *Open at Login* (step 4 above).

Don't run it alongside the mouse maker's app (Logitech G HUB or Options+): use one or the other.

*You should see:* the back button going back in Safari and in a Finder window.

#### The keys

<kbd>Ctrl</kbd>+<kbd>Option</kbd> acts on windows, adding <kbd>Shift</kbd> sends the window somewhere, and <kbd>Ctrl</kbd>+<kbd>Shift</kbd> with an arrow is your Ubuntu "move" habit. The same table heads `amethyst.yml`.

| Keys | Does |
| --- | --- |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>←</kbd>/<kbd>→</kbd> | previous / next desktop |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>1</kbd>…<kbd>5</kbd> | that desktop |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>Shift</kbd>+<kbd>←</kbd>/<kbd>→</kbd> | send the window to the previous / next desktop, and follow it |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>Shift</kbd>+<kbd>1</kbd>…<kbd>5</kbd> | send it to that desktop, and follow it |
| <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>←</kbd>/<kbd>→</kbd> | move the window one place back / forward in the layout |
| <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>↑</kbd> | this window becomes the big one, on the left |
| <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>↓</kbd> | this screen: Tall ⇄ Fullscreen |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>J</kbd>/<kbd>K</kbd> | focus the previous / next window; <kbd>M</kbd> the big one |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>H</kbd>/<kbd>L</kbd> | narrower / wider big window |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>,</kbd> / <kbd>;</kbd> | one more / one fewer window on the big side |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>P</kbd>/<kbd>N</kbd> | focus the other screen |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>Shift</kbd>+<kbd>H</kbd>/<kbd>L</kbd> | send the window to the other screen |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>F</kbd> | this window floats (free size, on top) / tiles again |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>I</kbd> | show the layout's name; <kbd>Z</kbd> re-tiles now |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>Shift</kbd>+<kbd>Z</kbd> | restart Amethyst (after editing its file); <kbd>T</kbd> turns tiling off / on |

With the mouse: drop a window on another to swap them, and drag the edge between two windows to resize.

**Why every key contains <kbd>Ctrl</kbd>.** On your AZERTY Mac, <kbd>Option</kbd>, alone or with <kbd>Shift</kbd>, types a character with almost every key (`{` is <kbd>Option</kbd>+<kbd>(</kbd>), and Amethyst's default modifier is <kbd>Option</kbd>+<kbd>Shift</kbd>: it would swallow those characters. A combination containing <kbd>Ctrl</kbd> types nothing. Amethyst reads key names through your keyboard layout, so letters are the ones printed on your keys, and desktops 1 to 5 are written `&`, `é`, `"`, `'`, `(` in the file. <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>T</kbd> stays Ghostty's drop-down terminal.

**Two screens.** Arrange them in System Settings › Displays (drag the rectangles to match your desk). Each screen has its own desktops ("Displays have separate Spaces", which `macos-defaults.sh` turns on) and its own layout: press <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>↓</kbd> on the MacBook's screen to keep one big window there while the external screen stays in Tall. Amethyst remembers each choice. Your five desktops stay on the MacBook's screen; open Mission Control on the external screen to add desktops there.

**Lid closed, on an external screen.** It needs the charger (or a screen that powers the Mac over USB-C) and an external keyboard and mouse; on battery alone, closing the lid puts the Mac to sleep. The MacBook's desktops then move to the external screen: same five desktops, same app assignments, same keys, and Amethyst re-tiles everything to the larger size. A new keyboard needs its Caps Lock setting (section 1; for a PC keyboard, the script there).

**One window big for a moment.** <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>↓</kbd> switches the screen to Fullscreen: the focused window fills it, the others wait behind (<kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>J</kbd>/<kbd>K</kbd> flips between them). Press it again for the columns back. <kbd>Cmd</kbd>+<kbd>M</kbd> on a window also works: Amethyst re-tiles without it.

**Apps with a minimum size.** Some apps refuse to get smaller than a given size, and no window manager can go below it. Zotero's main window is taller than half the laptop's screen, so in the right-hand stack it spills over its neighbour. Make it the big window instead (click it, <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>↑</kbd>), or use Fullscreen on desktop 3 when reading.

**When something looks wrong.**

- A window ignores Amethyst entirely (other windows move around it, the layout keys skip it): quit that app with <kbd>Cmd</kbd>+<kbd>Q</kbd> and open it again. This happens to a window that opened before Amethyst was ready, at login for instance (Ghostty did).
- A closed window leaves its place empty: macOS 26 does not send the notice Amethyst waits for ([#1857](https://github.com/ianyh/Amethyst/issues/1857)). `bash ~/dotfiles/scripts/setup-mac-helper.sh` installs a small login helper that re-tiles at once; allow *mac-helper* in System Settings › Privacy & Security › **Accessibility**. Without it, <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>Z</kbd> re-tiles by hand.
- A window does not tile: it floats. Small windows and dialogs float by design, so do the apps in the file's `floating:` list (System Settings, Calculator, Archive Utility, Proton Pass, Cryptomator). <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>F</kbd> tiles it.
- A change to `amethyst.yml` does not show after <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>Shift</kbd>+<kbd>Z</kbd>: quit Amethyst, run `defaults delete com.amethyst.Amethyst`, open it again. Its settings window would otherwise keep older values.
- Prefer <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>↓</kbd> to the green button's fullscreen: the green button gives the app a desktop of its own, outside your five.
- The slide between desktops: System Settings › Accessibility › Display › **Reduce motion** turns it into a short fade.
- If tiling ever misbehaves (after a macOS update, say), <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>Shift</kbd>+<kbd>T</kbd> turns it off; macOS's own tiling still works with <kbd>Fn</kbd>+<kbd>Ctrl</kbd>+<kbd>←</kbd>/<kbd>→</kbd> (halves) and <kbd>Fn</kbd>+<kbd>Ctrl</kbd>+<kbd>F</kbd> (fill).
- To move a floating window with the mouse, hold <kbd>Ctrl</kbd>+<kbd>Cmd</kbd> and drag from anywhere inside it.

### 6. Your keys and the homelab

#### This laptop's own keys

```sh
# On the Mac
bash ~/dotfiles/scripts/new-device-keys.sh
```

It creates `~/.ssh/pi_ed25519`, `tiny_ed25519`, `tools_ed25519` and `agents_ed25519` (it never touches keys that exist), asks a passphrase for the first two, and copies the four **public** halves into `~/homelab-keys-<mac-name>/`. A public key is not secret: send that folder to a laptop the servers already accept by any means (a USB stick, Proton Drive, a mail to yourself).

```sh
# On a laptop the servers already accept
cd ~/dotfiles && git pull
bash scripts/authorize-device.sh -n ~/Downloads/homelab-keys-<mac-name>   # checks the three keys, sends nothing
bash scripts/authorize-device.sh ~/Downloads/homelab-keys-<mac-name>
```

It adds the Mac's login key on each server, and the toolbox key with its forced command for the `tools` user (it asks your server password for `sudo`, once per server). Every line is built from the `.pub` file, nothing is pasted, and running it twice adds nothing. The `agents` key is not its job: the Tiny's own installer adds it (the homelab guide, T13).

*You should see:* `login key added` and `toolbox key: added`, for the Pi and the Tiny.

Copy the two passphrases and the four private keys into Proton Pass too, for a reinstall of this same Mac. If the Mac is lost instead, delete its lines on the servers (the comment `homelab-pi`, `-tiny`, `-tools`, `-agents` with this Mac's name identifies them).

#### Tailscale

Open Tailscale from Applications. Allow the VPN configuration and the system extension it asks for (System Settings › Privacy & Security if it sends you there). Sign in with **the same account as your other devices**. Then, from the Tailscale icon in the menu bar, tick:

- **Use Tailscale subnets:** your home network, from anywhere.
- **Use Tailscale DNS settings:** your AdGuards answer for `<domain>`, at home and away. The Mac needs no per-network DNS setting, unlike the Ubuntu laptop (guide 4.14).

#### The SSH shortcuts and checks

```sh
bash ~/dotfiles/scripts/setup-homelab.sh        # first run creates ~/.config/homelab/env and stops
nvim ~/.config/homelab/env                      # your values, once and only here
bash ~/dotfiles/scripts/setup-homelab.sh        # does the work
exec zsh
```

It writes the SSH shortcuts `pi`, `tiny`, `tools`, `tools-tiny`, `agents-tiny` into `~/.ssh/config.d/homelab`, tells SSH to keep passphrases in the macOS Keychain, checks the keys and Tailscale, and lists what is left. Fill in `PI_TS_NAME`/`TINY_TS_NAME` too: `ssh pi-ts` and `ssh tiny-ts` then reach your servers through Tailscale on any network, including a café whose own network also uses `192.168.1.x`.

**When an address changes,** edit `~/.config/homelab/env` and run the script again: the shortcuts follow (`updated` in its report), and any other line you added to a block stays. `hl values` sets the same values in your shell, for the guide's command blocks; `hl values pi` and `hl values tiny` copy the file to the servers for the blocks you run there. The servers' own configuration does not follow by itself: the guide's table F4 lists where each address is written.

The first `ssh pi` asks you to confirm the server's fingerprint. Compare it with the record of a laptop that already connects before typing `yes`: `ssh-keygen -lF <the Pi's address>` there prints the same `SHA256:` string.

Load the passphrases into the Keychain once, ever:

```sh
ssh-add --apple-use-keychain ~/.ssh/pi_ed25519 ~/.ssh/tiny_ed25519
```

**Your home Wi-Fi keeps one address.** macOS gives each Wi-Fi network a private, changing hardware address, which is good elsewhere; at home, AdGuard recognises devices by address. System Settings › Wi-Fi › *Details…* next to your home network › *Private Wi-Fi address*: **Fixed**. Leave other networks on *Rotating*.

*Check:*

```sh
ssh pi hostname            # the Pi's host name
hl ps                      # every container on both servers
toolson tiny && meta any-photo.jpg; toolson pi
```

Finally, the guide's proof that the servers cannot reach your laptop (S1): run `python3 -m http.server 8999` on the Mac; macOS asks whether Python may accept connections: answer *Deny*. Then on the Pi, `curl -m 5 http://MAC_TAILNET_IP:8999` must time out (`tailscale ip -4` on the Mac prints that address).

### 7. Browsers: one per role

| Browser | Role | Why this one |
| --- | --- | --- |
| **Safari** (built in) | **Your default browser.** Accounts (desktop 5): sign-in links, bank, government, the homelab pages, Overleaf as a web app | Every account is signed in there, so one-time sign-in links just work; passkeys, Apple Pay, the Keychain; the most battery-friendly |
| **Firefox**, hardened | Searching, beside the terminal (desktop 4) | The strongest privacy you can configure without breakage, and the fullest uBlock Origin, for the pages you visit once |
| **Helium** | Music (YouTube) and the fallback for sites that only work in Chrome | Chromium with Google's services removed (built on ungoogled-chromium's patches), uBlock Origin built in, and it updates itself. See the note below on ungoogled-chromium |

**Why Helium rather than ungoogled-chromium.** ungoogled-chromium is well maintained: its main project followed every Chromium release in 2026 (40 updates since June; Chromium 158.0.8127.107 on 1 December). Its **Mac build** is a separate project with fewer hands, and it trails: on 3 December it still shipped Chromium 157, while the main project had moved to 158 on 12 November. A browser one version behind misses that version's security fixes, and the Mac build never updates itself either (`brew upgrade` does it, once the cask catches up). Helium 0.22.6, released on 2 December, already runs Chromium 158.0.8127.107 and installs its own updates. The cost: Helium is younger (still 0.x) and made by one small company. If it ever stalls, the commented ungoogled-chromium line in `Brewfile.extras` is the fallback.

Make Safari the default: System Settings › Desktop & Dock › *Default web browser* › Safari. Links from Mail, Obsidian, Zotero and the terminal then open where your accounts already are, which is what one-time sign-in links need.

**All three: tabs come back and you stay logged in.** Each restores its last session and keeps its cookies. Each asks where to save every download, so nothing piles up unsorted in Downloads.

#### Firefox

1. Open Firefox once and quit it (<kbd>Cmd</kbd>+<kbd>Q</kbd>): this creates your profile.
2. Run:

   ```sh
   bash ~/dotfiles/scripts/setup-firefox.sh --open
   ```

   It writes `firefox/user.js` (23 settings, each commented) into your profile and opens the two extension pages. Nothing private goes into it.
3. Install **uBlock Origin** and **Proton Pass** from those pages.
4. System Settings › Privacy & Security › **Local Network**: turn Firefox on. macOS asks every app except its own before it talks to devices at home; without it, Firefox cannot reach your homelab pages while Safari can.

*You should see:* Settings › Privacy & Security shows *Strict* tracking protection and *HTTPS-Only Mode in all windows*; one of your homelab pages opens in Firefox at home and over Tailscale.

What `user.js` sets, in short: tracking protection *Strict* (which also isolates every site's cookies, *Total Cookie Protection*); Firefox's fingerprinting protection in every window; Global Privacy Control; HTTPS-only; the system's DNS, so your AdGuards answer (over Tailscale, they already encrypt upstream); tabs restored; downloads always ask; telemetry, studies, sponsored tiles and the AI sidebar off; the built-in password manager off, since Proton Pass does that job everywhere. It deliberately does **not** turn on `resistFingerprinting` or clear cookies on exit: those are where hardened Firefox becomes painful.

**Why no Decentraleyes or LocalCDN.** They were useful before browsers partitioned their caches per site. With *Total Cookie Protection*, a CDN can no longer follow you from site to site through its cached files. These extensions are now redundant, their bundled libraries are years out of date, and the fact that you run one is itself a fingerprint. ClearURLs and Cookie AutoDelete are covered by uBlock Origin and by cookie partitioning the same way. Fewer extensions also means fewer programs that can read every page you open.

#### Safari

Settings (<kbd>Cmd</kbd>+<kbd>,</kbd>):

| Tab | Setting | Value |
| --- | --- | --- |
| General | Safari opens with | All windows from last session |
| General | File download location | Ask for each download |
| Privacy | Prevent cross-site tracking | On |
| Advanced | Use advanced tracking and fingerprinting protection | In all browsing |
| Extensions | uBlock Origin Lite, Proton Pass for Safari | From the App Store, both free |

#### Helium

Its first-run screen offers privacy defaults: keep them. Then Settings › Downloads › *Ask where to save each file before downloading*, and Settings › On startup › *Continue where you left off*. Sign in to YouTube there; Helium opens on the Music desktop once assigned (section 5).

### 8. Mail and calendar (desktop 1)

- **Google account (Gmail and the calendar):** System Settings › Internet Accounts › Add Account › Google. Tick Mail and Calendars. Apple Mail and Apple Calendar then show them natively, with notifications and search. When the Inria address forwards to Gmail, remove the Inria account from Mail.
- **Proton Mail:** in Safari, open `mail.proton.me`, sign in, then File › **Add to Dock**, name it *Proton Mail*. It becomes an app of its own (its own window, Dock icon and Spotlight entry) that stays signed in; assign it to desktop 1 like the others (section 5).
- **Mail settings worth a minute:** Settings › Privacy › *Protect Mail Activity* on (it hides your IP address from tracking pixels).

**About moving the calendar.** Keeping Google Calendar viewed in Apple Calendar is the low-friction choice, and it pairs well with a Gmail address. If the point is privacy, Proton Calendar is the alternative you already pay for, with one cost: Apple Calendar can only *subscribe* to it read-only, so you would edit events in Proton's web app (add it to the Dock like Proton Mail). Decide once the Inria forwarding is done; nothing here depends on it.

### 9. Files: one naming rule, one tree

The aim: for any document, you can predict both its name and its folder, so finding it never depends on memory.

#### The naming rule

| Kind of file | Pattern | Example |
| --- | --- | --- |
| A file you keep | `DATE_issuer_type_subject.ext` | `2026-12-03_edf_invoice_electricity.pdf` |
| A file you send to someone | `surname-firstname_type_target_DATE.ext` | `surname-firstname_cv_2026-12.pdf` |

- **Characters:** lowercase `a-z`, digits, `-` between the words of a field, `_` between fields, one `.` before the extension. No spaces, capitals or accents: the shell needs no quotes, Linux, Windows and exFAT accept every name, and an `é` cannot be stored two different ways (macOS can write it decomposed, Linux and git compare bytes).
- **The date** comes first, written `YYYY-MM-DD`, `YYYY-MM` or `YYYY`, so sorting by name sorts by date. It is the document's own date (issued on, or the period it covers), never the day you downloaded it.
- **The issuer** is whoever produced the document, in one short word: `dgfip`, `edf`, `university`, `landlord`.
- **The type** comes from one closed list, `agents/skills/file-naming/types.txt` (`invoice`, `payslip`, `certificate`, `contract`, `tax-notice`…). Add a word there on purpose, never on the fly: retrieval works only if the same kind of document always gets the same word.
- **The subject** is optional: a few words that tell two documents of the same kind apart.
- **Versions:** `_v02`, `_signed`. Never `final`, `new`, `copy` or `(1)`.
- **A file you send** starts with your name, because the recipient's folder is full of `CV.pdf`.

Three exceptions. In a folder that is itself a series (a course, the thesis chapters), an ordinal replaces the date: `30-teaching/2026-27_m2-nlp/03_attention_slides.pdf`. A living document, edited over time (a guide, a plan), has no date: its folder's history is the version. Photos keep the camera's names inside dated folders. Code follows each language's conventions; repositories are named in kebab-case.

#### The tree on the Mac

```text
~/code/            one folder per git repository: thesis, papers, dotfiles, agent-skills
~/Documents/       everything that is not code, by area, numbered so the order never moves:
   10-thesis/  20-papers/  30-teaching/  40-admin/  90-archive/
~/Documents/40-admin/
   10-identity/  20-tax/  30-bank/  40-health/  50-housing/
   60-work/  70-insurance/  80-finances/  85-education/  90-archive/
~/ai/              one folder per agent project (section 11)
~/Notes/postdoc/   the Obsidian vault (syncs through the Tiny)
~/Zotero/          Zotero's own data folder: never edit by hand
~/mnt/             empty folders where cluster projects get mounted (section 13)
~/Downloads/       an inbox: browsers ask where to save, so what lands here is temporary
```

No year subfolders: names that start with the date already sort by year. Add one only when a folder passes about a hundred files. A finished project moves whole to `90-archive/`, under its own name.

Drag these into Finder's sidebar (Finder › Settings › Sidebar: untick Recents, AirDrop and tags you do not use). Every work file also lives somewhere else: code in Forgejo or GitHub, papers in Zotero (zotero.org and the Tiny), notes on every device, administration in the vault on the SSD (below).

#### Find and rename from the terminal

| Command | Does |
| --- | --- |
| `ff edf invoice 2026` | Lists the files whose path contains every word, in `~/Documents`, `~/ai`, `~/Notes`, `~/Downloads` and the open vault; pick one with the arrows and it opens. `ff -l` only lists |
| `fname FILE…` | Asks the date (it guesses one), the issuer, the type (`?` lists them) and the subject, shows the new name, renames after your yes. Never overwrites. `fname -s` for a file you send |
| `namecheck DIR` | Lists the names in `DIR` that break the rule, and why. `namecheck -r` looks inside subfolders too |
| `adminsync` | Copies `~/Documents/40-admin` into the open vault (below). `adminsync -n` shows what it would copy |

`fname -s` takes your name from `FNAME_SELF`. Add one line to `~/.local/bin/private_aliases`, with your own name:

```sh
export FNAME_SELF="surname-firstname"
```

*You should see:* `namecheck ~/Downloads` lists your downloads with their faults; `fname` on one of them proposes a name like `2026-12-03_edf_invoice_electricity.pdf`.

Agents follow the same rule: the `file-naming` skill (section 11) gives it to Claude Code and OpenCode, and they never read the files in `40-admin`, unless you name a folder of it to `ocode --add-dir`.

#### Zotero names its own PDFs

Settings › General › *Customize Filename Format*, then paste:

```text
{{ year suffix="_" }}{{ authors max="1" name="family" case="hyphen" suffix="_" }}{{ title truncate="60" case="hyphen" }}
```

New attachments are then named `2023_lee_the-first-room-temperature-ambient-pressure.pdf`. Existing ones change only when you ask Zotero to rename them (right-click › *Rename File from Parent Metadata*). The citation key stays Better BibTeX's.

#### The external SSD

It goes to Linux and Windows too, so it needs **exFAT**, the one format all three read and write. exFAT has no encryption, so the private part lives inside a **Cryptomator** vault: a folder of encrypted files on the SSD that Cryptomator opens as a drive, on macOS, Linux and Windows alike.

1. **Format** (this erases the SSD): Disk Utility › View › **Show All Devices**, select the SSD's top line (the physical disk, not the volume below it), *Erase*: Name `Personal`, Format **ExFAT**, Scheme **GUID Partition Map**.
2. **Optional, if the SSD is 2 TB or more:** click *Partition* instead and make two parts: `Personal` (ExFAT) and `TimeMachine` (APFS, about twice the space you use on the Mac). Then System Settings › General › Time Machine › *Add Backup Disk* › `TimeMachine`, with **Encrypt Backup** ticked. The Mac's work then exists twice.
3. **Create the vault:** open Cryptomator, *Add* › *Create New Vault*, name it `Vault`, store it on `Personal`, choose a long password and put it in Proton Pass, and **save the recovery key** it shows (in the emergency kit, on paper). In Cryptomator's Settings › Virtual Drive, choose **FUSE-T** (installed by the Brewfile).
4. **Layout:**

```text
/Volumes/Personal/
   Vault/        the Cryptomator vault; unlocked, it opens as a drive:
                    40-admin/   the second copy of ~/Documents/40-admin (adminsync)
                    private/    anything else private
   photos/       plain folders by year: 2026/2026-12-02_lyon/
   documents/    personal papers that are not sensitive
   media/        music, films
   archive/      old laptops' contents, read-only
   inbox/        to sort
```

**Your administration exists twice.** New documents go into `~/Documents/40-admin` on the Mac (FileVault encrypts it). With the vault unlocked, `adminsync` copies anything new or changed into the vault's `40-admin`. It never deletes there: a file you delete on the Mac stays in the vault until you delete it there yourself, so a mistake on the Mac cannot reach the copy. `adminsync` expects the unlocked vault at `/Volumes/Vault`; if Cryptomator shows another place (its *Reveal Drive* button opens it), add `export ADMIN_VAULT_DIR="/that/place/40-admin"` to `private_aliases`.

*You should see:* with the vault unlocked, `adminsync -n` lists the files it would copy, then `adminsync` copies them.

**Four things to know about exFAT.** Always eject before unplugging (it has no journal, so a pulled cable can corrupt it). macOS leaves `._name` companion files on it, invisible on the Mac but visible on Linux and Windows: `dot_clean -m /Volumes/Personal` merges them away. The Photos *app* cannot keep a library on exFAT, so photos stay plain folders, which every system can read. And apart from the administration, the SSD is the **only copy** of what is on it: until the NAS exists, copy it to a second drive now and then; on NAS day it gets a nightly backup like the rest.

**Downloads stay clean** because every browser asks where to save. For what still lands there: `namecheck ~/Downloads`, then `fname` on what you keep and the Bin for the rest, during the monthly routine.

### 10. Languages: one manager per language, versions per project

The rule you already apply to Python, extended: nothing is installed "for the whole system", every project says which versions it needs, and the shell switches when you `cd` into it.

| Language | Manager | A project pins its versions with | Default elsewhere |
| --- | --- | --- | --- |
| Python | conda (Miniforge) | an environment per project, `environment.yml` | `base`, for one-off scripts |
| Rust | rustup | `rust-toolchain.toml` | `rustup default stable` |
| Node, Ruby, Go, Java… | **mise** | `mise.toml` (or `.nvmrc`, `.ruby-version`) | `~/.config/mise/config.toml` |

**Python**, as before:

```sh
cenv thesis python=3.12       # conda create -n thesis python=3.12 (ipython comes with every new env)
cact thesis                   # conda activate thesis
pip install -e .              # pip inside an active env installs INTO that env: fine
conda env export --from-history > environment.yml
```

**Node, Ruby and the rest, with mise:**

```sh
cd ~/code/my-site
mise use node@22              # writes mise.toml here; `node` is 22 in this folder only
node --version                # v22.x
cd ~ && node --version        # the default (LTS) again
mise use -g go@latest         # adds Go to the defaults (edits mise/.config/mise/config.toml in your dotfiles)
mise ls                       # what is installed, and what is active here
```

The first time you enter a cloned project that has a `mise.toml`, mise asks you to `mise trust` it: such a file can set environment variables, so it waits for your yes. Ruby installs in seconds on Apple Silicon (mise uses prebuilt binaries). Global command-line tools from an ecosystem go through mise too, so they never depend on one project's version: `mise use -g npm:prettier`, `mise use -g gem:rubocop`.

**Rust:** `rustup` is already the version manager. A project that needs a specific toolchain carries a `rust-toolchain.toml`, and `cargo` obeys it on its own.

**Never** `sudo pip install`, `pip install --user`, `npm install -g` outside mise, or `conda init`. Homebrew holds tools and apps, never a language a project depends on, so `brew upgrade` cannot break a project.

**Apple Silicon and deep learning.** No NVIDIA GPU, so no CUDA. PyTorch uses the Mac's GPU through `mps` (`torch.device("mps")` after `torch.backends.mps.is_available()`): good for debugging a training loop on a small batch; real training stays on the clusters.

### 11. Agents in the terminal: Claude Code and OpenCode

Two programs, two roles:

- **Claude Code** for Claude, on your subscription. It is the program Claude is tuned for, and the subscription is by far the cheapest way to use it.
- **OpenCode** for every other model. OpenCode is the program on your Mac (a *harness*: it gives a model your files, a shell and tools, like Claude Code does). **OpenRouter** is a service on the internet that sells access to hundreds of models from many companies (Mistral, OpenAI, Google, open-weight models…) under one key and one bill. OpenCode talks to OpenRouter; OpenRouter passes your request to the model's company.

Both read the same instructions and the same skills, and both work in the same project folders.

#### Install and log in

The installer puts Claude Code in `~/.local/bin/claude` with Anthropic's own installer, which updates itself, and OpenCode with Homebrew (`Brewfile`). Run `claude` in any folder and log in in the browser. OpenCode is set up in *OpenCode and OpenRouter* below.

#### What is kept, and where

| You use | Used to train models? | Kept by the provider |
| --- | --- | --- |
| Claude Code on your Pro or Max subscription | Only if *Help improve Claude* is on (claude.ai › Settings › Privacy) | 30 days with it off, 5 years with it on |
| Claude Code with an API key from the Console | No | 30 days |
| OpenCode through OpenRouter, *Zero Data Retention* only (set below) | No | Not stored after the answer |

On the Mac, conversations are saved in plain text: Claude Code's under `~/.claude/projects/`, by folder (your settings keep them a year, `cleanupPeriodDays: 365`); OpenCode's in its own data folder. They contain whatever you showed the model, so FileVault matters, and so do the deny rules below.

**`scripts/setup-claude.sh` (run by the installer)** writes `~/.claude/settings.json` from `claude/settings.json`: transcripts kept a year, error reports and surveys off, and Claude's file tools barred from `~/.ssh`, your homelab env file, `private_aliases`, `.env` files, git credentials, OpenCode's data and `~/Documents/40-admin`. It also writes `~/.claude/CLAUDE.md`, which imports the instructions every agent shares. These two are copies, not links, because Claude Code writes to them itself. OpenCode gets the same deny rules from `agents/opencode.jsonc`, plus a question before any shell command that names those places (file rules cannot stop a `cat`).

#### One set of instructions and skills for every agent

**`scripts/setup-agents.sh` (run by the installer, safe to run again)** links:

```text
~/.agents/AGENTS.md            -> dotfiles/agents/AGENTS.md         the shared instructions
~/.agents/skills/<name>        -> each skill, public or private      read by OpenCode and Codex
~/.claude/skills/<name>        -> the same skills                     read by Claude Code
~/.config/opencode/AGENTS.md   -> ~/.agents/AGENTS.md
~/.local/bin/studio            -> dotfiles/scripts/studio.py         makes files on the Tiny
~/.codex/AGENTS.md             -> ~/.agents/AGENTS.md                 only if Codex is installed
```

`agents/AGENTS.md` is what every model reads at the start of every session: who you are, how to answer, the file rule, the project rules, what never to touch. It is sent with every request, so keep it short. Edit it in the repository: every agent sees the change at its next session.

**Skills** follow the Agent Skills format, which Claude Code, OpenCode, Codex and Hermes all read: a folder whose `SKILL.md` starts with a `name` (equal to the folder's name: lowercase letters, digits, single hyphens) and a `description` that says what it does and when to use it. Only the description is loaded until a task needs the skill, so skills cost little. They live in two places:

| Where | What |
| --- | --- |
| `dotfiles/agents/skills/` (public) | Skills that say nothing about you: `file-naming`, `studio` |
| `~/code/agent-skills/skills/` (private) | Your voice, your rebuttal method, anything about your work or people |

The private repository lives on Forgejo, and your clone in `~/code/agent-skills` is a complete copy with its whole history: the agents read the clone, so they keep working when the Tiny or Tailscale is down, and `git push` sends your changes once it is back. Create it once:

1. In Forgejo, **+** › *New Repository*: name `agent-skills`, **private**, nothing else ticked.
2. On the Mac:

   ```sh
   git clone https://git.<domain>/<you>/agent-skills.git ~/code/agent-skills
   mkdir -p ~/code/agent-skills/skills
   ```

3. Copy into `~/code/agent-skills/skills/` the folder of each skill you uploaded to claude.ai (one folder per skill, each with its `SKILL.md`), then:

   ```sh
   cd ~/code/agent-skills && git add -A && git commit -m "skills from claude.ai" && git push
   bash ~/dotfiles/scripts/setup-agents.sh
   ```

*You should see:* one `linked` line per skill, for `~/.agents/skills` and for `~/.claude/skills`. Ask Claude Code *which skills do you have?* in a new session: it names them.

On a new Mac, the same `git clone` line, then `setup-agents.sh`. Skills enabled on your claude.ai account also reach Claude Code when you are signed in with it; the private repository is what makes them available to the other models too.

**Someone else's skill** is instructions your agent will obey and, often, scripts it will run on your Mac. Read the whole folder first, then copy it into your private repository: never install one straight into `~/.agents/skills` (`npx skills add` does exactly that).

**The trap.** Claude Code reads a folder's `AGENTS.md` only when there is **no** `CLAUDE.md` or `CLAUDE.local.md` in that folder or above it. So project folders and repositories have an `AGENTS.md` and nothing else; `namecheck` and `aiproj` warn when a `CLAUDE.md` sits beside one. Your `~/.claude/CLAUDE.md` does not count.

#### Projects: one folder per topic, shared by every model

A session belongs to the folder you start it in, and the folder's `AGENTS.md` says what it is about. That is the terminal's version of claude.ai's Projects, and it works the same for every model:

```sh
aiproj homelab
```

creates:

```text
~/ai/homelab/
   AGENTS.md          you write it: goal, context, allowed providers
   memory/
      MEMORY.md       a short index every model reads first
      decisions.md    one line per decision: date, model, decision
      claude/         Claude Code's own notes (its auto memory, moved here)
   inputs/            what you give the agents
   outputs/           what they give you
   sessions/          conversations worth keeping, exported
   .git/              local history, never pushed
```

*You should see:* a list of `added` lines, then `Next: write the goal in ~/ai/homelab/AGENTS.md`.

Four habits keep several models from confusing each other:

1. **Write `AGENTS.md` yourself.** Agents propose changes to it; they do not make them.
2. **Look at what they wrote.** After a session, `git -C ~/ai/homelab diff` shows every line an agent added to `memory/`; `git -C ~/ai/homelab commit -am "what was decided"` keeps it. A wrong "fact" written by one model is otherwise trusted by the next.
3. **Choose the model by the folder.** Whatever runs in a folder can read it. The *Allowed providers* line of `AGENTS.md` says which tools may run there. The template allows Claude Code and OpenRouter's EU endpoint with zero retention; write something stricter in a folder that needs it. No script checks this line.
4. **Code projects** keep their own repository: start the agent in the repository, which gets its own `AGENTS.md`.

| In Claude Code, to | Do |
| --- | --- |
| Name the current session | `/rename backups-plan` |
| Go back to the last session here | `claude --continue` |
| Find any session | `claude --resume`, then type to search; <kbd>Ctrl</kbd>+<kbd>A</kbd> widens to every folder, <kbd>Ctrl</kbd>+<kbd>R</kbd> renames, <kbd>Space</kbd> previews |
| Reopen one by name | `claude --resume backups-plan` |
| Try another approach without losing this one | `/branch` |
| Keep a conversation as a document | `/export sessions/backups-plan.md` |

#### OpenCode and OpenRouter

OpenCode uses OpenRouter only, through its **EU endpoint**, and only in folders you open to it. Everywhere else OpenRouter's address is a port of this Mac where nothing listens: a request fails at once with `ECONNREFUSED: Unable to connect` and nothing leaves the Mac.

1. **An OpenRouter account** at openrouter.ai, on the **Business** plan: the EU endpoint (`eu.openrouter.ai`, requests stay in the EU or fail) is not offered on pay-as-you-go. OpenRouter adds an **8 %** fee to each credit purchase on Business, instead of 5.5 %; the models cost what their companies charge. Then, in its settings:
   - *Privacy*: allow **Zero Data Retention** endpoints only. Requests then go only to providers that keep nothing after answering, and fail rather than fall back to one that does. OpenCode asks for it on every request too (`agents/opencode.jsonc`).
   - *Credits*: buy a small amount.
   - *Keys*: create a key named after this Mac, with a **credit limit**. Copy it once; it is not shown again.
2. **Give the key to OpenCode, once.** Start `opencode` in any folder, type `/connect`, choose *OpenRouter*, paste the key. OpenCode stores it itself. Never put the key in a file of this repository or in a `settings.json`.
3. **Open a folder**, on the Mac. The folder must exist (`scripts/aiproj.sh`); `-n` shows what would change:

   ```sh
   bash ~/dotfiles/scripts/setup-openrouter.sh -n investigations
   bash ~/dotfiles/scripts/setup-openrouter.sh investigations
   opencode service restart
   ```

   *You should see:* `added` for the two plugins, `opencode.jsonc` and the three agents, then `ok ... keeps other folders closed`. A second run says `ok` everywhere. It installs:
   - for every folder: the plugins `searxng.ts` (web search through your SearXNG, its address read at run time from `~/.config/homelab/env`), `guard.ts` (no web fetch to local addresses) and `tiny.ts` (`doc_read` and `python_run`, below);
   - in the folder: `opencode.jsonc`, which sets the EU endpoint, and three agents in `.opencode/agents/`. **lead** (Kimi) splits the question, sends one **scout** (DeepSeek) per sub-question, has the **critic** (GLM) check the draft, and writes the report in `outputs/`. Scouts and the critic search and read the web but cannot read your files or run commands; the lead reads the folder but has no web access and writes only in `outputs/`, `sessions/` and `memory/`. Titles and summaries use GLM Flash.

   A copy you edited is never overwritten: the script says `kept` and shows the `diff` to read.

   **PDFs and Python run on the Tiny, never on the Mac.** OpenCode cannot read PDFs itself, and agent-written code must not run where your files are. `doc_read` (scout, critic) sends a public URL to the Tiny, which downloads the file itself (refusing any address of your network, redirects included), turns it into Markdown with Docling (tables, equations as LaTeX, OCR for scans, a small vision model for bad scans) and deletes it. `python_run` (lead only) runs a script there. Each job gets a fresh container with no network and strict limits; two documents and two scripts run at once, within a fixed share of the Tiny (8 of its 12 CPU threads, 10 GB), and the rest wait in a queue. A 60-page paper takes about 4 minutes, and OpenCode shows its progress. They need the SSH host `agents-tiny` and its key (`scripts/new-device-keys.sh`, then `scripts/setup-homelab.sh`) and the Tiny's side, set up from your homelab guide.

   **Files are made on the Tiny too**, as claude.ai does in its own sandbox: decks, spreadsheets, Word documents, PDFs, LaTeX, charts, web pages from React/JSX, 3D scenes, parts to print (STL, STEP), conversions. Ask for the file in plain words; the `studio` skill tells the agent how. It writes a script, `studio` (in OpenCode, the tool `studio_run`) sends it with the files it needs, a fresh container with no network runs it, the results land in the project's `outputs/`, and the Tiny keeps nothing. The agent also gets pictures of the result, to check it before handing it over. An existing file is never replaced unless the agent asks for it (`--force`): the new one is called `_v02`. Keys, `.env` files and `~/Documents/40-admin` are never sent.
4. **Work:** `ocode`, in any project of `~/ai`. It opens the project if step 3 was not done for it, then starts OpenCode with the `lead` agent. To let it read **and write** in other folders too, for that launch only:

   ```sh
   cd ~/ai/investigations
   ocode --add-dir ~/ai/library --add-dir ~/code/some-repo
   ```

   *You should see:* `project:`, then one `added: ... (read and write)` line per folder, then OpenCode. Name the folder in your request: *"write the report in ~/ai/library/outputs"*. Nothing to configure for a new folder. `ocode -n ...` shows the rules and starts nothing; any other option goes to `opencode` (`ocode --continue`).

   Whatever you add, the agent cannot read keys or `.env` files, and cannot write in `.git`, agent settings or an `AGENTS.md`. A folder that contains such a place (your home) is refused. `~/Documents/40-admin` opens only when you name it, or better, one folder in it (`--add-dir ~/Documents/40-admin/40-health`); adding `~/Documents` is refused.

   | To keep a conversation | Do |
   | --- | --- |
   | As a document | `/export` opens it in your editor as Markdown: `:w ~/ai/TOPIC/sessions/NAME.md` |
   | Complete, as JSON | `opencode session list`, then `opencode session export ID > sessions/NAME.json` |
   | As a summary | Ask for it, and say in which folder |
5. **Close a folder again:** delete its `opencode.jsonc` and `.opencode/agents/`.

*You should see:* OpenCode answering with the `lead` agent, and the requests in OpenRouter's *Activity* page with a cost of a few cents at most.

Not covered: a web page whose public name points to a local address, or that redirects to one, can still be fetched. What `lead` reads goes to OpenRouter's EU endpoint, and it writes the briefs that scouts search the web with: it is told to put nothing private in them, but no rule enforces that. Keep reviews you write and anything from your employer out of what you give it. Your own unpublished papers are fine here (EU endpoint, zero data retention), but not in a brief.

Claude stays in Claude Code. Through OpenRouter, Claude would be billed per token at API prices, and Anthropic does not allow its subscription in other programs.

#### Fewer tokens

What an agent reads costs tokens: on your subscription they eat into the usage limits, through OpenRouter they are billed. Three things help, in this order.

**Habits, which matter most.**

- `/clear` between unrelated tasks: a session resends everything it has read so far with every request.
- Keep `AGENTS.md` files short: they are sent with every request of every session. Put long procedures into skills, which cost only their description until used.
- Few MCP servers: each one's tool descriptions are sent with every request.
- `/context` in Claude Code shows what fills the window.

**rtk** sits in front of the shell commands an agent runs and shortens their output before the model reads it: `git status` becomes `rtk git status`, which prints the same facts in fewer lines (its authors measure 60 to 90 % less shell output; file reads are not affected). It comes from Homebrew's main repository, built from its published source. `scripts/setup-rtk.sh` (run by the installer) sets it up:

- **Telemetry off**, and its question answered in advance (`agents/rtk-config.toml`).
- **A shorter memory of full outputs.** When rtk shortens an output, it keeps the full one in a local database so the agent can ask for it back. A command that prints a secret leaves it there, so it is kept 7 days instead of 30.
- **No proxy, no pipeline.** `rtk init` can offer to route Claude Code's traffic through its own proxy, or to send big files to another company's model; the script declines both in advance. Never add a *pipeline* later without reading it: a pipeline can send what your agent reads to another model.
- **Pinned in Homebrew.** rtk sees and rewrites every command your agents run, so `brew upgrade` leaves it alone; you update it on purpose (monthly routine).

```sh
bash ~/dotfiles/scripts/setup-rtk.sh -n
bash ~/dotfiles/scripts/setup-rtk.sh
rtk init --show
```

*You should see:* `added` for the config, then rtk's own report naming `~/.claude/settings.json`, `RTK.md` and the OpenCode plugin. Restart Claude Code and OpenCode. After a day of work, `rtk gain` shows what it saved (an estimate: rtk counts 4 bytes per token).

**Measure before changing anything else.** `ccusage daily` and `ccusage session` show Claude Code's tokens per day and per session, read from the transcripts on the Mac; OpenRouter's *Activity* page shows OpenCode's. Leave Claude Code's own output limits at their defaults: cutting them hides error messages from the model, and rtk already trims.

**`llm`** (Simon Willison's) asks any model a question from the shell and logs every exchange in a SQLite database you can search: `llm logs -q "contrastive"`. Install it the conda way, in its own environment:

```sh
cenv llm python=3.12 -y && conda run -n llm pip install llm llm-anthropic llm-mistral llm-ollama
ln -s ~/miniforge3/envs/llm/bin/llm ~/.local/bin/llm
llm keys set anthropic && llm keys set mistral
llm models
```

`llm models` lists the names to pass with `-m`. Upgrade it with `conda run -n llm pip install -U llm llm-anthropic llm-mistral llm-ollama`, which keeps the plugins.

Papers you review and anything from your employer go to none of these. Your own unpublished work goes only to a provider whose data retention you have checked; a model run by Ollama stays on this computer.

### 12. The research stack

Each device keeps a full copy of your library and your notes; the Tiny only relays and stores. So the Mac works offline, and syncs when it sees the lab again.

**Zotero.**
1. Settings › Sync: sign in to your zotero.org account. Your items, notes, tags and annotations come back.
2. Same pane, *File Syncing*: **WebDAV**, URL `dav.<domain>` with **https**, username `zotero`, the WebDAV password. Click *Verify Server*. Untick *Sync full-text content* so the papers' text stays at home.
3. **Better BibTeX:** download its `.xpi`, then Tools › Plugins › gear menu › *Install Plugin From File*. Re-create the auto-export: right-click the collection › Export Collection › *Better BibLaTeX*, tick *Keep updated*, save to the same path your projects expect.
4. Annotate only in Zotero's own reader: annotations live in Zotero's database, and other apps' annotations come back read-only.

**Obsidian.**
1. Create `~/Notes/postdoc` and open it as a vault in Obsidian.
2. Install the community plugin *Self-hosted LiveSync*, then *Use a Setup URI*: paste the URI from Proton Pass and its passphrase, then *Restart and Fetch Data*.
3. Install **ZotLit** (the Zotero bridge); it reads the local Zotero library.
4. For Neovim, add `export OBSIDIAN_VAULT="$HOME/Notes/postdoc"` to `~/.local/bin/private_aliases`. Inside the vault, <kbd>Space</kbd> <kbd>o</kbd> <kbd>o</kbd> opens a note by name, <kbd>o</kbd> <kbd>s</kbd> searches, <kbd>o</kbd> <kbd>n</kbd> creates, <kbd>o</kbd> <kbd>t</kbd> opens today's note, <kbd>o</kbd> <kbd>b</kbd> lists backlinks. Sync still goes through the app: after a Neovim-only session, open Obsidian for a moment.

**Overleaf** becomes an app of its own: open `latex.<domain>` in Safari, sign in, File › **Add to Dock**, name it *Overleaf*, then assign it to desktop 3 (section 5, step 3). It stays signed in like Safari. Upload the Better BibTeX `.bib` again when you add references, since Overleaf cannot reach the laptop.

**Forgejo.** `git clone https://git.<domain>/<you>/<repo>.git`. At the first push git asks a username and password: the password is your Forgejo token, and macOS keeps it in the Keychain.

### 13. Cluster projects

Two ways; start with the first.

- **Work on the cluster.** `ssh <cluster>`, then `tmux` and `nvim` *there*: `scripts/setup-slurm.sh` prepares a cluster with conda, and your dotfiles clone there as on any Linux machine. Nothing to mount, nothing breaks when the Wi-Fi drops, and `tmux` keeps your session while the lid is closed.
- **Mount it with SSHFS.** The Brewfile installed **FUSE-T**, a FUSE implementation without a kernel extension (macFUSE's classic driver needs Recovery mode and a lower security setting on Apple Silicon). Its licence is free for non-commercial use.

  ```sh
  sshfs-mount <cluster>:/path/to/project ~/mnt/project
  sshfs-umount ~/mnt/project
  ```

  The first time, if `ls ~/mnt/project` says *Operation not permitted*: System Settings › Privacy & Security › Files & Folders › Ghostty › **Network Volumes** on (FUSE-T serves the mount as a local network volume). `tmuxifier load-session project` mounts under `~/mnt` on the Mac.

### 14. Security that costs nothing day to day

Most of this is already done by the installer or by section 0. The rest:

- [ ] **Touch ID for `sudo`**, including inside tmux: done by `macos-defaults.sh` (`/etc/pam.d/sudo_local`, which macOS updates keep).
- [ ] **Advanced Data Protection** for iCloud: *Your name* › iCloud › Advanced Data Protection. Your iCloud data becomes end-to-end encrypted; Apple asks you to set a recovery key or contact first: the key goes in the emergency kit.
- [ ] **One password manager everywhere:** Proton Pass in Firefox, Safari and on the phone; passkeys where sites offer them.
- [ ] **A lock you will actually use:** System Settings › Desktop & Dock › Hot Corners… › bottom right: *Lock Screen*. Or <kbd>Ctrl</kbd>+<kbd>Cmd</kbd>+<kbd>Q</kbd>.
- [ ] **On untrusted Wi-Fi:** in the Tailscale menu, *Exit Node* › the Pi. All your traffic then leaves through home, encrypted. ProtonVPN and Tailscale both want the default route and DNS, so running both at once is unreliable; use one or the other.
- [ ] **Bluetooth, sharing:** System Settings › General › Sharing: everything off unless you use it.
- [ ] **Claude Code and OpenCode** cannot read your keys or env files, nor `40-admin` unless you give it to `ocode` (section 11).

Lockdown Mode is for people targeted by spyware; it would break too much for no gain here.

### 15. What to remove, what to turn off

Only five preinstalled apps can be deleted; the others are part of the sealed, read-only system volume (that is a security feature: nothing, not even malware, can modify them). All five come back from the App Store for free.

| App | Advice |
| --- | --- |
| **GarageBand** | Remove (Finder › Applications › drag to the Bin). Its sound library takes more space than the app: also delete `/Library/Application Support/GarageBand` and `/Library/Audio/Apple Loops/Apple` |
| **iMovie** | Remove unless you edit videos |
| **Keynote**, **Numbers**, **Pages** | Keep if you ever need to open an Office or Keynote file without Office; otherwise remove |

For the rest (Chess, News, Stocks, TV, Podcasts, Freeform…): right-click their Dock icons › Options › *Remove from Dock*, and never open them. In System Settings: *Notifications* off for apps you never asked to hear from; *Apple Intelligence & Siri* to your taste (most of it runs on the Mac; turn it off if you do not use it); Privacy & Security › *Location Services* › off for everything that does not need it (Maps, Find My, Weather can keep it).

Do not install "cleaner" apps: AppCleaner (in `Brewfile.extras`) removes an app with its leftovers, and that is all a Mac needs.

### 16. The look: close to Gruvbox Material, the native way

macOS does not take themes, but its own settings get surprisingly close. System Settings › **Appearance**:

| Setting | Value |
| --- | --- |
| Appearance | Dark (the installer sets it) |
| Liquid Glass slider | Toward *Tinted*: less transparency, calmer surfaces |
| Color (accent) | Orange |
| Text highlight color | *Other…*, then `#D8A657` (Gruvbox Material's yellow) |
| Folder color | Automatic, or Orange to match |
| Icon & widget style | Dark |

System Settings › **Wallpaper** › *Colors* › **+** › `#32302F`: the background of your terminal and Neovim, as a plain desktop. With the Dock hidden and Amethyst's small gaps, the screen is your windows and nothing else.

### 17. Check everything

```sh
bash ~/dotfiles/scripts/dry-run.sh           # tools, links, fonts, mise, Claude, Touch ID, Firefox, homelab
bash ~/dotfiles/scripts/setup-homelab.sh -n  # the homelab part in detail
brew bundle check --file ~/dotfiles/Brewfile # nothing missing
ruby -ryaml -e 'YAML.load_file(File.expand_path("~/.config/amethyst/amethyst.yml")); puts "amethyst.yml ok"'
```

---

## Every shortcut on one page

<kbd>Ctrl</kbd> is the key labelled Caps Lock (section 1).

**Launch and find**

| Keys | Does |
| --- | --- |
| <kbd>Cmd</kbd>+<kbd>Space</kbd> | Spotlight: type a few letters of an app (`gho` › Ghostty), a file, a calculation |
| …then <kbd>Cmd</kbd>+<kbd>1</kbd> / <kbd>2</kbd> / <kbd>3</kbd> / <kbd>4</kbd> | browse apps / files / actions / **clipboard history** |
| <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>T</kbd> | drop-down terminal, anywhere |
| <kbd>Cmd</kbd>+<kbd>Tab</kbd> | switch window, on this desktop only (AltTab, section 5) |

In Spotlight's actions (<kbd>Cmd</kbd>+<kbd>3</kbd>), *Add Quick Keys* gives any action a two-letter code: `nr` for a new reminder, for instance.

**Desktops and windows (Amethyst):** the table in section 5.

**Everywhere**

| Keys | Does |
| --- | --- |
| <kbd>Cmd</kbd>+<kbd>Q</kbd> / <kbd>W</kbd> / <kbd>H</kbd> / <kbd>M</kbd> | quit / close window / hide app / minimise |
| <kbd>Cmd</kbd>+<kbd>,</kbd> | settings of the app in front |
| <kbd>Ctrl</kbd>+<kbd>Cmd</kbd>+<kbd>Q</kbd> | lock the screen |
| <kbd>Cmd</kbd>+<kbd>Option</kbd>+<kbd>Esc</kbd> | force-quit a frozen app |
| <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>4</kbd> | screenshot a region (then <kbd>Space</kbd> for a window); add <kbd>Ctrl</kbd> to copy instead of saving |
| <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>5</kbd> | screenshot and screen-recording panel |
| <kbd>Fn</kbd>/🌐+<kbd>E</kbd> | emoji and symbols (∑, →, ≈) |
| <kbd>Ctrl</kbd>+<kbd>Cmd</kbd> + drag | move a window from anywhere inside it |

**Text, in any app**

| Keys | Does |
| --- | --- |
| <kbd>Option</kbd>+<kbd>←</kbd>/<kbd>→</kbd> | jump a word |
| <kbd>Cmd</kbd>+<kbd>←</kbd>/<kbd>→</kbd> | start / end of line |
| <kbd>Cmd</kbd>+<kbd>↑</kbd>/<kbd>↓</kbd> | top / bottom of the document |
| <kbd>Option</kbd>+<kbd>⌫</kbd> | delete the previous word |
| <kbd>Ctrl</kbd>+<kbd>A</kbd> / <kbd>E</kbd> / <kbd>K</kbd> | start of line, end of line, delete to end (as in your shell) |

**Finder**

| Keys | Does |
| --- | --- |
| <kbd>Space</kbd> | Quick Look: preview a PDF, image or CSV |
| <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>G</kbd> | go to a path you type (`~/code`) |
| <kbd>Cmd</kbd>+<kbd>↑</kbd> / <kbd>Cmd</kbd>+<kbd>↓</kbd> | parent folder / open |
| <kbd>Cmd</kbd>+<kbd>Option</kbd>+<kbd>C</kbd> | copy the selected file's full path |
| <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>.</kbd> | show / hide hidden files |
| <kbd>Suppr</kbd> (<kbd>Fn</kbd>+<kbd>⌫</kbd> on the MacBook) | move to the Trash, like <kbd>Cmd</kbd>+<kbd>⌫</kbd> (needs *mac-helper*, section 5; while you edit a name it deletes text) |
| <kbd>Cmd</kbd>+<kbd>Q</kbd> | quit Finder; its Dock icon opens it again |

**Ghostty:** <kbd>Cmd</kbd>+<kbd>N</kbd> new window, <kbd>Cmd</kbd>+<kbd>T</kbd> new tab, <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>←</kbd>/<kbd>→</kbd> previous / next tab, <kbd>Cmd</kbd>+<kbd>W</kbd> close the tab, <kbd>Cmd</kbd>+<kbd>Q</kbd> close the window, <kbd>Cmd</kbd>+<kbd>F</kbd> search the scrollback, <kbd>Cmd</kbd>+<kbd>+</kbd>/<kbd>-</kbd>/<kbd>0</kbd> font size, <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>,</kbd> reload the config. Inside, tmux and Neovim keep every binding you know.

---

## Ubuntu

The flow is the same; only the tools differ. Ubuntu keeps kitty as its terminal and GNOME's own workspaces.

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/Madjakul/dotfiles/main/install.ubuntu.sh)
```

Then sections 6 and 10 to 13 above, with these differences:

- **Tailscale** is a command, not an app:

  ```sh
  curl -fsSL https://tailscale.com/install.sh | sh
  sudo tailscale up --accept-routes     # the subnet routes ("Use Tailscale subnets")
  ```

  For names at home, follow the guide's 4.14 (set the home Wi-Fi profile's DNS to the Pi then the Tiny, by its UUID). Or add `sudo tailscale set --accept-dns` to let Tailscale's DNS answer everywhere, as on the Mac.
- **Firefox:** `bash scripts/setup-firefox.sh` finds the snap's profile too.
- **Privacy on other people's Wi-Fi**: the guide's lock-down list (4.8) has the NetworkManager file for a random MAC address and no hostname. macOS does this by default.
- **Keys**: `ssh-add ~/.ssh/pi_ed25519 ~/.ssh/tiny_ed25519` once per session (no Keychain).
- **SSHFS** works out of the box (`sshfs-mount`, `sshfs-umount`).
- **mise** is optional on Ubuntu: `curl https://mise.run | sh`; `.zshrc` activates it when present.

### Bringing the current Ubuntu laptop up to date

This laptop predates these changes: its `~/.zshrc` is a plain file (Oh My Zsh's installer blocked the link), `homelab-tools.zsh` was installed by the homelab bundle, and Tailscale is not installed. To align it:

```sh
cd ~/dotfiles && git pull
bash scripts/stow-all.sh -n          # preview: shows ~/.zshrc and homelab-tools.zsh moving to a backup
bash scripts/setup-homelab.sh        # first run: creates ~/.config/homelab/env; fill it, run again
exec zsh
```

Your old files land in `~/.dotfiles-backup/<date>/`. The repository's `.zshrc` already does everything they did: it finds conda by itself, and loads the toolbox shortcuts and `hl`. From now on, skip the bundle's `laptop/setup-laptop.sh`; this script replaces it.

### Retiring the no-admin workarounds

These dotfiles were born on a work PC without administrator rights, and this laptop still carries three of the workarounds. On a machine you own, each one now does more harm than good. A Mac needs none of this: zsh is its default shell, and the installer never uses `pip --user`.

**1. bash that turns into zsh.** Your account's login shell is still `/bin/bash`; the last lines of `~/.bashrc` set `SHELL=zsh` and replace bash with zsh. It works, but every terminal starts two shells. The zsh inherits a PATH built by bash, with old entries such as `~/Apps/zotero` and a Neovim folder in `/opt` that no longer exists. Typing `bash` to test a script lands you back in zsh. And `$SHELL` lies, which is why the installer never fixed it. Fix it in this order (the other order leaves new terminals in plain bash):

```sh
chsh -s "$(command -v zsh)"         # asks your password; takes effect at next login
# log out and back in, then check:
getent passwd "$USER" | cut -d: -f7 # /usr/bin/zsh
nvim ~/.bashrc                      # now delete the "export SHELL=... / exec /usr/bin/zsh -l" block
                                    # and the long "export PATH=/usr/local/go/bin:..." line
```

If you still use Go or yazi, add their folders to the PATH in `private_aliases` instead (`export PATH="$PATH:/usr/local/go/bin"`), or let mise manage Go (`mise use -g go@latest`).

**2. Packages installed with `pip install --user`.** Without admin rights, `pip install --user` was the only way to install tools. It left 127 commands in `~/.local/bin` (`huggingface-cli`, `wandb`, `transformers-cli`, ...) and 614 packages in `~/.local/lib/python3.10`. That folder is dangerous: Python adds it to every 3.10 interpreter, *including conda environments*, so a 3.10 env would quietly import an old `torch` from there. `.zshrc` now sets `PYTHONNOUSERSITE=1`, which turns that folder off. As a result, those 127 commands stop working. That is intended: install what you still use into conda instead, then delete the leftovers.

```sh
cact base && pip install "huggingface_hub[cli]" wandb   # or into the project env that needs them
# when nothing you need is left there:
rm -rf ~/.local/lib/python3.10
cd ~/.local/bin && grep -l '^#!/usr/bin/python3' * | xargs rm   # removes only pip --user scripts
```

Also in `~/.local/bin`: old standalone copies of `oh-my-posh` and `ruff`. Homebrew's `oh-my-posh` and Mason's `ruff` are the ones in use, so you can delete both.

**3. Apps unpacked into your home folder** (Zotero in `~/Apps/zotero`). They work, but nothing updates them. With admin rights, install Zotero with its official `.deb` repository or Flatpak, and remove the folder once your data directory (`~/Zotero`, separate from the app) is confirmed intact.

`bash ~/dotfiles/scripts/dry-run.sh` checks the login shell and warns while `~/.bashrc` still contains the `exec zsh` line.

---

## macOS for a Linux user

### What is different, in one page

- **<kbd>Cmd</kbd> is the "app" key; <kbd>Ctrl</kbd> stays <kbd>Ctrl</kbd>** (section 1). Copy and paste are <kbd>Cmd</kbd>+<kbd>C</kbd>/<kbd>V</kbd> everywhere, including in Ghostty, which frees <kbd>Ctrl</kbd> entirely for the terminal.
- **Closing a window is not quitting.** The red button closes the window; the app keeps running (dot under its Dock icon). <kbd>Cmd</kbd>+<kbd>Q</kbd> quits.
- **One menu bar, at the top, for the app in front.** An app's settings are always in its menu, or <kbd>Cmd</kbd>+<kbd>,</kbd>.
- **The file system is case-insensitive.** `Data.csv` and `data.csv` are the same file. A git repository holding both, or a rename that only changes case, misbehaves. Rename in two steps (`git mv a tmp && git mv tmp A`).
- **The command-line tools are BSD, not GNU.** `sed -i` needs `sed -i ''`, `readlink -f` and `date -d` differ. Homebrew's `coreutils` (installed) provides the GNU versions with a `g` prefix (`gls`, `greadlink`, `gdate`); your `ls` aliases already use `gls`.
- **Where things live.** Apps in `/Applications`; Homebrew in `/opt/homebrew`; app data in `~/Library` (hidden in Finder: <kbd>Cmd</kbd>+<kbd>Shift</kbd>+<kbd>.</kbd> shows hidden files).
- **Gatekeeper.** An app from the internet that is not notarized "cannot be opened". If you trust it: System Settings › Privacy & Security › *Open Anyway*, just after the refusal.
- **Permissions are per app.** A terminal that cannot read a folder, a window manager that cannot move windows: System Settings › Privacy & Security lists who may do what (Accessibility, Files & Folders, Full Disk Access).

**Small commands worth knowing.** Each is built in:

| Command | What it does |
| --- | --- |
| `open .` / `open paper.pdf` / `open -a Zotero` | Open the folder in Finder, a file in its default app, an app |
| `pbcopy` / `pbpaste` | The clipboard from the shell: `cat key.pub \| pbcopy` |
| `caffeinate -i python run.py` | Keep the Mac awake while the command runs |
| `mdfind "contrastive learning"` | Spotlight's full-text search, from the terminal |
| `say "training finished"` | Speaks: `python run.py; say done` |
| `softwareupdate -l` | Pending macOS updates |

### Optional apps

`Brewfile.extras` lists them, one comment each; delete the lines you do not want, then `brew bundle --file ~/dotfiles/Brewfile.extras`.

| App | For |
| --- | --- |
| Stats, Ice | System load in the menu bar; tidying menu-bar icons behind the notch |
| Skim | PDF viewer that reloads when LaTeX recompiles, with SyncTeX (click the PDF, jump to the source) |
| OrbStack | Docker and Linux VMs, much lighter than Docker Desktop: rehearse a compose change before the Tiny |
| The Unarchiver, IINA, AppCleaner | Any archive; any video; removing an app with its leftovers |
| Raycast (commented out) | Snippets and extensions; Spotlight now covers launching, actions and clipboard history |
| Claude desktop app, OpenCode (commented out) | Chat and Projects in a window; another terminal agent for non-Claude models |

To find anything else: `brew search name`, then `brew install --cask name` for an app or `brew install name` for a command. Add the line to a Brewfile if you want it on the next machine too.

### Keeping it clean, once a month

Do this alongside the homelab's monthly routine:

```sh
brew update && brew upgrade
brew bundle cleanup --file ~/dotfiles/Brewfile
brew cleanup
mise up
brew outdated rtk
rustup update
conda update -n base conda
conda env list
softwareupdate -l
```

Line by line: every tool and app Homebrew owns; what is installed but not in the Brewfile (a list, nothing removed); old versions and caches; Node, Ruby and the rest within the versions mise is set to; whether rtk has a new version (below); Rust; conda itself; your environments, to remove dead projects with `crm NAME`; pending macOS updates. Then open `nvim` and run `:Lazy sync` and `:Mason`.

rtk is pinned (section 11): when `brew outdated rtk` lists a new version, read its release notes on GitHub, then `brew unpin rtk && brew upgrade rtk && brew pin rtk`.

Ghostty, Firefox, Helium, Zotero, Obsidian, Spotify and Claude Code update themselves. `brew bundle cleanup` is the habit that keeps the Mac clean: anything not in a Brewfile is something you installed once and forgot. Either add it to a Brewfile or remove it with `brew uninstall`.
