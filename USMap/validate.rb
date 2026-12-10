# Run with the trmnl/trmnlp image's Ruby/Liquid runtime (see RECIPE.md).
require 'liquid'
require 'securerandom'
module RandomFilter
  def append_random(value); "#{value}#{SecureRandom.hex(4)}"; end
end
Liquid::Template.register_filter(RandomFilter)
class SharedMapFileSystem
  def read_template_file(name, *)
    raise "unexpected partial: #{name}" unless name == 'us_map'
    File.read(File.join(__dir__, 'src/shared.liquid')).sub(/\A\{% template us_map %\}\s*/, '').sub(/\s*\{% endtemplate %\}\s*\z/, '')
  end
end
Liquid::Template.file_system = SharedMapFileSystem.new
files = Dir[File.join(__dir__, 'src', '*.liquid')].reject { |file| file.end_with?('/shared.liquid') }
codes = %w[al ak az ar ca co ct de fl ga hi id il in ia ks ky la me md ma mi mn ms mo mt ne nv nh nj nm ny nc nd oh ok or pa ri sc sd tn tx ut vt va wa wv wi wy]
cases = [
  [nil, []],
  [[], []],
  [['ca', 'ny', 'tx', 'ak', 'hi'], %w[ca ny tx ak hi]],
  [%w[ca nv az ut], %w[ca nv az ut]],
  [%w[ny nj ct ri ma vt nh me pa de md], %w[ny nj ct ri ma vt nh me pa de md]],
  [['ca', 'ca', 'dc', 'pr', 'XX', ''], %w[ca]],
  [[' CA ', 'Ny', ' tx '], %w[ca ny tx]],
  [['Alabama: _al', 'Alaska: _ak', 'Arizona: _az', 'Connecticut: _ct', 'Delaware: _de', 'New York: _ny', 'North Carolina: _nc', 'Wyoming: _wy'], %w[al ak az ct de ny nc wy]],
  ['ca, ny:red, tx', %w[ca tx]], # Colon entries use the value, so "red" is invalid.
  [codes, codes]
]
cases.each do |input, expected_codes|
  count = expected_codes.size
  files.each do |file|
    template = Liquid::Template.parse(File.read(file), error_mode: :strict)
    html = template.render!({'trmnl'=>{'plugin_settings'=>{'custom_fields_values'=>{'visited'=>input}}}})
    raise "count #{file}: #{input.inspect} expected #{count}, got #{html[-300..]}" unless html.include?("#{count} / 50")
    raise "layout #{file}" unless html.scan(/class="layout /).size == 1
    raise "unsafe #{file}" if html.match?(/style=|<script|Liquid error/)
    if file.end_with?('/quadrant.liquid')
      tiles = html.scan(/<g data-tile="([a-z]{2})">(.*?)<\/g>/m)
      raise 'tile codes' unless tiles.map(&:first).sort == codes.sort
      tiles.each do |code, body|
        selected = expected_codes.include?(code)
        rect = body[/<rect\b[^>]*>/]
        text = body[/<text\b[^>]*>.*?<\/text>/m]
        raise "tile fill: #{code}" unless rect.include?(selected ? 'fill="#000"' : 'fill="#fff"')
        raise "tile contrast: #{code}" unless text.include?(selected ? 'fill="#fff"' : 'fill="#000"')
        raise "tile label: #{code}" unless text.include?(">#{code.upcase}</text>")
      end
      positions = tiles.map { |_, body| body[/<rect x="([^\"]+)" y="([^\"]+)"/, 0] }
      raise 'overlapping tiles' unless positions.uniq.size == 50
    end
    if html.include?('data-state=')
      raise 'missing paths' unless html.scan(/<path data-state=/).size == 50
      raise 'invalid DC selector' if html.include?('[data-state="dc"]')
      fills = html.scan(/data-state-fill="([a-z]{2})" fill="(#[0-9a-f]+)"/).to_h
      raise 'missing state fills' unless fills.keys.sort == codes.sort
      fills.each do |code, fill|
        raise "state fill: #{code}" unless fill == (expected_codes.include?(code) ? '#000' : '#fff')
      end
      seams = html.scan(/data-state-seam="([a-z]{2})"/).flatten
      outlines = html.scan(/data-state-outline="([a-z]{2})"/).flatten
      raise 'visited separators' unless seams.sort == expected_codes.sort
      raise 'unvisited outlines' unless outlines.sort == (codes - expected_codes).sort
      definitions = html.scan(/<path data-state="[a-z]{2}" id="([^"]+)"/).flatten
      references = html.scan(/<use href="#([^"]+)"/).flatten
      raise 'missing SVG reference' unless references.all? { |reference| definitions.include?(reference) }
      raise 'duplicate SVG IDs' unless definitions.uniq.size == 50
      layers = html.scan(/data-map-layer="([^"]+)"/).flatten
      raise 'border layer order' unless layers == %w[fills visited-separators unvisited-outlines]
    end
  end
end
# Independent renders use different roots, including within one mashup document.
t = Liquid::Template.parse(File.read(files.find { |f| f.end_with?('/full.liquid') }))
a = t.render!({}); b = t.render!({})
raise 'root collision' if a[/id="([^"]+)"/, 1] == b[/id="([^"]+)"/, 1]
raise 'SVG ID collision' unless (a.scan(/id="([^"]+)"/).flatten & b.scan(/id="([^"]+)"/).flatten).empty?
puts 'PASS: all four views; empty, state-code, TRMNL label/value, duplicate, invalid, and all-50 inputs; scoped roots.'

expected = File.read(File.join(__dir__, 'assets/us-states.svg')).scan(/<path data-state="([a-z]{2})" d="([^"]+)"/).to_h
['src/shared.liquid', '../USMapPicker/public/index.html'].each do |file|
  path = File.expand_path(file, __dir__)
  next unless File.exist?(path) # Standalone plugin mounts do not include the picker.
  actual = File.read(path).scan(/<path (?:data-state|id)="([a-z]{2})"[^>]*?\sd="([^"]+)"/).to_h
  raise "geometry mismatch: #{file}" unless actual == expected && actual.size == 50
end
puts 'PASS: embedded map geometry matches the 50-state asset.'
