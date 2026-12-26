# frozen_string_literal: true

require "render_test_helper"
load_component "markdown", "markdown_component.rb.tt"

class MarkdownTasksRenderTest < ViewComponent::TestCase
  def render_text(text) = render_inline(UI::MarkdownComponent.new(text: text))

  def boxes = page.all("svg[role='img']").map { |box| [box["aria-label"], box.find(:xpath, "..").text.strip] }

  def test_each_task_says_if_it_is_done
    render_text("- [ ] call *Dana*\n- [x] write\n  1. [X] inside")

    assert_equal ["Not done", "call Dana"], boxes.first
    assert_equal ["Not done", "Done", "Done"], boxes.map(&:first)
  end

  # Nothing to press, and nothing that a form around the text would send.
  def test_a_box_is_a_picture_and_not_a_field
    render_text("- [ ] a\n- [x] b")

    assert_no_selector "input", visible: :all
    assert_selector "svg.shrink-0[stroke='currentColor']", count: 2
  end

  # Safari drops the list role from a list without markers.
  def test_a_task_list_has_no_bullets_and_stays_a_list
    render_text("- [ ] a\n\n- [x] b\n\ntext\n\n* plain")

    assert_selector "ul.list-none[role='list']", count: 1
    assert_selector "ul.list-disc:not([role])", count: 1
    assert_selector "ul.list-none > li > svg + p", exact_text: "a"
  end

  def test_brackets_outside_a_list_stay_text
    render_text("[ ] a")

    assert_selector "p", exact_text: "[ ] a"
  end

  def test_another_kind_of_field_goes
    require "commonmarker"
    original = Commonmarker.method(:to_html)
    html = "<ul><li><input type='text' name='a' value='b'><input type='image' src='/x'>c</li></ul><input type='checkbox' name='d'>"
    Kernel.silence_warnings { Commonmarker.define_singleton_method(:to_html) { |*, **| html } }
    render_text("any")

    assert_no_selector "input, [name], [src]", visible: :all
    assert_selector "ul.list-disc > li", exact_text: "c"
  ensure
    Kernel.silence_warnings { Commonmarker.define_singleton_method(:to_html, original) }
  end
end
