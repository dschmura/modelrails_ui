# frozen_string_literal: true

require "system_test_helper"
load_component "wysiwyg", "wysiwyg_component.rb.tt"

{"list" => "<p>Buy</p><ul><li>Milk</li><li>Bread</li></ul>", "empty" => nil}.each do |name, value|
  BrowserHarness.scenario("wysiwyg/#{name}", controllers: %w[wysiwyg], stand_ins: {"quill" => "quill_stand_in"}) do
    UI::WysiwygComponent.new(name: "body", adapter: :quill, value: value).render_in(ActionController::Base.new.view_context)
  end
end

class WysiwygValueSystemTest < BrowserTestCase
  def editor = find("[contenteditable=true]")

  def submitted = find("input[name=body]", visible: :all).value

  def test_a_saved_list_loads
    visit_scenario("wysiwyg/list")

    assert_equal %w[Milk Bread], editor.all("li").map(&:text)
    assert_equal "<p>Buy</p><ul><li>Milk</li><li>Bread</li></ul>", submitted
    assert_equal "BODY", page.evaluate_script("document.activeElement.tagName")
    assert_no_stimulus_errors
  end

  def test_typing_keeps_the_list
    visit_scenario("wysiwyg/list")
    editor.find("p").click
    press("!")

    assert_equal ["Buy!", %w[Milk Bread]], [editor.find("p").text, editor.all("li").map(&:text)]
    %w[Buy! Milk Bread].each { |text| assert_includes submitted, text }
  end

  def test_an_empty_editor_submits_what_is_typed
    visit_scenario("wysiwyg/empty")
    editor.click
    press("a")

    assert_includes submitted, "a"
  end
end
