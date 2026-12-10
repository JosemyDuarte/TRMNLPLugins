# US States Visited picker

Open `public/index.html` directly or serve this directory's `public/` folder.
Select any of the 50 states on the map, or search by name and press Enter / Add. Then select those states in USMap's **States Visited** multi-select setting. Alaska and Hawaii are insets;
DC and territories are excluded. Selections stay in this browser tab; copy the
string to save it before closing or reloading.

The picker mirrors WorldMapPicker: black by default, optional paint colors,
eraser, clear, load an existing string, hover names, and a live count. State
shapes also support keyboard focus and Enter/Space. The search list makes tiny
states easier to find. It is a visual reference; the plugin stores selections
through its settings dropdown.

For static hosting, the upload/build output directory is **USMapPicker/public**.
No build or backend is needed. No hosted URL is configured until deployed.

Map geometry and attribution: see [USMap/RECIPE.md](../USMap/RECIPE.md).
All three plugin map views and this picker embed `USMap/assets/us-states.svg` geometry.
