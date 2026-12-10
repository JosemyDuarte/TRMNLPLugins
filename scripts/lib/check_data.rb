# frozen_string_literal: true

# Data-first gate: verifies that every variable path the plugin's views read
# exists in the data the views actually render with.
#
# Runs inside the trmnl/trmnlp image (see scripts/check-data.sh), so it uses
# trmnlp's own data pipeline (source data + .trmnlp.yml overrides + transform)
# and TRMNL's own Liquid environment to parse the templates.
#
# Usage (inside the container):
#   ruby check_data.rb [--payload FILE] [--shape]
#     --payload FILE  check against FILE (JSON or YAML, relative to the plugin
#                     dir) as the plugin's source data instead of the
#                     .trmnlp.yml mock; only the mock's `trmnl:` block is kept.
#     --shape         print the inferred data shape and exit.

$LOAD_PATH.unshift('/app/lib')
require 'trmnlp'
require 'json'
require 'yaml'

module CheckData
  VIEWS = %w[full half_horizontal half_vertical quadrant].freeze
  EACH = :each
  # Liquid's built-in commands on arrays/strings/hashes.
  COMMANDS = %w[size first last].freeze
  # Platform globals TRMNL always provides; the local mock need not contain them.
  PLATFORM_ROOTS = %w[user device system state].freeze

  Ref = Struct.new(:expr, :path, :view)

  # Walks one parsed template and records every data path it reads.
  class Walker
    attr_reader :refs

    def initialize(view)
      @view = view
      @refs = []
      @assigns = {} # name => path (alias of a data path) or :local
    end

    def walk(node, scope = {})
      case node
      when Liquid::For, Liquid::TableRow
        walk_loop(node, scope)
      when Liquid::Assign
        walk(node.from, scope)
        @assigns[node.to] = alias_path(node.from, scope)
      when Liquid::Capture
        children(node).each { |c| walk(c, scope) }
        @assigns[node.instance_variable_get(:@to)] = :local
      when Liquid::Increment, Liquid::Decrement
        @assigns[node.instance_variable_get(:@variable_name) || node.instance_variable_get(:@variable)] = :local
      when Liquid::VariableLookup
        record(node, scope)
      when TRMNL::Liquid::TemplateTag
        nil # raw partial body; not parsed until rendered
      else
        children(node).each { |c| walk(c, scope) }
      end
    end

    private

    def children(node)
      return [] if node.nil? || node.is_a?(String) || node.is_a?(Numeric) || node.is_a?(Symbol)

      Liquid::ParseTreeVisitor.for(node).send(:children).compact
    rescue StandardError
      []
    end

    def walk_loop(node, scope)
      collection = node.collection_name
      [collection, node.instance_variable_get(:@limit), node.instance_variable_get(:@from)].each { |c| walk(c, scope) }
      base = collection.is_a?(Liquid::VariableLookup) ? resolve(collection, scope) : :local
      inner = scope.merge(node.variable_name => (base == :local || base.nil? ? :local : base + [EACH]),
                          'forloop' => :local, 'tablerowloop' => :local)
      node.nodelist.each { |c| walk(c, inner) }
    end

    # `assign x = a.b` (no filters) aliases a data path; anything computed is local.
    def alias_path(variable, scope)
      name = variable.name
      return :local unless name.is_a?(Liquid::VariableLookup) && variable.filters.empty?

      resolve(name, scope) || :local
    end

    def record(lookup, scope)
      lookup.lookups.each { |l| walk(l, scope) if l.is_a?(Liquid::VariableLookup) }
      path = resolve(lookup, scope)
      return if path.nil? || path == :local

      @refs << Ref.new(render(lookup), path, @view)
    end

    # Absolute data path for a lookup, :local for template-made variables,
    # nil when it can't be resolved statically (dynamic keys).
    def resolve(lookup, scope)
      root = lookup.name
      return nil unless root.is_a?(String)

      base =
        if scope.key?(root) then scope[root]
        elsif @assigns.key?(root) then @assigns[root]
        else [root]
        end
      return :local if base == :local

      path = base.dup
      lookup.lookups.each do |seg|
        case seg
        when Integer then path << EACH
        when String then path << (COMMANDS.include?(seg) ? seg.to_sym : seg)
        else return path # dynamic key: check the prefix only
        end
      end
      path
    end

    def render(lookup)
      ([lookup.name] + lookup.lookups.map { |l| l.is_a?(Liquid::VariableLookup) ? '[…]' : l }).join('.')
    end
  end

  module_function

  def present?(data, path)
    return true if path.empty?

    seg, *rest = path
    case seg
    when EACH
      return false unless data.is_a?(Array)
      return true if data.empty? && rest.empty?

      data.any? { |el| present?(el, rest) }
    when :size then true
    when :first, :last
      data.is_a?(Array) ? data.any? { |el| present?(el, rest) } : present?(data, [seg.to_s] + rest)
    else
      data.is_a?(Hash) && data.key?(seg) && present?(data[seg], rest)
    end
  end

  def custom_field_keys(config)
    Array(config.plugin.settings['custom_fields']).filter_map { |f| f['keyname'] }
  end

  def platform_global?(path, field_keys)
    return false unless path.first == 'trmnl'
    return field_keys.include?(path[4]) if path[1..3] == %w[plugin_settings custom_fields_values] && path[4]

    PLATFORM_ROOTS.include?(path[1]) || path[1] == 'plugin_settings'
  end

  def label(path) = path.map { |s| s == EACH ? '[]' : s.to_s }.join('.').gsub('.[]', '[]')

  def shape(value, indent = 0, out = [])
    pad = '  ' * indent
    case value
    when Hash
      value.each do |k, v|
        if v.is_a?(Hash) || (v.is_a?(Array) && v.first.is_a?(Hash))
          out << "#{pad}#{k}: #{v.is_a?(Array) ? "array[#{v.size}] of object" : 'object'}"
          shape(v.is_a?(Array) ? merge_items(v) : v, indent + 1, out)
        else
          out << "#{pad}#{k}: #{describe(v)}"
        end
      end
    end
    out
  end

  def merge_items(items) = items.grep(Hash).reduce({}) { |acc, h| acc.merge(h) { |_, a, b| a.nil? ? b : a } }

  def describe(v)
    case v
    when Array then "array[#{v.size}] of #{v.first.class.name.downcase}#{v.first.nil? ? '' : " (e.g. #{v.first.inspect[0, 40]})"}"
    when nil then 'null'
    else "#{v.class.name.downcase} (e.g. #{v.inspect[0, 50]})"
    end
  end

  def load_payload(file)
    text = File.read(File.join('/plugin', file))
    file.end_with?('.json') ? JSON.parse(text) : YAML.safe_load(text, aliases: true)
  end

  def run(argv)
    payload_file = argv[argv.index('--payload') + 1] if argv.include?('--payload')
    ctx = TRMNLP::Context.new('/plugin', **(payload_file ? { source_data: load_payload(payload_file) } : {}))
    if payload_file
      # Check the payload alone: keep only the mock's trmnl block as an override.
      project = ctx.config.project
      overrides = project.user_data_overrides.slice('trmnl')
      project.define_singleton_method(:user_data_overrides) { overrides }
    end
    assembler = ctx.send(:user_data_assembler)
    data = assembler.call
    source = payload_file || '.trmnlp.yml (+ static/polled data, transform)'

    # Webhook plugins: TRMNL runs the transform when the webhook is POSTed, not
    # at render time, so emulate that post with the mock (or payload) body.
    pipeline = ctx.send(:transform_pipeline)
    if ctx.config.plugin.webhook? && pipeline.configured?
      body = payload_file ? load_payload(payload_file) : ctx.config.project.user_data_overrides.except('trmnl')
      transformed = assembler.transform_webhook_post(body)
      if pipeline.error
        warn "✗ src/transform failed on the #{payload_file || 'mock'} body: #{pipeline.error}"
        return false
      end
      data = transformed.except('trmnl').merge('trmnl' => data['trmnl'])
      source += ' → webhook transform'
    end

    if argv.include?('--shape')
      puts "Data shape the views render with (source: #{source}):"
      puts shape(data.except('trmnl'))
      puts "trmnl.plugin_settings: #{data.dig('trmnl', 'plugin_settings')&.keys&.join(', ')}"
      return true
    end

    env = TRMNL::Liquid.new
    shared = File.exist?('/plugin/src/shared.liquid') ? File.read('/plugin/src/shared.liquid') : ''
    refs = []
    VIEWS.each do |view|
      file = "/plugin/src/#{view}.liquid"
      next warn("✗ src/#{view}.liquid is missing") unless File.exist?(file)

      template = Liquid::Template.parse(shared + File.read(file), environment: env)
      walker = Walker.new(view)
      walker.walk(template.root)
      refs.concat(walker.refs)
    rescue Liquid::SyntaxError => e
      warn "✗ src/#{view}.liquid: #{e.message}"
      return false
    end

    field_keys = custom_field_keys(ctx.config)
    missing = {}
    platform = {}
    ok = {}
    refs.each do |ref|
      key = label(ref.path)
      bucket = if present?(data, ref.path) then ok
               elsif platform_global?(ref.path, field_keys) then platform
               else missing
               end
      (bucket[key] ||= []) << ref.view
    end

    used_roots = refs.map { |r| r.path.first }.uniq
    unused = data.keys - used_roots - ['trmnl']

    puts "Data source: #{source}"
    puts "✓ #{ok.size} data path(s) resolve" unless ok.empty?
    platform.each { |k, v| puts "· #{k} (platform-provided on TRMNL; not in local data) — #{v.uniq.join(', ')}" }
    missing.each { |k, v| puts "✗ #{k} — read by #{v.uniq.join(', ')} but missing from the data" }
    puts "· unused top-level keys: #{unused.join(', ')}" unless unused.empty?
    if missing.empty?
      puts 'Data-first gate passed.'
      true
    else
      puts "Data-first gate FAILED: #{missing.size} path(s) the views read are not in the data."
      puts 'Fix the variable names in the views, or make the mock/payload match the real data shape.'
      false
    end
  end
end

exit(CheckData.run(ARGV) ? 0 : 1)
