# frozen_string_literal: true

require "system_test_helper"
load_component "toolbar", "toolbar_component.rb.tt"

TOOLBAR_BUTTONS = %w[Bold Italic Underline].freeze
TOOLBARS = {
  "horizontal" => {},
  "vertical" => {orientation: :vertical},
  "right_to_left" => {dir: "rtl"},
  "shared" => {data: {controller: "shop", action: "keydown->shop#count"}}
}.freeze

TOOLBARS.each do |name, options|
  BrowserHarness.scenario("toolbar/#{name}", controllers: %w[toolbar]) do
    view = ActionController::Base.new.view_context
    toolbar = UI::ToolbarComponent.new(label: "Formatting", **options).render_in(view) do
      view.safe_join(TOOLBAR_BUTTONS.map { |text| view.tag.button(text, type: "button") })
    end
    view.safe_join([view.tag.button("Before"), toolbar, view.tag.button("After"), <<~HTML.html_safe])
      <script type="module">
        import { Application, Controller } from "@hotwired/stimulus"
        window.counted = []
        Application.start().register("shop", class extends Controller {
          count({ key }) { window.counted.push(key) }
        })
      </script>
    HTML
  end
end

# Down and Up open a menu from its button.
BrowserHarness.scenario("toolbar/menu_buttons", controllers: %w[toolbar]) do
  view = ActionController::Base.new.view_context
  menu = ->(name) { view.tag.button(name, "aria-haspopup": "menu", "aria-expanded": "false") }
  toolbar = UI::ToolbarComponent.new(label: "Formatting", orientation: :vertical).render_in(view) do
    view.safe_join([menu.call("Size"), view.tag.button("Bold"), menu.call("Color"), view.tag.button("Clear")])
  end
  view.safe_join([view.tag.button("Before"), toolbar, <<~HTML.html_safe])
    <script>
      document.querySelectorAll("[aria-haspopup]").forEach((button) => button.addEventListener("keydown", (event) => {
        if (!event.key.startsWith("Arrow")) return
        event.preventDefault()
        button.setAttribute("aria-expanded", "true")
      }))
    </script>
  HTML
end

class ToolbarSystemTest < BrowserTestCase
  def focused = page.evaluate_script("document.activeElement.textContent.trim()")

  def enter(name)
    visit_scenario("toolbar/#{name}")

    assert_selector "[role=toolbar] [tabindex='0']", count: 1
    find_button("Before").execute_script("this.focus()")
    press(:Tab)
  end

  def after(*keys)
    keys.map do |key|
      press(key)
      focused
    end
  end

  def test_tab_goes_in_once_and_out_once
    enter("horizontal")

    assert_equal "Bold", focused
    assert_equal ["After"], after(:Tab)
    assert_no_stimulus_errors
    assert_axe_clean
  end

  def test_left_and_right_move_between_the_controls_and_wrap
    enter("horizontal")

    assert_equal %w[Italic Underline Bold Underline Italic], after(:Right, :Right, :Right, :Left, :Left)
  end

  def test_home_and_end_go_to_the_first_and_last_control
    enter("horizontal")

    assert_equal %w[Underline Bold], after(:End, :Home)
  end

  def test_up_and_down_are_left_to_the_page_in_a_row
    enter("horizontal")

    assert_equal %w[Bold Bold], after(:Down, :Up)
  end

  def test_a_column_uses_up_and_down_instead
    enter("vertical")

    assert_equal %w[Italic Bold Bold Bold], after(:Down, :Up, :Right, :Left)
  end

  def test_the_arrows_pass_a_menu_button_in_a_column
    enter("menu_buttons")

    assert_equal %w[Bold Color Clear Color Bold Size], after(:Down, :Down, :Down, :Up, :Up, :Up)
    assert_no_selector "[aria-expanded=true]"
  end

  def test_a_menu_button_keeps_an_arrow_with_a_modifier_key
    enter("menu_buttons")

    assert_equal %w[Size], after([:alt, :Down])
    assert_selector "[aria-expanded=true]", text: "Size"
  end

  def test_the_arrows_follow_the_reading_direction
    enter("right_to_left")

    assert_equal %w[Italic Bold], after(:Left, :Right)
  end

  def test_tab_comes_back_to_the_control_you_left
    enter("horizontal")

    assert_equal %w[Italic After Italic], after(:Right, :Tab, [:shift, :Tab])
  end

  def test_a_click_makes_that_control_the_one_tab_comes_back_to
    enter("horizontal")
    find_button("Underline").click

    assert_equal %w[After Underline], after(:Tab, [:shift, :Tab])
  end

  def test_an_arrow_with_a_modifier_key_is_left_to_the_browser
    enter("horizontal")

    assert_equal %w[Bold Bold], after([:shift, :Right], [:ctrl, :End])
  end

  def test_the_callers_own_controller_runs_beside_it
    enter("shared")

    assert_equal %w[Italic], after(:Right)
    assert_equal %w[ArrowRight], page.evaluate_script("window.counted")
  end
end
