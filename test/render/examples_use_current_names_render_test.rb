# frozen_string_literal: true

require "render_test_helper"
%w[button badge alert banner toaster indicator timeline].each { |name| load_component name, "#{name}_component.rb.tt" }

# People copy our examples, so each one must be a call its component accepts.
class ExamplesUseCurrentNamesRenderTest < ViewComponent::TestCase
  ROOT = File.expand_path("../..", __dir__)
  EXAMPLES = Dir[File.join(ROOT, "{README.md,docs/*.md,docs/components/*.md,lib/**/*.{rb,erb,md,tt}}")]

  CALLS = {
    /\bui[ (]+:button\b|\bUI::ButtonComponent\.new\b/ => ->(**options) { UI::ButtonComponent.new(**options) },
    /\bui[ (]+:badge\b|\bUI::BadgeComponent\.new\b/ => ->(**options) { UI::BadgeComponent.new(**options) },
    /\bui[ (]+:alert\b|\bUI::AlertComponent\.new\b/ => ->(**options) { UI::AlertComponent.new(**options) },
    /\bui[ (]+:banner\b|\bUI::BannerComponent\.new\b/ => ->(**options) { UI::BannerComponent.new(**options) },
    /\bui[ (]+:indicator\b|\bUI::IndicatorComponent\.new\b/ => ->(**options) { UI::IndicatorComponent.new(**options) },
    /\bwith_toast\b|\btoaster:add["']/ => ->(**options) { UI::ToasterComponent::ToastComponent.new(message: "x", **options) }
  }.freeze
  TIMELINE_ITEM = ->(**options) { UI::TimelineComponent::ItemComponent.new(title: "x", **options) }

  # Many components have `with_item`, so only the ones inside a timeline's block count.
  TIMELINE_BLOCK = /(?:\bui[ (]+:timeline\b|\bUI::TimelineComponent\.new\b)[^|\n]*\|(\w+)\|/

  # A call goes on to the next line after one of these endings, and stops where another call starts.
  REST = /\A(?:[^\n]*(?:[,{(:]|=>)[ \t]*\n)*[^\n]*/
  NEXT_CALL = /%>|\bui[ (]+:|\bUI::\w+\.new\b/
  OPTION = /\b(variant|tone|severity)["']?(?::|\s*=>)\s*[:"'](\w+)/

  # docs/customization.md shows how an app adds these two tones itself.
  APP_TONES = %w[brand accent].freeze

  def options_after(call, source)
    source.to_enum(:scan, call).map do
      $~.post_match[REST].split(NEXT_CALL).first.to_s.scan(OPTION).to_h { |name, value| [name.to_sym, value.to_sym] }
    end
  end

  def timeline_items(source)
    source.to_enum(:scan, TIMELINE_BLOCK).flat_map do
      item, block = $~[1], $~.post_match
      options_after(/\b#{item}\.with_item\b/, block.split(/\|#{item}\|/).first.to_s)
    end
  end

  def problem(component, options)
    return if APP_TONES.include?(options[:tone].to_s)

    component.call(**options)
    nil
  rescue ArgumentError => e
    e.message
  end

  def problems_in(source)
    calls = CALLS.flat_map { |call, component| options_after(call, source).map { |options| [component, options] } }
    calls += timeline_items(source).map { |options| [TIMELINE_ITEM, options] }
    calls.filter_map { |component, options| problem(component, options) }
  end

  def test_the_examples_are_ones_their_components_accept
    problems = EXAMPLES.flat_map { |path| problems_in(File.read(path)).map { |problem| "#{path.delete_prefix("#{ROOT}/")}: #{problem}" } }

    assert_empty problems, problems.join("\n")
  end

  def test_there_are_examples_of_each_to_check
    CALLS.each_key { |call| assert(EXAMPLES.any? { |path| File.read(path).match?(call) }, "no example matches #{call.inspect}") }
    assert(EXAMPLES.any? { |path| timeline_items(File.read(path)).any? }, "no example of a timeline item")
  end

  {
    "on the next line of the call" => %(<%= ui :banner, "Not saved",\n      variant: :destructive %>),
    "on the line after its option" => %(<%= ui :banner, "Not saved", variant:\n      :destructive %>),
    "after a hash rocket" => %(<%= ui(:banner, "Not saved", :variant => "destructive") %>),
    "after another call on its line" => %(<%= ui :alert, title: "x" %><%= render UI::BannerComponent.new("x", variant: :destructive) %>)
  }.each do |place, example|
    define_method("test_an_old_name_is_found_#{place.tr(" ", "_")}") do
      assert_equal ["banner: use variant: :danger instead of variant: :destructive"], problems_in(example)
    end
  end

  def test_an_old_name_is_found_in_the_event_a_script_sends
    ['"', "'"].each do |quote|
      event = %(new CustomEvent("toaster:add", {\n  detail: { message: "Done", variant: "success" }\n})).tr('"', quote)

      assert_equal ["toaster: use severity: :success instead of variant: :success"], problems_in(event)
    end
  end

  def test_an_old_name_is_found_in_a_timeline_whatever_its_block_calls_it
    assert_equal ["timeline: use variant: :danger instead of variant: :destructive"],
      problems_in(%(<%= ui :timeline do |events| %>\n<% events.with_item(title: "x", variant: :destructive) %>))
  end

  def test_an_item_of_another_component_is_not_taken_for_a_timelines
    assert_empty problems_in(%(<%= ui :timeline do |t| %>\n<% end %>\n<%= ui :tree do |t| %>\n<% t.with_item("x", variant: :leaf) %>))
  end
end
