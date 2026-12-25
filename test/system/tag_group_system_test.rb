# frozen_string_literal: true

require "system_test_helper"
load_component "label", "label_component.rb.tt"
load_component "form_field", "form_field_component.rb.tt"
load_component "tag_group", "tag_group_component.rb.tt"

people = {"Ada" => 1, "Grace" => 2, "Joan" => 3}
{"form" => %w[tag-group], "without_javascript" => []}.each do |name, controllers|
  BrowserHarness.scenario("tag_group/#{name}", controllers: controllers) do
    view = ActionController::Base.new.view_context
    group = UI::TagGroupComponent.new(label: "Reviewers", name: "reviewers").render_in(view) do |tags|
      people.each { |label, value| tags.with_item(label: label, value: value) }
    end
    view.tag.form(view.safe_join([group, view.tag.button("Save")]))
  end
end

BrowserHarness.scenario("tag_group/in_a_form_field", controllers: %w[tag-group]) do
  view = ActionController::Base.new.view_context
  field = UI::FormFieldComponent.new(label: "Reviewers", hint: "Two at most", error: "Too many", required: true, id: "people")
  field.render_in(view) do
    group = UI::TagGroupComponent.new(label: "Reviewers", name: "reviewers", label_hidden: true, **field.input_attrs)
    group.render_in(view) { |tags| tags.with_item(label: "Ada", value: 1) }
  end
end

class TagGroupSystemTest < BrowserTestCase
  def open_form
    visit_scenario("tag_group/form")
    page.execute_script(<<~JS)
      window.__heard = []
      const sent = () => new FormData(document.querySelector("form")).getAll("reviewers[]").join()
      document.addEventListener("change", () => window.__heard.push(["change", sent()]))
      document.addEventListener("tag-group:removed", ({ detail }) => window.__heard.push(["removed", detail]))
    JS
  end

  def tags = all("li", minimum: 0).map(&:text)

  def sent = page.evaluate_script("new FormData(document.querySelector('form')).getAll('reviewers[]')")

  def focused = page.evaluate_script("document.activeElement.ariaLabel ?? document.activeElement.role")

  def tab_to(name)
    8.times { press(:Tab) unless focused == name }

    assert_equal name, focused
  end

  def assert_announced(text) = assert_selector("[role=status]", exact_text: text)

  {Enter: "enter", Space: "space"}.each do |key, name|
    define_method(:"test_#{name}_removes_a_tag_and_moves_to_the_next") do
      open_form
      tab_to "Remove Ada"
      press(key)

      assert_no_selector "li", text: "Ada"
      assert_equal [%w[Grace Joan], ["", "2", "3"], "Remove Grace"], [tags, sent, focused]
      assert_announced "Removed Ada"
    end
  end

  def test_removing_the_last_in_the_row_moves_to_the_one_before_it
    open_form
    tab_to "Remove Joan"
    press(:Enter)

    assert_no_selector "li", text: "Joan"
    assert_equal "Remove Grace", focused
  end

  def test_removing_them_all_moves_to_the_group_and_says_none
    open_form
    tab_to "Remove Ada"
    3.times { press(:Enter) }

    assert_no_selector "li, ul"
    assert_text "None"
    assert_equal ["group", [""]], [focused, sent]
    press(:Tab)

    assert_equal "Save", page.evaluate_script("document.activeElement.textContent")
  end

  def test_clicking_removes_only_that_tag
    open_form
    find("button[aria-label='Remove Grace']").click

    assert_no_selector "li", text: "Grace"
    assert_equal [%w[Ada Joan], "Remove Joan"], [tags, focused]
    assert_no_stimulus_errors
  end

  # An unsaved-changes warning listens for change. It must find the tag gone from the form.
  def test_the_page_hears_of_each_removal_once
    open_form
    tab_to "Remove Ada"
    press(:Enter)

    assert_no_selector "li", text: "Ada"
    assert_equal [["change", ",2,3"], ["removed", {"value" => "1", "label" => "Ada"}]], page.evaluate_script("window.__heard")
  end

  # Focus goes on to the next button while the key is still down.
  def test_holding_enter_removes_one_tag
    open_form
    tab_to "Remove Ada"
    [false, true, true, true].each { |repeat| send_enter("keyDown", autoRepeat: repeat, text: "\r") }
    send_enter("keyUp")

    assert_no_selector "li", text: "Ada"
    assert_equal %w[Grace Joan], tags
  end

  def send_enter(type, **options)
    page.driver.browser.page.command("Input.dispatchKeyEvent",
      type: type, key: "Enter", code: "Enter", windowsVirtualKeyCode: 13, **options)
  end

  def test_without_javascript_the_tags_show_and_are_sent
    visit_scenario("tag_group/without_javascript")

    assert_equal [%w[Ada Grace Joan], ["", "1", "2", "3"]], [tags, sent]
    assert_no_selector "li button"
  end

  def test_axe_is_clean_with_tags_and_without
    open_form

    assert_axe_clean
    tab_to "Remove Ada"
    3.times { press(:Enter) }

    assert_text "None"
    assert_axe_clean
  end

  # What a screen reader gets for the group, from the browser.
  def test_in_a_form_field_the_error_and_the_hint_describe_the_group
    visit_scenario("tag_group/in_a_form_field")
    group = page.driver.browser.page.command("Accessibility.getFullAXTree").fetch("nodes").find { |node| node.dig("role", "value") == "group" }

    assert_equal ["Reviewers", "Too many Two at most"], [group.dig("name", "value"), group.dig("description", "value")]
    assert_axe_clean
  end
end
