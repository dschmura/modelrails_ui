# frozen_string_literal: true

require "test_helper"

# RubyGems shows these to everyone. The first author wrote the gem this one grew from.
class TestGemContact < Minitest::Test
  def test_names_both_authors_and_how_to_reach_them
    spec = Gem::Specification.load(File.expand_path("../modelrails_ui.gemspec", __dir__))

    assert_equal ["Alexey Poimtsev", "Dave Chmura"], spec.authors
    assert_equal ["alexey.poimtsev@gmail.com", "hello@modelrails.io"], spec.email
  end
end
