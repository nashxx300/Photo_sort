# Photo_sort – User Guide

> As of 24 December 2026 · for Photo_sort on macOS 26 or later

---

## Contents

1. [What is Photo_sort?](#1-what-is-photo_sort)
2. [The window at a glance](#2-the-window-at-a-glance)
3. [Importing photos](#3-importing-photos)
4. [Culling and rating](#4-culling-and-rating)
5. [Organizing: session folders, albums, collections](#5-organizing-session-folders-albums-collections)
6. [Preselecting a photo book with the assistant](#6-preselecting-a-photo-book-with-the-assistant)
7. [Fine-tuning: moving photos between tiers](#7-fine-tuning-moving-photos-between-tiers)
8. [Quick develop and export](#8-quick-develop-and-export)
9. [Settings](#9-settings)
10. [Keyboard shortcuts](#10-keyboard-shortcuts)
11. [Questions and problems](#11-questions-and-problems)
12. [Where is my data?](#12-where-is-my-data)

---

## 1. What is Photo_sort? {#start}

Photo_sort helps you find the good photos quickly among thousands after a trip or a shoot. A typical workflow:

1. **Import** – from the memory card into a session (Capture One layout).
2. **Cull & rate** – with stars and color labels, from the keyboard.
3. **Preselect** – an assistant asks step by step, then Photo_sort distributes all photos automatically to four tiers: *Must Have*, *Nice*, *Additional* and *Rest*.
4. **Fine-tune** – move photos between the tiers with keyboard shortcuts.
5. **Export** – finished JPEGs for the photo book or single photos for web, print and screen.

**Your originals are safe:**

- Ratings are saved as an XMP file next to the photo. The RAW file itself is never changed.
- Collections are only references. Photos are neither copied nor moved.
- Deleting always means moving to a trash, never erasing. Almost everything can be undone with **⌘Z**.

### A photo book in 5 steps {#kurzanleitung}

1. **Import** (`⌘1`): Insert the card, enter the **Event** on the right and click **Import**. Skip this step if the photos are already on the Mac.
2. **Rate** (`⌘2`): Give stars with `1` to `5`. This is optional but helps with the selection.
3. **Get a suggestion** (`⌘3`): Click **New Photo Book**, choose the folders, go through the questions with **Continue** and click **Create Project** at the end.
4. **Review**: Decide photo by photo what goes into the book. `⌘Z` takes back every step.
5. **Export**: Click **Export…** at the top of the project.

For a yearly calendar, start step 3 with **New Yearly Calendar**.

---

## 2. The window at a glance {#fenster}

If nothing is open yet, the app asks **Where would you like to start?** and offers three ways: **Import Photos**, **View Folder** and **Photo Book or Yearly Calendar**. The next time it starts, it opens the last session.

![Start screen “Where would you like to start?”](bilder/start.png)

![Main window in the Cull workspace](bilder/hauptfenster.png)

| Area | Purpose |
|---|---|
| **Sidebar** (left, `⌥⌘S`) | Library, session folders (*Capture*, *Selects*, *Output*, *Trash*), albums, favorites, **projects** (photo books and yearly calendars), **collections**, folders, filters and keywords |
| **Toolbar** | Sidebar, workspace, view (Grid, Loupe, Compare, Survey), open folder, Landscape Post (only if installed), export, inspector. Add Import and Assistant with **Customize Toolbar…**. |
| **Tab bar** (only in the *Cull* workspace) | Keep several folders open at once (`⌘T` new tab, `⌘W` close). Drag one tab onto another to show both folders together. |
| **Filter bar** (only in the *Cull* workspace) | Stars, label, file type and sort order, see below |
| **Main area** | Grid, Loupe, Compare or Survey, depending on the workspace |
| **Inspector** (right, `⌥⌘I`) | Info, rating and quick develop for the selection |
| **Status bar** | Number of photos, selection, thumbnail size and running tasks |

**Tip:** Hold the pointer over a symbol to see a short explanation.

### Three workspaces {#arbeitsbereiche}

Photo_sort has three workspaces that follow the way from the card to the photo book. Switch with the toolbar or the keyboard:

| Shortcut | Workspace | Purpose |
|---|---|---|
| `⌘1` | **Import** | View a card or folder, select and import (chapter 3) |
| `⌘2` | **Cull** | Grid, Loupe, Compare and Survey; rate and organize (chapters 4 and 5) |
| `⌘3` | **Photo Book & Calendar** | Assistant, tier bands and day strip in one window (chapters 6 and 7) |

![Toolbar with the three workspaces](bilder/werkzeugleiste.png)

### Inspector {#inspektor}

The inspector (`⌥⌘I`) shows what belongs to the current selection:

- **Info** – file name, camera, lens, exposure and histogram of the focused photo.
- **Rating** – stars, color label and, in a photo book collection, the tier. If several selected photos have different values, it says “mixed”; a click sets the value for all of them.
- **Quick Develop** – the sliders from chapter 8.

Click a heading to collapse or expand its section. `⇥` hides the sidebar and the inspector together when you need more room for the photos.

![Inspector](bilder/inspektor.png)

### Filter bar {#filterleiste}

Below the toolbar (in the *Cull* workspace) you narrow down the photos shown: by stars, color label and file type (RAW, JPEG/HEIC, video). You also set the sort order there and choose whether subfolders are included. An active filter is highlighted; remove it with the **✕** in the filter or with **Reset Filters**. If the stars are gray, all photos are shown; a click on `5★` shows only those, further clicks add other ratings.

![Filter bar with an active star filter](bilder/filterleiste.png)

**Timeline:** The **Timeline** button in the filter bar opens a strip with small pictures below it, for collections as well as for folders. Up to 31 days are shown day by day, longer periods by month. Each field shows the best-rated photos and the number of photos. A click shows only the photos of that day or month, a second click shows all again. Stars and other filters apply as well. When you collapse the strip, you see the whole period again. The strip appears in the grid view.

![Timeline with a selected day](bilder/zeitleiste.png)

**Working without a mouse:** All controls can be reached with the keyboard and VoiceOver. With the system option *Reduce motion* there are no animations, with *Increase contrast* borders and focus rings are drawn more strongly.

---

## 3. Importing photos {#importieren}

**File → Import…** (`⇧⌘I`) or the **Import** workspace (`⌘1`). Everything happens in this window. If no card is inserted, click **Look for Cards Again** or **Choose Folder…**.

### The Import workspace {#import-arbeitsbereich}

In the *Import* workspace the source is at the top and the grid of the card below it. On the right you find what you need: **Where**, **What** and the **Preview**. Names, metadata, renaming and backup copy are under **More Options**; when collapsed, it tells you what is turned on. Below that, the summary (such as number of photos and size) and the main **Import** button always stay visible. So you see which photos are affected while you change the settings. The checkmark on a thumbnail includes the photo in the import or excludes it; **‹ ›** browse in the large view. Photos that have already been imported are dimmed and marked with **✓**. Above the grid, the **Select** menu changes the selection based on the photos shown: only these (`⌘A`), add, subtract, only the new ones, invert or none.

The import runs **in the background**: you can switch workspaces and start culling. The status bar shows the progress, and a message appears at the end.

![Import workspace with grid and options](bilder/import.png)

### Adding single photos later {#import-nachreichen}

If you missed something during the import, show the card in *Cull*, select the photos and choose **Import into Session** from the context menu. Sessions from the same capture day are at the top. Or drag the photos onto the capture folder of a session in the sidebar. Photo_sort copies them there, names them like the existing ones and continues the numbering. Dragged onto other folders, they are copied unchanged. The card itself always stays as it is.

### Step by step {#import-schritte}

1. **Choose the source.** Detected memory cards are listed under **Cards**. **Choose…** opens any folder.
2. *(Optional)* **Cull First…** shows the card in the *Cull* workspace. There you can rate and select before you import. Photos already imported carry a **✓**, new ones the word **NEW**. If several are selected, the import takes exactly these, even without stars; otherwise all new ones on the card. You can switch this right above the images.
3. **What to import:** all photos or only the selected ones, filtered by stars and file type. The default is 2 to 5 stars. If no photo in the source has stars yet, unrated photos are included instead; your default stays saved. If selected photos are filtered out, a note tells you, and **Import Anyway** or **Show All** includes them.
4. **Where:** into a **new session** or into an **existing session**, which you choose from the menu (those from the same day are at the top). There, new photos are named like the existing ones and keep counting (**Continue the session's names and numbers**). For a new session, enter the **Event**, e.g. *Madeira*; it is empty for every import, and the arrow next to it shows recent ones. Under **Sessions** you choose whether everything goes into one session (**One for everything**) or each capture day gets its own (**One per day**). With **Make a second copy** (under *More Options*) you also write a backup copy, e.g. to the NAS. As long as no destination folder for new sessions is set, the form suggests your Pictures folder; **Apply** sets it, and nothing is created there until you import.
5. **Rename** (optional, under *More Options*) with placeholders, e.g. `{date}_{original}`. **Variables…** shows all placeholders:

   | Placeholder | Meaning |
   |---|---|
   | `{original}` | Original name without extension |
   | `{date}` / `{datesort}` | Capture day 2026-11-15 / 20261115 |
   | `{timesort}` | Capture time HHMMSS |
   | `{seqn}` | Photo counter (continues across all imports) |
   | `{session}` | Name of the session |
   | `{city}`, `{country}`, `{event}` | from the IPTC metadata |

6. Set the **metadata** (under *More Options*: creator, location, keywords) with **Preset…**.
7. Save frequent settings as **Presets** (menu **Presets**, **Save…**).
8. **Import.** You can stop a running import with **Cancel Import**; files already copied are kept.

> **Erasing the card:** Photo_sort deletes nothing from the card and does not eject it. The two switches for this are still disabled. Only erase the card when the photos are on the Mac and in your backup.

---

## 4. Culling and rating {#bewerten}

### Opening folders {#ordner-oeffnen}
Click a session or a folder in the sidebar, or use **Folder / Card…** in the toolbar. Large folders appear immediately; capture data and ratings are loaded in the background.

### Grid and Loupe {#raster-lupe}
- **Space** or a **double-click** switches between Grid and Loupe, **Esc** returns to the grid.
- In the Loupe, **Z** toggles between fit and 100%. Zoom with `⌘+` / `⌘−`, drag to move the visible part.
- **← →** go to the previous or next photo.
- The **ⓘ** on a thumbnail shows camera, lens, exposure and the full path.

### Showing series together {#serien}
The **Group by series** button (stack symbol) in the filter bar splits the grid into sections: exposure brackets, focus brackets, series/stacks, star shots, time-lapses and panoramas each get their own section, consecutive single shots are collected under *Single shots*. It is off at first.

- The sections follow the capture time; the sort order is locked meanwhile.
- The **header** shows type, number and time. A click on it selects all shots of the section. If the type is wrong, change it in the header's menu.
- A small symbol on the thumbnail shows the role of the shot within the series (for example base, focus step, exposure).
- Shots are first grouped by their capture data, then the app checks the images themselves in the background and splits where the subject changes (task *Checking series* in the status bar, can be cancelled). On memory cards only the capture data counts.
- Filters only make the sections smaller; series are not formed again. A changed type applies until you open another source.
- Dragging a selection rectangle is not possible in the grouped grid; use ⇧ and ⌘ clicks or the header.

### Density of the thumbnails {#dichte}
The **J** key cycles through the info density in the grid: *Image Only*, *Standard* (stars, label, tier on the photo) and *Detailed* (also time and exposure below the photo). *Image Only* is ideal for viewing many photos at once.

![Image Only, Standard and Detailed](bilder/dichten.png)

### Compare and Survey {#vergleich}
If two shots are almost the same, compare them directly:

- **C** opens **Compare**: the pinned photo on the left, the candidate on the right. **← →** browse through the candidates, the pinned photo stays. **⏎** pins the candidate instead. Zoom and panning of both photos are linked (hold `⌥` while dragging to unlink briefly); **Z** toggles between fit and 100%.
- **N** opens **Survey**: the selected photos (2 to 12) side by side at the same size. **⌫** takes a photo out, **⏎** makes the remaining ones the selection.
- In a photo book collection, **⌥⏎** swaps the tiers of the two photos compared, for example if the right one is better and the left one should go to *Nice* instead. `⌘Z` undoes the swap.
- Give stars and labels as usual; they apply to the active photo. **G** takes you back to the grid, **E** to the Loupe.

![Compare with its control bar](bilder/vergleich.png)

![Survey with six photos](bilder/uebersicht.png)

### Rating {#sterne-vergeben}
| Key (default) | Effect |
|---|---|
| `1`–`5` | Stars |
| `0` | Remove stars |
| `X` | Reject |
| `6`–`9`, `L` | Color label |

With **“Advance after rating”** in the inspector (section *Rating*) the app moves on to the next photo after each rating. The same option is in the settings. You can change the keys under **Settings** (see chapter 9).

### Star scheme {#sterne-schema}

Photo_sort uses the same scheme for the preselection:

| Stars | Meaning |
|---|---|
| ★★★★★ | excellent – certain to go into the photo book |
| ★★★★ / ★★ | part of a **focus or exposure bracket** (not “better than 3”) |
| ★★★ | standard – a good, normal photo |
| ★ | discard |
| none | not rated yet – counts like ★★★ |

Ratings from **Capture One**, **Lightroom/Bridge** (XMP) and **DxO PhotoLab** are recognized. The most recent one applies.

---

## 5. Organizing: session folders, albums, collections {#sammlungen}

| | What happens to the file? | Purpose |
|---|---|---|
| **Session folders** (*Selects*, subfolders) | is **moved** | permanent storage, `⌘J` = to *Selects* |
| **Session albums / favorites** | stays where it is | quick access within a session |
| **Collections** | stays where it is (reference only) | selection across **several sessions**, e.g. “Photo Book Madeira” |

**Opening from the sidebar:** A click shows the folder, album or collection in the current tab. A **double-click** opens another tab, the current one keeps its contents. If the entry is already open in a tab, Photo_sort switches to it. From *Import* or *Photo Book*, the app changes to *Cull*; an open project stays open, and `⌘3` takes you back.

**Renaming:** Click the row and press `⏎`, or right-click → **Rename**. The fixed session folders cannot be renamed.

**Adding photos to a collection** works in three ways:

- right-click → **Add to Collection**,
- drag and drop onto the collection,
- with **B** (in the Capture One scheme **⇧B**, because `B` is the blue label there), after you have chosen the collection with right-click → **Set as Target Collection**.

**Removing from a collection:** `⌫` removes only the reference. The original is kept.

**Deleting:** `⌘⌫` moves the photo to the session trash *Trash* or, outside a session, to the macOS Trash.

---

## 6. Preselecting a photo book with the assistant {#assistent}

Photo_sort analyzes all photos locally on your Mac, without a cloud. It distributes them to four collections:

| Tier | Intended for | With 40 pages, mixed |
|---|---|---|
| **Must Have** | the photo book itself | 100 |
| **Nice** | candidates for swapping | 180 |
| **Additional** | other decent photos | 300 |
| **Rest** | everything else, including discards and screenshots | – |

A new photo book (and a new yearly calendar) starts with the **assistant**. It asks one question after the other. If you prefer to make all settings yourself, choose [expert mode](#expertenmodus).

### Step by step {#assistent-schritte}

Switch to the **Photo Book & Calendar** workspace with `⌘3` and click **New Photo Book**. The magic wand (✨) in the *Projects* section of the sidebar does the same.

**The layout:**

- On the **left** are the steps with your answers. A click jumps back to a step you have already seen. Nothing is lost.
- On the **right** is a question with a short explanation. **Why does Photo_sort ask this?** shows more, the **?** opens this guide.
- At the **bottom**, **Back** and **Continue** lead through the steps. The Return key does the same as **Continue**. If **Continue** is disabled, the reason is shown next to it.
- At the **bottom left** are **Expert Mode** and **Cancel**, above them the progress of the analysis.

![Assistant at the step “Size”](bilder/assistent-umfang.png)

**Continue** does not save anything yet. Every step already has a default. Only the folders have to be given. Only **Create Project** in the last step creates the collections.

After the *Photos* step, the analysis starts in the background. You can already answer the next questions, and the numbers fill in bit by bit. The first time, it takes a few minutes per thousand photos. After that the values come from the cache.

1. **Photos – Where are the photos?** The folders of the open view are already listed. Add more with **Sessions & Folders…** (see [Sessions and folders](#sitzungen-ordner)), **Add Folder…** or by dragging from Finder. Under **More** you find **Include subfolders**, **Skip trash & Output** and **Exclude videos**.
2. **Period – Which days belong in the book?** The default is **All days**. **Only certain days** can be chosen as soon as the capture dates are known. Then set **From** and **To**, or click the first and then the last day in the day strip. **Keep photos without a capture date** is on.
3. **Size – How many pages does the book have?** You choose the number of pages (10 to 200, in steps of two) and how many **Pictures per page** there should be:

   | Pictures per page | *Must Have* | With 40 pages |
   |---|---|---|
   | few, large | pages × 1.5 | 60 |
   | mixed (default) | pages × 2.5 | 100 |
   | many | pages × 4 | 160 |

   *Nice* gets 1.8 times *Must Have*, *Additional* 3 times. The suggested number of pages puts about 15% of the photos into *Must Have*, at most 40 pages. If there are not enough photos, the numbers are reduced and the step says so. If you have entered your own numbers in expert mode, they stay until you change something here.
4. **Themes – What should the book contain?** Without a setting, the mix follows what you have photographed. With the sliders you set shares (see [Themes and their share](#themen)).
5. **Details – What should Photo_sort pay attention to?** The defaults usually fit. You can turn the [rules](#assistent-regeln) on and off. If there are phone photos, you also set their [share](#assistent-handyfotos) here.
6. **Result – Does the suggestion fit?** You see the name, the number of photos per tier, the themes in *Must Have* and a preview (the first 60 photos of *Must Have*). Change the name if needed and click **Create Project**. If the name already exists, choose another one or turn on **Replace existing project**. The button is only enabled when the analysis has finished.

Then the project opens. A note tells you once what comes next: **Review** (chapter 7), then **Export**.

**Cancel** discards a new project and returns to the project list. If you have already entered something, Photo_sort asks first.

**Changing an existing project with the assistant:** Open the project, click the arrow next to the project title and choose **Edit with Assistant…**. All steps can be clicked directly. **Update Project** redistributes the four tiers. Manual moves are lost, `⌘Z` brings them back. **Cancel** leaves the project as it was.

### Expert mode {#expertenmodus}

In expert mode there are no steps. All settings are to the right of the project, in any order.

- **Switching it on:** click **Expert Mode** at the bottom left of the assistant. New projects then start this way, too.
- **Back to the assistant:** for a draft that is not saved yet, use the arrow next to the project title, **Continue with Assistant**. New projects then start with the assistant again. For saved projects: **Edit with Assistant…**.
- **Setting:** **Create new projects with the assistant** under *Settings ▸ General ▸ Photo Book & Calendar*.
- **Nothing is lost.** The assistant and the right column edit the same values.

An open, saved project always shows the right column, regardless of this setting.

![Settings of a new photo book in expert mode](bilder/assistent.png)

How to create a photo book in expert mode:

1. **Project:** Enter a name, e.g. “Madeira 2026”.
2. **Sources:**
   - **Sessions & Folders…** opens a window with everything that belongs to the project (see below).
   - **Phone / Folder…** adds any folders, e.g. the phone photos of your fellow travelers.
3. **Period** (optional): Limits the project to the days of the trip. This is useful if a phone folder contains other months as well.
4. **Target Sizes:** Use a preset (*Compact*, *Photo Book*, *Long Trip*) or enter your own numbers. A new project in expert mode starts with 80, 150 and 250 photos, or with proportionally smaller numbers if there are fewer than 1000 photos. The preset *Photo Book* sets 100, 180 and 300. If the targets exceed the number of photos, the button **Adjust to …** offers suitable numbers.
5. **Analyze.** The analysis runs in the background, you can keep working. After it, changes to the settings take effect immediately.
6. **Phone Photos:** See [Phone photos](#assistent-handyfotos).
7. **Themes** (optional): See [Themes and their share](#themen).
8. **Rules:** See [Rules](#assistent-regeln).
9. **Create Collections.** The project appears in the sidebar under *Projects* with its four tiers. Until then the result is only a draft.

**Tip:** Click a section heading (*Sources*, *Period*, *Target Sizes*, *Phone Photos*, *Themes*, *Rules*) to expand or collapse it. When collapsed it shows a short summary, for the sources for example the number of folders and photos.

### Sessions and folders {#sitzungen-ordner}

The window is the same for photo books and yearly calendars, in the assistant and in expert mode.

- **Choose Folder…** opens the Finder dialog. You can choose several folders at once there, or drag folders from Finder into the window. Add more with **Add Folder…**.
- On the **left** are suggestions: neighboring sessions, recently opened sessions, open folders and folders of other projects. If there are none, this column is missing. Select several with `⇧` or `⌘`, add them to the project with `+`.
- At the **top right** (*In the Project*) you see the sessions and folders of the project. The arrow in front expands the subfolders. Untick a subfolder if its photos should not be in the project.
- At the **bottom right** (*Excluded*) are all excluded folders. **Include** brings a folder back.

The numbers show the photos found last. In the assistant, Photo_sort searches again by itself after a change. In expert mode, a change only takes effect for a photo book with **Analyze**.

### Period {#assistent-zeitraum}

The period is optional and limits the selection to the days of the trip. This is useful if a phone folder contains other months as well. Screenshots and pictures from messaging apps often have no capture date: leave **Keep photos without a capture date** (in expert mode **Keep photos without an EXIF date**) turned on so that they do not drop out. With the rule *Screenshots & receipts to Rest*, screenshots and receipts still end up in *Rest*.

### Phone photos {#assistent-handyfotos}

By default, phone photos automatically get as much space as their share of the **different subjects**. In the assistant (step *Details*) turn off **Share of phone photos automatic**, in expert mode **Automatic share (by subject)**. A slider from 0% to 80% then appears. For the same subject, the camera RAW is preferred to the phone photo (rule **Camera RAW before phone photo**).

### Rules {#assistent-regeln}

The rules are usually fine as they are. In the assistant they are in the step *Details*, in expert mode under *Rules*.

- **Cover travel days evenly** – no day is left out.
- **Group similar subjects** – only the best photo of a series goes to *Must Have*.
- **Respect existing stars** – 5★ are preferred for *Must Have*, 1★ go to *Rest*.
- **Screenshots & receipts to Rest**
- **Camera RAW before phone photo** – for the same subject.
- **Prefer people** (expert mode only) – photos with detected faces get a small bonus. If the theme *People* has a fixed share, the switch is disabled: the slider decides then.

### Themes and their share {#themen}

Every photo gets one **theme**: *People*, *Landscape*, *Birds*, *Insects*, *Other Animals*, *Plants & Flowers*, *City & Buildings* or *Other*. If a photo shows several things, usually the one that comes first counts: birds, insects (including spiders), other animals, people, plants, landscape, city. If buildings dominate the picture, *City & Buildings* comes before landscape. The detection runs only on your Mac.

The sliders are in the step *Themes* of the assistant, and in expert mode on the right in the section *Themes*. *Other* has none.

![Theme sliders in the assistant](bilder/assistent-themen.png)

- **auto** (default): The theme has no fixed share. If all themes are automatic, Photo_sort selects without looking at themes. The faded slider shows how large the share in *Must Have* currently is.
- **Fixed share:** Move the slider (in steps of 5%). Clicking the slider fixes the share it shows, even 0%. 40% Landscape with 100 photos in *Must Have* means 40 photos. The share applies to every tier. All fixed shares together add up to 100% at most. The automatic themes divide the rest.
- **0%** means “if possible, none”: such photos are only used when no others are left.
- **auto** next to the slider makes a theme automatic again, **All Automatic** all of them.
- **Numbers:** Next to the slider you see for example *22 (410)*: 22 photos of this theme are in *Must Have*, 410 were found in total. The numbers appear as soon as the photos have been looked at.
- **only N found:** There are fewer photos than the share in *Must Have* needs. The free places go to other themes. An almost identical picture does not fill a share.

**What comes first?**

1. Photos with 5 stars go into *Must Have*, even beyond a share (with *Respect existing stars*; in a photo book the best one per subject).
2. In the calendar: every month gets photos, even if the theme does not fit. The shares refer to what the months with photos can hold.
3. The shares of the themes.
4. The share of phone photos.
5. Even coverage of the days.

**When does a change take effect?** In the assistant and in a draft that is shown, immediately. For a saved photo book click **Redistribute** and then **Update Collections**, for a calendar **Suggest Again** and **Accept Suggestion**. This also applies to a calendar draft in which you have already moved photos yourself.

**Changing the theme of a photo:** Right-click a photo in the open project → **Theme** → the theme you want. This also works for several selected photos. The choice applies to this project and is kept when redistributing. `⌘Z` undoes it. **Detect Automatically** in the same menu removes it.

**How well does the detection work?** *People*, *Birds* and *Landscape* usually work well, *Insects* and *Other Animals* mostly too. *Plants & Flowers* and *City & Buildings* are detected in most cases, but not always: very small flowers and buildings with a lot of sky are difficult. Check the numbers there and change the theme of single photos by right-clicking them.

Photos that were analyzed before are looked at once more the first time, to determine their theme.

### Changing the project later {#assistent-projekt-aendern}
Right-click the project in the sidebar:

| Menu item | Effect |
|---|---|
| **Edit Project (Folders, Period, Target Sizes)…** | Opens the project in the *Photo Book & Calendar* workspace with its saved settings on the right, e.g. to choose more folders or another period. **Update Collections** redistributes the tiers. For the step-by-step way, use **Edit with Assistant…** (see [above](#assistent-schritte)). |
| **Rename Project** | Changes only the name. |
| **Delete Entire Project “…”…** | Removes all four collections after asking you. The photos are kept, `⌘Z` brings the project back. |

### Working without the drive {#offline}
If the photos are on an external disk or a network drive, choose the project from the menu **File ▸ Available offline**. You find the same switch at the top right under **Project** in the open project, and by right-clicking the project or one of its tiers in the sidebar. It always applies to the whole project. Photo_sort then keeps a preview of every photo in the project on the Mac, about 1 MB per photo. The status bar shows the progress. When photos are added, the app completes the previews by itself as soon as the drive is connected.

| Without the drive | |
|---|---|
| Viewing, **Review**, moving between tiers | works, changes are saved immediately |
| Stars and labels | only with the drive, because they are stored next to the photo |
| **Export**, **Analyze**, **Redistribute**, day strip | only with the drive |
| Judging sharpness at 100% | only with the drive, the preview is 2400 pixels wide |

As long as a drive is missing, a note above the tiers says so. If you turn **Available offline** off again, only the previews are deleted, never the photos.

> ⚠️ **Redistribute** discards manual moves (chapter 7). ⌘Z brings back the previous state.

---

## 7. Fine-tuning: moving photos between tiers {#feinschliff}

### Reviewing the photo book: the easy way {#fotobuch-durchsehen}

Click **Review** below the project in the sidebar (or **Review** at the top of the photo book workspace). You always see one large photo and three buttons. After each decision the next photo appears by itself.

![Reviewing a photo book](bilder/durchsehen.png)

| Step | Key 1 | Key 2 | Key 3 |
|---|---|---|---|
| 1. *Must Have* | Stays in the book | Unsure (comes back in *Nice*) | Out (to *Rest*) |
| 2. *Nice* | Into the Book | Stays Here | Out |
| 3. *Additional* | Into the Book | Stays Here | Out |

In step 4, *Rest*, you see many small pictures by day. A click brings a photo into the book, another click takes it out again. The magnifier on the picture shows it large.

**Similar photos side by side:** If several photos of the same subject are due, the app shows them together. Click the ones that should go into the book (or use keys `1` to `9`), then **Continue** (`⏎`). Below each photo you see what happens to it: *Into the Book*, *Out* or *Stays in …*. The magnifier on the picture shows it large.

- For a single photo, a line such as “5 similar photos, 1 of them in the book” appears at the bottom of the picture. A click on it (key `V`) shows them from all tiers. This way you find a better photo that Photo_sort has put into *Rest*.
- **View One by One** goes through the photos of this subject one after another, then also with *Unsure*.
- The search for similar photos runs in the background. You can start right away; until it is finished, all photos come one by one.

**In general:**

- **Back** (`←`) takes back the last decision.
- **Target:** At the top you see how many photos are in the book and how many there should be. A click on **Target** changes the number at any time. No photos are moved.
- **Finish** (`Esc`): Everything is saved. Next time you continue with the first open photo.
- **Book too full?** At the end of a step, **Review … again** goes through all photos of this tier once more.

Note: **Redistribute** followed by **Update Collections** replaces your decisions with a new suggestion (`⌘Z` brings them back).

### The photo book workspace {#fotobuch-arbeitsbereich}

The **Photo Book & Calendar** workspace (`⌘3`) brings the whole process into one window: create a project, analyze, rearrange and export. While the assistant is running, it fills the workspace. In a project and in expert mode you switch on the right between **Project** (sources, target sizes, rules) and **Photo** (info, rating, quick develop of the selected photo). `⌥⌘I` shows and hides the column. Compare and Survey are only available in the *Cull* workspace. As long as no project is open, the workspace shows the existing projects and **New Photo Book**.

![Photo book with day strip and bands](bilder/fotobuch.png)

- **Bands:** Each tier (*Must Have*, *Nice*, *Additional*, *Rest*) is a band with a counter, target size and fill level. A click on its heading collapses or expands it. If the target size is exceeded, the counter changes color and a warning sign appears.
- **Moving by dragging:** Drag one or more photos onto another band to change the tier. `⌘Z` undoes it.
- **Moving with keys:** The bar above the bands lists the shortcuts. `⌥1` to `⌥4` move the selected photos to a certain tier, `⌥↑` and `⌥↓` one tier up or down. The key of a tier is also shown at the right of its heading. All this applies to the yearly calendar, too.
- **Day strip:** The bar chart above the bands shows the capture days; the share in *Must Have* has the color of that tier. A click on a day filters the bands to that day, another click (or the filter chip above the bands) removes the filter. This shows you days that get too little space in the photo book. For periods of more than 31 days the labels below show weeks, for long periods months.
- **Stacks (key S):** Similar photos of a subject collapse into a stack; the counter at the top left of the thumbnail shows how many. **S** expands or collapses all stacks, a click on the counter only that one.
- **Redistribute:** Change target sizes, period, themes or rules in the inspector. The photos are redistributed within seconds without a new image analysis; manual moves are lost (`⌘Z` brings them back).

### Yearly calendar {#jahreskalender}

A **yearly calendar** is a project type of its own in the *Photo Book & Calendar* workspace (`⌘3`). It only uses **edited** photos, distributes them to the four tiers and fills the calendar with them: one cover and **3 to 6 photos per month**. Your photos stay where they are.

A photo counts as edited if

- there is a finished file (JPEG, TIFF, PNG, HEIC) in the *Output* folder of the session, including subfolders, or
- the shot has the **green label** (in Landscape Post: *Fertig*), or
- it is in a folder for which you have turned on **All photos here are edited**.

**With the assistant:** Click **New Yearly Calendar**. Layout, **Continue**, **Cancel** and **Expert Mode** are the same as for the [photo book](#assistent-schritte). The steps:

1. **Year & Format:** Which year are the photos from, how large will the calendar be? The default is the current year and A3 landscape.
2. **Photos:** Where are the finished photos? An open session is already listed. Use **Sessions & Folders…**, **Add Folder…** or drag from Finder to add what should be searched. A parent folder with many sessions is enough, too. Here you also turn **All photos here are edited** (per folder) and **Photos marked green without a finished file** on or off.
3. **Size:** 3 to 6 photos per month, default 4. Plus a cover.
4. **Themes:** See [Themes and their share](#themen).
5. **Result:** Month strip, notes (e.g. empty months or files that are too small) and name. Then **Create Project**.

![Result of the calendar assistant with month strip and notes](bilder/kalender-ergebnis.png)

**In expert mode:**

1. Click **New Yearly Calendar**.
2. The **Sessions & Folders** window opens (in expert mode only). Use **Choose Folder…** or the suggestions on the left to add what should be searched, and untick subfolders on the right that do not count. **Apply** takes you further. You can reach this window at any time with **Sessions & Folders…**.
3. Choose **Year** and **Format** on the right and click **Find Photos**. You see a suggestion; nothing is saved yet.
4. Click **Create Collections**.

**Excluding folders:** The window **Sessions & Folders…** is the same as for the photo book (see [Sessions and folders](#sitzungen-ordner)). Untick sessions or subfolders there that should not go into the calendar. A quicker way is **Exclude folder “…”** in the context menu of a photo. The change takes effect with the next search, for a saved calendar with **Update**. The photos of these folders then leave the project, even from *Must Have*; the files are not touched. `⌘Z` brings them back.

**Month strip:** Everything in *Must Have* goes into the calendar, in the month of capture. Below each month you see for example *4/21*: 4 of 21 photos of this month are in the calendar. A click shows only these photos, another click shows all again.

- **Adding a photo:** Move it to *Must Have*, or drag it onto a month. It may come from another month. In the context menu the command is called **Put on Month**.
- **Taking a photo out:** Move it to another tier, e.g. *Nice*.
- **Cover:** Drag a photo onto *Cover*. The previous cover returns to its month.
- Photos without a capture date need a month set by hand, otherwise they are missing from the output.
- On the right, *Notes* tells you which months are empty or have fewer than 3 or more than 6 photos.
- The target size of *Must Have* determines how many photos the suggestion uses. The default is 49: the cover and four per month on average.
- `⌘Z` takes back every step.

**Notes on the photos:**

| Note | Meaning |
|---|---|
| *new* | added by the last update |
| *too small* | below 200 dpi in print; export the photo larger. The cover is calculated for the whole page, monthly photos for half of it. |
| *not exported* | only marked green, there is no finished file yet. Photo_sort shows the unedited shot. |

If there are several finished files of a photo, the calendar shows the largest. Choose another one in the context menu under **Choose Version**.

**Update** searches again. New photos go to *Rest*, larger versions are used, and your decisions are kept. **Suggest Again**, however, redistributes everything; you can accept or discard the suggestion.

### Exporting the calendar {#kalender-ausgabe}

**Export…** writes the photos of the calendar as JPEGs to a folder of your choice: `00_Cover_…`, `01_January_01_…`, `01_January_02_…` to `12_December_…`. Within a month they are numbered by capture time. You then design the calendar pages at your print service.

- The dialog shows the size of each photo in pixels and dpi. Photos are never enlarged.
- Photos without a finished file are left out and listed. Export them from Landscape Post first and then click **Update**.
- **Also export “Nice” as spares** puts the photos from *Nice* into the subfolder *Spare*.
- The destination folder must not be inside a source folder, otherwise the next search would find the exported pictures as new photos.

### With the keyboard {#feinschliff-tasten}

Open a tier of the project, e.g. *Must Have*, and select a photo. Then:

| Key | Effect |
|---|---|
| `⌥1` / `⌥2` / `⌥3` / `⌥4` | to Must Have / Nice / Additional / Rest |
| `⌥↑` / `⌥↓` | one tier up or down |
| `⌘Z` | undo |

After moving, the selection jumps to the next photo automatically. This way you quickly work through a tier from top to bottom. The same commands are in the context menu under **Move to Tier**.

---

## 8. Quick develop and export {#entwicklung-export}

### Quick develop {#schnell-entwicklung}
Quick develop is a section in the **inspector** (`⌥⌘I`, heading *Quick Develop* with the slider symbol). It applies to the focused photo and is **non-destructive**: the original stays unchanged, the settings only apply in Photo_sort and when exporting.

- **Auto Enhance** improves the photo automatically. You can then adjust it with the sliders: *Exposure*, *Highlights*, *Shadows*, *Contrast*, *Vibrance*, *Temperature*, *Tint* and *Straighten*.
- **Crop** to an aspect ratio: 3:2, 4:3, 16:9 or 1:1.
- A **double-click** on a slider resets it.
- With **Copy / Paste** and **Apply to n Selected** you transfer settings to other photos.
- **Open in Landscape Post** hands over the original for detailed editing.

### Editing with DxO PhotoLab or Luminar Neo {#bearbeiten-mit}
Select one or more photos and then **File ▸ Edit With ▸ DxO PhotoLab** or **Luminar Neo**. The command is also in the context menu of the grid. Programs that are not installed are dimmed.

1. Photo_sort opens the original in the chosen program and puts the path of the **Output** folder on the clipboard. If the photo belongs to the open session, this is the Output folder of the session, otherwise a folder *Output* next to the photo.
2. Edit the photo there and **export** it to this folder. In the folder dialog, `⇧⌘G` opens the path field and `⌘V` pastes the path.
3. The file name must begin with the name of the original. An addition is allowed, such as `IMG_1234_DxO.jpg`. Both programs do this by default.
4. As soon as you return to Photo_sort, it detects the new file and adds it to the original as a **variant**. Stars and color label of the original are applied.

In the grid, the original and its variants form a **stack**. The number on the photo shows how many photos the stack contains. A click on it or the `S` key expands or collapses it. When expanded, each variant shows the program it was made with.

Good to know:
- Exports are detected up to three days after opening. If you open a variant again with **Edit With**, that result also goes into the stack of the original.
- Photo_sort also detects exports to the folder of the original or its subfolder *DxO*.
- If you show only the *Output* folder, the variants appear there as single photos.

### Exporting photos {#foto-export}
This export writes selected photos in one or more formats, for example as TIFF for further editing and at the same time as a small JPEG for the web.

1. Select the photos and then **File ▸ Export…** (`⇧⌘E`). The command is also in the context menu and in the toolbar. Without a selection it applies to the focused photo. It is not available in the *Import* workspace.
2. On the left, tick the **recipes** to be written. Each ticked recipe produces one file per photo. If none is ticked, the highlighted recipe applies.
3. Check the **destination folder**. The suggestion is *Output* of the open session, otherwise the open folder. **Choose Folder…** lets you pick another one.
4. Click **Export**. **Cancel** stops after the current photo; files already written are kept.

![The “Export Photos” dialog](bilder/export.png)

These recipes are there from the start:

| Recipe | Result | Subfolder |
|---|---|---|
| **16-bit TIFF** (ticked) | full size, Display P3 | – |
| **Print** | full-size JPEG, Adobe RGB, sharpened for print | *Print* |
| **Web** | JPEG, long edge 2048 px, sRGB, sharpened for screen | *Web* |
| **4K Screen** | JPEG, long edge 3840 px, Display P3, sharpened for screen | *4K* |

If you have used Landscape Post or Photo_sort in German before, your existing recipes keep their German names.

On the right you change the highlighted recipe: name, format (TIFF, JPEG, HEIC, PNG), color space, quality, size, sharpening and subfolder. **+** creates a copy, **−** deletes the recipe. Changes are saved immediately and also apply in Landscape Post, because both programs share these recipes.

Good to know:
- Existing files are **never overwritten**. The new file gets a different name instead.
- Quick develop settings are always applied. Photos are only made smaller, never enlarged.
- Metadata from the XMP file, such as keywords, and the capture time go into the exported file. Photo_sort fills in fields missing from the photo with the metadata of the session.
- For a photo book with numbered files, use the photo book export. It has recipes of its own.

### Photo book export {#export}
Click **Export…** at the top of the open photo book. Or: right-click a collection, a project or a selection → **Export as Photo Book JPEG…**

![Photo book export](bilder/fotobuch-export.png)

| Setting | Recommendation |
|---|---|
| Size (long edge) | 3600 px ≈ 300 dpi at a picture width of 30 cm |
| JPEG quality | 0.90–0.95 |
| Number chronologically | turn on, so that the photo book editor sorts in the right order |
| Apply quick develop settings | turn on if you have adjusted photos |
| Prefer finished exports from *Output/* (Landscape Post) | If a photo has already been developed in Landscape Post, the export uses that version instead of the RAW. Small web versions from subfolders of *Output* do not replace the original. |

### Recipes for the photo book export {#export-rezepte}
These recipes only apply to the photo book export. If you need the same settings again and again, save them as a **recipe**: set size, quality and options, click **Save as Recipe…** and enter a name, e.g. “Photo book 30 cm”. Later you load it from the **Recipe** menu with one click. The standard recipe uses the defaults and cannot be deleted. The destination folder is not part of the recipe, you choose it for each export.

---

## 9. Settings {#einstellungen}

**Photo_sort → Settings…** (`⌘,`)

- **Keyboard shortcuts** for stars, labels and tiers. Use the presets for *Lightroom / Bridge* and *Capture One* with one click. In the Capture One scheme the target collection is on **⇧B**.
- To assign a new key: click the shortcut and press the new key. Keys assigned twice are marked.
- **Automatic advance** after a rating.

### Appearance {#erscheinungsbild}
Under **General** you choose *Dark (recommended)*, *System* or *Light*. Photos are best judged against a neutral, dark background, so *Dark* is the default. Photo_sort respects the system options *Reduce motion*, *Reduce transparency* and *Increase contrast* from System Settings (Accessibility).

### Language {#sprache}
Photo_sort is available in English and German. Under **General ▸ Language** you choose *Same as Mac*, *Deutsch* or *English*. With *Same as Mac* the app follows the language of your Mac and uses English for any language other than German. A change applies after restarting the app; the button **Restart Now** appears for this. The names of the four tiers and names you have given yourself are not translated.

---

## 10. Keyboard shortcuts {#tastenkuerzel}

| Key | Function |
|---|---|
| `⌘1` / `⌘2` / `⌘3` | Import / Cull / Photo Book workspace |
| `⇧⌘O` / `⌘O` | Open session / open folder or card |
| `⇧⌘I` | Import |
| `⌘T` / `⌘W` | New tab / close tab |
| `⌥⌘S` / `⌥⌘I` | Show or hide sidebar / inspector |
| `⇥` | Show or hide both side panels |
| `G` / `E` / `C` / `N` | Grid / Loupe / Compare / Survey |
| `Space` / `Esc` | Open / close the Loupe |
| `J` | Info density of the thumbnails: Image Only, Standard, Detailed |
| `S` | Expand or collapse stacks (grid: variants; photo book: similar photos) |
| `F` / `I` | Filmstrip / info overlay (Loupe) |
| `Z`, `⌘+`, `⌘−`, `⌘0` | Zoom in the Loupe |
| `← →` | Browse |
| `⏎` | Compare: pin the candidate · Survey: use as selection |
| `⌥⏎` | Compare in a photo book collection: swap tiers |
| `⌫` | Survey: remove photo · Collection: remove reference |
| `1`–`5`, `0`, `X` | Stars, remove stars, reject |
| `6`–`9`, `L` | Color label (Lightroom/Bridge); in the Capture One scheme `-`, `*`, `+`, `B`, `P` |
| `B` (Capture One: `⇧B`) | add to or remove from the target collection |
| `⌥1`–`⌥4`, `⌥↑`, `⌥↓` | Tier in the photo book project |
| `⌘J` | move to *Selects* |
| `⌘⌫` | move to the trash |
| `⌘E` | Open in Landscape Post |
| `⇧⌘E` | Export selected photos |
| `⌘Z` / `⇧⌘Z` | undo / redo |
| `⌘,` | Settings |

Under **Settings** you change the keys for stars, color labels and the four tiers (`⌥1`–`⌥4`). All other keys are fixed.

---

## 11. Questions and problems {#faq}

**macOS does not let me open Photo_sort the first time.**
This happens with versions that have not been checked (notarized) by Apple. Only download the app from the page the developer has given you. Put it into the *Applications* folder and try to open it once. Then click **Open Anyway** next to Photo_sort in **System Settings ▸ Privacy & Security**.

**macOS asks whether Photo_sort may access a folder.**
This is normal, for example for *Desktop*, *Documents*, memory cards and network drives. Without permission the folder stays empty in Photo_sort. You can change this in **System Settings ▸ Privacy & Security ▸ Files & Folders**.

**“… is damaged and could not be loaded”**
A storage file of Photo_sort cannot be read. Your photos are not affected. The app keeps the old file as `NAME.defekt-DATE.json` in the same folder and starts with an empty one. Restore the file from your backup while Photo_sort is closed (see [Where is my data?](#daten)).

**A collection shows photos without a date when I open it for the first time.**
With very large collections the photos appear immediately and their data is loaded in the background. The next time, everything comes from the cache.

**“Source folder not reachable (drive disconnected?)”**
The photos are on a NAS or an external disk that is not connected at the moment. Connect the drive and open the collection again. The collection itself is not lost.

**“Source folder not found” when distributing**
The folder was renamed, moved or deleted outside Photo_sort, for example in the Finder. Add it again under its new name and remove the old one. Until then Photo_sort does not distribute again, so that no photos drop out of the project. If you rename folders in Photo_sort, the project follows by itself.

**Too many similar photos end up in Must Have.**
Check whether **Group similar subjects** is turned on (step *Details* or *Rules*). Series should be marked with 2★/4★, then Photo_sort recognizes them reliably.

**Too many or too few phone photos.**
Turn off the automatic share (step *Details* or section *Phone Photos*) and set the slider, see [Phone photos](#assistent-handyfotos).

**The period filter throws out my phone screenshots.**
Screenshots often have no capture date. Turn on **Keep photos without a capture date** (in expert mode **Keep photos without an EXIF date**). With the rule *Screenshots & receipts to Rest* they still end up in *Rest*.

**Where have the settings on the right gone?**
New projects start with the assistant. It fills the whole workspace. **Expert Mode** at the bottom left shows the right column, all answers are kept. To set this permanently, use **Create new projects with the assistant** under *Settings ▸ General*. A saved project shows the column again once it is created. If it is hidden, `⌥⌘I` helps.

**Why is my flower not recognized as a plant?**
The detection of macOS gets only about every second flower photo right, and even fewer buildings. Some flower photos count as insect, landscape or other. Change the theme with a right-click → **Theme**, see [Themes and their share](#themen).

**A slider shows “only N found”.**
There are fewer photos of this theme than the share needs. Lower the share, add folders or assign photos to the theme by hand.

**I deleted or moved something by accident.**
Press **⌘Z**. This also works for deleted projects and collections. Restore photos in the macOS Trash with Finder: open the Trash, right-click the photo, **Put Back**.

---

## 12. Where is my data? {#daten}

| What | Where |
|---|---|
| Stars and labels | XMP file next to the photo (`NAME.xmp`) – also readable by Lightroom, Bridge and Capture One |
| Collections and projects | `~/Library/Application Support/Photo_sort/collections.json` |
| Quick develop settings | `~/Library/Application Support/Photo_sort/quick_develop.json` |
| Variants from DxO PhotoLab and Luminar Neo | `~/Library/Application Support/Photo_sort/edit_variants.json` |
| Recipes for *Export Photos* | `~/Library/Application Support/Landscape Post/Export-Rezepte.json` (shared with Landscape Post) |
| Thumbnails | `~/Library/Caches/Photo_sort/thumbs`, about 500 MB at most – may be deleted, is rebuilt |
| Offline previews | `~/Library/Application Support/Photo_sort/Offline`, about 1 MB per photo of the projects with **Available offline** – not in Time Machine, rebuilt when the drive is connected |
| Caches (analysis, metadata) | `~/Library/Application Support/Photo_sort/*.plist` – may be deleted, are rebuilt |
| Import log and presets | `~/Library/Application Support/Landscape Post/` (shared with Landscape Post) |

**Backup:** Back up the folder `~/Library/Application Support/Photo_sort/` together with your photos, then collections and projects are backed up as well.
