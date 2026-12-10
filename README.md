# TRMNL Plugins

Plugins for the [TRMNL](https://trmnl.com) e-ink display, built with TRMNL Framework 3.4, plus the
tooling and the Claude Code skill used to build them. Each plugin has four layouts (full, half
horizontal, half vertical, quadrant) that work on both TRMNL OG and TRMNL X.

- [Plugins](#plugins)
- [How it works](#how-it-works)
- [Run it yourself](#run-it-yourself)
- [Building with the Claude Code skill](#building-with-the-claude-code-skill)
- [Licence](#licence)

## Plugins

| Plugin | Folder | Data | What it shows | On TRMNL |
|---|---|---|---|---|
| [Apple Reminders Companion](#apple-reminders-companion) | [`Reminders/`](Reminders/) | Webhook | Overdue, today and upcoming reminders, sent by the TRMNL Companion iOS app or your own Apple Shortcut. | [View](https://trmnl.com/recipes/336201) |
| [Today Agenda](#today-agenda) | [`TodayAgenda/`](TodayAgenda/) | Plugin Merge | Apple Calendar and Apple Reminders together: what is left today, then the next two days. | Not published |
| [Visited Countries](#visited-countries) | [`WorldMap/`](WorldMap/) | Static | A world map that fills in the countries you have visited. Build the list with the [country picker](https://worldmap-picker.pages.dev). | [View](https://trmnl.com/recipes/345771) |
| [US States Visited](#us-states-visited) | [`USMap/`](USMap/) | Static | A US map and a count of the states you have visited. | [View](https://trmnl.com/recipes/490840) |
| [Progress Bar Calendar](#progress-bar-calendar) | [`TimeLeft/`](TimeLeft/) | Static | How much of the day, week, month and year is gone. | [View](https://trmnl.com/recipes/343035) |
| [Pregnancy Tracker](#pregnancy-tracker) | [`Pregnancy/`](Pregnancy/) | Polling | Week, trimester, days to go and baby size, from a small hosted feed. | [View](https://trmnl.com/recipes/249841) |
| [Coffee Recipe](#coffee-recipe) | [`EspressoRecipe/`](EspressoRecipe/) | Static | A card with your current beans and espresso recipe. | [View](https://trmnl.com/recipes/252053) |
| [TraktWastedTime](#traktwastedtime) | [`TraktWastedTime/`](TraktWastedTime/) | Polling (OAuth) | How much time you have spent watching, from your Trakt history. Work in progress. | [View](https://trmnl.com/recipes/252905) |

Each render below is the full view with made-up data. TRMNL OG is 800x480 in 1-bit and TRMNL X is
1872x1404 in 4-bit. Half and quadrant renders are in each plugin's `previews/` folder.

### Apple Reminders Companion

[View on TRMNL](https://trmnl.com/recipes/336201)

| TRMNL OG | TRMNL X |
|---|---|
| ![Apple Reminders Companion full view on TRMNL OG](Reminders/previews/full_og.png) | ![Apple Reminders Companion full view on TRMNL X](Reminders/previews/full_x.png) |

### Today Agenda

| TRMNL OG | TRMNL X |
|---|---|
| ![Today Agenda full view on TRMNL OG](TodayAgenda/previews/full_og.png) | ![Today Agenda full view on TRMNL X](TodayAgenda/previews/full_x.png) |

### Visited Countries

[View on TRMNL](https://trmnl.com/recipes/345771)

| TRMNL OG | TRMNL X |
|---|---|
| ![Visited Countries full view on TRMNL OG](WorldMap/previews/full_og.png) | ![Visited Countries full view on TRMNL X](WorldMap/previews/full_x.png) |

### US States Visited

[View on TRMNL](https://trmnl.com/recipes/490840)

| TRMNL OG | TRMNL X |
|---|---|
| ![US States Visited full view on TRMNL OG](USMap/previews/full_og.png) | ![US States Visited full view on TRMNL X](USMap/previews/full_x.png) |

### Progress Bar Calendar

[View on TRMNL](https://trmnl.com/recipes/343035)

| TRMNL OG | TRMNL X |
|---|---|
| ![Progress Bar Calendar full view on TRMNL OG](TimeLeft/previews/full_og.png) | ![Progress Bar Calendar full view on TRMNL X](TimeLeft/previews/full_x.png) |

### Pregnancy Tracker

[View on TRMNL](https://trmnl.com/recipes/249841)

| TRMNL OG | TRMNL X |
|---|---|
| ![Pregnancy Tracker full view on TRMNL OG](Pregnancy/previews/full_og.png) | ![Pregnancy Tracker full view on TRMNL X](Pregnancy/previews/full_x.png) |

### Coffee Recipe

[View on TRMNL](https://trmnl.com/recipes/252053)

| TRMNL OG | TRMNL X |
|---|---|
| ![Coffee Recipe full view on TRMNL OG](EspressoRecipe/previews/full_og.png) | ![Coffee Recipe full view on TRMNL X](EspressoRecipe/previews/full_x.png) |

### TraktWastedTime

[View on TRMNL](https://trmnl.com/recipes/252905)

| TRMNL OG | TRMNL X |
|---|---|
| ![TraktWastedTime full view on TRMNL OG](TraktWastedTime/previews/full_og.png) | ![TraktWastedTime full view on TRMNL X](TraktWastedTime/previews/full_x.png) |

Two companion web pages help with the map settings: [`WorldMapPicker/`](WorldMapPicker/) and
[`USMapPicker/`](USMapPicker/). Click the places you have visited and copy the list.

## How it works

A TRMNL device shows a screen that TRMNL renders from [Liquid](https://shopify.github.io/liquid/)
templates and your plugin's data. Each folder here is one plugin:

```
{Plugin}/
├── src/            the four .liquid views and settings.yml (what gets uploaded)
├── .trmnlp.yml     made-up data for local previews (never uploaded)
├── LAYOUT_PLAN.md  what each view shows and why
└── previews/       rendered screenshots
```

The data column above says where a plugin gets its content:

- **Static:** only the settings you type into TRMNL.
- **Polling:** TRMNL fetches a URL on a schedule.
- **Webhook:** an app or script sends data to TRMNL.
- **Plugin Merge:** combines the data of other plugins on your account.

[`trmnlp`](https://github.com/usetrmnl/trmnlp), TRMNL's own preview tool, renders and uploads the
plugins. On every pull request, GitHub Actions lints the changed plugins, checks that each variable
the views read exists in the data, and renders screenshots.

## Run it yourself

You need Docker. Clone the repo, then render any plugin:

```bash
./scripts/preview.sh Reminders
```

## Building with the Claude Code skill

[`.claude/skills/trmnl-layout/`](.claude/skills/trmnl-layout/SKILL.md) is a
[Claude Code](https://claude.com/claude-code) skill for writing TRMNL layouts. Open this repo in
Claude Code and ask for a plugin, for example "make a TRMNL plugin that shows my bin collection
days". The skill loads on its own and takes these steps:

1. Reads the local Framework 3.4 reference in [`KnowledgeBase/`](KnowledgeBase/INDEX.md).
2. Gets the real shape of the data before writing any markup.
3. Plans how the space is split in each of the four views.
4. Writes the views and mock data.
5. Renders them, looks at the screenshots and fixes what is wrong, until all views read well.

Two of those steps are enforced by scripts, so you can run them without Claude too:

| Script | What it does |
|---|---|
| `scripts/preview.sh <Plugin>` | Renders all four views for OG and X |
| `scripts/check-data.sh <Plugin>` | Fails if a view reads a variable the data lacks |
| `scripts/plan.sh <Plugin> --check` | Fails if the layout plan is unfinished |
| `scripts/lint.sh <Plugin>` | Runs trmnlp's best-practice checks |
| `scripts/push.sh <Plugin>` | Uploads the plugin to TRMNL |

[AGENTS.md](AGENTS.md) has the full conventions.

## Licence

The code is [MIT](LICENSE). The maps and the copied TRMNL guides keep their own licences, listed in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). This project is not affiliated with TRMNL.
