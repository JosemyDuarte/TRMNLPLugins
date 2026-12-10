# US States Visited

A static TRMNL Framework 3.1 plugin adapted from WorldMap. The full view shows a
US map; half-horizontal pairs the map with a count; half-vertical stacks the map above a compact
count and percentage. The quadrant uses a labeled, equal-size tile for each
state, with black tiles for visited states and the total in the title bar.
Its tile positions approximate geography; Alaska and Hawaii are detached.

## Select visited states

In the plugin settings, choose every visited state in **States Visited**. The
field is a multi-select; use Command-click on macOS or Ctrl-click on Windows
and Linux to select or deselect multiple entries. The map counts selected
states out of 50. DC and US territories are excluded. An empty selection shows
a blank map and a zero-state summary.

`USMapPicker/` remains available as a standalone visual reference for exploring
the map, but the plugin settings dropdown is the source of the selection.

## SVG source and attribution

[Blank US Map (states only)](https://commons.wikimedia.org/wiki/File:Blank_US_Map_(states_only).svg)
by Heitordp and Wikimedia Commons contributors, released under
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
Downloaded September 29, 2026 from:
https://upload.wikimedia.org/wikipedia/commons/1/1a/Blank_US_Map_%28states_only%29.svg

`assets/us-states.source.svg` preserves the original download. The current
source identifies states with two-letter **classes**, despite the source page's
older description of IDs. `assets/us-states.svg` is the adapted geometry:
50 state paths, a responsive viewBox, original state titles, no DC marker,
no source CSS or separate border overlay. Alaska is shown at 42% of the
contiguous-US scale and Hawaii is repositioned; see the original SVG comments
for omitted islands and projection details.

The adapted SVG is shared by all plugin views through `src/shared.liquid`; the
companion picker keeps its own copy. Rendering needs no external map fetch or
JavaScript. Keep those copies in sync when editing geometry. The plugin defines
each state once and renders it with scoped SVG references. Separate fill,
visited-separator, and unvisited-outline passes give neighboring visited states
white seams while retaining black exterior outlines. Visited coastlines also
have a fine white inner stripe. SVG presentation attributes provide the borders.

## Preview and publish

```sh
./scripts/preview.sh USMap
./scripts/push.sh USMap
```

Inspect all OG and X previews in `USMap/previews/`. `src/settings.yml` targets
existing TRMNL plugin **490840**, **US States Visited**, created by the owner.
The first sync is pending local authentication (`./scripts/login.sh`). Pull the
remote settings into a temporary plugin directory before the first push, preserve
our layouts and visited-state custom field, and merge any platform metadata.
Never copy WorldMap's id here. The companion picker is hosted separately.

Run input validation with the same Liquid runtime as trmnlp:

```sh
docker run --rm --entrypoint ruby -v "$PWD/USMap:/plugin:ro" trmnl/trmnlp /plugin/validate.rb
```

Validation on September 29, 2026: all four views rendered and visually inspected
at 800×480 and 1040×780; Liquid edge cases passed; picker click/color/import/search/
keyboard/erase/clear checked in-browser. The plugin setting now returns an array of
state codes, which each view validates against the 50-state allowlist. The installed trmnlp renderer sometimes
captures an incorrect height immediately after resizing its Firefox window.
Requesting each PNG twice at the same device size produced correctly sized
previews without changing the layouts or shared preview script.
