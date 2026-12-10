// Shrinks the Reminders payload before it is stored and rendered.
// The companion app sends every reminder with full notes, which can exceed
// TRMNL's request limit (100kb). TRMNL also limits the *stored* result: 5kb on
// the free plan. So after dropping unused fields we trim to a size budget:
// shorten notes, then keep only the reminders the screen can actually show
// (the oldest overdue, those around today, the nearest upcoming).
const BUDGET = 4600; // bytes of JSON, leaving headroom under the 5kb limit
const NOTE_CAPS = [300, 120, 60, 0];
const BUCKET_SIZES = [40, 25, 15, 10, 6, 3];
const MAX_TITLE = 100;
const NEAR_MS = 12 * 3600 * 1000; // around "now"; the user's timezone is unknown here

function slim(item, noteCap) {
  const out = {
    title: String(item.title || '').slice(0, MAX_TITLE),
    notes: String(item.notes || '').slice(0, noteCap),
    priority: item.priority || 0,
    list_name: item.list_name || ''
  };
  if (item.due_date) out.due_date = item.due_date;
  return out;
}

const byDue = (a, b) => Date.parse(a.due_date) - Date.parse(b.due_date);

function select(list, size, now) {
  const dated = list.filter((i) => i.due_date && !isNaN(Date.parse(i.due_date))).sort(byDue);
  const undated = list.filter((i) => !i.due_date || isNaN(Date.parse(i.due_date)));
  const overdue = dated.filter((i) => Date.parse(i.due_date) < now - NEAR_MS);
  const near = dated.filter((i) => Math.abs(Date.parse(i.due_date) - now) <= NEAR_MS);
  const upcoming = dated.filter((i) => Date.parse(i.due_date) > now + NEAR_MS);
  return [
    ...overdue.slice(0, size),
    ...near.slice(0, size * 2),
    ...undated.slice(0, Math.max(size, 3)),
    ...upcoming.slice(0, size)
  ];
}

function shrink(list, now) {
  let last = [];
  for (const size of BUCKET_SIZES) {
    for (const cap of NOTE_CAPS) {
      last = select(list, size, now).map((i) => slim(i, cap));
      if (Buffer.byteLength(JSON.stringify(last)) <= BUDGET) return last;
    }
  }
  return last;
}

async function run(input) {
  const wrapped = input && input.merge_variables && Array.isArray(input.merge_variables.reminders);
  const list = wrapped ? input.merge_variables.reminders : (input && input.reminders) || [];
  const reminders = shrink(list, Date.now());
  return wrapped ? { merge_variables: { reminders } } : { reminders };
}
