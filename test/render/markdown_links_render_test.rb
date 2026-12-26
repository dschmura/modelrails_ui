# frozen_string_literal: true

require "render_test_helper"
load_component "markdown", "markdown_component.rb.tt"

class MarkdownLinksRenderTest < ViewComponent::TestCase
  REFUSED = [
    "javascript:alert(1)", "JaVaScRiPt:alert(1)", "javascript&colon;alert(1)", "javascript&#58;alert(1)",
    "&#x6A;avascript:alert(1)", "java&#10;script:alert(1)", "java&Tab;script:alert(1)", "&#1;javascript:alert(1)",
    "&#x20;javascript:alert(1)", "javascript%3Aalert(1)", "java%0Ascript:alert(1)", "java&#8203;script:alert(1)",
    "vbscript:x", "data:text/html,x", "file:///etc/hosts", "blob:https://example.com/x", "view-source:x", "tel:123",
    "//example.com", "/&#9;/example.com", "/&bsol;example.com", "/%2Fexample.com", ""
  ].freeze

  def render_text(text) = render_inline(UI::MarkdownComponent.new(text: text))

  def test_a_refused_link_leaves_only_its_text
    page = render_text(REFUSED.map { |address| "[a *link*](<#{address}>)" }.join("\n\n"))

    assert_empty page.css("a").map { |link| link["href"] }
    assert_equal ["a link"] * REFUSED.size, page.css("p").map(&:text)
    assert_equal REFUSED.size, page.css("p > em").size
  end

  def test_outside_links_say_they_come_from_a_visitor
    render_text("[a](https://example.com/?b=1&c=2) [b](HTTP://example.com)")

    assert_selector "a[href='https://example.com/?b=1&c=2'][rel='nofollow ugc noopener']", exact_text: "a"
    assert_selector "a[href='HTTP://example.com'][rel='nofollow ugc noopener']", exact_text: "b"
  end

  # Without slashes, or with one, a browser may still leave the site.
  def test_every_spelling_of_an_outside_link_has_the_rel
    render_text(["http:example.com", "https:/example.com", "HtTpS://example.com", "http://a@example.com"].map { |address| "[x](#{address})" }.join(" "))

    assert_selector "a[rel='nofollow ugc noopener']", count: 4
  end

  def test_mail_and_same_site_links_have_no_rel
    addresses = ["mailto:dana@example.com", "/posts/1", "posts?page=2#top", "#notes", "/a:b", "./x"]
    render_text(addresses.map { |address| "[x](#{address})" }.join(" "))

    assert_equal addresses, page.all("a").map { |link| link.native["href"] }
    assert_no_selector "a[rel], a[target]"
  end

  # Resting the pointer on a link would make Turbo ask our site for it.
  def test_turbo_does_not_fetch_a_link_before_it_is_pressed
    render_text("[a](/a) https://example.com dana@example.com")

    assert_selector "a[data-turbo-prefetch='false']", count: 3
  end

  def test_an_address_in_the_text_becomes_a_link
    render_text("See https://example.com/a and dana@example.com.")

    assert_link "https://example.com/a", href: "https://example.com/a"
    assert_link "dana@example.com", href: "mailto:dana@example.com"
  end

  def test_only_the_address_is_taken
    render_text('[x](/a "a title") [y](/b"onclick="x) [z](</c" onclick="x>)')

    assert_equal [%w[class data-turbo-prefetch href]], page.all("a").map { |link| link.native.keys.sort }.uniq
  end

  # Nobody can see or name a link without text.
  def test_a_link_without_text
    render_text("[](https://example.com) [&#8203;](mailto:dana@example.com) [](/a) [ ](#b)")

    assert_equal ["https://example.com", "mailto:dana@example.com"], page.all("a").map(&:text)
  end

  # Letters that take room and show nothing.
  def test_a_link_that_looks_empty_has_no_text
    ["\u2800", "\u3164", "\u115F\u1160", "\uFFA0", "\u034F", "\uFE0F", "\u180E", "\u{E0020}"].each do |blank|
      render_text("a [#{blank}](/a) [#{blank}](https://example.com)\n\n# #{blank}")

      assert_equal ["https://example.com"], page.all("a").map(&:text)
      assert_no_selector "h2"
    end
  end

  # An app with an icon font may show something there.
  def test_a_private_letter_stays
    render_text("[\uF8FF](/a)\n\n# \uF8FF")

    assert_equal ["\uF8FF"] * 2, page.all("a, h2").map(&:text)
  end

  def test_links_are_underlined_and_show_focus
    render_text("[x](/a)")

    assert_selector "a.underline.focus-ring.text-interactive-hover"
  end
end
