# frozen_string_literal: true

require "render_test_helper"
load_component "button", "button_component.rb.tt"
load_component "quote", "quote_component.rb.tt"

class QuoteRenderTest < ViewComponent::TestCase
  def render_quote(**options)
    render_inline(UI::QuoteComponent.new(to: "comment_body", **options)) { "The first day" }
  end

  def test_shows_the_passage_and_a_button
    render_quote

    assert_selector "[data-quote-target=passage]", text: "The first day"
    assert_selector "button[type=button]", exact_text: "Quote"
    assert_selector "[data-controller=quote][data-quote-to-value=comment_body]"
  end

  def test_an_author_names_the_button_and_introduces_the_quote
    render_quote(author: "Ana")

    assert_selector "button[aria-label='Quote Ana']", exact_text: "Quote"
    assert_selector "[data-quote-intro-value='Ana wrote:']"
  end

  def test_a_label_takes_the_place_of_both_names
    render_quote(author: "Ana", label: "Quote this step")

    assert_selector "button:not([aria-label])", exact_text: "Quote this step"
    assert_selector "[data-quote-intro-value='Ana wrote:']"
  end

  def test_without_an_author_nothing_introduces_the_quote
    render_quote(author: " ")

    assert_no_selector "[data-quote-intro-value]"
    assert_no_selector "button[aria-label]"
  end

  def test_the_button_beside_the_selection_covers_the_text_behind_it
    render_quote

    assert_selector "[data-quote-target=shortcut].bg-surface-overlay", visible: :all
  end

  def test_a_blank_to_raises
    error = assert_raises(ArgumentError) { UI::QuoteComponent.new(to: "") }

    assert_match(/to:/, error.message)
  end

  def test_an_empty_passage_raises
    error = assert_raises(ArgumentError) { render_inline(UI::QuoteComponent.new(to: "comment_body")) }

    assert_match(/passage/, error.message)
  end

  def test_the_callers_class_and_data_are_added
    render_quote(class: "mt-4", id: "post", data: {controller: "mine", action: "click->mine#go", testid: "post"})

    assert_selector "#post.mt-4[data-controller='quote mine'][data-action~='click->mine#go'][data-testid=post]"
  end
end
