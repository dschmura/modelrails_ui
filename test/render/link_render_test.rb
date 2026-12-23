# frozen_string_literal: true

require "render_test_helper"
load_component "link", "link_component.rb.tt"

class LinkRenderTest < ViewComponent::TestCase
  def test_renders_an_anchor_with_the_text
    render_inline(UI::LinkComponent.new("Read the guide", href: "/guide"))

    assert_selector "a[href='/guide']", exact_text: "Read the guide"
  end

  def test_the_block_wins_over_the_text
    render_inline(UI::LinkComponent.new("ignored", href: "/guide")) { "Read the guide" }

    assert_selector "a", exact_text: "Read the guide"
  end

  def test_no_text_raises
    [nil, "", "  "].each do |text|
      error = assert_raises(ArgumentError) { render_inline(UI::LinkComponent.new(text, href: "/guide")) }

      assert_match(/text/, error.message)
    end
  end

  def test_a_nil_href_raises
    error = assert_raises(ArgumentError) { UI::LinkComponent.new("Read the guide", href: nil) }

    assert_match(/href/, error.message)
  end

  def test_text_is_escaped
    render_inline(UI::LinkComponent.new("<b>Guide</b>", href: "/guide"))

    assert_no_selector "a b"
  end

  def test_is_always_underlined_and_carries_the_focus_ring
    render_inline(UI::LinkComponent.new("Read the guide", href: "/guide"))

    assert_selector "a.underline.focus-ring.text-interactive"
    assert_no_selector "a[class*='no-underline']"
  end

  def test_a_plain_link_opens_in_place
    render_inline(UI::LinkComponent.new("Read the guide", href: "/guide"))

    assert_no_selector "a[target]"
    assert_no_selector "a[rel]"
    assert_no_selector "a[aria-current]"
  end

  # --- external -------------------------------------------------------------

  def test_external_opens_a_new_tab_and_says_so
    render_inline(UI::LinkComponent.new("Read the guide", href: "https://example.com", external: true))

    assert_selector "a[target='_blank'][rel='noopener']", text: "Read the guide"
    assert_selector "a > span.sr-only", text: "(opens in a new tab)"
  end

  def test_external_shows_an_icon_joined_to_the_last_word
    render_inline(UI::LinkComponent.new(href: "https://example.com", external: true)) { "<b>Guide</b> \n ".html_safe }

    assert_selector "a > b + span.whitespace-nowrap[aria-hidden='true'] > svg.inline"
    assert_equal "Guide\u2060 (opens in a new tab)", page.find("a").native.text
  end

  def test_a_plain_link_has_no_icon
    render_inline(UI::LinkComponent.new("Read the guide", href: "/guide"))

    assert_no_selector "svg"
  end

  def test_external_text_is_still_escaped
    render_inline(UI::LinkComponent.new("<b>Guide</b> ", href: "https://example.com", external: true))

    assert_no_selector "a b"
    assert_selector "a", text: "<b>Guide</b>"
  end

  def test_external_keeps_the_callers_rel
    [{rel: "nofollow noopener"}, {"rel" => "nofollow"}, {rel: %w[nofollow]}].each do |attrs|
      render_inline(UI::LinkComponent.new("Read the guide", href: "https://example.com", external: true, **attrs))

      assert_selector "a[rel='nofollow noopener']"
    end
  end

  def test_a_caller_cannot_turn_off_the_new_tab_it_was_told_about
    render_inline(UI::LinkComponent.new("Read the guide", href: "https://example.com", external: true, target: "_self"))

    assert_selector "a[target='_blank']"
  end

  def test_the_new_tab_text_is_translatable
    I18n.with_locale(:en) do
      I18n.backend.store_translations(:en, modelrails_ui: {link: {new_tab: "(new window)"}})
      render_inline(UI::LinkComponent.new("Read the guide", href: "https://example.com", external: true))

      assert_selector "a > span.sr-only", text: "(new window)"
    end
  ensure
    I18n.reload!
  end

  # --- current --------------------------------------------------------------

  def test_current_marks_the_page
    render_inline(UI::LinkComponent.new("Settings", href: "/settings", current: true))

    assert_selector "a[aria-current='page']", text: "Settings"
  end

  def test_merges_caller_classes_and_attributes
    render_inline(UI::LinkComponent.new("Read the guide", :href => "/guide", "class" => "ml-2", :data => {turbo_frame: "_top"}))

    assert_selector "a.ml-2.underline[data-turbo-frame='_top']"
  end
end
