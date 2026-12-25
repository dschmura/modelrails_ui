# frozen_string_literal: true

require "render_test_helper"
load_component "input", "input_component.rb.tt"
load_component "label", "label_component.rb.tt"
load_component "autocomplete", "autocomplete_component.rb.tt"

class AutocompleteRenderTest < ViewComponent::TestCase
  def render_field(**opts)
    render_inline(UI::AutocompleteComponent.new(name: "trip[city]", label: "City", options: %w[Lisbon Oslo], **opts))
  end

  def field = page.find("input")

  def error_for(**opts) = assert_raises(ArgumentError) { render_field(**opts) }.message

  def test_it_is_a_labelled_text_field_that_sends_its_own_text
    render_field(value: "Bergen")

    assert_selector "label[for=trip_city]", text: "City"
    assert_selector "input", count: 1
    assert_equal %w[text trip[city] Bergen], [field[:type], field[:name], field[:value]]
  end

  # The browser's own suggestions would cover these.
  def test_the_browser_leaves_the_suggestions_to_it
    render_field

    assert_equal "off", field[:autocomplete]
  end

  def test_a_name_in_any_alphabet_gives_an_id
    render_inline(UI::AutocompleteComponent.new(name: "旅[町]", label: "町", options: []))

    assert_selector "label[for='旅_町']"
    assert_selector "input[id='旅_町']"
  end

  def test_a_hidden_label_still_names_the_field
    render_field(label_hidden: true)

    assert_selector "input[aria-label=City]"
    assert_no_selector "label"
  end

  def test_your_own_attributes_reach_the_field
    render_field(id: "city", class: "mt-4", type: "email", required: true, invalid: true, describedby: "hint", data: {test: "x"})

    assert_selector "input#city.mt-4[type=text][data-test=x][required]"
    assert_selector "input[aria-invalid=true][aria-describedby=hint]"
    assert_selector "label[for=city]", text: "City"
  end

  def test_a_blank_name_or_label_raises
    assert_includes error_for(name: ""), "name: can't be blank"
    assert_includes error_for(label: " "), "label: can't be blank"
  end

  {"a hash" => {value: 1, label: "Oslo"}, "a pair" => ["Oslo", 1]}.each do |kind, option|
    define_method(:"test_#{kind.tr(" ", "_")}_as_an_option_raises_and_names_the_component_to_use") do
      assert_includes error_for(options: [option]), "Use `ui :combobox`"
    end
  end
end
