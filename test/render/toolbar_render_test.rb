# frozen_string_literal: true

require "render_test_helper"
load_component "toolbar", "toolbar_component.rb.tt"

class ToolbarRenderTest < ViewComponent::TestCase
  def render_toolbar(**opts)
    render_inline(UI::ToolbarComponent.new(label: "Formatting", **opts)) do
      '<button type="button">Bold</button><button type="button">Italic</button>'.html_safe
    end
  end

  def toolbar = page.find("[role='toolbar']")

  def test_it_is_a_toolbar_named_by_its_label_around_the_callers_controls
    render_toolbar

    assert_equal "Formatting", toolbar["aria-label"]
    assert_equal "horizontal", toolbar["aria-orientation"]
    assert_equal %w[Bold Italic], toolbar.all("button").map(&:text)
  end

  def test_a_vertical_toolbar_says_so_and_stacks
    render_toolbar(orientation: :vertical)

    assert_equal "vertical", toolbar["aria-orientation"]
    assert_includes toolbar[:class].split, "flex-col"
  end

  # Until the browser has run anything, Tab has to reach every control.
  def test_the_server_takes_no_control_out_of_the_tab_order
    render_toolbar

    assert_no_selector "[tabindex]"
  end

  def test_a_blank_label_raises
    ["", " ", nil].each do |label|
      error = assert_raises(ArgumentError) { UI::ToolbarComponent.new(label: label) }

      assert_match(/label: can't be blank/, error.message)
    end
  end

  def test_an_unknown_orientation_raises_and_names_the_choices
    error = assert_raises(ArgumentError) { UI::ToolbarComponent.new(label: "Formatting", orientation: :diagonal) }

    assert_match(/:horizontal, :vertical/, error.message)
  end

  def test_the_callers_attributes_reach_the_element
    render_toolbar(id: "format", class: "gap-4", "aria-controls": "editor", data: {test: "bar"})

    assert_selector "#format[aria-controls='editor'][data-test='bar']"
    assert_includes toolbar[:class].split, "gap-4"
    refute_includes toolbar[:class].split, "gap-2"
  end

  def test_the_callers_data_runs_beside_the_wiring
    [{data: {controller: "shop", action: "shop#save"}}, {"data-controller": "shop", "data-action": "shop#save"}].each do |given|
      render_toolbar(**given)

      assert_equal %w[toolbar shop], toolbar["data-controller"].split
      assert_equal %w[keydown->toolbar#passMenuButton:capture keydown->toolbar#move focusin->toolbar#remember shop#save], toolbar["data-action"].split
    end
  end
end
