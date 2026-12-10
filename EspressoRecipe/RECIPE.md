# Espresso "Dial-In" Reference (TRMNL Recipe Blueprint)

## Concept
A kitchen dashboard for espresso enthusiasts. When you open a new bag of beans, update a few simple custom fields, and the screen shows:
- Bean name + origin
- Roast date
- Dial-in recipe: `Dose | Yield | Time | Grind`
- Optional tasting notes

This blueprint is designed for a **Recipe** (Private Plugin -> Publish), with all required marketplace layout outputs.

## Required Layout Keys (Marketplace)
Required for recipe submission (all must be meaningful):
- `markup`
- `markup_half_horizontal`
- `markup_half_vertical`
- `markup_quadrant`

Optional:
- `markup_shared` (not needed for this custom-field version)

## TRMNL Style Directive Compliance
These layout snippets are aligned to framework-style directives:
- Root wrapper uses `layout` (`layout layout--col ...`) rather than Tailwind classes.
- Dimension directives use `h--full` and `w--full`.
- Hierarchy uses semantic text directives: `title`, `value`, `label`, `description`.
- No inline CSS and no manual `view--*` wrapper classes.

## Data Model (custom fields)
Use dedicated custom fields instead of JSON:
- `bean_name`
- `origin`
- `roast_date`
- `dose_g`
- `yield_g`
- `time_s`
- `grind_setting`
- `notes` (optional)

## Custom Fields (paste into plugin Custom Fields)

```yaml
- keyname: author_bio
  field_type: author_bio
  name: About this recipe
  description: "Espresso Dial-In Reference by YOUR_NAME. Add up to 2 categories in this field for recipe discoverability."

- keyname: bean_name
  field_type: string
  name: Bean name
  description: "Coffee name or label."
  optional: false
  default: "Ethiopia Guji Hambela"

- keyname: origin
  field_type: string
  name: Origin
  description: "Bean origin or region."
  optional: false
  default: "Ethiopia"

- keyname: roast_date
  field_type: date
  name: Roast date
  description: "Date roasted."
  optional: false

- keyname: dose_g
  field_type: number
  name: Dose (g)
  description: "Ground coffee in grams."
  optional: false
  default: 18

- keyname: yield_g
  field_type: number
  name: Yield (g)
  description: "Espresso output in grams."
  optional: false
  default: 36

- keyname: time_s
  field_type: number
  name: Shot time (s)
  description: "Target extraction time in seconds."
  optional: false
  default: 28

- keyname: grind_setting
  field_type: string
  name: Grind setting
  description: "Grinder setting (numeric or text)."
  optional: false
  default: "14"

- keyname: notes
  field_type: text
  name: Notes
  description: "Optional tasting notes or reminders."
  optional: true
  default: "Floral, peach, caramel"
```

## Setup Steps in TRMNL

1. Create a new **Private Plugin** named `Espresso Dial-In Reference`.
2. In strategy/type, choose **Static**.
3. Add the custom fields from this doc.
4. Use `trmnl.plugin_settings.custom_fields_values` scope for field values (the snippets already alias this to `cf`).
5. Paste each layout block into matching fields:
- `markup`
- `markup_half_horizontal`
- `markup_half_vertical`
- `markup_quadrant`
6. Keep a single root wrapper element using `layout` in each markup field.
7. Save plugin and preview each layout size.
8. Fill custom fields with your current bean and dial-in values.
9. Confirm all values render and that no field is unused.
10. Publish as recipe when ready.

## How to Update Beans (daily use)

1. Open plugin settings.
2. Update these fields: `bean_name`, `origin`, `roast_date`, `dose_g`, `yield_g`, `time_s`, `grind_setting`, and optional `notes`.
3. Save and refresh your TRMNL device.

## Publish Readiness Checklist

- [ ] Title <= 50 chars and starts uppercase.
- [ ] Icon configured.
- [ ] `author_bio` present with category mapping.
- [ ] All 4 required layout markup keys filled with meaningful content.
- [ ] Uses TRMNL framework directives (`layout`, `h--full`, `w--full`, `title/value/label/description`).
- [ ] No manual `view--*` classes and no inline styles.
- [ ] All custom fields are actively used in layout output.
- [ ] Content is family-friendly and moderation-safe.

## Optional Enhancements

- Add `brew_temp_c` and `pressure_bar` number fields.
- Add `dial_in_version` string field for tracking tweaks.
- Add `decaf_profile_enabled` boolean and conditional fields for a second profile.
